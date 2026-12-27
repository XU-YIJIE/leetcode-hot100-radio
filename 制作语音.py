"""根据中文讲稿生成应用所用的两段音轨、段落时间和波形。模型及中间文件只在临时目录使用。"""
import sys, re, json, hashlib, subprocess, time, concurrent.futures
from pathlib import Path
import numpy as np
import sherpa_onnx as so
ROOT=Path(__file__).resolve().parent
if len(sys.argv) != 3:
    raise SystemExit('用法：python3 -B 制作语音.py 临时输出目录 模型目录')
DATA=Path(sys.argv[1]).resolve()
WAV=DATA/'音频'
WAV.mkdir(exist_ok=True,parents=True)
MODEL=Path(sys.argv[2]).resolve()
guide=DATA/'词典.txt'

def lexicon():
    # 让计算机术语和常见多音字按本题库的语境发音。
    fixes={'长':'ch ang 2 2','差':'ch a 1 1','盛':'ch eng 2 2','行':'h ang 2 2',
           '重':'ch ong 2 2','子':'z i0 3 3','弹':'t an 2 2','切':'q ie 1 1',
           '解法':'j ie f a 3 3 3 3','为':'w ei 2 2','相差':'x iang ch a 1 1 1 1',
           '调':'t iao 2 2','处':'ch u 3 3','分割':'f en g e 1 1 1 1',
           '单调':'d an d iao 1 1 4 4','空格':'k ong g e 4 4 2 2',
           '执行':'zh ir x ing 2 2 2 2','进行':'j in x ing 4 4 2 2',
           '运行':'y vn x ing 4 4 2 2','可行':'k e x ing 3 3 2 2',
           '重叠':'ch ong d ie 2 2 2 2','重要':'zh ong y ao 4 4 4 4',
           '因为':'y in w ei 1 1 4 4','为了':'w ei l e 4 4 5 5',
           '调用':'d iao y ong 4 4 4 4','奇数':'j i sh u 1 1 4 4',
           '处理':'ch u l i 3 3 3 3','好处':'h ao ch u 3 3 4 4'}
    with open(MODEL/'lexicon.txt') as f,open(guide,'w') as out:
        words=set()
        for line in f:
            token=line.split(' ')[0]
            words.add(token)
            out.write(token+' '+fixes[token]+'\n' if token in fixes else line)
        for k,v in fixes.items():
            if k not in words: out.write(k+' '+v+'\n')
def toCN(n):
    cn='零一二三四五六七八九'
    if n<10: return cn[n]
    if n>=1000: return cn[n//1000]+'千'+('零' if 0<n%1000<100 else '')+(toCN(n%1000) if n%1000 else '')
    if n>=100: return cn[n//100]+'百'+('零' if 0<n%100<10 else '')+(('一' if 10<=n%100<20 else '')+toCN(n%100) if n%100 else '')
    return (cn[n//10] if n>=20 else '')+'十'+(cn[n%10] if n%10 else '')
def init_model(lex):
    global voice
    cfg=so.OfflineTtsConfig(model=so.OfflineTtsModelConfig(vits=so.OfflineTtsVitsModelConfig(
       model=str(MODEL/'model.onnx'), tokens=str(MODEL/'tokens.txt'),lexicon=str(lex),dict_dir=str(MODEL/'dict'),
       noise_scale=0.54,noise_scale_w=0.45),num_threads=2),max_num_sentences=1,silence_scale=0.16)
    voice=so.OfflineTts(cfg)
def render(item):
    global voice
    idx=item['id']
    path=WAV/f'{idx}'
    clips=[[f"第{toCN(idx)}题，{item['title']}。",item['prompt'],'比如，'+item['example']],
           ['来看解法。'+item['solution'],item['cost']]]
    meta=path.with_suffix('.json')
    signature=hashlib.sha256((repr(clips)+'v3').encode()).hexdigest()
    if meta.exists() and all((WAV/f'{idx}-{i}.m4a').exists() for i in (0,1)):
        previous=json.loads(meta.read_text())
        if previous.get('key')==signature: return previous
    result={'key':signature,'clips':[]}
    t=time.time()
    for i,parts in enumerate(clips):
        track=[]; marks=[]; sr=voice.sample_rate
        for phrase in parts:
            marks.append(sum(map(len,track))/sr)
            phrase=phrase.replace('（','，').replace('）','').replace('奇数','基数').replace('执行','执型').replace('进行','进型').replace('可行','可型').replace('运行','运型').replace('同行','同杭').replace('第一行','第一杭').replace('每行','每杭').replace('一行','一杭').replace('行数','杭数').replace('增长','增掌')
            for sen in re.findall('[^。！？]+[。！？]?',phrase):
                sen=sen.replace('二、七、十一','二，七和十一').replace('一到四、四到六、八到九','一到四，四到六，八到九')
                sen=re.sub('(?<=[零一二三四五六七八九])、(?=[负零一二三四五六七八九])','',sen)
                audio=voice.generate('，'+sen, sid=0,speed=.96)
                x=np.asarray(audio.samples,dtype='float32')
                if not len(x) or not np.isfinite(x).all() or np.max(abs(x))<.013: raise RuntimeError((idx,sen))
                active=np.flatnonzero(abs(x)>0.012)
                x=x[max(0,active[0]-int(sr*.19)):active[-1]+int(sr*.13)]
                if len(x)/sr<max(.3,len(sen)*.077) or len(x)>sr*(1+len(sen)*.45):print("复核",idx,sen,len(x)/sr,flush=True)
                x[:300]*=np.linspace(0,1,300)
                x[-300:]*=np.linspace(1,0,300)
                track.extend([x,np.zeros(int(sr*.15))])
            track.append(np.zeros(int(sr*.16)))
        full=np.concatenate(track)
        size=len(full)/sr
        dest=WAV/f'{idx}-{i}.m4a'
        subprocess.run(['ffmpeg','-v','error','-nostdin','-y','-f','f32le','-ar',str(sr),'-ac','1','-i','-','-af','loudnorm=I=-17:TP=-1.5:LRA=9','-ar','32000','-c:a','aac','-b:a','64k','-movflags','+faststart',str(dest)], input=full.astype('<f4').tobytes(),check=True)
        rms=np.array([np.sqrt(np.mean(b*b)) for b in np.array_split(full,int(size*8))])
        bars=np.clip((rms/np.percentile(rms,98))**0.80*100,3,100).round().astype(int).tolist()
        result['clips'].append(dict(seconds=round(size,3),marks=[round(x,3) for x in marks],wave=bars))
    meta.write_text(json.dumps(result,ensure_ascii=False))
    print('已制作',idx,item['title'],round(time.time()-t,1),flush=True)
    return result
def rows():
    records=[]
    for ln in (ROOT/'热题讲稿.txt').read_text().splitlines():
        if not ln.strip(): continue
        tokens=ln.split('|')
        assert len(tokens)==8 and all(tokens),ln
        row=dict(zip(['id','title','topic','level','prompt','example','solution','cost'],tokens))
        row['id']=int(row['id'])
        assert row['level'] in ('简单','中等','困难') and not re.search('[0-9a-zA-Z]',ln.split('|',1)[1]),ln
        records.append(row)
    assert len(set(r['id'] for r in records))==len(records)
    return records
if __name__=='__main__':
    lexicon()
    with concurrent.futures.ProcessPoolExecutor(max_workers=3,initializer=init_model,initargs=(guide,)) as pool:
        batch=rows()
        assert len(batch)==100, '题库应有一百道题'
        for item,m in zip(batch,pool.map(render,batch)):
            item['clips']=m['clips']
        (DATA/'题库.json').write_text(json.dumps(batch,ensure_ascii=False,indent=None))
        print('可用题数',len(batch),flush=True)

