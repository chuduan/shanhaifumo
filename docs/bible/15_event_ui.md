# 奇遇流程与弹窗

本模块规定非战斗奇遇在局内的配置、呈现和阶段完成方式。具体事件内容与效果归 `docs/setting/events/<event_id>.md` 及相应规则 / 数据资源；奇遇不进入 [`04_combat.md`](04_combat.md) 的战斗流程。

## 阶段与数据

- 奇遇作为关卡阶段单独配置，不伪装成敌人遭遇。`LevelButtonDefinition.events` 中的 `LevelEventDefinition` 以 `stage_number` 指定阶段，并引用 `EventDefinition`。
- `EventDefinition` 保存事件 ID、名称、叙事文本、分支选择图与效果选择图，以及 `EventBranchDefinition` 列表。分支保存结果文本、该分支结果图与 `EventOptionDefinition` 列表；选项保存 ID、名称、说明与可选污染代价。
- `GameSession` 记录已完成的奇遇阶段。完成当前阶段后，局内流程启动下一已配置阶段；若下一阶段不存在，显示未配置提示并停留，不推测敌人或结束关卡。

## 弹窗步骤

复用 `EventPopup.tscn`，在局内以覆盖层呈现；底层交互被遮罩阻断。弹窗由以下三个顺序步骤组成：

1. **分支选择**：显示事件插画与叙事文本，选择一个分支。
2. **效果选择**：显示该分支的可选效果；确认前可返回分支选择。若选项污染代价会使污染值达到或超过上限，禁用该选项并说明原因。
3. **结果确认**：显示所选分支的结果文本、选项说明和独立结果插画；玩家点击「继续」才完成奇遇阶段并推进。

每一步都必须保留独立插画资源位：事件定义分别提供分支选择图和效果选择图，每个分支提供自己的结果图。没有图片时显示占位框，不应阻断流程。奇遇弹窗遵守 [`05_ui_hud.md`](05_ui_hud.md) 的 1920×1080 设计空间与水墨调性；布局、颜色、字体尺寸、占位文案和按钮贴图由 `data/event_popup_settings.tres` 配置。

## 运行时效果边界

- 结果确认时由 `GameSession` 结算即时效果、登记本局效果或保存下一战效果；下一战效果仅在对应遭遇成功启动后消费。鹿蜀力量从下一场战斗开始生效，并跨战斗保留到本关结束；荆棘、跳过首回合、污染护佑与首轮攻击翻倍只作用于下一场战斗，灼烧持续本局。
- 效果尚未接入时，结果页必须明确显示 `EventPopupSettings.preview_notice_text` 所表达的「奇遇效果尚未接入战斗」，不得让玩家误以为效果已生效。
- 新事件沿用同一弹窗与资源结构；具体效果若要改变污染、状态或后续战斗，须另行按 [`02_entities.md`](02_entities.md)、[`03_rules.md`](03_rules.md) 和 `data/` 约定实现，并添加对应规则测试。

## 图片资源位置

- 通用奇遇 UI 素材放在 `assets/textures/events/common/`。
- 事件专属插画放在 `assets/textures/events/<event_id>/`。鹿蜀预留 `branch_selection.png`、`effect_selection.png`、`release_result.png`、`consume_result.png`；资源缺失时由占位框显示。
- 逐项清单、配置引用与替换流程见 [`11_assets.md`](11_assets.md)；目录职责见 [`07_file_layout.md`](07_file_layout.md)。

## 当前接入

山经关卡号 `1` 阶段 `4` 配置鹿蜀奇遇。长右、猾褢、蛊雕战斗胜利后进入鹿蜀弹窗；结果确认时结算污染并保存所选效果。阶段 `5` 尚未配置时显示缺失提示并停留在局内，待触发的下一战效果不会被消费。力量在下一场战斗开始时生效，并跨战斗保留到本关结束；其他下一战效果只在一场战斗中生效。具体事件规则见 [`03_rules.md`](03_rules.md)，原始事件设计见 [`../setting/events/lushu.md`](../setting/events/lushu.md)。
