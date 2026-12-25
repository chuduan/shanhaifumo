# 一念路线秘技门控、补齐特写与无能量修复

## 目标

1. 一念在卡组编辑点「确定」确认被动卡前不能选择秘技；确认后角色选择页才开放秘技选择，并且只显示当前路线可用的秘技。
2. 补齐一念三秘技与无极「阴阳倒转」的四张全屏特写，使全部八个秘技都有 `ultimate_art`。
3. 一念按无能量角色处理：不能提取能量、不跨战斗补发/继承、界面只显示觉醒程度。
4. 按所有者确认，将展示名改为与图片一致的「九转轮回身」「罗刹焚世炎」；内部 ID / 文件名 / 效果枚举不变。

## 已确认决定

- 净世无量劫仅属神路线。
- 秘技选择在卡组编辑点「确定」后解锁；取消不算。
- 一念能量彻底按无能量处理。
- 图中标题与游戏名冲突时，按图上文字改名。
- 保持一念「不编辑卡组也能直接开打」：未确认被动卡时按默认魔路线与默认秘技开战，但不能手动选择秘技。
- 教程固定卡组的被动卡视为已确认。

## 实施

### 1. 路线数据与名称

- `CardDefinition.route_id`：伏魔罗刹 = `demon`，法天象地 = `god`。
- `UltimateDefinition.route_id`：罗刹焚世炎 = `demon`；九转轮回身、净世无量劫 = `god`。
- 一念三秘技 `requires_energy = false`；`RoleDefinition.uses_energy = false`（一念）。
- `Battle._yinian_route_id()` 读取被动卡 `route_id`；`Battle._selected_ultimate()` 按本场实际路线二次校验并回退。
- 改名覆盖数据、教程、代码日志、工具标签、测试与文档；历史决策不改写。

### 2. 选择门控

- `GameSession.select_passive_card()` 记录卡组编辑确认的被动卡并清除不兼容秘技。
- `GameSession.can_select_ultimate()` 要求已确认被动卡，教程固定卡组例外。
- `GameSession.ultimate_choices_for()` 按当前生效卡组的路线过滤。
- `GameSession.select_ultimate()` 拒绝未解锁 / 跨路线选择；`selected_ultimate_for()` 失效时回退该路线首项。
- `DeckEditor.confirm_selection()` 保存成功后才写入已确认被动卡；取消不写入。
- `RoleSelect` 锁定按钮、禁用着色与提示，选择框只列当前路线项。
- `RoleSelectSettings.ultimate_disabled_modulate` / `ultimate_passive_required_tooltip_text` 写入配置。

### 3. 全屏特写

- 将素材原件「待加入」的四张图转为 1920×1080 并写入 `assets/textures/effects/ultimate/`：
  - 净世无量劫.png → `yinian_jingshi_wuliangjie.png`
  - 阴阳倒转.png → `yinyang_daozhuan.png`
  - 九转轮回身.png → `yinian_jiushi.png`
  - 罗刹焚世炎.png → `yinian_luocha.png`
- 写入四个秘技资源的 `ultimate_art`；按钮图标保持不变。
- 原始四张图移入素材原件 `已加入/图集/秘技图/`。

### 4. 一念无能量

- `Battle.extract_point()` 拒绝 `uses_energy = false` 的角色；`Battle.start()` 强制三池能量归零。
- `GameSession.starting_energy_for_current_encounter()` 增加可选角色参数，无能量角色恒返回 0。
- `InGame` 的能量按钮点击入口直接返回；tooltip、悬浮提示、百分比角标只显示觉醒程度。
- `Battle.can_use_ultimate()` / `ultimate_availability_hint()` 由 `requires_energy` 决定，不再判断角色名。

### 5. 教程

- 一念秘技步骤改为按路线说明，并同步 `tests/tutorial_smoke.gd` 常量。

### 6. 测试与文档

- 测试更新：`ultimate`、`ultimate_play_fx`、`role_select`、`deck_editor`、`yinian_form_visual`、`dev_console`、`tutorial`。
- 文档同步：`03_rules`、`04_combat`、`05_ui_hud/{role_select,deck_editor,battle}`、`07_file_layout`、`08_naming`、`09_cards`、`11_assets`、`14_roles`、`_index`、`handoff`、`docs/setting/roles.md`；追加决策 #290。
- 不改 `readme.md`；不提交、不推送。

## 验收结果

- P0：8/8 通过（见 `.plan-mode/P0-EXEC.yml`）。
- 受影响定向测试：7 项全部 PASS（日志 `f1ed2a42`）。
- 全量测试：**49 项：49 PASS / 0 FAIL / 0 TIMEOUT / 0 NOT_RUN**（日志 `1ae96183`）。
- 资源导入：退出码 0，错误行 0。
- 静态核验：三秘技名称 / 路线 / `ultimate_art` / `requires_energy=false`、两根被动卡路线、一念 `uses_energy=false`、四张新图 1920×1080 全部通过；历史决策外旧名 0 命中。
- `git diff --check` 退出码 0；`readme.md` 未改。
- P1：无（特写是否实际接入播放层已由真实 InGame 测试断言覆盖，未做真人视觉审美验收）。
