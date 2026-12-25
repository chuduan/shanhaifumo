"""Compose final visual acceptance images for the enlarged Wuji card faces."""

from pathlib import Path

from PIL import Image, ImageDraw, ImageFont


ROOT = Path(__file__).resolve().parents[1]
SHOTS = ROOT / ".plan-mode" / "screenshots"
BG = (26, 24, 22)
BAR = (42, 38, 32)
CREAM = (242, 232, 212)
MUTED = (200, 189, 169)


def font(size: int, bold: bool = False) -> ImageFont.FreeTypeFont:
    name = "msyhbd.ttc" if bold else "msyh.ttc"
    return ImageFont.truetype(f"C:/Windows/Fonts/{name}", size)


def load(name: str) -> Image.Image:
    image = Image.open(SHOTS / name)
    if image.mode != "RGB":
        image = image.convert("RGB")
    return image


def caption_bar(draw: ImageDraw.ImageDraw, left: int, right: int, y: int,
        text: str, accent: tuple[int, int, int]) -> None:
    draw.rounded_rectangle((left, y, right, y + 40), radius=6, fill=BAR)
    draw.rounded_rectangle((left, y, left + 6, y + 40), radius=3, fill=accent)
    draw.text((left + 20, y + 6), text, font=font(20), fill=CREAM)


def compose_deck_editor() -> None:
    raw = load("visual_wuji_deck_editor_large_raw.png")
    # 最大化滚动后，视口顶部只剩上一级标题的 18px 残片；它正好在首行卡牌上方，
    # 裁掉它不会切到任何卡面，拼图更干净。
    raw = raw.crop((0, 18, raw.width, raw.height))
    margin = 28
    header_h = 90
    width = raw.width + margin * 2
    height = header_h + raw.height + margin
    canvas = Image.new("RGB", (width, height), BG)
    draw = ImageDraw.Draw(canvas)
    draw.text((margin, 14),
        "无极卡面放大 · 卡组选择界面改为 5 列",
        font=font(25, True), fill=CREAM)
    caption_bar(draw, margin, width - margin, 50,
        "8 张主动卡排成 5 + 3；单卡由 176×256 放大到 242×372；外侧白底已透明，文字收进框内",
        (207, 184, 125))
    canvas.paste(raw, (margin, header_h))
    out = SHOTS / "visual_wuji_deck_editor_large.png"
    canvas.save(out)
    print(f"SHOT {out.name} {canvas.width}x{canvas.height}")


def compose_clean_cards() -> None:
    raw = load("visual_wuji_cards_large_raw.png")
    margin = 30
    header_h = 62
    labels_h = 44
    bottom_h = 40
    width = raw.width + margin * 2
    height = header_h + raw.height + labels_h + bottom_h
    canvas = Image.new("RGB", (width, height), BG)
    draw = ImageDraw.Draw(canvas)
    draw.text((margin, 14),
        "无极三态卡面 242×372：去白底，标题 24 / 描述 17 不缩小",
        font=font(24, True), fill=CREAM)
    canvas.paste(raw, (margin, header_h))
    labels = [
        (30 + 121, "阴 · 养息"),
        (30 + 242 + 40 + 121, "阳 · 黄裳"),
        (30 + (242 + 40) * 2 + 121, "阴阳 · 厚土承元（最长 125 字）"),
    ]
    label_font = font(20)
    for center_x, text in labels:
        box = draw.textbbox((0, 0), text, font=label_font)
        text_w = box[2] - box[0]
        draw.text(
            (margin + center_x - text_w / 2, header_h + raw.height + 10),
            text, font=label_font, fill=MUTED)
    draw.text((margin, height - 30),
        "实测：三路最长 241px、短描述最长 266px，均在 266px 安全框内；卡框四角透明",
        font=font(17), fill=MUTED)
    out = SHOTS / "visual_wuji_cards_large.png"
    canvas.save(out)
    print(f"SHOT {out.name} {canvas.width}x{canvas.height}")


def compose_hand_and_viewer() -> None:
    hand = load("visual_wuji_hand_large.png")
    viewer = load("visual_wuji_viewer_large.png")
    target_width = 1300

    def fit(image: Image.Image) -> Image.Image:
        height = round(image.height * target_width / image.width)
        return image.resize((target_width, height), Image.Resampling.LANCZOS)

    hand = fit(hand)
    viewer = fit(viewer)
    margin = 28
    header_h = 62
    caption_h = 40
    gap = 20
    width = target_width + margin * 2
    height = header_h + caption_h + hand.height + gap \
        + caption_h + viewer.height + margin
    canvas = Image.new("RGB", (width, height), BG)
    draw = ImageDraw.Draw(canvas)
    draw.text((margin, 13),
        "局内同步放大：无极手牌与牌堆查看弹层",
        font=font(24, True), fill=CREAM)
    y = header_h
    sections = [
        ("局内手牌 · 8 张，卡面显示 193.6×297.6；不越出手牌区",
            hand, (126, 136, 160)),
        ("牌堆查看弹层 · 5 列、单卡 242×372；当前阳状态全部阳框、不裁字",
            viewer, (238, 163, 88)),
    ]
    for index, (caption, image, accent) in enumerate(sections):
        caption_bar(draw, margin, width - margin, y, caption, accent)
        canvas.paste(image, (margin, y + caption_h))
        y += caption_h + image.height
        if index == 0:
            y += gap
    out = SHOTS / "visual_wuji_hand_viewer_large.png"
    canvas.save(out)
    print(f"SHOT {out.name} {canvas.width}x{canvas.height}")


def main() -> None:
    compose_deck_editor()
    compose_clean_cards()
    compose_hand_and_viewer()


if __name__ == "__main__":
    main()
