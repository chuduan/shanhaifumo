from pathlib import Path
from PIL import Image
from audit_v2 import ask_image

HERE = Path(__file__).resolve().parent
REF = Path(r"E:\代码\山海经\shanhaifumo\.dsh-vision-router\artifacts\.runs\.vision-run-handoff\materialized\65f7bfcc02870da69a65.png")
im = Image.open(REF).convert("RGB")
print("ref size", im.size)
crops = {"ref_front": (690, 290, 1070, 690), "ref_hind": (80, 420, 450, 800)}
for tag, box in crops.items():
    c = im.crop(box)
    c.save(HERE / "raw" / f"{tag}.png")
    t = ask_image(HERE / "raw" / f"{tag}.png", "这是从一张烛九阴参考图裁下的局部。请简短描述：这里有什么爪/腿？它的肩髋连接、上臂前臂、爪趾朝向和形态如何？有没有被裁断？80字以内。", model="qwen3-vl-plus")
    print("=====", tag, "=====")
    print(t)
    (HERE / "raw" / f"{tag}.txt").write_text(t or "", encoding="utf-8")
