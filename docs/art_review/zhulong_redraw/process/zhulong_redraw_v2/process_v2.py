import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage as ndi

HERE = Path(__file__).resolve().parent
RAW = HERE / "raw"
OUT = HERE / "out"
OUT.mkdir(exist_ok=True)


def process(src_path: Path, out_path: Path, white_min: int = 235, final=(420, 512)):
    im = Image.open(src_path).convert("RGB")
    rgb = np.asarray(im).astype(np.float32)
    mn = rgb.min(axis=2)
    mx = rgb.max(axis=2)
    # Near-white, low-saturation pixels connected to the canvas edge = paper background.
    cand = (mn >= white_min) & ((mx - mn) <= 20)
    lab, _ = ndi.label(cand)
    border = np.unique(np.concatenate([lab[0, :], lab[-1, :], lab[:, 0], lab[:, -1]]))
    border = border[border > 0]
    bg = np.isin(lab, border)
    fg = ~bg

    # Drop tiny foreground specks (dust) before trimming the pale rim.
    lab2, n2 = ndi.label(fg)
    sizes = ndi.sum(fg, lab2, range(1, n2 + 1))
    keep = np.isin(lab2, (np.where(sizes >= 16)[0] + 1))
    fg = keep

    # Shrink one high-res pixel to remove most of the white-blue antialias rim.
    fg = ndi.binary_erosion(fg, iterations=1)
    alpha = Image.fromarray((fg.astype(np.uint8) * 255), "L").filter(ImageFilter.GaussianBlur(0.8))
    a = np.asarray(alpha).astype(np.float32) / 255.0

    # Un-mix white from semi-transparent boundary pixels.
    f = rgb.copy()
    mask = (a > 0.0) & (a < 1.0)
    fg_rgb = (rgb - 255.0 * (1.0 - a[..., None])) / np.maximum(a[..., None], 1e-3)
    fg_rgb = np.clip(fg_rgb, 0.0, 255.0)
    f[mask] = fg_rgb[mask]
    f[a <= 0.0] = 0.0

    rgba = Image.fromarray(np.dstack([f, a * 255.0]).astype(np.uint8), "RGBA")
    arr = np.asarray(rgba)
    ys, xs = np.where(arr[:, :, 3] > 8)
    box = (int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1)
    rgba = rgba.crop(box)
    w, h = rgba.size
    scale = min(final[0] / w, final[1] / h)
    new_size = (max(1, round(w * scale)), max(1, round(h * scale)))
    res = rgba.resize(new_size, Image.Resampling.LANCZOS)
    canvas = Image.new("RGBA", final, (0, 0, 0, 0))
    canvas.alpha_composite(res, ((final[0] - new_size[0]) // 2, (final[1] - new_size[1]) // 2))
    canvas.save(out_path)
    a2 = np.asarray(canvas)[:, :, 3].astype(np.float32) / 255.0
    ys2, xs2 = np.where(a2 > 0.03)
    print(out_path.name, "size", canvas.size, "content", (int(xs2.min()), int(ys2.min()), int(xs2.max()) + 1, int(ys2.max()) + 1),
          "opaque%", round(float((a2 >= 0.97).mean()) * 100, 1),
          "semi%", round(float(((a2 > 0.03) & (a2 < 0.97)).mean()) * 100, 1))
    return canvas


if __name__ == "__main__":
    for tag in sys.argv[1:] or ["c", "e"]:
        process(RAW / f"{tag}.png", OUT / f"{tag}_420.png")
