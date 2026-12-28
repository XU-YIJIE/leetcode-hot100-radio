"""生成离线语音、段落起点和波形。模型和草稿放在外部工作目录。"""
import argparse
import concurrent.futures
import hashlib
import json
from pathlib import Path
import re
import subprocess
import time

import numpy as np
import onnxruntime as ort
from misaki.zh import ZHG2P

ROOT = Path(__file__).resolve().parent
RATE = 24000
VOICE = 'zf_039'
FIELDS = ['id', 'title', 'topic', 'level', 'prompt', 'example', 'solution', 'cost']


def chinese_number(n):
    digits = '零一二三四五六七八九'
    for base, unit in [(1000,'千'), (100,'百'), (10,'十')]:
        if n < base:
            continue
        a, b = divmod(n, base)
        prefix = '' if 10 <= n < 20 else digits[a]
        middle = '零' if 0 < b < base // 10 else ('一' if 10 <= b < 20 else '')
        return prefix + unit + middle + (chinese_number(b) if b else '')
    return digits[n]


def load_rows():
    rows = []
    for line in (ROOT/'热题讲稿.txt').read_text().splitlines():
        if line.strip():
            row = dict(zip(FIELDS, line.split('|'), strict=True))
            row['id'] = int(row['id'])
            assert all(row.values()) and not re.search('[0-9a-zA-Z]', line.split('|',1)[1])
            rows.append(row)
    assert len(rows) == len({r['id'] for r in rows}) == 100
    return rows


def read_script(name):
    notes = {}
    for line in (ROOT/name).read_text().splitlines():
        if not line.strip():
            continue
        num, text = line.split('|')
        assert int(num) not in notes and text.endswith('。') and not re.search('[0-9a-zA-Z]',text)
        notes[int(num)] = text
    return notes


def paragraphs(q, part, notes, examples):
    if part == 1:
        return [notes[q['id']], q['cost'].replace('时间是线性级别，额外空间是常数级别。','时间复杂度是线性的，只需要常数级的额外空间。').replace('平均时间和额外空间都是线性级别。','平均时间复杂度和额外空间复杂度，都是线性的。')]
    num = q['id']
    title = q['title'].replace('（', '，').replace('）','')
    statement, example = q['prompt'], q['example']
    # 只调整旁白。屏幕上的题干、约束与例子不变。
    intros = ['举个例子，', '比如说，', '拿个例子来看。', '比如，', '咱们看个例子。']
    lead = intros[num % len(intros)]
    if num == 42:
        statement = '想象一下，眼前有一排柱子，每根都只有一格宽，高度是非负整数。下完雨，柱子中间一共能存下多少水呢？'
    elif num == 1:
        statement = '给你一组整数，再给你一个目标值。你要从两个不同的位置，各挑一个数，让它们加起来正好等于目标值。答案只有一组。要返回的是这两个数的下标，下标从零开始。'
    return [f'第{chinese_number(num)}题，{title}。', statement, examples.get(num, lead + example)]


def init(model, threads):
    global engine, vocab, voice, g2p
    opt = ort.SessionOptions()
    opt.intra_op_num_threads = threads
    opt.inter_op_num_threads = 1
    opt.add_session_config_entry('session.intra_op.allow_spinning','0')
    engine = ort.InferenceSession(str(model/'model.onnx'), opt, providers=['CPUExecutionProvider'])
    cfg = engine.get_modelmeta().custom_metadata_map
    assert int(cfg['sample_rate']) == RATE
    ids = dict(v.split('->') for v in cfg['speaker2id'].split(','))
    voice = np.memmap(model/'voices.bin', np.float32, 'r', shape=(len(ids),510,256))[int(ids[VOICE])]
    vocab = {a:int(b) for a,b in (v.rsplit(' ',1) for v in (model/'tokens.txt').read_text().splitlines())}
    g2p = ZHG2P(version='1.1',en_callable=lambda _: '')


# 依上下文校正多音字。只改发音，不替换汉字或改变屏幕文字。
def phonemes(text):
    phones = g2p(text)[0]
    letters = re.sub('[^一-鿿]', '', text)
    syllables = list(re.finditer(r'[^0-9 /.:,?!;()“”]+[1-5]',phones))
    assert len(letters) == len(syllables), (text,phones)
    replacements = {}
    for i, ch in enumerate(letters):
        prev = letters[i-1] if i else ''
        nxt = letters[i+1:i+2]
        if ch in '盛和弹叉累的乘呢':
            replacements[i] = {'盛':'ㄔㄥ2','和':'ㄏㄜ2','弹':'ㄊㄢ2','叉':'ㄔㄚ1','累':'ㄌㄟ3','的':'ㄉㄜ5',
                               '乘':'ㄔㄥ2','呢':'ㄋㄜ5'}[ch]
        elif ch=='行' and prev not in ('执','进','运','平','可','就','才','不','也','还','能','都','并'):
            replacements[i]='ㄏㄤ2'
        elif ch=='长' and prev not in ('增','生','成','变','延','拉'):
            replacements[i]='ㄔㄤ2'
        elif ch=='子' and nxt in ('串','树','数','集','序','节','问','区','路','矩','链','段','表'):
            replacements[i]='ㄗㄭ3'
        elif ch=='切' and nxt!='实' and prev!='一':
            replacements[i]='ㄑㄝ1'
        elif ch=='为':
            replacements[i]='为4' if nxt in ('什','了','每') or prev in ('因','正') else '为2'
        elif ch=='数' and prev!='倒' and nxt not in ('一','出','数','清','到','完') and prev not in ('着','始','再','去','往','来'):
            replacements[i]='ㄕㄨ4'
        elif ch=='差' and (prev in ('相','度','个','之','的','值') or nxt in ('值','距','额')):
            replacements[i]='ㄔㄚ1'
        elif ch=='奇' and nxt=='数':
            replacements[i]='ㄐㄧ1'
        elif ch=='更':
            replacements[i]='ㄍㄥ1' if nxt=='新' else 'ㄍㄥ4'
        elif ch=='中' and prev not in ('命','选','击','猜'):
            replacements[i]='ㄓ中1'
        elif ch=='得' and nxt and nxt in '到一二三四五六七八九十':
            replacements[i]='ㄉㄜ2'
        elif ch=='地' and prev in ('原','陆'):
            replacements[i]='ㄉㄧ4'
        elif ch=='还' and nxt in ('原','给','回') and prev!='你':
            replacements[i]='ㄏ万2'
    for i, pron in reversed(list(replacements.items())):
        a, b = syllables[i].span()
        phones = phones[:a]+pron+phones[b:]
    return phones


def groups(paragraph):
    # 同一段里的短句一起合成，让模型保留上下句之间的语气。
    result, group = [], ''
    for sentence in re.findall(r'[^。？！]+[。？！]?',paragraph):
        if group and len(group)+len(sentence)>86:
            result.append(group)
            group=''
        group+=sentence
    if group:
        result.append(group)
    return result


def synthesize(text, speed):
    phones = phonemes(text)
    assert 0 < len(phones) <= 510 and set(phones) <= vocab.keys(), (text,phones)
    ids = np.array([[0]+[vocab[c] for c in phones]+[0]],dtype=np.int64)
    audio = engine.run(['audio'],dict(tokens=ids,style=voice[len(phones)-1][None],
                                      speed=np.array([speed],dtype='float32')))[0].reshape(-1)
    assert np.isfinite(audio).all() and abs(audio).max()>.03,text
    voiced = np.flatnonzero(abs(audio)>.009)
    audio=audio[max(0,voiced[0]-int(.115*RATE)):voiced[-1]+int(.14*RATE)].copy()
    fade=np.linspace(0,1,240,dtype='float32')
    audio[:240] *= fade
    audio[-240:] *= fade[::-1]
    if not .10*len(text)<len(audio)/RATE<.42*len(text)+1:
        print('复核语速',text,round(len(audio)/RATE,2),flush=True)
    return audio


def render(job):
    num, part, paragraphs_, dest, key = job
    name = f'{num}-{part}'
    meta=dest/(name+'.json')
    out=dest/'音频'/(name+'.m4a')
    if meta.is_file() and out.is_file():
        cached=json.loads(meta.read_text())
        if cached.get('key') == key:
            return cached['clip']
    start=time.monotonic()
    sections, marks = [], []
    for i, paragraph in enumerate(paragraphs_):
        marks.append(round(sum(map(len,sections))/RATE,3))
        speed = [1.05,1.07,1.035][i] if part==0 else [1.055,1.085][i]
        for j, group in enumerate(groups(paragraph)):
            if j:
                sections.append(np.zeros(int(.16*RATE),np.float32))
            sections.append(synthesize(group,speed))
        pause=([.24,.23,.10] if part==0 else [.24,.12])[i]
        sections.append(np.zeros(int(pause*RATE),np.float32))
    samples=np.concatenate(sections)
    seconds=len(samples)/RATE
    wav=dest/(name+'.tmp.m4a')
    subprocess.run(['ffmpeg','-nostdin','-loglevel','error','-y','-f','f32le','-ar',str(RATE),
                    '-ac','1','-i','-','-af','highpass=f=65,loudnorm=I=-17:TP=-1.5:LRA=9',
                    '-ar',str(RATE),'-c:a','aac','-b:a','80k','-movflags','+faststart',str(wav)],
                   input=samples.astype('<f4').tobytes(),check=True)
    wav.replace(out)
    rms=np.array([np.sqrt(np.mean(b*b)) for b in np.array_split(samples,int(seconds*8))])
    bars=np.clip((rms/np.percentile(rms,98))**0.8*100,3,100).round().astype(int).tolist()
    clip=dict(seconds=round(seconds,3),marks=marks,wave=bars)
    meta.write_text(json.dumps(dict(key=key,clip=clip,paragraphs=paragraphs_),ensure_ascii=False))
    print('已合成',name,round(seconds,1),'秒，用时',round(time.monotonic()-start,1),flush=True)
    return clip


def main():
    ap=argparse.ArgumentParser()
    ap.add_argument('dest',type=Path)
    ap.add_argument('model',type=Path)
    ap.add_argument('--part',choices=['0','1','all'],default='all')
    ap.add_argument('--ids',nargs='+',type=int)
    ap.add_argument('--first100',action='store_true',help='只制作安卓版题号一到一百中新增的题目')
    ap.add_argument('--workers',type=int,default=3)
    ap.add_argument('--threads',type=int,default=2)
    a=ap.parse_args()
    (a.dest/'音频').mkdir(exist_ok=True,parents=True)
    if a.first100:
        rows,notes,examples=[],{},{}
        path=ROOT/'安卓版/前100/讲稿.txt'
        for line in path.read_text().splitlines():
            if not line.strip():
                continue
            row=dict(zip(FIELDS+['slug','oral'],line.split('|'),strict=True))
            num=row['id']=int(row['id'])
            notes[num]=row.pop('oral')
            assert not re.search('[0-9a-zA-Z]', '|'.join(line.split('|')[1:8])+notes[num])
            assert all(row.values()) and notes[num].endswith('。')
            rows.append(row)
        missing=set(range(1,101))-{q['id'] for q in load_rows()}
        assert len(rows)==len(notes) and notes.keys()<=missing and (a.ids or notes.keys()==missing)
    else:
        rows=load_rows()
        notes=read_script('口播讲解.txt') if a.part!='0' else {}
        examples=read_script('口播举例.txt') if a.part!='1' else {}
    assert examples.keys() <= {q['id'] for q in rows}
    selected=[q for q in rows if not a.ids or q['id'] in a.ids]
    if a.part!='0':
        assert all(q['id'] in notes for q in selected)
    jobs=[]
    digest = hashlib.sha256(Path(__file__).read_bytes())
    for resource in ('model.onnx', 'voices.bin', 'tokens.txt'):
        with (a.model/resource).open('rb') as content:
            digest.update(hashlib.file_digest(content, 'sha256').digest())
    model_key = digest.hexdigest()
    for q in selected:
        for part in range(2):
            if a.part not in ('all',str(part)):
                continue
            script=paragraphs(q,part,notes,examples)
            key=hashlib.sha256((model_key+repr(script)).encode()).hexdigest()
            jobs.append((q['id'],part,script,a.dest,key))
    clips={}
    with concurrent.futures.ProcessPoolExecutor(max_workers=a.workers,initializer=init,initargs=(a.model,a.threads)) as pool:
        for job,clip in zip(jobs,pool.map(render,jobs)):
            clips[job[:2]]=clip
    if not a.ids and a.part=='all':
        original=json.loads((ROOT/'工具/原版时长.json').read_text())
        for q in rows:
            if not a.first100:
                q['originalSeconds']=original[str(q['id'])]
            q['clips']=[clips[q['id'],i] for i in (0,1)]
        (a.dest/'题库.json').write_text(json.dumps(rows,ensure_ascii=False))
        print('生成完毕，共',len(rows),'题')


if __name__=='__main__':
    main()
