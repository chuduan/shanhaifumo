"""处理一念 / 无极海报：去水印并统一成 1920×1080，归档原件。

用法（项目根目录）：
    python tools/process_role_posters.py

- 无极海报：右下角有「即梦AI」水印。为避免在云纹 / 纸卷上留下修补痕迹，
  采用 16:9 重新取景：裁掉左侧 240px 与底部 135px（保留标题、印章与人物主体），
  再放大到 1920×1080。
- 一念海报：原图 1672×941（16:9），未发现水印，直接放大到 1920×1080。
"""

from __future__ import annotations

import json
import shutil
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SOURCE_DIR = ROOT.parent / "山海伏魔录_素材原件" / "待加入"
ARCHIVE_DIR = ROOT.parent / "山海伏魔录_素材原件" / "已加入"
OUTPUT_DIR = ROOT / "assets" / "textures" / "roles"
PREVIEW_PATH = ROOT / ".plan-mode" / "posters_preview.png"
REPORT_PATH = ROOT / ".plan-mode" / "posters_report.json"

TARGET_SIZE = (1920, 1080)

JOBS = {
    "无极海报.png": {
        "output": "wuji_poster.png",
        # 16:9 取景：去掉右下角水印，同时保留「无极」标题与右侧印章。
        "crop": (240, 0, 1920, 945),
    },
    "一念海报.png": {
        "output": "yinian_poster.png",
        "crop": None,
    },
}


def main() -> int:
    if not SOURCE_DIR.is_dir():
        raise SystemExit(f"找不到素材目录：{SOURCE_DIR}")
    OUTPUT_DIR.mkdir(parents=True, exist_ok=True)
    ARCHIVE_DIR.mkdir(parents=True, exist_ok=True)

    report = {"target_size": list(TARGET_SIZE), "posters": []}
    previews: list[tuple[str, Image.Image]] = []

    for source_name, job in JOBS.items():
        source_path = SOURCE_DIR / source_name
        if not source_path.exists():
            raise SystemExit(f"缺少素材：{source_path}")
        image = Image.open(source_path).convert("RGB")
        if job["crop"] is not None:
            image = image.crop(job["crop"])
        size = image.size
        if abs(size[0] / size[1] - TARGET_SIZE[0] / TARGET_SIZE[1]) > 0.002:
            raise SystemExit(f"{source_name} 取景后不是 16:9：{size}")
        image = image.resize(TARGET_SIZE, Image.LANCZOS)
        output_path = OUTPUT_DIR / job["output"]
        image.save(output_path, "PNG", optimize=True)
        previews.append((job["output"], image.copy()))
        report["posters"].append({
            "source": source_name,
            "output": job["output"],
            "source_size": list(Image.open(source_path).size),
            "crop": list(job["crop"]) if job["crop"] else None,
            "output_size": list(image.size),
            "bytes": output_path.stat().st_size,
        })
        print(f"{source_name} -> {job['output']} {image.size}")

    thumb_size = (960, 540)
    sheet = Image.new("RGB", (thumb_size[0] * 2, thumb_size[1]), (30, 30, 30))
    for index, (_name, image) in enumerate(previews):
        sheet.paste(image.resize(thumb_size, Image.LANCZOS), (index * thumb_size[0], 0))
    PREVIEW_PATH.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(PREVIEW_PATH)

    for source_name in JOBS:
        source_path = SOURCE_DIR / source_name
        if source_path.exists():
            shutil.move(str(source_path), str(ARCHIVE_DIR / source_name))

    report["preview"] = str(PREVIEW_PATH.relative_to(ROOT)).replace("\\", "/")
    report["archive_dir"] = str(ARCHIVE_DIR)
    REPORT_PATH.write_text(json.dumps(report, ensure_ascii=False, indent=2), encoding="utf-8")
    print(f"preview: {PREVIEW_PATH}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
