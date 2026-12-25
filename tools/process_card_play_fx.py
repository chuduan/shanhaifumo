"""把「卡牌打出特效」白底书法图处理为透明 RGBA 卡牌特效。

源图在工程外的素材原件目录（优先已加入，其次待加入），生成物写入
assets/textures/effects/card_play/<card_id>.png。图片与卡牌的对应关系是
人工逐一核对后的固定映射；可调观感参数不在这里，而在
data/card_play_fx_settings.tres。

新增的无极三形态图带右下角「豆包AI生成」水印，处理时只清掉该区域，
不改动其它画面；原始截图处理完后归档到「已加入」，源文件夹保留为空。
"""

from __future__ import annotations

import argparse
import re
from pathlib import Path
import shutil

import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
SOURCE_ROOT = ROOT.parent / "山海伏魔录_素材原件"
ARCHIVED_DIR = SOURCE_ROOT / "已加入" / "卡牌打出特效"
PENDING_DIR = SOURCE_ROOT / "待加入" / "卡牌打出特效"
OUTPUT_DIR = ROOT / "assets" / "textures" / "effects" / "card_play"
OUTPUT_SIZE = 768
WHITE_CUTOFF = 245.0
EXPECTED_OUTPUTS = 54
WATERMARK_REGION = (0.64, 0.92)  # 右下角背景区；扫描确认不含书法笔画

# IMG 编号 → 运行期卡牌 id（display_name 与对应 card_id 已逐一核对）。
FILE_TO_CARD = {
    "IMG_1161.PNG": "daohua_yanluo",
    "IMG_1162.PNG": "daohua_puti",
    "IMG_1163.PNG": "chanxin",
    "IMG_1164.PNG": "huangquan",
    "IMG_1165.PNG": "jiuxiao",
    "IMG_1166.PNG": "chanjing",
    "IMG_1167.PNG": "cibei",
    "IMG_1168.PNG": "youming",
    "IMG_1169.PNG": "pishan",
    "IMG_1170.PNG": "qixue",
    "IMG_1171.PNG": "puti",
    "IMG_1172.PNG": "baoyuan",
    "IMG_1173.PNG": "wangsheng",
    "IMG_1174.PNG": "laisheng",
    "IMG_1175.PNG": "xianshi",
    "IMG_1176.PNG": "molian",
    "IMG_1177.PNG": "folian",
    "IMG_1178.PNG": "xinlian",
    "IMG_1179.PNG": "yehuoquan",
    "IMG_1180.PNG": "duezhang",
    "IMG_1181.PNG": "bengshan",
    "IMG_1182.PNG": "luochazhenshen",
    "IMG_1183.PNG": "fotu",
    "IMG_1184.PNG": "faxiang",
    "IMG_1185.PNG": "mingxin",
    "IMG_1186.PNG": "fenxin",
    "IMG_1187.PNG": "shouxin",
    "IMG_1188.PNG": "luochashen",
    "IMG_1189.PNG": "jingangshen",
    "IMG_1190.PNG": "jinzhongzhao",
}

# 新素材的微信文件尾号 → 输出名（君临 228 是 1536 的重复版，取 253 高分辨率版）。
# 输出名 = 卦 card_id + 形态，供 CardDefinition 的三形态特效字段引用。
NEW_SUFFIX_TO_OUTPUT = {
    253: "qian_yang",
    252: "qian_yin",
    237: "qian_both",
    251: "kun_yang",
    250: "kun_yin",
    236: "kun_both",
    249: "xun_yang",
    248: "xun_yin",
    234: "xun_both",
    247: "zhen_yang",
    246: "zhen_yin",
    235: "zhen_both",
    245: "kan_yang",
    244: "kan_yin",
    233: "kan_both",
    243: "li_yang",
    242: "li_yin",
    232: "li_both",
    241: "gen_yang",
    240: "gen_yin",
    231: "gen_both",
    239: "dui_yang",
    238: "dui_yin",
    230: "dui_both",
}
NEW_SOURCE_SUFFIXES = set(NEW_SUFFIX_TO_OUTPUT) | {228}


def _source_dirs() -> list[Path]:
    return [ARCHIVED_DIR, PENDING_DIR]


def _source_dir_for(message: str) -> Path:
    for directory in _source_dirs():
        if directory.is_dir():
            return directory
    raise FileNotFoundError(message + " / ".join(map(str, _source_dirs())))


def _find_file(source_name: str) -> Path | None:
    for directory in _source_dirs():
        candidate = directory / source_name
        if candidate.is_file():
            return candidate
    return None


def _find_new_source(suffix: int) -> Path | None:
    for directory in _source_dirs():
        if not directory.is_dir():
            continue
        for candidate in directory.glob("*.png"):
            if re.search(rf"_{suffix}_100\.png$", candidate.name):
                return candidate
    return None


def _white_to_alpha(image: Image.Image) -> Image.Image:
    """把纯白底按亮度转成透明；对白底做反预乘，避免深色底上出现白边。"""
    rgb = np.asarray(image.convert("RGB"), dtype=np.float32)
    min_channel = rgb.min(axis=2)
    alpha = np.clip((WHITE_CUTOFF - min_channel) / WHITE_CUTOFF, 0.0, 1.0)
    alpha[min_channel >= WHITE_CUTOFF] = 0.0
    safe_alpha = np.maximum(alpha, 1.0 / 255.0)
    foreground = (rgb - 255.0 * (1.0 - alpha[..., None])) / safe_alpha[..., None]
    foreground = np.clip(foreground, 0.0, 255.0)
    foreground[alpha <= 0.0] = 0.0
    rgba = np.dstack([foreground, alpha * 255.0]).astype(np.uint8)
    return Image.fromarray(rgba, mode="RGBA")


def _erase_watermark(image: Image.Image) -> Image.Image:
    """只清掉新素材右下角的水印背景区；不影响已核对过的书法笔画。"""
    converted = image.convert("RGB")
    width, height = converted.size
    draw = ImageDraw.Draw(converted)
    draw.rectangle([
        int(width * WATERMARK_REGION[0]), int(height * WATERMARK_REGION[1]),
        width, height,
    ], fill=(255, 255, 255))
    return converted


def _process(source: Path, output_name: str, erase_watermark: bool) -> None:
    image = Image.open(source)
    if erase_watermark:
        image = _erase_watermark(image)
    converted = _white_to_alpha(image)
    converted = converted.resize((OUTPUT_SIZE, OUTPUT_SIZE), Image.Resampling.LANCZOS)
    converted.save(OUTPUT_DIR / f"{output_name}.png", optimize=True)
    print(f"{source.name} -> {output_name}.png")


def _archive_new_sources() -> list[str]:
    """把新源截图移入已加入目录；不移动文件夹，也不动待加入的其它内容。"""
    ARCHIVED_DIR.mkdir(parents=True, exist_ok=True)
    moved: list[str] = []
    if not PENDING_DIR.is_dir():
        return moved
    for source in sorted(PENDING_DIR.iterdir()):
        if not source.is_file():
            continue
        if not re.search(r"_(?:228|23[0-9]|24[0-9]|25[0-3])_100\.png$", source.name):
            continue
        destination = ARCHIVED_DIR / source.name
        if destination.exists():
            destination.unlink()
        shutil.move(str(source), str(destination))
        moved.append(source.name)
    return moved


def _count_inputs() -> tuple[int, int, int]:
    old_missing = [name for name in FILE_TO_CARD if _find_file(name) is None]
    new_missing = [suffix for suffix in NEW_SUFFIX_TO_OUTPUT if _find_new_source(suffix) is None]
    pending_images = list(PENDING_DIR.glob("*.png")) if PENDING_DIR.is_dir() else []
    return len(old_missing), len(new_missing), len(pending_images)


def _check() -> int:
    failures: list[str] = []
    if not OUTPUT_DIR.is_dir():
        failures.append("输出目录不存在")
        output_count = 0
    else:
        output_count = len(list(OUTPUT_DIR.glob("*.png")))
    if output_count != EXPECTED_OUTPUTS:
        failures.append(f"成品数量应为 {EXPECTED_OUTPUTS}（实际 {output_count}）")
    if PENDING_DIR.is_dir() and list(PENDING_DIR.glob("*.png")):
        failures.append("待加入/卡牌打出特效 仍有源图")
    if not PENDING_DIR.is_dir():
        failures.append("待加入/卡牌打出特效 文件夹被移除")
    missing_old, missing_new, _ = _count_inputs()
    if missing_old:
        failures.append(f"缺少旧源图 {missing_old}")
    if missing_new:
        failures.append(f"缺少新源图尾号 {missing_new}")
    # 新源图归档目录必须至少含这 25 张。
    archived_names = {p.name for p in ARCHIVED_DIR.glob("*.png")} if ARCHIVED_DIR.is_dir() else set()
    archived_suffixes = {int(m.group(1)) for p in archived_names
                         if (m := re.search(r"_(\d+)_100\.png$", p))}
    missing_archived = sorted(NEW_SOURCE_SUFFIXES - archived_suffixes)
    if missing_archived:
        failures.append(f"归档缺少新源图尾号 {missing_archived}")
    if failures:
        for failure in failures:
            print("CHECK_FAIL:", failure)
        return 1
    print(f"CHECK_OK: outputs={output_count}, pending=0, "
          f"new_sources_archived={len(NEW_SOURCE_SUFFIXES)}, old_sources=present")
    return 0


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--check", action="store_true", help="只校验数量与归档，不处理图片")
    args = parser.parse_args()
    if args.check:
        return _check()

    OUTPUT_DIR.mkdir(parents=True, exist_ok=True)
    missing = []
    for name in FILE_TO_CARD:
        if _find_file(name) is None:
            missing.append(name)
    for suffix in NEW_SUFFIX_TO_OUTPUT:
        if _find_new_source(suffix) is None:
            missing.append(f"*_{suffix}_100.png")
    if missing:
        raise FileNotFoundError("缺少源图：" + ", ".join(missing))

    for source_name, output_name in FILE_TO_CARD.items():
        source = _find_file(source_name)
        if source is not None:
            _process(source, output_name, erase_watermark=False)
    for suffix, output_name in NEW_SUFFIX_TO_OUTPUT.items():
        source = _find_new_source(suffix)
        if source is not None:
            _process(source, output_name, erase_watermark=True)

    moved = _archive_new_sources()
    print(f"ARCHIVED_NEW_SOURCES={len(moved)}")
    print(f"OUTPUT_COUNT={len(list(OUTPUT_DIR.glob('*.png')))}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
