"""把四张新角色卡面原图处理成游戏内贴图，并归档原件。

源目录：``../山海伏魔录_素材原件/待加入``；已归档的原件在
``../山海伏魔录_素材原件/已加入/角色卡面``，因此脚本可以重复运行。

先在原图分辨率用 ``card_frame_alpha.remove_edge_background`` 去掉四周的底色
（**几何不变，只加 alpha**：内部高光保留、边缘连通的底色变透明、过渡带柔和），
再中心裁切到 242:372 的比例后缩放到 242×372（不拉伸）。输出到
``assets/textures/cards/``，同时写 ``.plan-mode/role_card_frames_report.json``
并登记 ``source_hashes.csv``。
"""

from __future__ import annotations

import csv
import hashlib
import json
import shutil
from pathlib import Path

from PIL import Image, ImageOps

from card_frame_alpha import remove_edge_background

ROOT = Path(__file__).resolve().parents[1]
SOURCE_ROOT = ROOT.parent / "山海伏魔录_素材原件"
PENDING_DIR = SOURCE_ROOT / "待加入"
ARCHIVED_DIR = SOURCE_ROOT / "已加入" / "角色卡面"
CARD_DIR = ROOT / "assets" / "textures" / "cards"
REPORT_PATH = ROOT / ".plan-mode" / "role_card_frames_report.json"
HASH_PATH = ROOT / ".plan-mode" / "source_hashes.csv"

# 目标尺寸必须等于 CardSettings.card_size（242×372，见 05_ui_hud/card.md）。
TARGET_SIZE = (242, 372)

FRAME_SPECS = [
    {"source": "一念卡面.png", "output": "yinian_cardframe_default.png"},
    {"source": "一念神化卡面.png", "output": "yinian_cardframe_god.png"},
    {"source": "一念魔化卡面.png", "output": "yinian_cardframe_demon.png"},
    {"source": "云岚卡面.png", "output": "yunlan_cardframe_default.png"},
]


def _find_source(name: str) -> Path:
    for directory in (PENDING_DIR, ARCHIVED_DIR):
        candidate = directory / name
        if candidate.is_file():
            return candidate
    raise FileNotFoundError(
        "找不到源素材：%s（查过待加入与已加入/角色卡面）" % name)


def _file_sha256(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest().upper()


def _append_hash(path_text: str, source_path: Path) -> None:
    digest = _file_sha256(source_path)
    rows: list[dict[str, str]] = []
    if HASH_PATH.is_file():
        with HASH_PATH.open("r", encoding="utf-8-sig", newline="") as handle:
            rows = list(csv.DictReader(handle))
    rows = [row for row in rows if row.get("path") != path_text]
    rows.append({"path": path_text, "sha256": digest,
        "bytes": str(source_path.stat().st_size)})
    with HASH_PATH.open("w", encoding="utf-8", newline="") as handle:
        writer = csv.DictWriter(handle, fieldnames=["path", "sha256", "bytes"])
        writer.writeheader()
        writer.writerows(rows)


def _archive_source(source: Path) -> Path:
    ARCHIVED_DIR.mkdir(parents=True, exist_ok=True)
    destination = ARCHIVED_DIR / source.name
    if source.parent == PENDING_DIR:
        if destination.exists():
            destination.unlink()
        shutil.move(str(source), str(destination))
    return destination


def _process_frame(spec: dict[str, str]) -> dict[str, object]:
    source = _find_source(spec["source"])
    with Image.open(source) as image:
        source_size = image.size
        source_mode = image.mode
        source_format = image.format
        converted = image.convert("RGB")
        # 先在原图分辨率去底（几何不变，只加 alpha），再裁切缩放；
        # 透明像素带着最近的不透明色，LANCZOS 缩放时不会在边缘渗出白边。
        with_alpha, alpha_info = remove_edge_background(converted)
        processed = ImageOps.fit(
            with_alpha, TARGET_SIZE, method=Image.Resampling.LANCZOS,
            centering=(0.5, 0.5))

    output = CARD_DIR / spec["output"]
    CARD_DIR.mkdir(parents=True, exist_ok=True)
    processed.save(output, format="PNG", optimize=True)

    archived = _archive_source(source)
    hash_path = "角色卡面\\" + archived.name
    _append_hash(hash_path, archived)

    return {
        "source": spec["source"],
        "source_size": list(source_size),
        "source_mode": source_mode,
        "source_format": source_format,
        "output": "assets/textures/cards/" + spec["output"],
        "output_size": list(processed.size),
        "output_mode": processed.mode,
        "alpha": alpha_info,
        "archived": str(archived),
        "source_hash_path": hash_path,
        "source_sha256": _file_sha256(archived),
        "output_sha256": _file_sha256(output),
    }


def main() -> None:
    report: list[dict[str, object]] = []
    for spec in FRAME_SPECS:
        item = _process_frame(spec)
        report.append(item)
        print("FRAME %s -> %s (%sx%s %s) alpha=%s" % (
            item["source"], item["output"],
            item["output_size"][0], item["output_size"][1], item["output_mode"],
            json.dumps(item["alpha"], ensure_ascii=False)))

    REPORT_PATH.parent.mkdir(parents=True, exist_ok=True)
    REPORT_PATH.write_text(
        json.dumps(report, ensure_ascii=False, indent=2) + "\n",
        encoding="utf-8")
    print("REPORT %s" % REPORT_PATH)


if __name__ == "__main__":
    main()
