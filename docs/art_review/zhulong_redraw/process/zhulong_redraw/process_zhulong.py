import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage as ndi

HERE = Path(__file__).resolve().parent
OUT = HERE / 'out'
OUT.mkdir(exist_ok=True)


def process(src_path: Path, out_path: Path, white_min: int = 235, deskew: bool = False):
    im = Image.open(src_path).convert('RGB')
    rgb = np.asarray(im).astype(np.float32)
    mn = rgb.min(axis=2)
    mx = rgb.max(axis=2)
    # near-white, low saturation, connected to the four edges = paper background
    cand = (mn >= white_min) & ((mx - mn) <= 20)
    lab, _ = ndi.label(cand)
    border = np.unique(np.concatenate([lab[0, :], lab[-1, :], lab[:, 0], lab[:, -1]]))
    border = border[border > 0]
    bg = np.isin(lab, border)
    fg = ~bg

    # drop tiny foreground specks (dust)
    lab2, n2 = ndi.label(fg)
    sizes = ndi.sum(fg, lab2, range(1, n2 + 1))
    keep = np.isin(lab2, (np.where(sizes >= 16)[0] + 1))
    fg = keep

    # shrink 1px to remove the pale anti-aliased rim from the source
    fg = ndi.binary_erosion(fg, iterations=1)

    alpha = Image.fromarray((fg.astype(np.uint8) * 255), 'L').filter(ImageFilter.GaussianBlur(0.8))
    a = np.asarray(alpha).astype(np.float32) / 255.0
    # un-mix the white background on the semi-transparent boundary
    f = rgb.copy()
    mask = (a > 0.0) & (a < 1.0)
    fg_rgb = (rgb - 255.0 * (1.0 - a[..., None])) / np.maximum(a[..., None], 1e-3)
    fg_rgb = np.clip(fg_rgb, 0.0, 255.0)
    f[mask] = fg_rgb[mask]
    f[a <= 0.0] = 0.0

    rgba = Image.fromarray(np.dstack([f, a * 255.0]).astype(np.uint8), 'RGBA')
    # crop to visible alpha bounds then downscale to 512 long edge, LANCZOS
    arr = np.asarray(rgba)
    ys, xs = np.where(arr[:, :, 3] > 8)
    box = (int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1)
    rgba = rgba.crop(box)
    w, h = rgba.size
    scale = 512.0 / max(w, h)
    new_size = (max(1, round(w * scale)), max(1, round(h * scale)))
    res = rgba.resize(new_size, Image.Resampling.LANCZOS)
    res.save(out_path)
    print(src_path.name, '->', out_path.name, 'size', res.size, 'alpha bbox', box,
          'alpha>0 %', round(100 * (np.asarray(res)[:, :, 3] > 8).mean(), 1))
    return res


if __name__ == '__main__':
    for i in sys.argv[1:] or ['5']:
        process(HERE / 'raw' / f'c{i}.png', OUT / f'c{i}_512.png')
