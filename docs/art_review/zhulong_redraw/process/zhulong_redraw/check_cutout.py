import base64
import json
import sys
import urllib.request
from pathlib import Path

from PIL import Image, ImageDraw

sys.path.insert(0, '.')
import describe_zhulong as d

name = sys.argv[1] if len(sys.argv) > 1 else 'c9'
model = sys.argv[2] if len(sys.argv) > 2 else 'qwen3-vl-plus'
im = Image.open(f'out/{name}_512.png').convert('RGBA')
w, h = im.size

# three backdrops: dark, mid-gray, parchment
bgs = [(28, 25, 22), (110, 110, 110), (228, 216, 196)]
sheet = Image.new('RGB', (w * 3, h + 30), (255, 255, 255))
for i, col in enumerate(bgs):
    bg = Image.new('RGBA', (w, h), col + (255,))
    if i == 1:
        dr = ImageDraw.Draw(bg)
        step = 16
        for y in range(0, h, step):
            for x in range(0, w, step):
                if ((x // step) + (y // step)) % 2 == 0:
                    dr.rectangle([x, y, x + step - 1, y + step - 1], fill=(80, 80, 80, 255))
    comp = Image.alpha_composite(bg, im).convert('RGB')
    sheet.paste(comp, (i * w, 30))
    ImageDraw.Draw(sheet).text((i * w + 6, 6), f'{name} on backdrop {i + 1}', fill=(0, 0, 0))
sheet_path = Path(f'out/{name}_cutout_backdrops.jpg')
sheet.save(sheet_path, quality=92)

b64 = base64.b64encode(sheet_path.read_bytes()).decode()
prompt = ("这是一张512像素高的游戏立绘透明抠图的检查拼图，从左到右放在深色、灰格、米色三种背景上。请回答："
          "1) 边缘有无明显的白边、灰边或矩形背景残留？2) 哪些区域是半透明羽化造成的‘雾’而不是原画烟雾？"
          "3) 整体作为游戏敌人立绘抠图是否合格，是否建议再收缩或保留？4) 最长的一条缺陷是什么？"
          "只需具体观察，200字内。")
body = {'model': model, 'messages': [{'role': 'user', 'content': [
    {'type': 'text', 'text': prompt},
    {'type': 'image_url', 'image_url': {'url': 'data:image/jpeg;base64,' + b64}}]}], 'temperature': 0.2, 'max_tokens': 400}
req = urllib.request.Request(d.ENDPOINT, data=json.dumps(body).encode('utf-8'), method='POST',
                             headers={'Authorization': 'Bearer ' + d.read_key(), 'Content-Type': 'application/json'})
with urllib.request.urlopen(req, timeout=240) as r:
    payload = json.load(r)
t = payload['choices'][0]['message']['content']
if isinstance(t, list):
    t = '\n'.join(x.get('text', '') for x in t if isinstance(x, dict))
Path(f'out/{name}_cutout_check.txt').write_text(t, encoding='utf-8')
print(t)
