extends CanvasLayer

## 帧数显示 + 画面设置的启动应用（决策 #228）。
## 常驻 autoload：读 `user://video_settings.cfg`，在指定角落显示 FPS。

const POSITION_LABELS := ["无", "左上角", "右上角", "左下角", "右下角"]
const FPS_CAP_OPTIONS := [30, 60, 120, 500, 0]

var _label: Label
var _position_index: int = 0


func _ready() -> void:
	layer = 100
	_label = Label.new()
	_label.name = "FpsLabel"
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.add_theme_font_size_override("font_size", 22)
	_label.add_theme_color_override("font_color", Color(0.929412, 0.901961, 0.839216, 1))
	_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_label.add_theme_constant_override("outline_size", 4)
	_label.visible = false
	add_child(_label)
	reload()


## 从配置重新应用帧数上限与显示位置。
func reload() -> void:
	var fps_index := 1
	var store := get_node_or_null("/root/SaveManager")
	if store != null:
		var config: ConfigFile = store.load_settings()
		_position_index = int(config.get_value(store.SECTION_VIDEO, "fps_position", 0))
		fps_index = int(config.get_value(store.SECTION_VIDEO, "fps_cap", 1))
	Engine.max_fps = FPS_CAP_OPTIONS[clampi(fps_index, 0, FPS_CAP_OPTIONS.size() - 1)]
	_label.visible = _position_index > 0
	_refresh_position()


func _refresh_position() -> void:
	var screen := get_viewport().get_visible_rect().size
	var margin := 12.0
	var label_size := Vector2(150, 30)
	var pos := Vector2.ZERO
	match _position_index:
		1:
			pos = Vector2(margin, margin)
		2:
			pos = Vector2(screen.x - label_size.x - margin, margin)
		3:
			pos = Vector2(margin, screen.y - label_size.y - margin)
		_:
			pos = Vector2(screen.x - label_size.x - margin, screen.y - label_size.y - margin)
	_label.position = pos
	_label.size = label_size
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if _position_index % 2 == 0 \
		else HORIZONTAL_ALIGNMENT_LEFT


func _process(_delta: float) -> void:
	if not _label.visible:
		return
	_label.text = "FPS %d" % Engine.get_frames_per_second()