from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(r'E:\代码\山海经\shanhaifumo')
OUT_DIR = ROOT / 'docs' / 'art_review' / 'zhulong_redraw'
OUT_DIR.mkdir(parents=True, exist_ok=True)

FONT_REG = r'C:\Windows\Fonts\msyh.ttc'
FONT_BOLD = r'C:\Windows\Fonts\msyhbd.ttc'
FONT_SERIF = r'C:\Windows\Fonts\simsun.ttc'


def font(path, size):
    return ImageFont.truetype(path, size)


W, H = 1600, 900
PAPER = (232, 223, 205)
INK = (47, 43, 38)
MUTED = (117, 101, 82)
CARD = (243, 236, 222)
LINE = (190, 171, 143)

sheet = Image.new('RGB', (W, H), PAPER)
d = ImageDraw.Draw(sheet)

# 淡墨横梁与页眉
d.rectangle([0, 0, W, 8], fill=(146, 47, 37))
d.text((92, 48), '烛龙 · 领主立绘重绘', font=font(FONT_BOLD, 54), fill=INK)
d.text((95, 122), '钟山之神  ·  人面蛇身  ·  赤色千里  ·  其视乃明',
       font=font(FONT_SERIF, 27), fill=MUTED)


def panel(x, name, sub, source_path, accent):
    y = 190
    pw, ph = 668, 590
    # 投影
    shadow = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    sd = ImageDraw.Draw(shadow)
    sd.rounded_rectangle([x + 5, y + 7, x + pw + 5, y + ph + 7], radius=8, fill=(60, 44, 26, 46))
    shadow = shadow.filter(ImageFilter.GaussianBlur(10))
    sheet.paste(Image.alpha_composite(sheet.convert('RGBA'), shadow).convert('RGB'))
    d.rounded_rectangle([x, y, x + pw, y + ph], radius=8, fill=CARD, outline=LINE, width=2)
    d.rectangle([x + 1, y + 1, x + pw - 1, y + 9], fill=accent)
    d.text((x + 28, y + 24), name, font=font(FONT_BOLD, 32), fill=INK)
    d.text((x + 28, y + 68), sub, font=font(FONT_REG, 20), fill=MUTED)

    art = Image.open(source_path).convert('RGBA')
    box_w, box_h = 520, 444
    scale = min(box_w / art.width, box_h / art.height)
    nw, nh = round(art.width * scale), round(art.height * scale)
    art = art.resize((nw, nh), Image.LANCZOS)
    ax = x + (pw - nw) // 2
    ay = y + 112 + (box_h - nh) // 2
    # 展示板上淡淡的椭圆衬影，但不压到透明抠图本身
    sheet.paste(art, (ax, ay), art)
    return ax, ay, nw, nh


panel(92, '旧稿', '512×488 RGBA', ROOT / 'assets/textures/enemies/zhulong/texture.png', (112, 91, 68))
# 中间箭头与过渡
arrow_y = 480
d.line([812, arrow_y, 872, arrow_y], fill=(119, 95, 70), width=5)
d.polygon([(872, arrow_y - 14), (900, arrow_y), (872, arrow_y + 14)], fill=(119, 95, 70))

panel(1000, '新稿 · 已接入', '420×512 RGBA  ·  2026-12-26', OUT_DIR / 'zhulong.png', (155, 48, 38))

d.line([92, 807, 1508, 807], fill=LINE, width=2)
d.text((92, 824), '新稿：双眼睁开、金色竖瞳；人面与赤蛇相连，无角无爪；日轮、残月、钟山与寒息炎息同框。',
       font=font(FONT_REG, 22), fill=INK)
d.text((92, 860), '生成：Qwen-Image-3.0 文生图 + 图生图精修（c9）· 去白底 · 512 长边透明 PNG',
       font=font(FONT_REG, 19), fill=MUTED)

sheet.save(OUT_DIR / 'preview_zhulong_redraw.jpg', quality=92)
print('saved', OUT_DIR / 'preview_zhulong_redraw.jpg', sheet.size)
