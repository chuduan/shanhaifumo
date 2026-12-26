import base64
import json
import sys
import urllib.request
from pathlib import Path
from PIL import Image, ImageDraw

import describe_zhulong as d

names = ['c1', 'c5']
sheet = Image.new('RGB', (1200, 640), (255, 255, 255))
for i, n in enumerate(names):
    im = Image.open(f'raw/{n}.png').convert('RGB').resize((600, 600))
    sheet.paste(im, (i * 600, 40))
    ImageDraw.Draw(sheet).text((i * 600 + 10, 5), n, fill=(0, 0, 0))
sheet.save('raw/contact_sheet_15.jpg', quality=90)
b64 = base64.b64encode(Path('raw/contact_sheet_15.jpg').read_bytes()).decode()
prompt = (
    '这是同一个《山海经》烛龙Boss的两张候选立绘对比图：左边标c1，右边标c5。'
    'c5是在c1基础上做图生图修改的版本。请比较：1) 哪张更像终章Boss立绘（画质、压迫感、剪影、蛇身体量）；'
    '2) 哪张更贴合 人面蛇身、赤色、视昼瞑夜、吹冬呼夏的原文和昼夜冬夏双轴设定；'
    '3) c5的修改是否真的变好了，有没有改坏；4) 只选一张作为最终交付，给出一句话理由。'
    '回答控制在350字内。'
)
for model, outname in [('qwen3-vl-plus', 'compare_15_vl.txt'), ('qwen3.8-omni-flash', 'compare_15_omni.txt')]:
    body = {'model': model, 'messages': [{'role': 'user', 'content': [
        {'type': 'text', 'text': prompt},
        {'type': 'image_url', 'image_url': {'url': 'data:image/jpeg;base64,' + b64}},
    ]}], 'temperature': 0.1, 'max_tokens': 700}
    req = urllib.request.Request(d.ENDPOINT, data=json.dumps(body).encode('utf-8'), method='POST', headers={
        'Authorization': 'Bearer ' + d.read_key(), 'Content-Type': 'application/json'})
    with urllib.request.urlopen(req, timeout=180) as r:
        pay = json.load(r)
    text = pay['choices'][0]['message']['content']
    if isinstance(text, list):
        text = '\n'.join(x.get('text', '') for x in text if isinstance(x, dict))
    Path('raw/' + outname).write_text(text, encoding='utf-8')
    print('saved', outname)
