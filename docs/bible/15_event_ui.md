# 奇遇流程与弹窗

本模块规定非战斗奇遇在局内的配置、呈现和阶段完成方式。具体事件内容与效果归 `docs/setting/events/<event_id>.md` 及相应规则 / 数据资源；奇遇不进入 [`04_combat.md`](04_combat.md) 的战斗流程。

## 阶段与数据

- 奇遇作为关卡阶段单独配置，不伪装成敌人遭遇。`LevelButtonDefinition.events` 中的 `LevelEventDefinition` 以 `stage_number` 指定阶段，并引用 `EventDefinition`。
- `EventDefinition` 保存事件 ID、名称、叙事文本、**整场共用的全屏底图**（`background_texture`）与 `EventBranchDefinition` 列表。分支保存结果文本、可选的结果图与 `EventOptionDefinition` 列表；选项保存 ID、名称、说明与可选污染代价。
- 底图取图顺序：`EventDefinition.background_texture`（三个步骤共用同一张）→ 该步骤原有的独立插画（`branch_selection_texture` / `effect_selection_texture` / 分支 `result_texture`，保留为回退）→ **宣纸兜底**（决策 #254）：一张都取不到时切「宣纸模式」——铺 `EventPopupSettings.panel_color` 浅纸底、关掉底部压暗渐变、文字换深墨色、卡片换浅纸卡面加墨色描边，**不显示「图片待补」一类的占位文字**。
  绝不能退回近乎纯黑的底：黑底 + 浅色文字 + 半透明深色卡片，玩家会以为「奇遇根本没有界面」。
- 缺底图不等于可以缺内容：`tests/event_popup_all_smoke.gd` 逐个关卡断言标题非空、卡片数等于分支数、内容栈落在视口内，并断言**缺图时兜底必须是浅色**（`fill.color.get_luminance() > 0.5`）。
- `GameSession` 记录已完成的奇遇阶段。完成当前阶段后，局内流程启动下一已配置阶段；若下一阶段不存在，显示未配置提示并停留，不推测敌人或结束关卡。

## 弹窗步骤

复用 `EventPopup.tscn`，在局内以覆盖层呈现；底层交互被遮罩阻断。弹窗由以下三个顺序步骤组成：

1. **分支选择**：显示事件插画与叙事文本，选择一个分支。
2. **效果选择**：显示该分支的可选效果；确认前可返回分支选择。若选项污染代价会使污染值达到或超过上限，禁用该选项并说明原因。
3. **结果确认**：显示所选分支的结果文本、选项说明和独立结果插画；玩家点击「继续」才完成奇遇阶段并推进。

三个步骤共用一套**全屏底图 + 底部悬浮叠层**，不建中央面板、不建独立底部 UI 区：

- `Background`：整屏 `TextureRect`，`STRETCH_KEEP_ASPECT_COVERED`，任何屏幕比例下都铺满，不缩成面板、不留黑边。
- `BottomShade`：从 `overlay_shade_start_ratio`（默认 40%）到底部的渐变黑，保证下半屏文字对比，不是硬边矩形。
- `ContentStack`：底部对齐的纵向栈，依次为标题、正文（仅分支页有事件文本）、卡片列表；标题与描述居中，宽度由 `overlay_description_width` 限制。
- 卡片：深色半透明圆角条，默认 / 悬停 / 按下 / 不可选四态各一套 `StyleBoxFlat`；分支页 2 张窄卡（`overlay_card_width_branch`）、效果页 2–4 张宽卡（`overlay_card_width_option`，保留效果说明）、结果页一张「继续」短卡（`overlay_card_width_continue`）；4 个选项时自动换成 `overlay_card_height_compact`。
- `BackButton`：固定左下角小字「← 返回」，只在效果选择页可见。
- **顶部信息条（决策 #306）**：左上 `DeckButton`（`deck_button_text`，默认「卡组」）→ 点按发 `EventPopup.deck_view_requested`，由 `InGame._on_event_deck_view_requested()` 打开现有 `CardCollectionViewer` 显示本场开局卡组（`opening_deck_cards`）；右上 `PollutionLabel`（`pollution_format`，默认「污染值 %d / %d」）显示当前污染值 / 上限，`mouse_filter=IGNORE`。两者在所有 step 保持可见，字号 / 上边距由 `EventPopupSettings.overlay_top_bar_font_size` / `overlay_top_bar_margin` 配置，颜色随底图模式（深色底 / 宣纸）切换。

叠层全部按 1920×1080 设计空间相对定位，所有奇遇共用同一套；布局、颜色、字号、卡片尺寸与遮罩参数集中在 `data/event_popup_settings.tres`，遵守 [`05_ui_hud.md`](05_ui_hud.md) 的设计空间与水墨调性。旧版中央面板字段保留在配置资源里但不再参与渲染。

## 运行时效果边界

- 结果确认时由 `GameSession` 结算即时效果、登记本局效果或保存下一战效果；下一战效果仅在对应遭遇成功启动后消费。鹿蜀力量从下一场战斗开始生效，并跨战斗保留到本关结束；荆棘、跳过首回合、污染护佑与首轮攻击翻倍只作用于下一场战斗，灼烧持续本局。
- 效果尚未接入时，结果页必须明确显示 `EventPopupSettings.preview_notice_text` 所表达的「奇遇效果尚未接入战斗」，不得让玩家误以为效果已生效。
- 新事件沿用同一弹窗与资源结构；具体效果若要改变污染、状态或后续战斗，须另行按 [`02_entities.md`](02_entities.md)、[`03_rules.md`](03_rules.md) 和 `data/` 约定实现，并添加对应规则测试。

## 图片资源位置

- 通用奇遇 UI 素材放在 `assets/textures/events/common/`。
- 事件专属底图放在 `assets/textures/events/<event_id>/background.png`：一张整场共用，按 16:9、≥1920×1080 准备，主体（如神兽）留在上方 45% 内，下半屏留给文字与卡片。六个关卡的奇遇均已接入正式底图（`longchi` / `qitu` 见分支决策 #2）。
- 旧的分步插画资源位（`branch_selection.png`、`effect_selection.png`、`release_result.png`、`consume_result.png`）保留回退能力，但不再要求每个事件配齐；缺图时依次回退到深色兜底，不显示占位框文字。
- 逐项清单、配置引用与替换流程见 [`11_assets.md`](11_assets.md)；目录职责见 [`07_file_layout.md`](07_file_layout.md)。

## 当前接入

山经关卡 `0`（青丘密林）阶段 `4` 配置鹿蜀奇遇；第 1–5 关阶段 `4` 也分别配置当康、蠪蚳、鵸鵌、鳛鳛鱼、乘黄。结果确认时立即结算污染代价/回复并保存所选下一战效果。若下一阶段未配置会显示缺失提示并停留在局内，待触发的下一战效果不会被消费；已配置时在下一场成功开局装入并只消费一次。力量在下一场战斗开始生效并跨战斗保留至本关结束；其他下一战效果只在一场战斗中生效。具体事件规则见 [`03_rules.md`](03_rules.md)，鹿蜀原始设计见 [`../setting/events/lushu.md`](../setting/events/lushu.md)。

## 已接入的奇遇（决策 #220）

| 关卡 | 阶段 | 事件 | event_id | 底图 |
|---|---|---|---|---|
| 1（龙隐竹林） | 4 | 当康 | `dangkang` | `assets/textures/events/dangkang/background.png` |
| 2（枯山荒谷） | 4 | 蠪蚳 | `longchi` | `assets/textures/events/longchi/background.png` |
| 3（风岩石林） | 4 | 鵸鵌 | `qitu` | `assets/textures/events/qitu/background.png` |
| 4（泑泽水渊） | 4 | 鳛鳛鱼 | `xixiyu` | `assets/textures/events/xixiyu/background.png` |
| 5（钟山极境） | 4 | 乘黄 | `chenghuang` | `assets/textures/events/chenghuang/background.png` |

- 均为「第一层二选一 → 第二层三选一 → 结果页」；
- 鹿蜀底图已替换为 `待加入/蜀鹿.png`；
- 第 1–5 关共 30 个选项全部实现（决策 #275）：11 类状态（丰饶/饱食/解厌/御凶/不眯/抵梦/御火/清瘅/瘅气/十翼回风/翼鳞反火）已进入 `status_catalog.tres` 与 HUD，敌人首次攻击 +2、开战/首回合末失血、每回合增污与临时污染上限等附属效果也由 `EventOptionDefinition` 新字段和 `Battle` 统一结算；`tests/event_effects_smoke.gd` 覆盖全部映射与边界。
