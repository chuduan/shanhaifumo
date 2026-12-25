extends Resource
class_name DevConsoleSettings

## 开发者控制台的观感与文案配置；只影响 UI，不参与战斗规则。

@export var dim_color: Color = Color(0.02, 0.025, 0.03, 0.72)
@export var window_size: Vector2 = Vector2(860, 520)
@export var window_bg_color: Color = Color(0.08, 0.075, 0.07, 0.98)
@export var window_border_color: Color = Color(0.78, 0.63, 0.38, 1.0)
@export var window_border_width: int = 2
@export var window_corner_radius: int = 14
@export var inner_bg_color: Color = Color(0.125, 0.115, 0.105, 0.96)
@export var inner_border_color: Color = Color(0.3, 0.26, 0.2, 1.0)
@export var inner_corner_radius: int = 10
@export var content_margin: int = 26
@export var section_gap: int = 16
@export var kicker_text: String = "DEV CONSOLE · 山海调试台"
@export var title_text: String = "开发者控制台"
@export var subtitle_text: String = "仅影响当前战斗；指令会立即生效"
@export var command_section_text: String = "快捷指令"
@export var command_title: String = "秒杀敌人"
@export var command_description: String = "对当前所有存活敌人造成 999 点伤害，直接结束这场战斗。"
@export var unlock_command_title: String = "解锁秘技"
@export var unlock_command_description: String = "让当前选中秘技在本场战斗内满足解封条件；不补能量、不重置冷却。"
@export var info_section_text: String = "战斗摘要"
@export var log_section_text: String = "最近日志"
@export var hint_text: String = "` / ~ 开关控制台"
@export var close_text: String = "关闭"
@export var empty_battle_text: String = "尚未开始战斗。"
@export var round_format: String = "第 %d 回合"
@export var enemy_format: String = "存活敌人  %d / %d"
@export var energy_format: String = "%s  %d"
@export var awakening_format: String = "觉醒  %d%%"
@export var pollution_format: String = "污染  %d / %d"
@export var title_font_size: int = 32
@export var kicker_font_size: int = 12
@export var subtitle_font_size: int = 14
@export var section_font_size: int = 18
@export var body_font_size: int = 16
@export var log_font_size: int = 14
@export var command_font_size: int = 26
@export var close_font_size: int = 18
@export var title_color: Color = Color(0.95, 0.88, 0.72, 1.0)
@export var accent_color: Color = Color(0.82, 0.64, 0.34, 1.0)
@export var text_color: Color = Color(0.86, 0.82, 0.74, 1.0)
@export var muted_color: Color = Color(0.56, 0.52, 0.45, 1.0)
@export var command_text_color: Color = Color(0.22, 0.16, 0.1, 1.0)
@export var command_button_texture: Texture2D
@export var close_button_texture: Texture2D
@export var command_button_size: Vector2 = Vector2(300, 82)
@export var close_button_size: Vector2 = Vector2(92, 34)
@export var max_log_lines: int = 7
