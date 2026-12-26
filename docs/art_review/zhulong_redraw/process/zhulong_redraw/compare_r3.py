import base64
import json
import sys
from pathlib import Path

sys.path.insert(0, '.')
import describe_zhulong as d

model = sys.argv[1] if len(sys.argv) > 1 else "qwen3-vl-plus"
tag = sys.argv[2] if len(sys.argv) > 2 else "vl"
p = Path('raw/contact_sheet_round3.jpg')
b64 = base64.b64encode(p.read_bytes()).decode()
prompt = ("这是同一个中国神话题材Boss‘烛龙’的三张候选立绘，从左到右分别标为c5、c6、c7（每张都是方形，白底）。"
          "请严格比较并排序：1. 哪一张画得最像《山海经》原文‘人面蛇身，赤色，身长千里，视为昼瞑为夜，吹为冬呼为夏’加游戏设定（昼夜、冬夏双轴，终章Boss）？"
          "2. 单看缩略图谁最清晰、最有Boss的压迫感、美术完成度最高？3. 各自最严重的硬伤一句。4. 最后给出‘首选cN’并说明若基于它改图应改哪三点。"
          "注意：不要因为我的措辞而奉承；如果三张都有共同问题（例如人脸大小、蛇身被遮挡），直说。输出简洁，500字以内。")
body = {"model": model, "messages": [{"role": "user", "content": [
    {"type": "text", "text": prompt},
    {"type": "image_url", "image_url": {"url": "data:image/jpeg;base64," + b64}},
]}], "temperature": 0.2, "max_tokens": 900}
import urllib.request
req = urllib.request.Request(d.ENDPOINT, data=json.dumps(body).encode('utf-8'), method='POST',
                             headers={'Authorization': 'Bearer ' + d.read_key(), 'Content-Type': 'application/json'})
with urllib.request.urlopen(req, timeout=240) as r:
    payload = json.load(r)
t = payload['choices'][0]['message']['content']
if isinstance(t, list):
    t = '\n'.join(x.get('text', '') for x in t if isinstance(x, dict))
Path(f'raw/contact_compare_round3_{tag}.txt').write_text(t, encoding='utf-8')
print(t)
