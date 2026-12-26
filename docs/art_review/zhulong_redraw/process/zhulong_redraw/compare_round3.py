from PIL import Image, ImageDraw, ImageFont

names = ['c5', 'c6', 'c7']
sheet = Image.new('RGB', (1800, 640), (255, 255, 255))
for i, n in enumerate(names):
    im = Image.open(f'raw/{n}.png').convert('RGB').resize((600, 600))
    sheet.paste(im, (i * 600, 40))
    d = ImageDraw.Draw(sheet)
    d.text((i * 600 + 10, 5), n, fill=(0, 0, 0), font=ImageFont.load_default(size=24))
sheet.save('raw/contact_sheet_round3.jpg', quality=90)
print('saved')
