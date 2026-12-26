# 计划：2026-12-26 第三批（开场演出 / 奇遇 UI / 意图 UI / 角色选择教程 / 卡牌秘技审查）

## 0. 范围与成功标准

1. **开场演出**：首次点主菜单「开始游戏」时，在切场景前播放全屏开场：`shanhai_lu_content.tres` 的 `preface_text` 以字幕滚动播放 + 男声旁白朗读（`assets/audio/voice/opening_narration.mp3`，AudioManager 统一播放入口）；Esc 可跳过直接进目标场景；播完/跳过后记 `opening_seen`，后续点击不再出现；「游戏设置」页新增「播放下次开场」按钮，只设一次 pending，下次点击开始游戏时播放。
2. **奇遇界面 UI**：EventPopup 增加当前污染值显示（X/Y）与「卡组」按钮（点击打开现有 CardCollectionViewer 显示本场开局卡组）。
3. **意图 UI bug**：意图图标不再盖住 HUD / 瞄准卡 / 选卡覆盖层（去掉 `z_index = 1` 提升）；意图数值为空时显式隐藏（0 伤害不显示数字，并加回归断言）。
4. **角色选择新手教程**：教程模式下首次进入角色选择时用 TutorialOverlay 逐步高亮所有按钮（返回、左右切换、卡组编辑、秘技、开始战斗、角色方框），全部说明其作用；完成/跳过后记 `role_select_tutorial_seen`；设置里「重新观看新手教程」一并重置。
5. **卡牌/秘技审查**：全量核对所有卡牌（含一念进化卡）与 8 个秘技的描述 vs 实现；明确冲突直接修（description 改或实现改，以需求原文为准），含糊项列给用户；结果记入 `docs/bug解决.md` + 相关同步。

## 1. 开场演出

- 资源：用 `edge-tts` 的 `zh-CN-YunjianNeural`（Male/Passion，rate/pitch 调低更雄浑）把 `preface_text` 合成 `assets/audio/voice/opening_narration.mp3`；`--import` 生成 `.import`。（已试合成可用；文案不改 `docs/setting`。）
- `scripts/audio_manager.gd`：新增旁白通道（独立 `AudioStreamPlayer`，SFX 总线，`process_mode ALWAYS`；`NARRATION` 路径表 + `play_narration(id)` / `stop_narration()` / `is_narration_playing()` / `current_narration_id()`），不改现有音乐/SFX 行为。
- `scripts/save_manager.gd`：`SECTION_PROGRESS` 新键 `opening_seen`、`opening_replay_pending`（加 `is_opening_seen/mark_opening_seen/is_opening_replay_pending/request_opening_replay/clear_opening_replay`，带测试用内存覆盖，与 tutorial 同模式）；`reset_tutorial_seen` 额外清 `role_select_tutorial_seen`。
- `scripts/main_menu.gd`：`_on_button_pressed(START_GAME)` → 若 `should_play_opening()`（未 seen 或 pending）：创建 `scripts/opening_cinematic.gd` 全屏覆盖层（遮罩 + 滚动 Label + 旁白 +「Esc 跳过」提示），`finished` 后记 seen/清 pending 再 `_change_to_target_scene`；播放中防重复点击；已看过且无 pending 直接切场景。
- `scripts/opening_cinematic.gd`：自绘（或场景）全屏 Control；`start(preface_text, narration_id)`；字幕用 Label + 裁剪容器从下往上滚动（tween），时长取音频长度（`AudioStream.get_length()`）或按文字长度兜底；`_unhandled_input` 捕获 Esc → `_finish()`；播完/跳过后隐藏释放并 emit `finished(skipped)`。
- `scripts/settings_overlay.gd`：misc 页（难度/重置教程之后）加「播放下次开场」按钮 + 提示 label；点击调 `SaveManager.request_opening_replay()`，提示「已设置：下次点击「开始游戏」时播放开场。」。
- 测试 `tests/opening_cinematic_smoke.gd`：overlay 节点结构/字幕文本/滚动 tween 存在；AudioManager `narration` 播放状态；Esc 跳过 → finished；SaveManager flags（用 override）；MainMenu START_GAME 首次播放/后续直接走/设置重播。

## 2. 奇遇界面 UI

- `scripts/event_popup.gd`：`_build_popup()` 加顶部右侧污染值 Label（`污染值 X / Y`，`mouse_filter IGNORE`；颜色取 `overlay_text_color`/`overlay_secondary_text_color`，字号新 `@export` 或沿用 `overlay_small_font_size`）+ 顶部左侧「卡组」按钮（flat 样式同 BackButton；`pressed` → `deck_view_requested.emit()` 新信号）；`present_event`/`_render_step` 时刷新 label 文本；按钮在所有 step 保持可见。
- `scripts/event_popup_settings.gd`：新增可调参数（如 `overlay_pollution_font_size`、`deck_button_text`、`pollution_format`），默认值可用。
- `scripts/in_game.gd`：`_open_event_popup` 连接 `_event_popup.deck_view_requested` → `_open_opening_deck_viewer()`（若 `_battle == null` 则忽略）；无需新 viewer 逻辑。
- 测试：`tests/event_popup_smoke.gd` 补断言：`PollutionLabel` 文本 = `污染值 X / Y`（随 present_event 更新）；`DeckButton` 存在可见、点击发出 `deck_view_requested`；`in_game_smoke`/`event_popup_all_smoke` 视需要补接线断言。

## 3. 意图 UI

- `scripts/in_game.gd`：`_create_enemy_intent_display` 去掉 `intent.z_index = 1`（回 0，仍在 sprite 之后绘制）；`_refresh_enemy_intent_display` 里 `value.visible = not value.text.is_empty()`（空串显式隐藏；`format` 不再残留旧数字）。
- 测试：`tests/combat_indicators_smoke.gd` 补：意图 `z_index == 0`（低于 HUD/瞄准层 z=0 之后的树序；可断言 `intent.z_index <= 0` 且悬浮手牌 z=1 更高）；属性降低 100% 后 `Value.text == ""` 且 `Value.visible == false`；多段 0 同理。

## 4. 角色选择新手教程

- `scripts/tutorial_settings.gd`：新增 `@export var role_select_steps: Array[TutorialStep] = []`；`data/tutorial_settings.tres` 加步骤（MANUAL，`anchor` 用角色选择自定义锚名：`back` / `prev` / `next` / `deck_edit` / `ultimate` / `start` / `slots` / `description`），文本说明每个按钮作用（教程关卡组编辑禁用原因也写清）。
- `scripts/role_select.gd`：`_ready()` 末尾 `_setup_role_select_tutorial()`：仅当 `session.tutorial_mode` 且 `not saves.is_role_select_tutorial_seen()`；创建 `TutorialOverlay`（最后 add_child，覆盖屏幕）、`advance_requested` 连 `_on_role_select_tutorial_advance`；`_role_select_anchor_rects(anchor)` 把按钮/方框/描述面板的 global rect 给 overlay；推进到最后一步 → `saves.mark_role_select_tutorial_seen()` + 隐藏；每步高亮对应控件。
- `scripts/save_manager.gd`：`KEY_ROLE_SELECT_TUTORIAL_SEEN`（progress）+ `is_role_select_tutorial_seen/mark_role_select_tutorial_seen`（带内存覆盖）+ `reset_tutorial_seen` 一并重置。
- 测试 `tests/role_select_tutorial_smoke.gd`（新）：教程模式未 seen → overlay 可见、步骤数 = 配置数、每个按钮锚点都有对应 step 且 rect 非空；逐步推进后 overlay 关闭 + flag 置位；再次进入不再弹；非教程模式不弹；reset 后重新弹。

## 5. 卡牌 / 秘技审查

- 覆盖 `data/cards/*.tres` 全部（含一念神/魔进化卡）与 `data/ultimates/*.tres` 8 个秘技。
- 方法：枚举 `card_effect_definition.gd` 的 kind → 逐卡读 `effects` 与描述文本 → `battle.gd` 对应 `Kind.XXX` 分支与 `role_action_id` 分支逐句核对（数值/目标/次数/持续/条件/费用/解锁条件与冷却）；状态语义抽查 `status_catalog.tres`。
- 已派子代理 `audit-yinian`（一念+网瘾）并行；云岚+无极由我自查或同一子代理结果补充。
- 处理：明确冲突 → 修（description 与实现二选一，以 `docs/setting/cards.md` 原文为权威；没有原文时以卡面描述为权威、改实现）；改动 `.tres` 描述要同步 `tests/deck_editor_smoke.gd` 期望 + `docs/bible/16_cards_implementation.md`；结果逐条记 `docs/bug解决.md`（新 BUG 条目）+ 决策 #306。

## 6. 验证与收尾

- C1 `--import` 无 ERROR；C2 受影响 10 项；C3 新测试 2 项；C4 全量；C5 补丁范围（readme/setting 不动）；C6 审查覆盖记录；C7 奇遇/意图断言。
- P1 截图：T1 开场字幕 + 旁白；T2 奇遇污染值/卡组按钮 + 查看器；T3 角色选择教程高亮；T4 意图不盖覆盖层 + 0 伤害隐藏。
- 文档：决策 **#306**、`docs/bug解决.md`（每条）、Bible（`05_ui_hud/battle.md` 意图层级与 0 隐藏、`05_ui_hud.md` / 角色选择教程、`11_assets.md` 旁白音频、`14_roles.md` 若涉及、`handoff.md` 映射）；`_index.md` 如涉及。
- 未提交、未推送；不改 `readme.md`、`docs/setting/`。
- 风险：新增 mp3 需在 `.gitignore` 检查（应可提交）；开场 Esc 输入与其他层冲突（overlay 自己 `_unhandled_input` 处理并 accept）；角色选择教程不能挡住非教程用户的按钮（只有 overlay 创建后才有覆盖层；非教程无 overlay）；审查若需要改卡牌描述要谨慎同步全部期望（deck_editor_smoke）。
