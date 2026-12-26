# EVIDENCE — 山海伏魔录数值调整程序

> 标记：✅ 可用命令确认　👁 只能看图　🤷 需先探测

## A. 数值存在哪里、是什么格式

| # | 事实 / 约定 / 歧义 / 边界 | 标记 | 来源 |
|---|---|---|---|
| A1 | 卡牌 138 份 `data/cards/*.tres`（`CardDefinition`），数值在 `effects` 数组引用的效果子资源里（`CardEffectDefinition`）：`amount` `amount2` `inject_bonus` `inject_bonus2` `inject_threshold` `hit_count` `inject_hits_per_point` `duration_turns`（全部 int） | ✅ | `ls data/cards/*.tres \| wc -l`；读 `scripts/card_effect_definition.gd` 139–168 行 |
| A2 | 网瘾卡用子类脚本 `scripts/wangyin_card_definition.gd`，多一个 `battery_cost`（耗电）数值行；卡牌本体还有 `role_action_values`（`PackedInt32Array`） | ✅ | `data/cards/wangyin_babi_q.tres` 29 行；`scripts/card_definition.gd` 101 行 |
| A3 | 卡面文案（`description` / `description_short` / `_yang` / `_yin` / `_both`）是人手写的，数字嵌在文字里（如「造成5点伤害」） | ✅ | `data/cards/qi_spirit_wind_blade.tres` 23 行 |
| A4 | 敌人 31 份 `data/enemies/*.tres`（`EnemyCombatDefinition`）：`max_health` 等 11 个 int + 2 个 `PackedInt32Array`；每个行动是 `EnemyCombatAction` 子资源，约 30 个数值字段 | ✅ | `ls data/enemies/*.tres \| wc -l`；读两个脚本 |
| A5 | 敌人中文名不在 `.tres` 里，在工程根 `enemies/<enemy_id>.gd` 的 `display_name = "…"` | ✅ | grep「长右」→ `enemies/changyou.gd:7` |
| A6 | 枚举型整数不是数值：`kind` `mode` `damage_source` `energy_mode` `energy_pool`（typed enum）、`intent_type` `shield_expiry`（`@export_enum`）、`wind_pressure_to`（普通 int 但语义是档位 0/1/2/-1）、`tier` `condition_kind` `target*` `polarity` `element` | ✅ | 读脚本；`wind_pressure_to` 见 `enemy_combat_action.gd` 71 行 |
| A7 | 秘技 `data/ultimates/*.tres`（`UltimateDefinition`）：`ultimate_cooldown_rounds` `ultimate_temporary_energy_multiplier` + `ultimate_effects`（与卡牌同一套效果字段）；解锁条件是共享的 `data/ultimate_conditions/*.tres`（6 份，`required_value`） | ✅ | 读 `yinian_luocha.tres` `yunliu_jueqi.tres` `ultimate_condition_definition.gd` |
| A8 | 状态词条 `data/status_catalog.tres` **数值行为 0**（`StatusDefinition` 只有字符串 / 布尔字段）；状态相关数字全在 `data/combat_rules.tres`（`CombatRules`，30+ 项 int/float/PackedInt32Array，脚本用 `@export_group` 分组、`@export_range` 给了范围） | ✅ | `grep -cE "^[a-z_]+ = -?[0-9.]+$" data/status_catalog.tres` → 0；`cat data/combat_rules.tres` |
| A9 | `.tres` 文件头有十余种变体（有无 `uid=` / `script_class=` / 不同 `load_steps`），因此**不能整文件重新序列化**，只能逐行保留、仅替换改动行 | ✅ | `head -1 data/{cards,enemies}/*.tres \| uniq -c` |
| A10 | 缺省值不写进文件（如 `kind = 0`、`amount = 0` 省略）；要改这类值必须在对应小节末尾**插入**一行，`load_steps` 只与资源条数有关，不受影响 | ✅ | `qi_spirit_wind_blade.tres`（`Effect_damage` 没有 `kind` 行）vs `yinian_luocha.tres` |
| A11 | 子资源与数组的对应关系：`effects = Array[ExtResource("2_effect")]([SubResource("Effect_damage"), …])` 按顺序引用；子资源脚本由 `script = ExtResource("…")` 经 `[ext_resource … path=…]` 解析 | ✅ | 同上 |
| A12 | 运行期直接 `load()` 这些 `.tres`，重启游戏即读新值；导出的 exe 把数据打进 pck，外部改动不生效 | ✅（约定） | `AGENTS.md` 不变量 2；Godot 资源机制 |

## B. 工具运行环境

| # | 事实 | 标记 | 来源 |
|---|---|---|---|
| B1 | 目标目录 `D:\Program Files (x86)\godot\山海伏魔录_素材原件\数值调整` 已存在且为空 | ✅ | `ls` |
| B2 | 本机 Python 3.13.9、tkinter 8.6、`pythonw.exe` 可用；Pillow `ImageGrab` 可截图 | ✅ | `python -c "import tkinter"`；`where pythonw` |
| B3 | 路径含空格与中文（`Program Files (x86)`、`数值调整`）→ 批处理必须加引号、`chcp 65001` | ✅ | 路径本身 |
| B4 | scipy / numpy 可用，但工具**不依赖**它们（只用标准库），换机器也能跑 | 约定 | 设计决定 |

## C. 已由主人确认的决定

| # | 决定 |
|---|---|
| C1 | 形式：**Python 桌面程序**（tkinter），双击 `数值调整.bat` 启动 |
| C2 | 卡面文案：程序提供**文案编辑框**；改数值时把该卡文案标黄提醒，由人手动同步 |
| C3 | 范围：卡牌 + 敌人 + **秘技数值** + **状态数值**（后者实际落在 `combat_rules.tres`，见 A8） |

## D. 仍需在实现中探测的边界

| # | 事项 | 标记 |
|---|---|---|
| D1 | 是否存在效果 / 行动以外的子资源脚本（如一念的 `divine_evolution`），字段扫描要能按脚本路径套用 | 🤷 实现时用全量解析统计 |
| D2 | `wangyin_card_definition.gd` 的 `extends` 写法（类名还是路径），决定父类字段合并方式 | 🤷 实现时读文件 |
| D3 | 全部目标 `.tres` 的精确数量（回环测试的期望值） | 🤷 实现时统计 |
