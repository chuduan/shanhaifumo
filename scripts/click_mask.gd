extends RefCounted
class_name ClickMask

## 由贴图 alpha 生成 `TextureButton` 的命中掩码，让悬停与点击只落在**可见图形**上。
##
## 为什么需要：不给掩码时 `TextureButton` 拿**整个矩形画布**当命中区，而贴图里常有空白区——
## 鱼身只占画布约六成（阴鱼矩形内有 18189 px 是透明死区）、圆形按钮是画在正方形里的
## （四角也是死区）、闭卷时两条鱼的矩形还会互相重叠抢悬停。鼠标落在这些空白处也会变色或可点，
## 与「关键交互的可点击区域应与视觉位置一致」这条 UI 原则冲突（见 05_ui_hud.md）。
##
## 阈值 0.5 取在抗锯齿边缘的中点，与肉眼看到的边界一致：比它小的算画布外。
## 一张贴图只需要一个掩码；多态贴图只按**普通态**生成即可（前提是三态 alpha 一致，见 11_assets.md）。
##
## `target_size` 非零时先把贴图缩放到该尺寸再取样，让掩码尺寸**恒等于将要显示它的控件尺寸**。
## 这样掩码与控件矩形一一对应，**不必依赖引擎在「贴图画布 ≠ 控件尺寸」时如何换算采样点**：
## 角色自带的奥义图案画布常常和按钮尺寸不同（例如贴图 100×100、按钮 112×112），
## 靠这一步把命中区钉死在与视觉一致的位置。
static func from_texture(texture: Texture2D, target_size: Vector2 = Vector2.ZERO) -> BitMap:
	if texture == null:
		return null
	var image := texture.get_image()
	if target_size.x >= 1.0 and target_size.y >= 1.0:
		var width := int(round(target_size.x))
		var height := int(round(target_size.y))
		if image.get_width() != width or image.get_height() != height:
			# 复制一份再缩，避免改动贴图自带的图像
			var scaled := Image.new()
			scaled.copy_from(image)
			scaled.resize(width, height, Image.INTERPOLATE_NEAREST)
			image = scaled
	var mask := BitMap.new()
	mask.create_from_image_alpha(image, 0.5)
	return mask
