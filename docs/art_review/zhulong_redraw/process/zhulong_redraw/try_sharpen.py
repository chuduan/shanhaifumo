from pathlib import Path
from PIL import Image, ImageFilter
import numpy as np

# 只对 RGB 做轻度反差补偿，alpha 保持原样，避免给透明边缘添加白边
src = Path('out/c9_512.png')
im = Image.open(src).convert('RGBA')
rgb = im.convert('RGB').filter(ImageFilter.UnsharpMask(radius=1.2, percent=55, threshold=3))
out = rgb.convert('RGBA')
out.putalpha(im.getchannel('A'))
dst = Path('out/c9s_512.png')
out.save(dst)
print('saved', dst, out.size)

arr = np.asarray(out, dtype=np.float32) / 255.0
a = arr[..., 3]
vals = arr[..., :3][a > 0.5]
g = vals @ np.array([0.2126, 0.7152, 0.0722])
print('alpha>0.5 mean lum', round(float(g.mean()), 1), 'std', round(float(g.std()), 1))

def lapvar(gray):
    g = gray[1:-1, 1:-1] * 4 - gray[:-2, 1:-1] - gray[2:, 1:-1] - gray[1:-1, :-2] - gray[1:-1, 2:]
    return float(g.var())

for name in ['c9', 'c9s', 'c7']:
    im2 = np.asarray(Image.open(f'out/{name}_512.png').convert('RGBA'), dtype=np.float32) / 255.0
    g2 = im2[..., :3] @ np.array([0.2126, 0.7152, 0.0722])
    print(name, 'lapvar', round(lapvar(g2), 1))
