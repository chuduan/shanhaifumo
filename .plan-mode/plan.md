# 接入四张新角色卡面（一念三态 + 云岚）

## 目标

把 `山海伏魔录_素材原件/待加入/` 中新加入的四张卡面正式接入游戏：

- `一念卡面.png` → 一念默认卡框（`default`）
- `一念神化卡面.png` → 一念神化卡框（`god`）
- `一念魔化卡面.png` → 一念魔化卡框（`demon`）
- `云岚卡面.png` → 云岚默认卡框（`default`）

不改卡牌数量、卡牌效果、数值或文案，不新增卡牌定义。

## 已确定的接入方式

- 四张图都是角色卡框，不是新卡牌；卡面尺寸必须为 **242×372**（`CardSettings.card_size`）。
- 一念三态沿用现有形态规则（决策 #286）：`Battle.current_form_id()` 在局内觉醒 50% 前返回 `default`，之后按路线返回 `god` / `demon`。因此：局外（卡组编辑、山海录、战斗前）用 `default`；战斗内达到 50% 后，该角色全部卡牌切到 `god` / `demon` 卡框。没有对应形态卡框的角色回落到原有卡牌状态。
- 云岚直接替换现有 `default` 占位卡框。
- 新装饰框需要文字安全区。已用真实 Godot 排版测得：
  - 一念：标题 `Rect2(44, 32, 154, 34)`，描述 `Rect2(31, 68, 180, 250)`；描述宽 180 时全部文案最大内容高度 **242px**，250px 框高可容纳。
  - 云岚：标题 `Rect2(44, 20, 154, 34)`，描述 `Rect2(24, 54, 194, 266)`；全部文案最大内容高度 **90px**。
- 标题 24、描述 17 的字号保持不变，不缩小字号；为魔化卡框深紫火焰上的文字可读性，给一念增加 3px 浅色细描边（与无极同一机制），不叠阅读底。

## 实施步骤

### 1. 素材处理与归档

- 新增 `tools/process_role_card_frames.py`：
  - 从 `../山海伏魔录_素材原件/待加入/` 读取四张源图。
  - 用 `ImageOps.fit(..., (242, 372), LANCZOS, centering=(0.5, 0.5))` 居中处理到 **242×372**（不拉伸；只裁掉左右极窄边缘）。
  - 输出四个 `assets/textures/cards/*.png`：
    `yinian_cardframe_default.png`、`yinian_cardframe_god.png`、`yinian_cardframe_demon.png`、`yunlan_cardframe_default.png`。
  - 把原件移动到 `../山海伏魔录_素材原件/已加入/角色卡面/`；脚本可重复运行，已归档时从已加入目录读取。
  - 写 `.plan-mode/role_card_frames_report.json`，追加登记 `.plan-mode/source_hashes.csv`。
  - 不动待加入中的其他文件。
- 运行 Godot `--import` 导入新贴图。

### 2. 角色数据接线

- `data/roles/yinian.tres`：新增 `god`、`demon` 两个 `Texture2D` 外部资源，`card_frame_textures` 增加 `"god"` / `"demon"` 项；`default` 指向新导入的一念卡面。
- `data/roles/yunlan.tres`：保持 `"default"` 键，贴图路径不变，由已替换的同路径文件生效。

### 3. 局内三态卡框切换

- `scripts/in_game.gd::_frame_state_for_definition()`：在战斗内取当前 `Battle.current_form_id()`；若角色为该形态配置了卡框（`card_frame_textures.has(form_id)`）且当前不是 `default`，返回该形态状态；否则维持现有：按 `card_display_mode` 取卡牌状态，再回落 `frame_state()`。
- 这样战斗手牌、被动卡展示及局内牌堆查看弹层都走同一入口；卡组编辑、山海录、角色选择等局外界面仍使用 `default`。
- 更新 `RoleDefinition` 与 `InGame` 的相关注释，说明形态卡框的选用规则。

### 4. 文字安全区

- `scripts/card_settings.gd`：在 `role_title_rects` / `role_description_rects` 中增加 `yinian` 与 `yunlan` 条目并补注释。
- `data/card_settings.tres`：写入上述安全区。
- 不新增阅读底、不缩小字号；一念因魔化框深紫火焰上的文字可读性增加 3px 浅色描边（与无极同一机制）。

### 5. 测试

- 新增 `tests/yinian_yunlan_card_face_layout_smoke.gd`：
  - 核对一念 `default` / `god` / `demon` 与云岚 `default` 卡框均为 **242×372**；
  - 核对两块文字安全区与字号 24 / 17；
  - 用真实 `CardView` 对全部一念、云岚卡牌的所有实际文案逐张排版，断言标题/描述控件在安全框内且 `get_content_height() <= 描述框高度`。
- 更新 `tests/yinian_form_visual_smoke.gd`：增加卡框数据断言，并在真实局内验证——49% 仍为 `default`，50% 神路线切 `god`、魔路线切 `demon`；云岚不受形态影响。
- 更新受影响的注释或现有测试断言（如需要）。

### 6. 文档与决策

- `docs/bible/05_ui_hud/card.md`：补充一念三态卡框与 50% 形态规则、两个角色的文字安全区、云岚插画框说明。
- `docs/bible/11_assets.md`：更新 `cards/` 资产清单，补一念 `god` / `demon` 两行、四张图的来源与处理脚本/归档路径。
- `docs/bible/14_roles.md`：更新 `card_frame_textures`、一念三态外观与角色卡框总数（8 张角色卡框 + 1 张兜底 = 9 张）。
- `docs/bible/07_file_layout.md`：补两个一念卡框文件与新处理脚本。
- `docs/bible/99_decisions.md`：追加决策 **#291**（当前 `main` 分支且存在 `.main_operator`）。
- 不修改 `readme.md`，不提交、不推送。

## 验收检查

### P0（可命令验证）

- **C1 资源与数据**：`.plan-mode/acceptance_check.ps1`；期望 `FRAMES_OK=True`、`YINIAN_STATES=default,god,demon`、`YUNLAN_STATES=default`、`TEXT_RECTS_OK=True`、`ARCHIVE_OK=True`、`PENDING_FRAMES=0`。
- **C2 定向测试**：`powershell -NoProfile -ExecutionPolicy Bypass -File "tools\run_smoke_tests.ps1" -Only yinian_form_visual,yinian_yunlan_card_face_layout,card_view,deck_editor -GodotPath "D:\rj\godot\Godot_v4.7.2-stable_win64_console.exe" -TimeoutSeconds 240 -KeepLogs`；期望 **4 项 PASS**。
- **C3 资源导入**：Godot `--headless --path "D:\Program Files (x86)\godot\山海伏魔录" --import`；期望退出码 0、`ERROR:` 行 0。
- **C4 全量测试**：`powershell -NoProfile -ExecutionPolicy Bypass -File "tools\run_smoke_tests.ps1" -GodotPath "D:\rj\godot\Godot_v4.7.2-stable_win64_console.exe" -TimeoutSeconds 300 -KeepLogs`；期望 **50 项：50 PASS / 0 FAIL / 0 TIMEOUT / 0 NOT_RUN**。
- **C5 文档/决策**：`.plan-mode/acceptance_check.ps1`；期望 `DOCS_OK=True`、`DECISION_291=True`。
- **C6 卫生检查**：`.plan-mode/acceptance_check.ps1`；期望 `DIFF_CHECK_EXIT=0`、`README_UNCHANGED`。

### P1（只能看图）

- **V1**：真窗口渲染四张卡面（一念普通/神化/魔化、云岚普通）。确认卡框无裁切、标题避开顶部徽记；魔化框深紫火焰上的文字以 3px 浅色描边保持清晰可读。
- **V2**：真实对局中一念在觉醒 50% 前显示普通框，50% 后显示神化/魔化框；云岚保持普通框。

## 风险与注意

- 四张新图都是不透明 RGB 图，**不要**套用去白底/透明抠图逻辑；卡框内部浅色区域是画面的一部分。
- 源图 2:3 与目标 242:372 略有比例差，中心裁切只裁掉左右约 1%；不得拉伸卡框。
- 文字安全区必须在真实 Godot 排版中验证；若个别文案仍溢出，只调整安全区尺寸/位置，不缩小 24 / 17 字号。
- 魔化卡框的深紫火焰会与描述边缘重叠，采用 3px 浅色细描边保证可读；不改用更窄描述框（会压迫行距）或缩小字号。
- 全量测试因新增 1 个布局测试会从 49 项变为 **50 项**；未运行的测试不能记为通过。
- 本次不触碰 `docs/setting/` 手写设定，也不修改卡牌效果或数值。
