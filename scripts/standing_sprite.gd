extends TextureRect
class_name StandingSprite

## 一个**站在地面上**的战斗单位贴图：按比例缩进落位框，**底边对齐脚底线**、横向居中。
## 角色与敌人共用它，保证「脚底贴地」（见 05_ui_hud.md 的「战斗场景约定」）。
##
## 为什么不用 `STRETCH_KEEP_ASPECT_CENTERED`：那是把贴图**居中**放进落位框，
## 脚底位置取决于画布内部的留白——换一张立绘就会"飘"起来。这里按贴图比例算出
## 显示尺寸，再把底边压到 `foot_center.y` 上，所以任何画布都能正确贴地。
##
## 它**只管画**：不持有战斗数值、不吃鼠标。
## 待机动态（呼吸 / 漂浮 / 轻微摆动）也在这里，由 `setup_idle()` 按档位开启，
## 实现在 shader 顶点阶段，只变形图片、不动节点变换与子节点 UI。

const SPRITE_SHADER_PATH := "res://assets/shaders/enemy_hit_flash.gdshader"
const DEFAULT_IDLE_SETTINGS_PATH := "res://data/idle_motion_settings.tres"

## 脚底中心点（设计空间 1920×1080 的绝对坐标）。
var foot_center: Vector2 = Vector2.ZERO
## 落位框最大尺寸：贴图按比例缩到不超过它。
var max_size: Vector2 = Vector2.ZERO

## 待机动态档位名（取值见 data/idle_motion_settings.tres 的 profiles）。
var idle_profile: String = "humanoid"
## 待机动态配置；为空时用 data/idle_motion_settings.tres。
var idle_settings: IdleMotionSettings
var _idle_material: ShaderMaterial


func _ready() -> void:
	# 纯显示：让点击穿透到以后的 HUD，也免得盖住人物时抢鼠标
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	# 显示尺寸已经是按贴图比例算出来的，所以直接拉伸不会变形
	stretch_mode = TextureRect.STRETCH_SCALE
	# 待机动态默认不启用：只有显式调用 setup_idle() 的单位（目前是怪物）才会挂上。
	if idle_settings == null:
		idle_settings = load(DEFAULT_IDLE_SETTINGS_PATH) as IdleMotionSettings
	apply_layout()


## 设置待机动态档位。`settings` 为空时沿用已有配置（默认读 data/idle_motion_settings.tres）。
## 传入的档位不存在时退回默认档位；`enabled = false` 时退回静态贴图。
func setup_idle(profile_name: String, settings: IdleMotionSettings = null) -> void:
	if settings != null:
		idle_settings = settings
	elif idle_settings == null:
		idle_settings = load(DEFAULT_IDLE_SETTINGS_PATH) as IdleMotionSettings
	idle_profile = profile_name
	_apply_idle_material()
	_sync_idle_uniforms()


func _apply_idle_material() -> void:
	if idle_settings == null:
		return
	var profile := idle_settings.get_profile(idle_profile)
	if not idle_settings.enabled or profile == null:
		if _idle_material != null:
			_idle_material.set_shader_parameter("idle_enabled", 0.0)
		return
	if _idle_material == null:
		var existing := material as ShaderMaterial
		if existing != null and existing.shader != null \
				and existing.shader.resource_path == SPRITE_SHADER_PATH:
			_idle_material = existing
		else:
			var shader := load(SPRITE_SHADER_PATH) as Shader
			if shader == null:
				push_warning("战斗单位 shader 缺失：%s" % SPRITE_SHADER_PATH)
				return
			var created := ShaderMaterial.new()
			created.shader = shader
			material = created
			_idle_material = created
	# 每个单位随机相位（0~一个循环周期内），避免同屏所有单位整齐划一地一起呼吸；
	# 周期本身相同，所以单个单位和同屏多只怪都能无缝循环。
	var loop_period := maxf(profile.loop_period, 0.01)
	var phase := fposmod(float(get_instance_id() % 9973) * 0.6180339887, 1.0) * loop_period
	_idle_material.set_shader_parameter("idle_enabled", 1.0)
	_idle_material.set_shader_parameter("idle_phase", phase)
	_idle_material.set_shader_parameter("idle_loop_period", loop_period)
	_idle_material.set_shader_parameter("idle_bob_cycles", maxi(profile.bob_cycles, 1))
	_idle_material.set_shader_parameter("idle_breath_cycles", maxi(profile.breath_cycles, 1))
	_idle_material.set_shader_parameter("idle_sway_cycles", maxi(profile.sway_cycles, 1))
	_idle_material.set_shader_parameter("idle_bob_amplitude", profile.bob_amplitude)
	_idle_material.set_shader_parameter("idle_breath_amount", profile.breath_amount)
	_idle_material.set_shader_parameter("idle_sway_amount", profile.sway_amount)


## 把当前显示尺寸同步给 shader（呼吸以底边为轴、摆动按高度比例算）。
func _sync_idle_uniforms() -> void:
	if _idle_material != null:
		_idle_material.set_shader_parameter("idle_sprite_size", size)


## 换贴图并重新贴地。传 null 时贴图清空、显示尺寸归零。
func set_sprite(texture: Texture2D) -> void:
	self.texture = texture
	apply_layout()


## 按当前贴图与落位参数重新摆放。
func apply_layout() -> void:
	var shown := displayed_size()
	size = shown
	position = (foot_center - Vector2(shown.x / 2.0, shown.y)).round()
	_sync_idle_uniforms()


## 贴图按比例缩进 `max_size` 后的显示尺寸。没有贴图（或落位框未配置）时返回零尺寸。
func displayed_size() -> Vector2:
	if texture == null:
		return Vector2.ZERO
	var texture_size := texture.get_size()
	if texture_size.x <= 0.0 or texture_size.y <= 0.0:
		return Vector2.ZERO
	if max_size.x <= 0.0 or max_size.y <= 0.0:
		return texture_size.round()
	var factor := minf(max_size.x / texture_size.x, max_size.y / texture_size.y)
	return (texture_size * factor).round()
