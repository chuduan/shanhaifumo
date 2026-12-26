# UI / HUD 描述

## UI 原则

- 重要状态必须一眼可读；关键交互的可点击区域应与视觉位置一致。
- UI 不遮挡玩法对象与关键信息；展示型控件必须设 `MOUSE_FILTER_IGNORE`，不能挡住点击。
- 白盒阶段优先验证信息层级和状态反馈，不先投入复杂动效或装饰。
- 界面文案使用简洁、明确的中文；相同操作在全项目使用一致名称。
- 视觉服从水墨调性（见 [`_index.md`](_index.md) 不变量 3），不引入写实、像素等冲突风格。

## 按钮交互规范

> 适用于所有**普通按钮**（主菜单 / ESC 菜单 / 角色选择 / 地图关卡 / 局内 HUD / 卡牌选卡覆盖层）。特殊部件见本节末尾的「保留特殊处理」清单。

- **单贴图 + 程序化反馈**（决策 #148）：普通按钮一律用 `SmartButton`（`scripts/smart_button.gd`，`class_name SmartButton`，`extends TextureButton`），只赋 `texture_normal` 一张图；Hover / Pressed / Disabled 由组件补间实现，不再设 `texture_hover` / `texture_pressed`。当前共 27 个按钮：主菜单 2、ESC 菜单 3、角色选择 5、地图关卡 6、局内 HUD 10、选卡覆盖层 1。
- **参数（全部 `@export`，每个按钮可单独调）**：
  - 缩放：`hover_scale = 1.04`、`pressed_scale = 0.96`（相对 `_ready()` 记录的基准缩放；`pivot_offset` 固定在尺寸中心，缩放从中心扩）。
  - 位移：按下相对基准位置下移 `press_offset = (0, 2)`，`apply_press_offset` 可整体关掉；**父节点是 `Container` 时自动跳过位移**——位置由容器排版，不能补间。
  - 亮度：`hover_brightness = 1.12`、`pressed_brightness = 0.88`，只写 **`self_modulate`**，不碰业务代码用的 `modulate`。
  - 禁用：`disabled_saturation = 0.35`（RGB 压暗）+ `disabled_alpha = 0.55`（半透明）；若外部已用 `modulate` 压过，则只补 alpha、不再重复压 RGB（避免「双重压暗」）。
  - 时长：`hover_duration = 0.10s`、`press_duration = 0.08s`；状态切换先 kill 旧 Tween 再起新的。
- **状态规则**：优先级 禁用 > 按下 > 悬停 > 普通；禁用期间不响应 hover / pressed（`disabled` 没有变更信号，组件每帧比对一次），重新可用时按鼠标真实位置同步；按住移出再移入仍算按下（`_press_active` 与 `_hovered` 分开记）。
- **信号不变**：仍是 `TextureButton`，`pressed` / `button_down` / `button_up` / `gui_input` 的连接方式与三态贴图时完全一致，业务代码不用改。
- **点击音效（决策 #295）**：`AudioManager` 统一监听按钮 `pressed`，未声明 `sfx_id` 的界面普通按钮播 `menu_button`；`InGame` 内的战斗操作按钮静默，`UltimateButton` / `StartBattleButton` / `SettingsButton` 等由 `sfx_id` 覆盖。完整分类见 [`06_audio.md`](06_audio.md)。
- **旧字段已清理（决策 #272）**：单贴图改造后不再使用的 `button_texture_hover` / `button_texture_pressed`、`texture_hover` / `texture_pressed` 等字段已从配置类与资源中删除，对应的旧 hover / pressed 贴图一并删除。
- **角色图案按钮例外（局内能量 / 秘技）**：图案本身是单态贴图，悬停 / 按下明暗已由 `InGame._refresh_icon_modulate()` 用 `modulate` 负责（`hud_icon_hover_modulate` ≈ 1.7）；这类按钮把 `hover_brightness` / `pressed_brightness` 都设为 `1.0`，只保留缩放反馈，避免亮度叠加过亮。**无极拼图的半鱼按钮是另一个例外**：关掉缩放 / 按下位移、亮度改用 `energy_half_hover_brightness` / `energy_half_pressed_brightness`（见 [`05_ui_hud/battle.md`](05_ui_hud/battle.md) 的无极能量一节）。

### 保留特殊处理（不改成 `SmartButton`）

- **`MapScreen` 阴阳鱼**（`FishGroup/DarkFish`、`FishGroup/LightFish`）：有开卷 / 闭卷的旋转与位置动画（`_animate_scrolls_and_fish()` 直接补间 `rotation` / `position`），与 `SmartButton` 的缩放 / 位移补间会互相干扰，继续用三态贴图。
- **`DeckEditor` 滚动条拇指**（`ScrollThumb`）：它是滑杆部件——按住要跟手拖动（`_dragging_scroll_thumb`），不是「按下再松开触发」，三态贴图 + 拖拽逻辑保持原样。
- **`RoleSelect` 秘技按钮**（`DescriptionPanel/UltimateButton`）：本来就是单态贴图 + 三档 `modulate` 明暗（`ultimate_normal/hover/pressed_modulate`），没有三态贴图，保持原样。
- **`InGame` 弃牌确认按钮**（`DiscardLayer/ConfirmButton`）：已经是单贴图 + 独立的 `discard_confirm_hover_modulate` / `discard_confirm_pressed_modulate` 逻辑，保持原样。

## 设计空间与拉伸策略

- **启动即全屏**：`project.godot` 设 `display/window/size/mode=3`（`Window.MODE_FULLSCREEN`），游戏打开时直接进入全屏，不需要玩家手动切换。**桌面恰好是 16:9 时画布正好铺满、没有黑边**；不是 16:9 时按下面的 `keep` 规则留出生信箱式黑边。
- **设计空间固定为 1920×1080，且画布尺寸恒等于设计尺寸**：`project.godot` 设 `display/window/size/viewport_width=1920`、`viewport_height=1080`、`window/stretch/mode="canvas_items"`、`window/stretch/aspect="keep"`。
- **注意 `aspect="keep"` 恰好是 Godot 的默认值**：编辑器保存工程设置时会省略等于默认值的项，所以这一行**可能从 `project.godot` 里消失**。消失不影响运行行为（等价于显式写 keep），但**不能靠「文件里有这行」来判断**——判断依据是**生效值**，由 `tests/map_screen_smoke.gd` 断言（读 `display/window/stretch/aspect` 必须为 `keep`，并在运行时断言画布恰为 1920×1080）。反过来也成立：把值改成 `expand` 会被断言抓住，所以保护是有效的。
  - **成因已查实：编辑器只要真的保存了工程设置，就会把这一行去掉。** 触发条件是「编辑器有工作要做、因而写回设置」——比如本次新增贴图后跑一次 `--headless --editor --quit`，它完成了导入与 `uid_cache` 更新，`project.godot` 便与 `.godot/uid_cache.bin`、`global_script_class_cache.cfg` 同一秒被重写、这一行随之消失；而**没有任何事要做的编辑器运行不会碰这个文件**（这一点实测过两次，mtime 不变），所以之前才一度查不出成因。
  - **所以这一行是"表达意图"而非"保护"**：它消失时**不必补写、也不必当成故障**（行为完全一致）；真正要保的是**生效值**与**画布恒为 1920×1080**，这两条都由冒烟测试守着。
- **本项目的所有界面坐标都是按 1920×1080 写死的绝对值**：卷轴固定在 0 / 960、阴阳鱼开卷后贴屏幕边缘、关卡按钮的圆心坐标、背景贴图 1920×1080 全屏铺满，全部以这个画布为准。因此**画布尺寸不能随窗口比例变化**。
- **为什么必须是 `keep` 而不是 `expand`**：`expand` 在窗口比例不等于 16:9 时会把画布沿较长的一边撑大——实测 1924×1000 的窗口下画布变成 **2077×1080**，多出的 157px 没有任何控件覆盖，于是**闭卷时卷轴只盖到 x=1920、右边一条露出地图背景**（实测最右 30 列 100% 是地图背景色）。`keep` 让画布永远是 1920×1080，绝对坐标永远有效。
- **代价**：窗口比例不是 16:9 时出现信箱黑边（全屏下即屏幕比例不是 16:9 时；实测窗口 1920×1061 时左右各约 17px）；16:9 的窗口或屏幕没有黑边，内容按比例拉伸填满（1600×900 的窗口画布仍是 1920×1080，内容缩放填满）。
- **新增界面一律按 1920×1080 的绝对坐标布置**；确实需要随窗口自适应时按画布尺寸推导，不要假设画布会比设计尺寸大。
- **回归保护**：`tests/main_menu_smoke.gd` 断言启动场景与**全屏模式**，`tests/map_screen_smoke.gd` 断言 `stretch/mode`、`stretch/aspect`、视口尺寸，并在运行时断言 `MapScreen.size == (1920, 1080)`；改动这些设置会让测试失败。

## 当前已有 UI

各界面的布局、交互和状态拆分在 [UI 文档索引](05_ui_hud/index.md) 中；按任务只读对应子文档。非战斗奇遇的通用形态是「全屏底图 + 底部悬浮叠层」（标题 / 描述 / 卡片，返回固定在左下角），三步共用一套，详见 [`15_event_ui.md`](15_event_ui.md)。

## 主界面约定

详细约定已移至 [`05_ui_hud/main_menu.md`](05_ui_hud/main_menu.md)。本标题保留为兼容旧链接的锚点。

## 地图界面约定

详细约定已移至 [`05_ui_hud/map.md`](05_ui_hud/map.md)。本标题保留为兼容旧链接的锚点。

## 角色选择界面约定

详细约定已移至 [`05_ui_hud/role_select.md`](05_ui_hud/role_select.md)。本标题保留为兼容旧链接的锚点。

## 战斗场景约定

详细约定已移至 [`05_ui_hud/battle.md`](05_ui_hud/battle.md)。本标题保留为兼容旧链接的锚点。

### 区域与节点名

详见 [`05_ui_hud/battle.md`](05_ui_hud/battle.md#区域与节点名)。保留此标题以兼容旧链接。

### 布局规则

详见 [`05_ui_hud/battle.md`](05_ui_hud/battle.md#布局规则)。保留此标题以兼容旧链接。

### 手牌与瞄准

详见 [`05_ui_hud/battle.md`](05_ui_hud/battle.md#手牌与瞄准)。保留此标题以兼容旧链接。

## ESC 菜单约定

详细约定已移至 [`05_ui_hud/esc_menu.md`](05_ui_hud/esc_menu.md)。本标题保留为兼容旧链接的锚点。

## 卡面约定

详细约定已移至 [`05_ui_hud/card.md`](05_ui_hud/card.md)。本标题保留为兼容旧链接的锚点。

## 尚未实现的 UI

当前占位项已移至 [`05_ui_hud/status.md`](05_ui_hud/status.md)。本标题保留为兼容旧链接的锚点。
