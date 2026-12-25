from pathlib import Path
from PIL import Image
import numpy as np

repo = Path(__file__).resolve().parent.parent
art_dir = repo / "assets" / "textures" / "effects" / "ultimate"
art_files = ["baguaguidao.png", "yunlan_ultimate.png", "yunliu_jueqi.png", "wangyin_duanwang.png"]
art_ok = 0
for name in art_files:
    path = art_dir / name
    if not path.exists():
        continue
    with Image.open(path) as im:
        if im.size == (1920, 1080) and im.format == "PNG":
            art_ok += 1

role_ok = True
with Image.open(repo / "assets/textures/roles/wangyin_ingame.png") as im:
    if im.size != (900, 1280) or im.mode != "RGBA":
        role_ok = False
    else:
        alpha = np.asarray(im)[:, :, 3]
        if int(alpha.min()) != 0 or float((alpha == 0).mean()) < 0.2:
            role_ok = False
with Image.open(repo / "assets/textures/roles/wangyin_cut.png") as im:
    if im.size != (1024, 1024) or im.format != "PNG":
        role_ok = False

text = (repo / "docs/setting/roles.md").read_text(encoding="utf-8")
role_text_ok = (
    "断网重连·全服掉线" in text
    and "当己方本场累计实际支付电量达到200点后解锁" in text
    and "- **秘技**：无\n- **解封方式**：无" not in text
)

print(f"ASSETS_OK {role_ok and art_ok == 4}")
print(f"ROLE_TEXT_OK {role_text_ok}")
print(f"ULTIMATE_ART_OK {art_ok}")
if role_ok and art_ok == 4 and role_text_ok:
    print("ASSETS_PASS")
else:
    print("ASSETS_FAIL")
    raise SystemExit(1)
