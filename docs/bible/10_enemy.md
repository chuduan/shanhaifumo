# 敌人

本模块描述**敌人**：敌人种类、属性与行动意图，以及它们在战斗中如何被驱动。
与角色共用的实体约定见 [`02_entities.md`](02_entities.md)，战斗时序见 [`04_combat.md`](04_combat.md)，回合与阶段见 [`01_core_loop.md`](01_core_loop.md)。
敌人设定的**草稿**（`docs/setting/enemies.md`）已删除；敌人的设定与协作规范改用交接单 [`../handoff.md`](../handoff.md)。

## 分工边界

- 本模块管**敌人专属**内容：名单、意图、敌人各自的行为。角色与敌人**共用**的属性、状态与生命周期归 [`02_entities.md`](02_entities.md)。
- 敌人的**具体数值**（生命、伤害、层数等）属于可调数值，按不变量 2 落在 [`03_rules.md`](03_rules.md) 与 `data/`，**不写进敌人自己的文件**。

## 敌人如何被驱动

敌人不是写在脚本里的分支，而是**一个敌人一个文件**的插件式结构：

- **行为引擎 + 基类**在**一个文件**里：[`../../scripts/enemy_behavior.gd`](../../scripts/enemy_behavior.gd) 的全局类 `EnemyBehavior`。它同时提供
  - **声明式**默认行为（`intent_names` 意图循环，不写逻辑就有行为），与
  - **可重写的阶段钩子**（需要特殊行为时）。
- **敌人本体**放在 `enemies/` 目录，一个敌人一个 `.gd`，**文件名即敌人名**。
- **取用**：`EnemyBehavior.load_enemy("<敌人名>")` 取一只**新实例**（状态独立，各自一场战斗一只）；`EnemyBehavior.load_all()` 取全部；`EnemyBehavior.get_enemy_ids()` 列名单。
- **交付方式**：把 `.gd` 放进 `enemies/` 即可生效，**不需要改配置或引擎代码**。面向协作者的完整说明（模板、字段表、硬规则、自检命令）在 [`../handoff.md`](../handoff.md)。
- **自检工具**：`godot --path <工程> --headless --script res://tools/list_enemies.gd` 会列出识别到的敌人并跑 4 个回合；回归测试是 `tests/enemy_library_smoke.gd`。

### 敌人的钩子与回合阶段

钩子严格对应 [`01_core_loop.md`](01_core_loop.md) 里固定的敌人回合阶段（效果只能挂在阶段上）：

| 钩子 | 对应阶段 |
|---|---|
| `on_combat_start()` | 战斗开始（进场，[`04_combat.md`](04_combat.md)） |
| `on_enemy_turn_start(turn_index)` | 敌人回合的**回合开始阶段**（确定/刷新意图） |
| `on_enemy_act() -> String` | 敌人回合的**敌人行动阶段** |
| `on_enemy_turn_end(turn_index)` | 敌人回合的**回合结束阶段**（清理临时状态） |

## 敌人名单

**尚未制作**任何正式敌人；`enemies/` 里只有一只示例 `example.gd`（示例山魈，意图循环 `attack → attack → defend`），用来演示交付格式，做完正式敌人后可以删掉。

## 待定

- **敌人名单、属性与数值**：现在一只正式敌人都没有；数值落 [`03_rules.md`](03_rules.md) 与 `data/`。
- **意图的种类与预告方式**：`intent_names` 现在**由作者自定**（只是种类名），落地后由工程侧统一收口成固定词表；「意图名 → 具体效果」的映射与数值也归 `data/`。
- **敌人怎么上场**：战斗场景已能摆放**多个敌人占位**（`InGame.set_enemies()`，排布见 [`05_ui_hud.md`](05_ui_hud.md) 的「战斗场景约定」），但**还没接敌人本体**（`EnemyBehavior` 的意图与行动）；一关里谁出现在哪个阶段也没定（见 [`12_levels.md`](12_levels.md)）。
- **多敌人**：排布算法已就绪（并排 + 前后错位 + 数量多时自动缩小），但**敌人个体之间还没有任何交互逻辑**（选目标、群体效果等）。
- **提议**：本模块只管敌人专属内容，共用部分归 [`02_entities.md`](02_entities.md)（骨架，内容待写）；填充前先确认这条边界。
