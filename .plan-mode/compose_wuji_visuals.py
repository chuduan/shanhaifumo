"""Compose the Wuji card visual verification images with captions."""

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


def compose_hand_states() -> None:
	rows = [
		("visual_wuji_hand_yin.png", "当前阴 → 全部主动牌使用阴框（含固有阳的乾）",
			(92, 151, 238)),
		("visual_wuji_hand_yang.png", "当前阳 → 全部主动牌使用阳框（含固有阴的坤）",
			(238, 163, 88)),
		("visual_wuji_hand_both.png", "阴阳同调 → 全部主动牌使用太极框（同时提取阴与阳）",
			(207, 184, 125)),
	]
	margin = 26
	header_h = 64
	caption_h = 42
	gap = 18
	images = [load(item[0]) for item in rows]
	width = images[0].width + margin * 2
	height = header_h + sum(caption_h + image.height for image in images) \
		+ gap * (len(images) - 1) + 26
	canvas = Image.new("RGB", (width, height), BG)
	draw = ImageDraw.Draw(canvas)
	draw.text((margin, 14),
		"无极手牌 · 三态卡框随当前阴阳切换（8 张主动牌）",
		font=font(25, True), fill=CREAM)
	y = header_h
	for index, (_, caption, accent) in enumerate(rows):
		draw.rounded_rectangle(
			(margin, y, width - margin, y + caption_h), radius=6, fill=BAR)
		draw.rounded_rectangle(
			(margin, y, margin + 6, y + caption_h), radius=3, fill=accent)
		draw.text((margin + 20, y + 7), caption, font=font(21), fill=CREAM)
		canvas.paste(images[index], (margin, y + caption_h))
		y += caption_h + images[index].height
		if index < len(images) - 1:
			y += gap
	out = SHOTS / "visual_wuji_hand_states.png"
	canvas.save(out)
	print(f"SHOT {out.name} {canvas.width}x{canvas.height}")


def compose_clean_cards() -> None:
	raw = load("visual_wuji_cards_clean_raw.png")
	margin = 30
	header_h = 58
	bottom = 48
	width = raw.width + margin * 2
	height = header_h + raw.height + bottom
	canvas = Image.new("RGB", (width, height), BG)
	draw = ImageDraw.Draw(canvas)
	draw.text((margin, 14),
		"同一张「乾」的三态卡面：无大面积阅读底，标题 24 / 描述 17 不变",
		font=font(21, True), fill=CREAM)
	canvas.paste(raw, (margin, header_h))
	labels = [
		(140, "阴 · 潜龙"),
		(400, "阳 · 君临"),
		(660, "阴阳 · 天行昭临"),
	]
	label_font = font(22)
	for center_x, text in labels:
		box = draw.textbbox((0, 0), text, font=label_font)
		text_w = box[2] - box[0]
		draw.text(
			(margin + center_x - text_w / 2, header_h + raw.height + 10),
			text, font=label_font, fill=MUTED)
	out = SHOTS / "visual_wuji_cards_clean.png"
	canvas.save(out)
	print(f"SHOT {out.name} {canvas.width}x{canvas.height}")


def compose_viewer_states() -> None:
	viewer = load("visual_wuji_viewer_current.png")
	editor = load("visual_wuji_deck_editor_static.png")
	target_width = 1120

	def fit(image: Image.Image) -> Image.Image:
		height = round(image.height * target_width / image.width)
		return image.resize((target_width, height), Image.Resampling.LANCZOS)

	viewer = fit(viewer)
	editor = fit(editor)
	margin = 28
	header_h = 62
	caption_h = 40
	gap = 22
	width = target_width + margin * 2
	height = header_h + caption_h + viewer.height + gap \
		+ caption_h + editor.height + 28
	canvas = Image.new("RGB", (width, height), BG)
	draw = ImageDraw.Draw(canvas)
	draw.text((margin, 13),
		"战斗内外卡框：局内跟随当前阴阳，局外保持固有阴阳",
		font=font(24, True), fill=CREAM)
	y = header_h
	sections = [
		("战斗内 · 牌堆弹层（当前阴阳 = 阴阳同调）→ 8 张全部太极框",
			viewer, (207, 184, 125)),
		("局外 · 卡组编辑 → 乾阳 / 坤阴等按固有极性混排，不受战斗状态影响",
			editor, (126, 136, 160)),
	]
	for index, (caption, image, accent) in enumerate(sections):
		draw.rounded_rectangle(
			(margin, y, width - margin, y + caption_h), radius=6, fill=BAR)
		draw.rounded_rectangle(
			(margin, y, margin + 6, y + caption_h), radius=3, fill=accent)
		draw.text((margin + 20, y + 6), caption, font=font(21), fill=CREAM)
		canvas.paste(image, (margin, y + caption_h))
		y += caption_h + image.height
		if index == 0:
			y += gap
	out = SHOTS / "visual_wuji_viewer_states.png"
	canvas.save(out)
	print(f"SHOT {out.name} {canvas.width}x{canvas.height}")


def main() -> None:
	compose_hand_states()
	compose_clean_cards()
	compose_viewer_states()


if __name__ == "__main__":
	main()
