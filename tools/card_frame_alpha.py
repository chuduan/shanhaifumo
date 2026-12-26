"""卡框边缘去底：把 AI 生成的卡面原图（RGB、四周带渐变底色）变成带透明外圈的 RGBA。

**几何不变，只加 alpha**；由 `process_role_card_frames.py` 在裁切缩放之前调用。

1. 背景估计：每个像素取**最近的边缘像素**颜色并平滑，得到「底色估计」B(x,y)——
   底色是渐变（桃色光晕到米色、深藏青到灰紫）也跟得上；
2. 差值 d = 各通道 |C - B| 的最大值；d 小且**与画面边缘连通**的区域 = 外圈底色；
3. alpha 在 d 的过渡带内按 smoothstep 上升：既去掉硬边，也不留 1px 白晕；
4. 底色区域的 RGB 用最近的不透明像素颜色填充——透明像素不带白色，缩放时不会渗出白边；
5. 画面内部的高光 / 白瓣与边缘不连通，保持不透明；底色一旦泄漏到画面中心就报错，
   不悄悄输出一张被挖空的卡。
"""

from __future__ import annotations

import numpy as np
from PIL import Image
from scipy import ndimage


def estimate_background(arr: np.ndarray) -> np.ndarray:
    """底色场：每个像素取**最近的边缘像素**颜色（距离变换一次算出），再高斯平滑掉接缝。

    四角桃色光晕、边中米色这类沿边变化的渐变，用「四边颜色加权混合」残差很大；
    最近边缘像素天然贴合沿边变化，边缘带自身的残差接近 0，阈值不会被推高。
    """
    height, width = arr.shape[:2]
    band = max(3, min(height, width) // 160)
    ring = np.zeros((height, width), dtype=bool)
    ring[:band] = ring[-band:] = True
    ring[:, :band] = ring[:, -band:] = True
    _, (nearest_y, nearest_x) = ndimage.distance_transform_edt(
        ~ring, return_indices=True)
    field = arr[nearest_y, nearest_x]
    sigma = max(4.0, min(height, width) / 24.0)
    field = ndimage.gaussian_filter(field, sigma=(sigma, sigma, 0))
    field[ring] = arr[ring]
    return field


def remove_edge_background(rgb: Image.Image, t_lo: float | None = None,
        t_hi: float | None = None) -> tuple[Image.Image, dict]:
    """返回 (带透明外圈的 RGBA 图, 诊断信息)。`t_lo` 以下全透明，`t_hi` 以上全不透明。"""
    arr = np.asarray(rgb.convert("RGB")).astype(np.float32)
    height, width = arr.shape[:2]
    background = estimate_background(arr)
    # 差值先轻微平滑（原图尺度 2.5px ≈ 0.5 卡面像素）：投影纹理在阈值附近的抖动
    # 会让边界呈锯齿，平滑后边界顺一些；细于 1 个卡面像素的装饰不受影响。
    diff = ndimage.gaussian_filter(np.abs(arr - background).max(axis=2), 2.5)

    # 阈值候选：从宽松开始逐级收紧；底色与画面都很浅的图（云岚：白底 vs 淡紫水彩只差十来级）
    # 只有更紧的阈值才能把内部留在画面里。选中的标准：中间 60% 的核心区不得出现底色。
    ring_band = max(3, min(height, width) // 150)
    ring = np.zeros((height, width), dtype=bool)
    ring[:ring_band] = ring[-ring_band:] = True
    ring[:, :ring_band] = ring[:, -ring_band:] = True
    ring_p99 = float(np.percentile(diff[ring], 99))
    core = np.zeros((height, width), dtype=bool)
    core[height // 5:height - height // 5, width // 5:width - width // 5] = True
    if t_lo is not None or t_hi is not None:
        attempts = [(t_lo if t_lo is not None else 14.0,
            t_hi if t_hi is not None else (t_lo if t_lo is not None else 14.0) + 22.0)]
    else:
        adaptive = max(14.0, ring_p99 * 1.6 + 6.0)
        attempts = [(adaptive, adaptive + 22.0), (10.0, 24.0), (7.0, 17.0),
            (5.0, 13.0), (3.5, 9.5)]

    background_mask = None
    t_lo = t_hi = 0.0
    for attempt_lo, attempt_hi in attempts:
        labels, _ = ndimage.label(diff < attempt_hi, structure=np.ones((3, 3), dtype=int))
        edge_labels = np.unique(np.concatenate(
            [labels[0], labels[-1], labels[:, 0], labels[:, -1]]))
        edge_labels = edge_labels[edge_labels != 0]
        candidate_mask = np.isin(labels, edge_labels)
        if not candidate_mask[core].any():
            background_mask = candidate_mask
            t_lo, t_hi = attempt_lo, attempt_hi
            break
    if background_mask is None:
        raise RuntimeError("底色泄漏进画面核心区（最紧阈值 %s/%s 仍失败），拒绝输出"
            % (attempts[-1][0], attempts[-1][1]))

    # 去椒盐：卡框是一个整体，底色里不与卡框相连的「固体」小岛只能是投影 / 纹理噪点
    # 在阈值附近抖动留下的，整块并入底色并强制透明（否则边缘呈散点状）。
    solid_labels, _ = ndimage.label(~background_mask)
    islands = np.zeros((height, width), dtype=bool)
    if solid_labels.max() > 1:
        sizes = ndimage.sum(np.ones_like(diff), solid_labels,
            index=np.arange(1, solid_labels.max() + 1))
        keep = np.zeros(solid_labels.max() + 1, dtype=bool)
        keep[1:] = sizes >= max(sizes.max() * 0.2, diff.size * 0.005)
        islands = ~np.isin(solid_labels, np.nonzero(keep)[0])
        background_mask |= islands

    ratio = np.clip((diff - t_lo) / (t_hi - t_lo), 0.0, 1.0)
    soft = ratio * ratio * (3.0 - 2.0 * ratio)
    alpha = np.ones((height, width), dtype=np.float32)
    alpha[background_mask] = soft[background_mask]
    alpha[islands] = 0.0

    # 透明 / 半透明像素换成最近的不透明色（距离变换一次算完）。
    solid = alpha >= 0.999
    _, (nearest_y, nearest_x) = ndimage.distance_transform_edt(
        ~solid, return_indices=True)
    filled = arr[nearest_y, nearest_x]
    out_rgb = np.where(solid[..., None], arr, filled)
    rgba = np.dstack([np.clip(out_rgb, 0.0, 255.0), alpha * 255.0])
    image = Image.fromarray(np.rint(rgba).astype(np.uint8), "RGBA")
    info = {
        "t_lo": round(t_lo, 2),
        "t_hi": round(t_hi, 2),
        "ring_p99": round(ring_p99, 2),
        "transparent_ratio": round(float((alpha < 0.5).mean()), 4),
        "soft_ratio": round(float(((alpha > 0.001) & (alpha < 0.999)).mean()), 4),
    }
    return image, info
