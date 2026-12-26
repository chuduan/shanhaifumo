class_name EndingSettings
extends Resource

## 终章结局演出（决策 #326）的全部可调配置：片头 / 五幕文案与背景 / 字幕外观与节奏。
##
## 数据在 `data/ending_settings.tres`；由 `EndingCinematic` 读取。
## 旁白 id 约定：`ending_title`、`ending_prologue`、`ending_<幕号>_heading`、`ending_<幕号>_<行号>`（幕号 / 行号从 1 起），
## 全部登记在 `AudioManager.NARRATION`。

@export_group("片头（单独题头，不算五幕）")
## 题头大标题（原文第一行）。
@export var title_text: String = ""
## 引子（原文括号里那段，字幕显示）。
@export_multiline var prologue_text: String = ""
## 题头背景（复用结尾 1 的图）。
@export var title_image: Texture2D
## 题头旁白 id。
@export var title_narration_id: String = "ending_title"
## 引子旁白 id。
@export var prologue_narration_id: String = "ending_prologue"

@export_group("五幕")
## 五幕正文：前四幕有背景图，第五幕 `image = null` → 黑屏。
@export var acts: Array[EndingActDefinition] = []

@export_group("结束")
## 最后一幕播完、停在黑屏时「继续」按钮文字。
@export var continue_text: String = "继续"
## 「继续」按钮上方的提示语。
@export var continue_hint_text: String = "点击继续"

@export_group("字幕外观（底部字幕条）")
@export var subtitle_font_size: int = 32
@export var subtitle_color: Color = Color(0.96, 0.93, 0.85, 1.0)
@export var subtitle_heading_color: Color = Color(0.96, 0.84, 0.58, 1.0)
@export var subtitle_outline_color: Color = Color(0.0, 0.0, 0.0, 0.86)
@export var subtitle_outline_size: int = 6
@export var subtitle_line_spacing: int = 12
## 字幕条底色与高度（从屏幕底边往上量）。
@export var subtitle_band_color: Color = Color(0.02, 0.016, 0.012, 0.74)
@export var subtitle_band_height: float = 250.0
## 字幕左右留白。
@export var subtitle_side_margin: float = 120.0

@export_group("题头与幕名文字")
@export var title_font_size: int = 64
@export var title_color: Color = Color(0.97, 0.92, 0.80, 1.0)
@export var title_outline_color: Color = Color(0.0, 0.0, 0.0, 0.80)
@export var title_outline_size: int = 8
@export var heading_font_size: int = 38
@export var heading_color: Color = Color(0.95, 0.82, 0.55, 1.0)
@export var heading_outline_color: Color = Color(0.0, 0.0, 0.0, 0.82)
@export var heading_outline_size: int = 5
## 幕名距离屏幕上沿的距离。
@export var heading_top_margin: float = 44.0

@export_group("节奏")
## 每一条字幕旁白结束后的停顿（秒）。
@export var step_gap_seconds: float = 0.35
## 没有配音（或音频缺失）时，按字数估算的每字秒数。
@export var fallback_seconds_per_char: float = 0.16
## 任意一步的最小停留时间（秒）。
@export var min_step_seconds: float = 1.0
## 题头开始朗读前额外停留（秒），让标题先被看见。
@export var title_lead_in_seconds: float = 1.2


## 第 `act_index`（0 起）幕的幕名旁白 id。
func heading_narration_id(act_index: int) -> String:
	return "ending_%d_heading" % (act_index + 1)


## 第 `act_index`（0 起）幕第 `line_index`（0 起）行的旁白 id。
func line_narration_id(act_index: int, line_index: int) -> String:
	return "ending_%d_%d" % [act_index + 1, line_index + 1]
