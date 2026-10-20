extends SceneTree

## 画布局面工具：把指定场景按 **1:1 设计分辨率**渲染出来并截图，用于核对静态布局。
##
## 运行（**必须开窗口**，headless 下截不到画面）：
##   godot --path <工程目录> --script res://tools/scene_preview.gd
##
## 默认截 `scenes/InGame.tscn`（战斗场景），输出到 `user://scene_preview.png`（运行时打印绝对路径）。
## 换场景：把下面的 `SCENE_PATH` 改成别的 `.tscn`。
##
## 为什么不动窗口尺寸：画布固定 1920×1080（`stretch/mode="canvas_items"`，见 05_ui_hud.md）。
## 缩小窗口会把整块画布按比例缩一遍，截出来的图就不是 1:1 了——所以这里只按内容裁图。
##
## 只做显示，不参与游戏运行；不需要时删掉整个 tools/ 目录即可。

const SCENE_PATH := "res://scenes/InGame.tscn"
const OUTPUT_PATH := "user://scene_preview.png"


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.title = "scene preview"
	change_scene_to_file(SCENE_PATH)
	await process_frame
	await process_frame
	# 让动画 / 布局在截图前跑完两帧
	await RenderingServer.frame_post_draw

	var viewport_size: Vector2i = root.get_visible_rect().size
	var image := root.get_texture().get_image().get_region(Rect2i(Vector2i.ZERO, viewport_size))
	var path := ProjectSettings.globalize_path(OUTPUT_PATH)
	var error := image.save_png(OUTPUT_PATH)
	if error != OK:
		push_error("截图保存失败（错误码 %d）：%s" % [error, path])
	else:
		print("%s 预览已保存：%s（%d×%d）" % [SCENE_PATH, path,
			image.get_width(), image.get_height()])
	quit()
