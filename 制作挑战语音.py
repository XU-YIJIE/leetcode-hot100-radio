"""在临时目录生成五题挑战的口播，复用主播放器的中文发音词典。"""
import concurrent.futures
import hashlib
import json
import re
import subprocess
from pathlib import Path

import numpy as np
import 制作语音 as studio

DEST = studio.DATA / "挑战"
DEST.mkdir(exist_ok=True, parents=True)
CUES = {
    "right1": "没错，就是这个思路！",
    "right2": "漂亮，抓住关键了！",
    "right3": "答对了！",
    "right4": "这一步选对了！",
    "right5": "完全正确！",
    "wrong1": "只差一点点，一起看看原因吧。",
    "wrong2": "这道题很容易选反。",
    "wrong3": "换个角度再看一下。",
    "wrong4": "正确答案是另一个，听听原因。",
    "wrong5": "这次没猜中，记住下面这一步。",
    "streak": "连续三题都答对了，继续！",
    "intro": "五题挑战！听完选项，按一或二抢答。不选也能听到答案。",
    "review": "再来一次，试试刚才没答对的题。",
    "end0": "这轮先听到这里。再来一局，看看能不能拿下第一分。",
    "end1": "答对了一题。再来一轮，试着连对两题吧！",
    "end2": "两题答对了。刚才没选对的，值得再试一次。",
    "end3": "三题答对！再多两题就是满分。",
    "end4": "答对四题。离满分就差最后一步了！",
    "end5": "五题全中！这局的金话筒归你了。",
    "endListen": "这轮听完了。下次可以试着抢答。",
    "endReview": "这轮复习结束，回到电台还能听完整解法。",
    "perfectReview": "这轮全对，刚才的难点都拿下了！"
}

def records():
    result = []
    for line in (studio.ROOT / "挑战讲稿.txt").read_text().splitlines():
        if not line.strip():
            continue
        codes = line.split("|")
        assert len(codes)==6 and all(codes),line
        key, prompt, first, second, correct, why = codes
        assert correct in {"1","2"} and first != second and prompt.endswith("？") and why.endswith("。"),line
        assert not re.search("[a-zA-Z0-9]",prompt+first+second+why)
        result.append(dict(id=int(key), challenge=prompt, options=[first,second], answer=int(correct)-1, why=why))
    assert len(set(c["id"] for c in result)) == len(result)
    return result

def scripts(batch):
    jobs = []
    for c in batch:
        first, second = c["options"]
        prompt = f"{c['challenge']}选项一，{first}。选项二，{second}。"
        choice = "一" if c["answer"]==0 else "二"
        reply = f"选项{choice}，{c['options'][c['answer']]}。{c['why']}"
        for part, text in enumerate([prompt,reply]):
            jobs.append((f"{c['id']}-{part}",text))
    return jobs

def render(job):
    name, text = job
    dest = DEST / (name+".m4a")
    stamp = studio.DATA / (name+".stamp")
    fingerprint = hashlib.sha256(text.encode()).hexdigest()
    if dest.exists() and stamp.exists() and stamp.read_text()==fingerprint:
        return
    rate = studio.voice.sample_rate
    track = []
    for sub in re.findall("[^。！？]+[。！？]?",text):
        sen = sub.replace("可行","可型").replace("执行","执型").replace("运行","运型").replace("进行","进型")
        sen = sen.replace("奇数","基数").replace("处理","除理").replace("行数","杭数").replace("每行","每杭")
        sen = re.sub("(?<=[零一二三四五六七八九])、(?=[负零一二三四五六七八九])","",sen)
        voice = studio.voice.generate("，"+sen,sid=0,speed=0.98)
        x = np.array(voice.samples,dtype="float32")
        assert len(x) and np.isfinite(x).all() and abs(x).max()>.015,job
        hits = np.flatnonzero(abs(x)>.012)
        x = x[max(0,hits[0]-int(rate*.18)):hits[-1]+int(rate*.135)]
        if len(x)/rate < max(.42,len(sen)*.09):
            print("复核",name,sen,len(x)/rate,flush=True)
        x[:300] *= np.linspace(0,1,300)
        x[-300:] *= np.linspace(1,0,300)
        track.extend((x,np.zeros(int(rate*.165),dtype="float32")))
    subprocess.run(["ffmpeg","-v","error","-nostdin","-y","-f","f32le","-ar",str(rate),"-ac","1","-i","-",
                    "-af","loudnorm=I=-17:TP=-1.5:LRA=9","-ar","32000","-c:a","aac","-b:a","64k",
                    "-movflags","+faststart",str(dest)],input=np.concatenate(track).tobytes(),check=True)
    stamp.write_text(fingerprint)
    print("已制作",name,flush=True)

if __name__ == "__main__":
    data = records()
    studio.lexicon()
    with concurrent.futures.ProcessPoolExecutor(max_workers=3,initializer=studio.init_model,initargs=(studio.guide,)) as pool:
        list(pool.map(render, list(CUES.items()) + scripts(data)))
    (DEST / "挑战.json").write_text(json.dumps(data,ensure_ascii=False,indent=2))
    print("已处理题数",len(data))
