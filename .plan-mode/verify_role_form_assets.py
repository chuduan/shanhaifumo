"""验收脚本：检查本轮素材归档与输出规格（只读，不改任何文件）。"""

from __future__ import annotations

import csv
import hashlib
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
SOURCE_ROOT = ROOT.parent / "山海伏魔录_素材原件"
PENDING = SOURCE_ROOT / "待加入"
ARCHIVED = SOURCE_ROOT / "已加入" / "角色三态"
HASH_PATH = ROOT / ".plan-mode" / "source_hashes.csv"
TEXTURE_ROOT = ROOT / "assets" / "textures"

NAMES = [
    "一念-神化.png",
    "一念-魔化.png",
    "一念普通状态能量.png",
    "一念神化状态能量1.png",
    "一念神化状态能量2.png",
    "一念魔化状态能量1.png",
    "一念魔化状态能量2.png",
    "无极三态卡面-阴+阳+阴阳.png",
]
UNRELATED_PENDING = [
    "49b637645784f80b805d071d0655c5ad.jpg",
    "7dc1ac4863eef18e77502b16be36c34b.jpg",
    "aff54dcc128a24001d5b62601d3feb84.jpg",
    "开场1.jpg",
]
OUTPUTS = {
    "roles/yinian_energy.png": ((512, 512), True),
    "roles/yinian_energy_god.png": ((512, 512), True),
    "roles/yinian_energy_demon.png": ((512, 512), True),
    "roles/yinian_energy_god_orbit.png": ((256, 256), True),
    "roles/yinian_energy_demon_orbit.png": ((256, 256), True),
    "roles/yinian_ingame_god.png": ((600, 1000), True),
    "roles/yinian_ingame_demon.png": ((600, 1000), True),
    "cards/wuji_cardframe_yin.png": ((220, 320), False),
    "cards/wuji_cardframe_yang.png": ((220, 320), False),
    "cards/wuji_cardframe_neutral.png": ((220, 320), False),
}


def _load_hashes() -> dict[str, str]:
    with HASH_PATH.open("r", encoding="utf-8-sig", newline="") as handle:
        rows = csv.DictReader(handle)
        return {row["path"]: row["sha256"] for row in rows}


def verify_archive() -> bool:
    hashes = _load_hashes()
    ok = True
    for name in NAMES:
        archived = ARCHIVED / name
        pending = PENDING / name
        exists = archived.is_file()
        digest = hashlib.sha256(archived.read_bytes()).hexdigest().upper() if exists else ""
        hash_ok = digest == hashes.get("角色三态\\" + name, "")
        gone = not pending.exists()
        good = exists and hash_ok and gone
        print("%s archived=%s untouched_pending=%s hash=%s" % (
            name, exists, gone, "OK" if hash_ok else "BAD"))
        ok = ok and good
    pending_ok = all((PENDING / name).is_file() for name in UNRELATED_PENDING)
    print("UNRELATED_PENDING_OK", pending_ok)
    print("ARCHIVED", ok and pending_ok, len(list(ARCHIVED.glob("*"))))
    print("PENDING_LEFT", [name for name in NAMES if (PENDING / name).exists()])
    return ok and pending_ok


def verify_assets() -> bool:
    ok = True
    for relative, ((width, height), need_alpha) in OUTPUTS.items():
        path = TEXTURE_ROOT / relative
        image = Image.open(path)
        alpha = image.convert("RGBA").getchannel("A")
        alpha_ok = not need_alpha or alpha.getextrema()[0] < 10
        size_ok = image.size == (width, height)
        good = size_ok and alpha_ok
        print("%s %s alpha=%s %s" % (
            relative, image.size, alpha.getextrema(), "OK" if good else "BAD"))
        ok = ok and good
    print("ASSETS_OK", ok)
    return ok


def main() -> int:
    mode = sys.argv[1] if len(sys.argv) > 1 else "all"
    ok = True
    if mode in ("archive", "all"):
        ok = verify_archive() and ok
    if mode in ("assets", "all"):
        ok = verify_assets() and ok
    return 0 if ok else 1


if __name__ == "__main__":
    raise SystemExit(main())
