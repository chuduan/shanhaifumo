"""Refine the white-backed Qwen cutout for zhulong S1 Pro.

The first cutout kept a light antialias fringe because the boundary RGB still
contained the white matte. This pass replaces that thin border band with the
nearest solid interior colour, then downsamples premultiplied RGBA so Lanczos
does not bleed white into the final 420x512 sprite.
"""
from pathlib import Path
import sys

import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage as ndi

HERE = Path(__file__).resolve().parent
RAW = HERE / "raw"
OUT = HERE / "out"
OUT.mkdir(exist_ok=True)


def clean(src_path: Path, out_path: Path, *, erode_alpha: int = 1, erode_color: int = 2,
          blur: float = 0.8, final=(420, 512)):
    im = Image.open(src_path).convert("RGB")
    rgb = np.asarray(im).astype(np.float32)
    mn = rgb.min(axis=2)
    mx = rgb.max(axis=2)

    # Near-white, low-saturation pixels connected to the canvas edge are paper.
    cand = (mn >= 235) & ((mx - mn) <= 20)
    lab, _ = ndi.label(cand)
    border = np.unique(np.concatenate([lab[0, :], lab[-1, :], lab[:, 0], lab[:, -1]]))
    border = border[border > 0]
    bg = np.isin(lab, border)
    fg = ~bg

    # Remove tiny specks left outside the silhouette.
    lab2, n2 = ndi.label(fg)
    sizes = ndi.sum(fg, lab2, range(1, n2 + 1))
    fg = np.isin(lab2, np.where(sizes >= 16)[0] + 1)

    # Make the edge band from the nearest solid interior pixel. This is a
    # colour decontamination (defringe), NOT a white blur: it removes the white
    # matte from antialiased border pixels without growing the silhouette.
    dist_bg = ndi.distance_transform_edt(fg)
    core = dist_bg >= (erode_color + 1)
    if core.sum() == 0:
        core = dist_bg >= max(1, dist_bg.max() - 0.01)
    _, indices = ndi.distance_transform_edt(~core, return_indices=True)
    safe_rgb = rgb[indices[0], indices[1]]
    edge_band = fg & ~core
    rgb_clean = rgb.copy()
    rgb_clean[edge_band] = safe_rgb[edge_band]

    # Alpha: shrink by erode_alpha high-resolution pixels (under 0.5 px at the
    # final 420px width) then feather slightly so no hard staircase survives.
    mask = ndi.binary_erosion(fg, iterations=erode_alpha) if erode_alpha else fg
    alpha_im = Image.fromarray((mask.astype(np.uint8) * 255), "L").filter(ImageFilter.GaussianBlur(blur))
    a = np.asarray(alpha_im).astype(np.float32) / 255.0
    rgb_clean[a <= 0.0] = 0.0

    # Crop to the meaningful alpha extent, same criterion as the first cutout.
    ys, xs = np.where(a > 8.0 / 255.0)
    x0, y0, x1, y1 = int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1
    rgb_clean = rgb_clean[y0:y1, x0:x1]
    a = a[y0:y1, x0:x1]
    w, h = rgb_clean.shape[1], rgb_clean.shape[0]
    scale = min(final[0] / w, final[1] / h)
    new_w, new_h = max(1, round(w * scale)), max(1, round(h * scale))

    def resize_float(arr, wh):
        # Pillow supports float32 resize on one-channel F images only.
        if arr.ndim == 2:
            f = Image.fromarray(np.ascontiguousarray(arr.astype(np.float32)))
            return np.asarray(f.resize(wh, Image.Resampling.LANCZOS)).astype(np.float32)
        return np.stack([resize_float(arr[..., i], wh) for i in range(arr.shape[2])], axis=-1)

    # Resample premultiplied RGB and alpha separately, then un-premultiply, so
    # the resampling kernel cannot introduce a light or dark matte.
    pm = resize_float(rgb_clean * a[..., None], (new_w, new_h))
    a_small = np.clip(resize_float(a, (new_w, new_h)), 0.0, 1.0)
    a_small[a_small < 2.0 / 255.0] = 0.0
    rgb_small = np.zeros_like(pm)
    valid = a_small > 0.0
    rgb_small[valid] = pm[valid] / a_small[valid][:, None]
    rgb_small = np.clip(rgb_small, 0.0, 255.0)

    rgba = np.dstack([rgb_small, a_small * 255.0]).round().astype(np.uint8)
    canvas = Image.new("RGBA", final, (0, 0, 0, 0))
    canvas.alpha_composite(Image.fromarray(rgba, "RGBA"), ((final[0] - new_w) // 2, (final[1] - new_h) // 2))
    canvas.save(out_path, optimize=True)

    out = np.asarray(canvas).astype(np.float32)
    out_a = out[:, :, 3] / 255.0
    out_rgb = out[:, :, :3]
    vis = out_a > 8.0 / 255.0
    boundary = vis & ~ndi.binary_erosion(vis, structure=np.ones((3, 3)))
    lum = out_rgb @ np.array([0.299, 0.587, 0.114], dtype=np.float32)
    near_white = boundary & (out_rgb.min(2) >= 220)
    print(out_path.name, "size", canvas.size, "content alpha>8",
          (int(np.where(out_a.any(0))[0].min()), int(np.where(out_a.any(1))[0].min()),
           int(np.where(out_a.any(0))[0].max()) + 1, int(np.where(out_a.any(1))[0].max()) + 1),
          "opaque%", round(float((out_a >= 0.97).mean()) * 100, 1),
          "semi%", round(float(((out_a > 0.03) & (out_a < 0.97)).mean()) * 100, 1),
          "boundary", int(boundary.sum()), "nearwhite_boundary", int(near_white.sum()),
          "boundary_lum", round(float(lum[boundary].mean()), 1),
          "boundary_lum_p90", round(float(np.percentile(lum[boundary], 90)), 1))
    return canvas


if __name__ == "__main__":
    tag = sys.argv[1] if len(sys.argv) > 1 else "s1_pro"
    clean(RAW / f"{tag}.png", OUT / f"{tag}_clean.png")
