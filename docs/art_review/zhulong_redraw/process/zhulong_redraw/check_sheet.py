import base64
import json
import sys
import urllib.request
from pathlib import Path

sys.path.insert(0, '.')
import describe_zhulong as d

p = Path(sys.argv[1])
b64 = base64.b64encode(p.read_bytes()).decode()
prompt = ("请检查这张1600x900的审稿拼图有没有排版缺陷：1) 标题、两张面板标签、底部文字有没有溢出、被裁、重叠或明显乱码？"
          "2) 两幅立绘是否都完整在卡片内、比例正常未被拉扁？3) 把所有可见文字抄出来。4) 只指出需要改的硬伤，没有就说无。150字内。")
body = {'model': 'qwen3-vl-plus', 'messages': [{'role': 'user', 'content': [
    {'type': 'text', 'text': prompt},
    {'type': 'image_url', 'image_url': {'url': 'data:image/jpeg;base64,' + b64}}]}], 'temperature': 0.1, 'max_tokens': 420}
req = urllib.request.Request(d.ENDPOINT, data=json.dumps(body).encode('utf-8'), method='POST',
                             headers={'Authorization': 'Bearer ' + d.read_key(), 'Content-Type': 'application/json'})
with urllib.request.urlopen(req, timeout=240) as r:
    payload = json.load(r)
t = payload['choices'][0]['message']['content']
if isinstance(t, list):
    t = '\n'.join(x.get('text', '') for x in t if isinstance(x, dict))
print(t)
