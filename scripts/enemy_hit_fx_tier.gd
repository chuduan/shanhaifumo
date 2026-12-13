class_name EnemyHitFxTier
extends Resource
## 受击灵炁特效的**单档配置**（普通 / 重击 / 连击 / 护盾吸收各一份）。
##
## 数值全部走 `data/enemy_hit_fx_settings.tres`，脚本里不写死观感参数。
## 这一层只描述「放多少、放多大、放多久」，不描述颜色（颜色是整套共用的）。

## 灵炁流带条数（0 = 不播）。
@export var ribbon_count: int = 2
## 光丝条数。
@export var filament_count: int = 2
## 光尘粒子数。
@export var dust_amount: int = 16
## 光珠个数。
@export var orb_count: int = 2
## 冲击波个数。
@export var shockwave_count: int = 1
## 整体尺寸倍率。
@export var scale: float = 1.0
## 扩散半径（像素，基准分辨率 1920×1080）。
@export var radius: float = 64.0
## 扩散速度倍率。
@export var speed: float = 1.0
## 整组持续时长（秒）。
@export var lifetime: float = 0.46
## 只播轻微护盾反馈：冷白冲击波 + 少量光尘，不播流带。
@export var shield_only: bool = false
