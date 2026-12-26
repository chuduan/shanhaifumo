import base64
import json
import sys
import time
import urllib.request
import urllib.error
from pathlib import Path

import gen_zhulong as g

ENDPOINT = g.ENDPOINT
OUT = g.OUT


def edit(src, prompt, out_idx):
    name, key = g.read_key()
    b64 = base64.b64encode(Path(src).read_bytes()).decode('ascii')
    body = {
        "model": "qwen-image-3.0",
        "input": {"messages": [{"role": "user", "content": [
            {"image": "data:image/png;base64," + b64},
            {"text": prompt},
        ]}]},
        "parameters": {"size": "1328*1328", "prompt_extend": False, "watermark": False},
    }
    data = json.dumps(body, ensure_ascii=False).encode('utf-8')
    req = urllib.request.Request(ENDPOINT, data=data, method='POST', headers={
        'Authorization': 'Bearer ' + key,
        'Content-Type': 'application/json; charset=utf-8',
    })
    t0 = time.time()
    try:
        with urllib.request.urlopen(req, timeout=300) as r:
            payload = json.loads(r.read().decode('utf-8'))
    except urllib.error.HTTPError as e:
        print('HTTP ERROR', e.code)
        print(e.read().decode('utf-8', 'replace')[:1500])
        return False
    (OUT / f'c{out_idx}_edit_response.json').write_text(json.dumps(payload, ensure_ascii=False, indent=2), encoding='utf-8')
    print('edit elapsed', round(time.time() - t0, 1), 'keys', list(payload))
    url = None
    try:
        content = payload['output']['choices'][0]['message']['content']
        for c in content:
            if isinstance(c, dict):
                for k in ('image', 'image_url', 'url'):
                    v = c.get(k)
                    if isinstance(v, str) and v.startswith('http'):
                        url = v
                        break
            if url:
                break
    except Exception as e:
        print('parse warning', repr(e))
    if not url:
        print(json.dumps(payload, ensure_ascii=False)[:2000])
        return False
    with urllib.request.urlopen(urllib.request.Request(url, headers={'User-Agent': 'Mozilla/5.0'}), timeout=180) as r:
        blob = r.read()
    p = OUT / f'c{out_idx}.png'
    p.write_bytes(blob)
    print('saved', p, len(blob))
    return True


if __name__ == '__main__':
    if len(sys.argv) > 1 and sys.argv[1] == 'test':
        prompt = ("以这张图为底稿做精细修改，保持相同的构图、人物身份、红金水墨画风不变。只改这几处："
                  "1) 蛇身过细、盘绕像纹样：把赤红蛇身整体加粗到现在的1.6倍，让胸腹鳞甲清楚、连贯，从山脚盘上山顶，并在底部向远处延伸出长尾，令巨躯更有重量和身长千里的气势；蛇身是一条完整连续的蛇，不能有爪、翼、角。"
                  "2) 人脸略大：把头部等比缩小到画面高度的四分之一左右，五官更古朴端方，保持俊美威严，但减弱眼周金色妖纹，让眼神清明。"
                  "3) 左侧口吐的白色气息改得更像严冬：清晰可见的六角雪花、细小冰晶和霜白雾；右侧改为更明亮的赤金火焰与火星。"
                  "4) 背景四周改为纯净纯白 #FFFFFF，无纸纹、无烟雾遮住蛇身，无文字印章边框。")
        edit(OUT / 'c1.png', prompt, 5)
