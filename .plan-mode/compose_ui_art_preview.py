"""生成本轮 UI 美术的视觉验收合成图。

输出：
  .plan-mode/screenshots/visual_map_scroll.png  （闭卷 / 开卷卷轴布局）
  .plan-mode/screenshots/visual_ui_buttons.png  （主菜单开始按钮 + 局内卡组图标）
"""

from __future__ import annotations

import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / ".plan-mode" / "screenshots"
MAP_BG = ROOT / "assets" / "textures" / "map" / "mountain_map_background.png"
AXLE = ROOT / "assets" / "textures" / "map" / "scroll_axle.png"
DESK = ROOT / "assets" / "textures" / "map" / "scroll_desk.png"
MENU_BUTTON = ROOT / "assets" / "textures" / "mainmenu" / "menu_button_normal.png"
DECK_ICON = ROOT / "assets" / "textures" / "ui_hud" / "hud_deck_button.png"
FONT_CANDIDATES = [
    "C:/Windows/Fonts/simhei.ttf",
    "C:/Windows/Fonts/msyh.ttc",
    "C:/Windows/Fonts/simsun.ttc",
]


def _font(size: int) -> ImageFont.FreeTypeFont:
    for candidate in FONT_CANDIDATES:
        path = Path(candidate)
        if path.is_file():
            return ImageFont.truetype(str(path), size)
    raise FileNotFoundError("找不到可用的中文标注字体")


def _caption(image: Image.Image, position: tuple[int, int], text: str) -> None:
    draw = ImageDraw.Draw(image, "RGBA")
    font = _font(26)
    bbox = draw.textbbox((0, 0), text, font=font)
    width = bbox[2] - bbox[0]
    height = bbox[3] - bbox[1]
    x, y = position
    draw.rounded_rectangle(
        (x - 10, y - 8, x + width + 10, y + height + 8),
        radius=8, fill=(20, 16, 13, 190))
    draw.text((x, y), text, font=font, fill=(247, 239, 220, 255))


def _map_panels() -> Image.Image:
    axle = Image.open(AXLE).convert("RGBA")
    desk = Image.open(DESK).convert("RGBA")
    background = Image.open(MAP_BG).convert("RGBA")
    canvas = Image.new("RGBA", (1920, 1080), (36, 31, 27, 255))
    canvas.alpha_composite(background, ((1920 - background.width) // 2, 0))

    closed = canvas.copy()
    closed.alpha_composite(desk.transpose(Image.Transpose.FLIP_LEFT_RIGHT), (0, 0))
    closed.alpha_composite(axle.transpose(Image.Transpose.FLIP_LEFT_RIGHT), (760, 0))
    closed.alpha_composite(axle, (960, 0))
    closed.alpha_composite(desk, (1160, 0))
    _caption(closed, (32, 32), "闭卷：两条卷轴拼满全屏，盖住地图")

    opened = canvas.copy()
    opened.alpha_composite(axle.transpose(Image.Transpose.FLIP_LEFT_RIGHT), (0, 0))
    opened.alpha_composite(axle, (1720, 0))
    _caption(opened, (32, 32), "开卷：木轴停在两侧，中央露出地图")

    sheet = Image.new("RGBA", (1920, 2160), (20, 16, 13, 255))
    sheet.alpha_composite(closed, (0, 0))
    sheet.alpha_composite(opened, (0, 1080))
    return sheet


def _ui_panels() -> Image.Image:
    sheet = Image.new("RGBA", (1200, 580), (233, 225, 210, 255))
    draw = ImageDraw.Draw(sheet)
    draw.text((40, 26), "主菜单「开始游戏」按钮贴图 436×98", font=_font(28),
              fill=(47, 43, 38, 255))
    start = Image.open(MENU_BUTTON).convert("RGBA")
    sheet.alpha_composite(start, ((1200 - start.width) // 2, 86))

    draw.text((40, 250), "局内「卡组」按钮图标 64×64（实际尺寸放大 3 倍示意）",
              font=_font(28), fill=(47, 43, 38, 255))
    deck = Image.open(DECK_ICON).convert("RGBA")
    enlarged = deck.resize((deck.width * 3, deck.height * 3), Image.Resampling.NEAREST)
    icon_x = 220
    sheet.alpha_composite(enlarged, (icon_x, 320))
    draw.text((icon_x + deck.width * 3 / 2 - 18, 515), "卡组", font=_font(22),
              fill=(47, 43, 38, 255))
    # 实际大小：附在右侧作为尺寸参考。
    sheet.alpha_composite(deck, (620, 380))
    draw.text((600, 460), "1:1", font=_font(18), fill=(47, 43, 38, 255))
    return sheet


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    _map_panels().save(OUT / "visual_map_scroll.png")
    _ui_panels().save(OUT / "visual_ui_buttons.png")
    print("saved visual_map_scroll.png and visual_ui_buttons.png")


if __name__ == "__main__":
    main()
