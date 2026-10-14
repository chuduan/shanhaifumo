# 角色（玩家可玩角色）

本模块描述**玩家可玩角色**：角色名单、各自的**出牌机制**、起始牌组，以及角色选择界面需要展示的信息。
核心循环见 [`01_core_loop.md`](01_core_loop.md)，牌与牌堆见 [`09_cards.md`](09_cards.md)，角色选择界面在局外流程中的位置见 [`13_outer_flow.md`](13_outer_flow.md)。
角色设定的**草稿**（手写、供 AI 读取的需求输入）在 [`../setting/roles.md`](../setting/roles.md)；本文件是它的权威定义方。

## 分工边界

- 本模块管**玩家可玩角色**的专属内容：名单、出牌机制、起始牌组、选择界面所需信息。
- 角色与敌人共用的实体约定归 [`02_entities.md`](02_entities.md)；敌人归 [`10_enemy.md`](10_enemy.md)。
- 出牌机制**归角色自身定义**，不要用分支塞进公共流程。
- 角色贴图目录 `assets/textures/roles/` 放角色剪影、海报、奥义图案与**局内形象**（见 [`11_assets.md`](11_assets.md)）；命名以 `role_id` 为前缀（如 `yunlan_cut.png`）。

## 角色定义字段

角色选择界面已经从配置里读取角色，**增加角色只需往 `data/role_select_settings.tres` 的 `roles` 数组里加条目**，不必改脚本。每个条目是一个 `RoleDefinition`：

| 字段 | 含义 | 云岚的值 | 占位角色的值 |
|---|---|---|---|
| `role_id` | 角色标识，同时用作引用键与贴图前缀；蛇形小写 | `yunlan` | `role_1` … `role_3` |
| `display_name` | 角色名（界面上的「名字」） | 云岚 | 空 |
| `pollution_max_text` | 污染值**上限**的显示文案（描述面板顶部一行里、污染值图标旁的数字）。用字符串是为了允许留空；当前值由局内规则维护，不在这里 | `100` | 空 |
| `draw_count` | **抽牌数**：抽牌阶段会一直抽牌直到手牌数量等于它（见 [`01_core_loop.md`](01_core_loop.md)）。**0 表示尚未设置** | `4` | `0` |
| `intro_text` | 简介 | 气功师 | 空 |
| `ability_text` | 能力 | 能量灌注：能将能量注入卡牌引发特殊效果 | 空 |
| `poster_texture` | 角色海报，选中时作整屏背景；留空则用 `RoleSelectSettings.poster_fallback_texture` 兜底 | `yunlan_poster.png` | 空（回落兜底） |
| `silhouette_texture` | 角色剪影，显示在下方方框里 | `yunlan_cut.png` | 空（方框内为空） |
| `ingame_texture` | 角色在**局内界面**的形象（屏幕左侧那一个） | `yunlan_ingame.png` | 空（局内角色区留空） |
| `ultimate_texture` | 奥义按钮上的图案；留空则用圆形底衬 | `yunlan_ultimate.png` | 空（回落圆形底衬） |

## 角色名单

| 位次 | `role_id` | 角色 | 状态 |
|---|---|---|---|
| 1 | `yunlan` | 云岚 | **已接入界面**：文案与海报 / 剪影 / 奥义图案齐备；出牌机制、起始牌组、奥义效果仍待定 |
| 2–4 | `role_1` … `role_3` | —— | 占位：`RoleDefinition.is_placeholder()` 为真，文案全空、三个贴图全为 null，界面上看不到内容（预期状态，不是显示故障） |

- 云岚的设定草案在 [`../setting/roles.md`](../setting/roles.md)（**需求输入**，权威定义以本表与 `data/role_select_settings.tres` 为准）。
- 云岚的海报文件目前内容与占位底图相同（纯色），换正式美术只需替换 `yunlan_poster.png`，不用改配置。
- **切换是循环的**：首尾相接，所以第 1 位的「上一个」是最后一个；两个切换箭头永远可用，不做禁用态。
- **界面呈现**（布局、方框淡化、奥义明暗变化等）见 [`05_ui_hud.md`](05_ui_hud.md) 的「角色选择界面约定」。

## 待定

- 云岚的**出牌机制**、**起始牌组**与**奥义效果**（草案里奥义仍写「待定」）。
- 角色名单与人数：第 2–4 位仍是占位，正式名单未定。
- 每个角色的**起始牌组**见 [`09_cards.md`](09_cards.md)。
- 角色贴图里 `yunlan_energy.png`（与奥义图案不同的另一个螺旋）**目前没有对应界面位置**：看起来是「能量灌注」的能力图标；要用它得先定下界面元素（见 [`05_ui_hud.md`](05_ui_hud.md)）。`yunlan_ingame.png` 已作为**局内形象**接入（`ingame_texture`）。
- 角色选择界面尚未实现的入口（卡组编辑、奥义、开始战斗的目标场景）见 [`05_ui_hud.md`](05_ui_hud.md) 的「尚未实现的 UI」。
