from PIL import Image, ImageDraw, ImageFont
import base64, json, sys, urllib.request
from pathlib import Path
sys.path.insert(0, '.')
import describe_zhulong as d

names = sys.argv[1:3]
model = sys.argv[3] if len(sys.argv) > 3 else 'qwen3-vl-plus'
sheet = Image.new('RGB', (1200, 640), (255, 255, 255))
for i, n in enumerate(names):
    im = Image.open(f'raw/{n}.png').convert('RGB').resize((600, 600))
    sheet.paste(im, (i * 600, 40))
    ImageDraw.Draw(sheet).text((i * 600 + 10, 5), n, fill=(0, 0, 0), font=ImageFont.load_default(size=24))
sheet_path = f'raw/contact_sheet_{names[0]}_{names[1]}.jpg'
sheet.save(sheet_path, quality=90)
b64 = base64.b64encode(Path(sheet_path).read_bytes()).decode()
prompt = (f"这是同一个中国神话题材Boss‘烛龙’的两张候选立绘，左为{names[0]}，右为{names[1]}。请只回答具体观察，不要套话："
          "1) 分别用一句话说明头、眼、蛇身、日月、冰火在两图中的清晰程度；2) 哪一张的脸更清楚不被火焰遮挡、哪一张更像人面蛇身而非龙？"
          "3) 哪一张第一眼更像终章Boss、完成度更高？4) 如果只能选一张交付，选哪张（说首选cN）？5) 选择的那张最大的一处硬伤是什么？200字内。")
body = {"model": model, "messages": [{"role": "user", "content": [
    {"type": "text", "text": prompt},
    {"type": "image_url", "image_url": {"url": "data:image/jpeg;base64," + b64}}]}], "temperature": 0.2, "max_tokens": 500}
req = urllib.request.Request(d.ENDPOINT, data=json.dumps(body).encode('utf-8'), method='POST',
                             headers={'Authorization': 'Bearer ' + d.read_key(), 'Content-Type': 'application/json'})
with urllib.request.urlopen(req, timeout=240) as r:
    payload = json.load(r)
t = payload['choices'][0]['message']['content']
if isinstance(t, list):
    t = '\n'.join(x.get('text', '') for x in t if isinstance(x, dict))
Path(f'raw/compare_{names[0]}_{names[1]}_{model}.txt').write_text(t, encoding='utf-8')
print(t)
