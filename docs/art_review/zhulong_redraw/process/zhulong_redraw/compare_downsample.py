import base64
import json
import sys
import urllib.request
from pathlib import Path

from PIL import Image, ImageDraw

sys.path.insert(0, '.')
import describe_zhulong as d

left, right = sys.argv[1], sys.argv[2]
model = sys.argv[3] if len(sys.argv) > 3 else 'qwen3-vl-plus'
sheet = Image.new('RGB', (1020, 572), (232, 224, 208))
for i, p in enumerate([left, right]):
    im = Image.open(p).convert('RGBA')
    bg = Image.new('RGBA', im.size, (232, 224, 208, 255))
    comp = Image.alpha_composite(bg, im).convert('RGB')
    sheet.paste(comp, (i * 512 + 45, 44))
    ImageDraw.Draw(sheet).text((i * 512 + 10, 8), p.split('/')[-1], fill=(20, 20, 20))
out = Path('out/c9_vs_c9s.jpg')
sheet.save(out, quality=94)
b64 = base64.b64encode(out.read_bytes()).decode()
prompt = ("这是同一张游戏Boss立绘抠图的两个版本，左图和右图分别标了文件名；右图只做了轻微RGB锐化，alpha相同。"
          "请只观察：1) 右图相比左图是更清楚还是出现了锐化白边/颗粒？2) 肉眼看哪个更适合作为游戏静态立绘？"
          "3) 有没有哪张的眼睛或脸可见？200字内。")
body = {'model': model, 'messages': [{'role': 'user', 'content': [
    {'type': 'text', 'text': prompt},
    {'type': 'image_url', 'image_url': {'url': 'data:image/jpeg;base64,' + b64}}]}], 'temperature': 0.2, 'max_tokens': 350}
req = urllib.request.Request(d.ENDPOINT, data=json.dumps(body).encode('utf-8'), method='POST',
                             headers={'Authorization': 'Bearer ' + d.read_key(), 'Content-Type': 'application/json'})
with urllib.request.urlopen(req, timeout=240) as r:
    payload = json.load(r)
t = payload['choices'][0]['message']['content']
if isinstance(t, list):
    t = '\n'.join(x.get('text', '') for x in t if isinstance(x, dict))
Path('out/c9_vs_c9s.txt').write_text(t, encoding='utf-8')
print(t)
