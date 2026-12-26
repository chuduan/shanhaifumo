"""生成主菜单「开始游戏」按钮与局内「卡组」按钮的新贴图。

- 主菜单按用户选择，沿用 ``start_battle_button_normal.png`` 的红金匾额：
  拉宽到 436×98，去掉原图里的「开始战斗」，用楷体重绘「开始游戏」并加金色渐变。
  原「开始战斗」按钮仍供角色选择界面的开始战斗按钮使用，不覆盖。
- 局内卡组按钮从 ``deck_edit_button_normal.png`` 取卡牌图形，裁掉底部
  「卡组编辑」文字后缩到 64×64。

输出：
  assets/textures/mainmenu/menu_button_normal.png（436×98，RGBA）
  assets/textures/ui_hud/hud_deck_button.png（64×64，RGBA）
"""

from __future__ import annotations

import hashlib
import json
from pathlib import Path

import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[1]
START_SOURCE = ROOT / "assets" / "textures" / "ui_hud" / "start_battle_button_normal.png"
DECK_SOURCE = ROOT / "assets" / "textures" / "ui_hud" / "deck_edit_button_normal.png"
MENU_OUTPUT = ROOT / "assets" / "textures" / "mainmenu" / "menu_button_normal.png"
DECK_OUTPUT = ROOT / "assets" / "textures" / "ui_hud" / "hud_deck_button.png"
REPORT_PATH = ROOT / ".plan-mode" / "ui_button_art_report.json"

MENU_SIZE = (436, 98)
DECK_SIZE = (64, 64)
# 主菜单按钮按 436×98 拉宽后，旧文字所在的局部区域（避开上下菱形和右侧云纹）。
TEXT_REGION = (136, 39, 381, 75)
# 「开始游戏」最终的排版盒：中心落在旧文字中心附近，宽度/高度略小于原文字。
TEXT_CENTER = (266, 57)
TEXT_SIZE = (238, 32)
DECK_CROP_BOX = (10, 35, 170, 195)


def _sha256(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest().upper()


def _font_path() -> str:
    candidates = [
        Path("C:/Windows/Fonts/simkai.ttf"),
        Path("C:/Windows/Fonts/simhei.ttf"),
    ]
    for candidate in candidates:
        if candidate.is_file():
            return str(candidate)
    raise FileNotFoundError("找不到可用的中文字体（simkai.ttf / simhei.ttf）")


def _gradient_fill(width: int, height: int) -> Image.Image:
    grad = Image.new("RGB", (width, height))
    top = np.array([250, 237, 190], dtype=np.float32)
    bottom = np.array([210, 151, 63], dtype=np.float32)
    for y in range(height):
        t = max(0.0, min(1.0, (y - 35) / 30.0))
        color = top * (1.0 - t) + bottom * t
        grad.paste(tuple(int(v) for v in color), (0, y, width, y + 1))
    return grad


def _build_menu_button() -> Image.Image:
    source = Image.open(START_SOURCE).convert("RGBA")
    art = source.resize(MENU_SIZE, Image.Resampling.LANCZOS)
    rgba = np.array(art)
    rgb = rgba[..., :3]

    x0, y0, x1, y1 = TEXT_REGION
    region = np.zeros((MENU_SIZE[1], MENU_SIZE[0]), dtype=bool)
    region[y0:y1, x0:x1] = True
    # 亮金色文字远高于暗红底；限制在文字区域，只擦掉旧文字。
    text_fill = (rgb[..., 1] > 125) & (rgb[..., 0] > 155) & region
    mask = np.zeros((MENU_SIZE[1], MENU_SIZE[0]), dtype=np.uint8)
    mask[text_fill] = 255
    mask = cv2.dilate(mask, np.ones((7, 7), np.uint8), iterations=1)
    mask = cv2.bitwise_and(
        mask,
        cv2.dilate(region.astype(np.uint8) * 255,
                   np.ones((5, 5), np.uint8), iterations=1),
    )
    inpainted = cv2.inpaint(
        cv2.cvtColor(rgb, cv2.COLOR_RGB2BGR), mask, 4, cv2.INPAINT_TELEA)
    clean = Image.fromarray(
        np.dstack([cv2.cvtColor(inpainted, cv2.COLOR_BGR2RGB), rgba[..., 3]]),
        "RGBA")

    # 用楷体重绘「开始游戏」；先以较高字号渲染，再压进目标排版盒，保留宽扁的匾额字感。
    font = ImageFont.truetype(_font_path(), 80)
    glyph_canvas = Image.new("L", (520, 180), 0)
    ImageDraw.Draw(glyph_canvas).text(
        (10, 10), "开始游戏", font=font, fill=255)
    bbox = glyph_canvas.getbbox()
    if bbox is None:
        raise RuntimeError("生成「开始游戏」文字失败")
    glyph = glyph_canvas.crop(bbox).resize(TEXT_SIZE, Image.Resampling.LANCZOS)
    target_w, target_h = TEXT_SIZE
    cx, cy = TEXT_CENTER
    text_mask = Image.new("L", MENU_SIZE, 0)
    text_mask.paste(glyph, (round(cx - target_w / 2), round(cy - target_h / 2)))
    text_mask = text_mask.filter(ImageFilter.MaxFilter(3))

    shadow_mask = Image.new("L", MENU_SIZE, 0)
    shadow_mask.paste(text_mask, (2, 2))
    shadow_mask = shadow_mask.filter(ImageFilter.GaussianBlur(1.0)).point(
        lambda value: int(value * 0.5))
    shadow = Image.new("RGBA", MENU_SIZE, (0, 0, 0, 0))
    shadow.putalpha(shadow_mask)

    outline_mask = text_mask.filter(ImageFilter.MaxFilter(7))
    outline = Image.new("RGBA", MENU_SIZE, (0, 0, 0, 0))
    outline.putalpha(outline_mask)
    outline.paste((36, 17, 8, 255), (0, 0, MENU_SIZE[0], MENU_SIZE[1]), outline_mask)

    fill = Image.new("RGBA", MENU_SIZE, (0, 0, 0, 0))
    fill.paste(_gradient_fill(*MENU_SIZE), (0, 0), text_mask)

    result = clean.copy()
    result.alpha_composite(shadow)
    result.alpha_composite(outline)
    result.alpha_composite(fill)
    return result


def _build_deck_icon() -> Image.Image:
    source = Image.open(DECK_SOURCE).convert("RGBA")
    return source.crop(DECK_CROP_BOX).resize(DECK_SIZE, Image.Resampling.LANCZOS)


def main() -> None:
    menu_button = _build_menu_button()
    deck_icon = _build_deck_icon()

    MENU_OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    DECK_OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    menu_button.save(MENU_OUTPUT, format="PNG", optimize=True)
    deck_icon.save(DECK_OUTPUT, format="PNG", optimize=True)

    report = {
        "menu_button": {
            "source": str(START_SOURCE),
            "source_sha256": _sha256(START_SOURCE),
            "output": str(MENU_OUTPUT),
            "size": list(menu_button.size),
            "mode": menu_button.mode,
            "text": "开始游戏",
            "text_center": list(TEXT_CENTER),
            "text_size": list(TEXT_SIZE),
        },
        "deck_icon": {
            "source": str(DECK_SOURCE),
            "source_sha256": _sha256(DECK_SOURCE),
            "output": str(DECK_OUTPUT),
            "size": list(deck_icon.size),
            "mode": deck_icon.mode,
            "source_crop": list(DECK_CROP_BOX),
        },
    }
    REPORT_PATH.parent.mkdir(parents=True, exist_ok=True)
    REPORT_PATH.write_text(
        json.dumps(report, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(json.dumps(report, ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main()
