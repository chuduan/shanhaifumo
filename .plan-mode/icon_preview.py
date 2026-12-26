from PIL import Image, ImageDraw
import glob, os

src = glob.glob(r"..\山海伏魔录_素材原件\待加入\秘技图标\*.png")
src.sort()
names = [os.path.basename(p) for p in src]
old = r"assets\textures\roles\yunlan_ultimate.png"

cell = 300
cols = 4
rows = 2
sheet = Image.new("RGB", (cols * cell, rows * (cell + 28)), (40, 40, 40))
draw = ImageDraw.Draw(sheet)
for i, p in enumerate(src):
    im = Image.open(p).convert("RGB")
    im.thumbnail((cell - 20, cell - 20), Image.LANCZOS)
    x = (i % cols) * cell + 10
    y = (i // cols) * (cell + 28) + 10
    sheet.paste(im, (x, y))
    draw.text((x, y + cell - 10), f"{i}: {names[i]}", fill=(255, 255, 255))
sheet.save(r".plan-mode\icon_preview.png")
print("saved", sheet.size)
for i, n in enumerate(names):
    print(i, n)
im = Image.open(old)
print("old:", im.size, im.mode, im.getchannel("A").getextrema())
im.resize((200, 200), Image.NEAREST).save(r".plan-mode\old_icon_preview.png")
