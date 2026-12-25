extends Resource
class_name IdleMotionSettings

## 角色与敌人的待机动态配置（纯显示）：
## 按档位名（`profiles` 字典的键）查参数，由 `StandingSprite.setup_idle()` 应用。
##
## 为什么用顶点 shader 而不是改节点 position：
## - 节点变换一旦被待机动画占用，受击反馈（震动/后仰/压缩）与玩家出牌平移都会互相打架；
## - 血条 / 名称 / 状态图标 / 意图框都是角色节点的子节点，节点一抖 UI 就跟着抖。
## 放在顶点阶段只变形**图片本身**，节点变换与子节点完全不变，UI 纹丝不动。

## 总开关：关掉后所有单位退回静态贴图。
@export var enabled: bool = true

## 档位名 → IdleMotionProfile。缺省档位名见 `DEFAULT_PROFILE_NAME`。
@export var profiles: Dictionary = {}

## 找不到指定档位时退回的档位名。
const DEFAULT_PROFILE_NAME := "humanoid"


func get_profile(profile_name: String) -> IdleMotionProfile:
	var candidate: Variant = profiles.get(profile_name)
	if candidate is IdleMotionProfile:
		return candidate as IdleMotionProfile
	if profile_name != DEFAULT_PROFILE_NAME:
		candidate = profiles.get(DEFAULT_PROFILE_NAME)
		if candidate is IdleMotionProfile:
			return candidate as IdleMotionProfile
	return null
