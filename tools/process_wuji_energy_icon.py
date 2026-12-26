"""把无极能量按钮用的 energy.png 裁掉透明留白并填满 512×512。

背景：无极的 energy.png 是 1280×1280 画布，漩涡实际只占 1155×1000（上下各 130–150px 透明留白），
在 118×118 的能量按钮里看起来比其它角色的能量图标小。这里按 alpha 内容框裁切后缩放，
让漩涡填满按钮画布。

用法（项目根目录）：
    python tools/process_wuji_energy_icon.py
"""

from __future__ import annotations

from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
TARGET = ROOT / "assets" / "textures" / "roles" / "energy.png"
OUTPUT_SIZE = (512, 512)


def main() -> int:
    image = Image.open(TARGET).convert("RGBA")
    bbox = image.getchannel("A").getbbox()
    if bbox is None:
        raise SystemExit("energy.png 没有可见内容")
    cropped = image.crop(bbox)
    result = cropped.resize(OUTPUT_SIZE, Image.LANCZOS)
    result.save(TARGET, "PNG", optimize=True)
    print(f"energy.png: bbox={bbox} -> {OUTPUT_SIZE}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
