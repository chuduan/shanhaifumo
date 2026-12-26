from pathlib import Path
from PIL import Image, ImageDraw
from audit_v2 import ask_image

HERE = Path(__file__).resolve().parent
im = Image.open(HERE / "raw" / "e.png").convert("RGB")
regions = {
    "L1": (0, 350, 420, 720),
    "L2": (560, 430, 1000, 760),
    "L3": (280, 630, 630, 930),
    "L4": (480, 610, 830, 930),
    "all": (0, 0, 1216, 1536),
}
for tag, box in regions.items():
    c = im.crop(box)
    if tag != "all":
        c = c.resize((c.width * 2, c.height * 2), Image.LANCZOS)
    c.save(HERE / "raw" / f"e_crop_{tag}.jpg", quality=94)
    print("crop", tag, box, c.size)

prompt = (
    "这是一张赤龙竖幅立绘中的一个局部裁切（原图1216x1536，裁切框 x1,y1,x2,y2 = {box}，放大2倍）。请只根据你实际看到的回答，不要套模板。\n"
    "1) 这个局部里能看到几只爪子/腿？它在画面中是哪个方位？看起来是前爪还是后爪？\n"
    "2) 这只爪往哪个方向伸？爪尖朝哪？大约几根趾？\n"
    "3) 腿的肩/髋连接点在这一裁切里哪里？它是连在躯干、尾巴还是看不出连接？有没有像悬空、反向关节、像从错误部位长出、与云/鬃毛糊在一起、爪比头大/小、变形或重复的问题？\n"
    "4) 若此处是问题区，请具体说应该往哪挪/重画（例如前爪应靠近颈后肩部而不是出现在这里）。若裁切里其实没有爪，请直说。\n"
    "回答200字以内，按点列。"
)
for tag in ("L1", "L2", "L3", "L4"):
    p = HERE / "raw" / f"e_crop_{tag}.jpg"
    t = ask_image(p, prompt.replace("{box}", str(regions[tag])), model="qwen3-vl-plus")
    print("=====", tag, "=====")
    print(t)
    (HERE / "raw" / f"e_crop_{tag}.txt").write_text(t or "", encoding="utf-8")
