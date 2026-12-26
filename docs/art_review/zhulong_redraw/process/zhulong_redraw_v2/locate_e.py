import json
from pathlib import Path
from audit_v2 import ask_image
from PIL import Image, ImageDraw, ImageFont

HERE = Path(__file__).resolve().parent
p = HERE / "raw" / "e.png"
q = (
    "请为这张1216x1536的赤龙立绘做肢体定位。只输出一个JSON对象，不要解释。"
    "坐标用原图像素整数：[x1,y1,x2,y2]，bounding box要覆盖整条可见腿（含肩/髋连接到爪尖）。"
    "字段：head_bbox, tail_bbox, leg_boxes 数组（每项含 bbox, role 说明前/后腿或不确定, position 说明画面哪个方位, description 20字内描述姿态/问题）, "
    "other_issues 数组（中文短句，最多4条）。"
    "leg_boxes 要包括画面里所有可见肢体；如果某腿只有爪或连接模糊也要框出来。"
)
t = ask_image(p, q)
print(t)
(HERE / "raw" / "e_boxes_raw.txt").write_text(t or "", encoding="utf-8")
try:
    s = t[t.index("{"): t.rindex("}") + 1]
    obj = json.loads(s)
    (HERE / "raw" / "e_boxes.json").write_text(json.dumps(obj, ensure_ascii=False, indent=2), encoding="utf-8")
    im = Image.open(p).convert("RGB")
    d = ImageDraw.Draw(im)
    font = ImageFont.truetype(r"C:\Windows\Fonts\msyhbd.ttc", 30)
    colors = [(0, 255, 255), (255, 255, 0), (0, 255, 0), (255, 0, 255), (255, 160, 0), (100, 150, 255)]
    hb = obj.get("head_bbox")
    if hb:
        d.rectangle(hb, outline=(255, 255, 255), width=4)
        d.text((hb[0] + 5, hb[1] + 5), "head", font=font, fill=(255, 255, 255), stroke_width=2, stroke_fill=(0, 0, 0))
    tb = obj.get("tail_bbox")
    if tb:
        d.rectangle(tb, outline=(60, 200, 255), width=4)
        d.text((tb[0] + 5, tb[1] + 5), "tail", font=font, fill=(60, 200, 255), stroke_width=2, stroke_fill=(0, 0, 0))
    for i, lb in enumerate(obj.get("leg_boxes", [])):
        bb = lb.get("bbox")
        if not bb:
            continue
        c = colors[i % len(colors)]
        d.rectangle(bb, outline=c, width=4)
        label = "L" + str(i + 1)
        d.text((bb[0] + 5, bb[1] + 5), label, font=font, fill=c, stroke_width=2, stroke_fill=(0, 0, 0))
        print(i + 1, bb, lb.get("role"), lb.get("position"), lb.get("description"))
    im.save(HERE / "raw" / "e_boxes_annotated.jpg", quality=92)
except Exception as e:
    print("parse/annotate err", repr(e))
