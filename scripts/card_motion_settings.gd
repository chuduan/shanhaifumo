extends Resource
class_name CardMotionSettings

## 局内卡牌飞行与角色平移的观感参数；只影响显示，不改战斗数值。

@export var enabled: bool = true
@export var draw_duration: float = 0.20
@export var draw_stagger: float = 0.06
@export var discard_duration: float = 0.18
@export var discard_stagger: float = 0.035
@export var hand_reflow_duration: float = 0.12
@export var player_hit_amplitude: float = 14.0
@export var player_play_amplitude: float = 10.0
@export var player_motion_duration: float = 0.18
