# EVIDENCE — 2026-12-26 第三批（开场演出 / 奇遇 UI / 意图 UI / 角色选择教程 / 卡牌秘技审查）

## FACT（已核实，✅可命令）

- F1 主菜单「开始游戏」= `scripts/main_menu.gd` 的 `_on_button_pressed` → `change_scene_to_file(definition.target_scene_path)`；`data/menu_settings.tres` 的按钮 `button_id="StartButton"` `action=START_GAME` `target_scene_path="res://scenes/MapScreen.tscn"`。✅
- F2 开篇背景故事原文 = `data/shanhai_lu_content.tres` 的 `preface_text`（三段：上古山海异兽 → 修行者出现 → 浊气异变）。✅
- F3 无任何朗读音频资产（`assets/audio/` 只有 music + 4 个 sfx wav）；本机 SAPI 只有女声（Huihui / Zira）。✅
- F4 `pip install edge-tts` 成功（7.4.2），在线男声合成可用：`zh-CN-YunjianNeural`（Male/Passion）、`zh-CN-YunyangNeural`（Male/Professional）实测可合成 mp3。✅（已试合成两句）
- F5 `scripts/audio_manager.gd` 是统一音频入口（MUSIC_BUS/SFX_BUS、`TRACKS`、`SFX`、`play_music/stop_music`、`play_sfx`、`_create_sfx_player` 池、`_apply_bus_volumes`、`process_mode=ALWAYS`）；禁止游戏脚本直接操作 AudioStreamPlayer。✅
- F6 `scripts/save_manager.gd`：`SECTION_PROGRESS="progress"`、`KEY_TUTORIAL_SEEN`、`get_setting/set_setting`、`is_tutorial_seen/mark_tutorial_seen/reset_tutorial_seen`、内存覆盖 `_tutorial_seen_override`（测试用，不写真实存档）；`_save_manager()` 模式在 settings_overlay。✅
- F7 `scripts/settings_overlay.gd` 导航含「游戏设置（misc）」页：难度 + 「重新观看新手教程」按钮 + 提示 label（`_build` 228-255）；`_on_reset_tutorial()` 调 `saves.reset_tutorial_seen()`（569-579）。✅
- F8 `scripts/event_popup.gd`：`present_event(event, stage_number, pollution, pollution_max)` 已收到污染值（70-90）；`_build_popup()` 构造背景/渐变/ContentStack/BackButton；由 `InGame._open_event_popup()` 实例化并挂到 InGame 下（event_popup 是 InGame 子节点）。✅
- F9 InGame 已有卡组查看：`_open_card_collection_viewer(title, cards)`（`in_game.gd:1996`）+ `_open_opening_deck_viewer()`（用 `_battle.opening_deck_cards`，1965）；`CardCollectionViewer.open(title, cards, role, frame_state_for_card)`（`card_collection_viewer.gd:185`），场景 `scenes/CardCollectionViewer.tscn`。✅
- F10 意图显示：`in_game.gd:697-710` 建节点（`intent.z_index = 1`，位置在敌人头顶上方）；`:821-888` 刷新（`value.text = enemy_intent_display_value` 仅 ATTACK，否则空串；`intent.mouse_filter = STOP`）；`battle.gd:1626-1643` 的 `enemy_intent_display_value` 对 `damage_per_hit <= 0` 已返回 `""`（✅ 探针实测：长右 悲鸣 8 → 属性降低 100% 后 Value 显示空串；多段 1*9 → 0 后也是空串）。🤷 用户仍报告「0」——来源未定位（见 AMBIGUITY A3）。
- F11 层级：`_ready` 构建顺序 = background → ground → Battlefield → 环境特效 → HUD → 瞄准层 (SelectedCardLayer) → 弃牌层 → 卡牌特效层 → 教程层 → 战斗；覆盖层（CardChoiceLayer / DiscardLayer / HUD）都是 z=0；意图 z=1 → 意图会绘制在 z=0 的 HUD / 瞄准卡 / 选卡覆盖层之上（`z_index` 相对父、全局合成）。✅ 代码读证。
- F12 `TutorialOverlay`（`scripts/tutorial_overlay.gd`）：`show_step(title, text, holes, manual, counter, total)`、`advance_requested` 信号、挖空高亮 + 气泡 + 下一步按钮；`TutorialStep`（title/text/anchor/advance_mode/condition）。`in_game.gd` 私有驱动（`_setup_tutorial` / `_play_tutorial_stage` / `_show_tutorial_step` / `_on_tutorial_advance` / `_finish_tutorial_hints` 5759 里 `mark_tutorial_seen`）；锚点由 `_tutorial_anchor_rects(anchor)` 解析（待读实现）。✅
- F13 `role_select.gd`：按钮 `BackButton` / `PrevButton` / `NextButton` / `DeckEditButton` / `StartBattleButton` / `UltimateButton`（ultimate 是描述面板子节点）；`_refresh()` 里教程模式已禁用卡组编辑并用 `tutorial_settings.deck_edit_disabled_hint_text` / `role_select_hint_text` 做 tooltip + ButtonHint（419-465）；当前**没有**覆盖层教学。✅
- F14 `TutorialSettings`（`scripts/tutorial_settings.gd`）：已有 `common_steps`、`role_select_hint_text`、`deck_edit_disabled_hint_text`、`role_steps`；新加 `role_select_steps` 字段可放角色选择步骤。✅
- F15 `GameSession.tutorial_mode`（autoload RunSession，`refresh_tutorial_mode` 读 `SaveManager.is_tutorial_seen()`）；`_finish_tutorial_hints` 在第一场战斗教程结束时 `mark_tutorial_seen()`；`reset_tutorial_seen()` 是设置里重置入口。✅
- F16 角色选择流程：MainMenu → MapScreen（选关）→ RoleSelect（`data/map_settings.tres` 各关 `target_scene_path=RoleSelect.tscn`）→ InGame；`role_select_settings.back_target_scene_path=MapScreen.tscn`。✅
- F17 卡牌/秘技审查：已派出子代理 `audit-yinian`（只读）；前两次子代理失败；本轮暂未拿到结果（🤷 待回收）。✅ 可用脚本兜底核对。
- F18 已实锤并记录在案的既存差异（不算新 bug）：现世本我另一张牌留在手牌；往生溯回「不计出牌数」实际消耗 1 行动；网瘾三张抽牌卡误用 kind 40；`_apply_generic_status` 四个未知状态；基础禅心悟道保留循环（#305 用户裁定）。

## CONVENTION（项目约定，✅可命令）

- C1 声音播放统一走 AudioManager；不直接操作 AudioStreamPlayer（AGENTS）。✅
- C2 可调参数 `@export`、数值集中 `data/`；不散落硬编码。✅
- C3 决策写 `docs/bible/99_decisions.md`（main + `.main_operator`）；当前最新 **#305** → 本批 **#306**。✅
- C4 冒烟测试统一 `tools/run_smoke_tests.ps1`（PowerShell 5.1），只认 `test passed`；碰资源先 `--import`；全量 58 项当前 PASS。✅
- C5 `readme.md` 只在推送时改；`docs/setting/` 人写原文不得改写；新增设定需先给原文问用户。✅
- C6 改完代码同步 Bible + 决策 + bug解决.md + handoff.md。✅

## AMBIGUITY（需用户裁定 / 已给推荐）

- A1 开场朗读音色：本机无男声 TTS；推荐用 `edge-tts` 的 `zh-CN-YunjianNeural` 生成 `assets/audio/voice/opening_narration.mp3`（雄浑男声，可后续替换）。另一方案：先只做字幕 + 预留音频钩子。**推荐前安。**
- A2 开场文案：用 `shanhai_lu_content.tres` 的 `preface_text` 原文（不新写文案；不改 setting 文件）。
- A3 意图「显示 0」：当前代码实测 0 伤害已返回空串（Value 文本为空），未复现用户所说「0」；仍先加防御（显式 `value.visible = not text.empty` + 回归断言），若用户能给出截图/敌人名再定位。图层问题按 z=1 盖住 HUD/覆盖层处理（已实锤）。
- A4 角色选择新手教程触发：跟随现有教程模式（`session.tutorial_mode && !role_select_tutorial_seen`），完成/跳过即记 `role_select_tutorial_seen`；`reset_tutorial_seen` 一并清掉。按钮覆盖：返回、左右切换、卡组编辑（教程禁用原因）、秘技、开始战斗、角色方框。
- A5 审查冲突的处理：以 `docs/setting/cards.md`（若存在）或 Bible/data 原文为权威；明确冲突直接修（改实现或改描述并同步测试/Bible），含糊的列给用户。

## EDGE（实现要点）

- E1 开场：Esc 跳过→继续进目标场景；播放中重复点击不重入；播完/跳过后置 `opening_seen` + 清除 `opening_replay_pending`；设置里点「播放下次开场」只设 pending，不改 seen；已看过且无 pending 时直接切场景。
- E2 音频：AudioManager 新增 narration 播放入口（独立 player，走 SFX 总线；`process_mode ALWAYS`）；停止/重播接口；mp3 需 `--import` 生成 `.import`。
- E3 演出字幕滚动：用真实音频时长（或文本长度）驱动，播完自动结束；窗口失去焦点/暂停不卡死（用 tween/计时器 + 兜底时长）。
- E4 奇遇 UI：污染值 label 在弹窗最上层且不挡选项点击（mouse_filter IGNORE）；卡组按钮走信号让 InGame 打开查看器（不新建第二套 viewer 逻辑）；`present_event` 在 step 切换时保持显示。
- E5 意图：z 改 0 后仍需在敌人立绘之上（同 z 树序在 sprite 之后）；StatusIcons z=2 暂不动；Value 空时显式隐藏；刷新触发路径已验证（enemy_states_changed / pollution_changed / player_status_changed）。
- E6 角色选择教程：覆盖层必须在按钮之上（最后 add_child）；高亮矩形用按钮 global rect（overlay 全屏同坐标）；步骤 MANUAL 推进；完成/跳过标志落 SaveManager；不影响非教程模式；重置教程可再播。
- E7 审查改动若动 `.tres` 描述，需同步 `tests/deck_editor_smoke.gd` 期望与 `docs/bible/16_cards_implementation.md`，并重跑受影响测试。
