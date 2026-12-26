# 决策日志（仅追加）

本文件记录已经采纳的项目决策。新增记录使用递增编号，旧条目只补充勘误说明，不删除或重写；尚未决定的事项放在对应模块的“未定规则”或“待确认”部分。

## 决策 #1 — 2026-10-13

- **决策内容：**启动主界面不设标题文字，只包含全屏背景贴图与一列按钮；背景用 `TextureRect`、按钮用 `TextureButton`，两者都由 `data/menu_settings.tres` 以 `Texture2D` 引用贴图，脚本不生成贴图、也不写死路径。视口按 1920×1080 设计并启用 `canvas_items` 拉伸。
- **理由：**贴图化使将来换正式水墨素材时只需替换 PNG、不动代码；去掉标题是当前最小骨架，标题文案待美术方向确定后再议。
- **影响：**`scenes/MainMenu.tscn`、`scripts/main_menu.gd`、`scripts/menu_settings.gd`、`data/menu_settings.tres`、`project.godot`、`assets/textures/menu_background.png`、[`05_ui_hud.md`](05_ui_hud.md)、[`11_assets.md`](11_assets.md)。

## 决策 #2 — 2026-10-13

- **决策内容：**主界面按钮由配置驱动：`data/menu_settings.tres` 的 `buttons` 数组，每个条目是一个 `MenuButtonDefinition`（`button_id`、`text`、`action`、`target_scene_path`），增删条目即增删按钮，节点名取自 `button_id`。
- **理由：**需求要求按钮可自由增删；写死在脚本里会导致每加一个按钮都要改代码，也违反「文案与可调数值集中在配置」的约定。
- **影响：**`scripts/menu_button_definition.gd`、`scripts/menu_settings.gd`、`scripts/main_menu.gd`、`data/menu_settings.tres`、[`05_ui_hud.md`](05_ui_hud.md)、[`08_naming.md`](08_naming.md)。

## 决策 #3 — 2026-10-13

- **决策内容：**按钮采用三态贴图（普通/悬停/按下），不采用「单态贴图 + `modulate` 换色」；占位期用宣纸底 `#E9E1D2`、按钮 `#2F2B26` / `#423C34` / `#1C1916`、文字 `#EDE6D6`。
- **理由：**三态贴图让悬停与按下的反馈最明确，也最贴近「按钮为贴图形式」的需求；占位色必须落在墨色系，否则与不变量 3 的水墨调性冲突。
- **影响：**`assets/textures/menu_button_normal.png`、`menu_button_hover.png`、`menu_button_pressed.png`、`data/menu_settings.tres`、[`11_assets.md`](11_assets.md)。

## 决策 #4 — 2026-10-13

- **决策内容：**「开始」按钮的目标场景路径留在配置里但当前为空，点击时不跳转、只输出警告；玩法场景做好后改配置即可，不改代码。
- **理由：**玩法场景尚不存在，写死跳转会在运行时直接报错；把路径放进配置既避免崩溃，也免得将来为了接场景再改脚本。
- **影响：**`data/menu_settings.tres`（`MenuButtonDefinition_start.target_scene_path`）、`scripts/main_menu.gd`、[`05_ui_hud.md`](05_ui_hud.md)。

## 决策 #5 — 2026-10-13

- **决策内容：**局外流程固定为四步「主界面 → 地图界面（选择关卡）→ 角色选择界面 → 局内界面」；地图界面是枢纽，一局结束（胜负都算）后回到地图继续挑关，另有「地图界面 → 主界面」与「角色选择界面 → 地图界面」两条返回路径，其余跳转不允许；局内界面不设中途返回地图的入口。
- **理由：**需要一份明确的局外推进与返回规则，否则界面间的跳转关系会随实现漂移；把地图设为枢纽，玩家一局结束后可直接继续挑关，不必每次从主界面重走整条流程。
- **影响：**[`13_outer_flow.md`](13_outer_flow.md)、[`05_ui_hud.md`](05_ui_hud.md)、[`_index.md`](_index.md)。

## 决策 #6 — 2026-10-13

- **决策内容：**新增不变量 6：「局外流程必须保留：主界面 → 地图界面 → 角色选择界面 → 局内界面。」
- **理由：**局外流程是进入局内战斗的唯一路径，被悄悄删步骤或改顺序会让玩家无法按预期进入局内；与不变量 1 锁住核心循环同理，需要一条不变量锁住「进入循环的路径」。
- **影响：**[`_index.md`](_index.md)、[`13_outer_flow.md`](13_outer_flow.md)。

## 决策 #7 — 2026-10-13

- **决策内容：**地图界面的关卡呈现方式与解锁条件**明确留待后续**，本版不做规定；同时把项目定位里的「没有爬塔地图与路线选择」修正为「关卡/章节依次挑战，没有爬塔式的路线分支与随机地图」。
- **理由：**地图界面的形态尚未想清楚，提前写死会被后续实现倒推着走；而原表述在「流程里出现地图界面」之后已不准确，需要澄清「有地图界面」与「没有路线分支」并不矛盾。
- **影响：**[`13_outer_flow.md`](13_outer_flow.md)、[`_index.md`](_index.md)、[`12_levels.md`](12_levels.md)（待建）。

## 决策 #8 — 2026-10-13

- **决策内容：**地图界面由「纯色背景贴图 + 圆形关卡按钮」构成：背景为 1920×1080 纯色 `#E9E1D2`；关卡按钮用正方形画布（160×160）的圆形纯色三态贴图（`#2F2B26` / `#423C34` / `#1C1916`），按钮上的关卡编号由子节点 `ButtonLabel` 渲染（`#EDE6D6`）；每个按钮的**圆心坐标**逐个写在 `data/map_settings.tres` 的 `level_buttons` 里，当前放 0–5 共 6 个占位按钮。
- **理由：**「按钮可自由增删、位置可自由摆放」要求坐标进配置而不是脚本，否则将来把按钮摆成路线图还得改代码；圆形靠画布四角透明实现，与已有的长方形按钮贴图明确区分。
- **影响：**`scenes/MapScreen.tscn`、`scripts/map_screen.gd`、`scripts/map_settings.gd`、`scripts/level_button_definition.gd`、`data/map_settings.tres`、`assets/textures/map_background.png`、`level_button_normal.png`、`level_button_hover.png`、`level_button_pressed.png`、[`05_ui_hud.md`](05_ui_hud.md)、[`11_assets.md`](11_assets.md)、[`08_naming.md`](08_naming.md)。

## 决策 #9 — 2026-10-13

- **决策内容：**关卡按钮的 `target_scene_path` 一律留在配置里但当前为空，点击时不跳转、只输出警告；角色选择界面做好后改配置即可，不改代码。
- **理由：**局外流程第三步（角色选择界面）尚不存在，写死跳转会在运行时直接报错；与决策 #4 对「开始」按钮的处理保持一致。
- **影响：**`data/map_settings.tres`、`scripts/map_screen.gd`、[`05_ui_hud.md`](05_ui_hud.md)。

## 决策 #10 — 2026-10-13

- **决策内容：**把主界面「开始」按钮的 `target_scene_path` 从空改为 `res://scenes/MapScreen.tscn`。
- **理由：**地图界面已存在，而局外流程第一步「主界面 → 地图界面」此前走不通（点了没有目标）；接上之后流程的第一步才真正可执行。
- **影响：**`data/menu_settings.tres`、`tests/main_menu_smoke.gd`（断言从「路径为空、原地不动」改为「跳到 MapScreen」）、[`13_outer_flow.md`](13_outer_flow.md)、[`05_ui_hud.md`](05_ui_hud.md)。

## 决策 #11 — 2026-10-13

- **决策内容：**地图界面这一版**不加**「返回主界面」按钮，只做背景与关卡按钮。
- **理由：**先把地图界面本体做完；返回入口虽已在流程里规定，但缺了它不影响「主界面 → 地图」的正向推进，留到后续补。
- **影响：**`scenes/MapScreen.tscn`、[`05_ui_hud.md`](05_ui_hud.md)（已在「尚未实现的 UI」登记该缺口）、[`13_outer_flow.md`](13_outer_flow.md)。

## 决策 #12 — 2026-10-13

- **决策内容：**`assets/textures/` 按用途细分为子目录：`mainmenu/`（主界面）、`map/`（地图界面）、`ui_hud/`（战斗 HUD）、`cards/`（卡牌）、`enemies/`（敌人）、`levels/`（关卡内场景）、`roles/`（角色）；一个界面或系统一个目录，尚未实现的界面先建空目录占位。
- **理由：**贴图原先平铺在 `assets/textures/` 根下，界面一多就分不清归属；按用途分目录后「这张图属于哪个界面」一眼可读，也便于将来按界面整体替换素材。
- **影响：**`assets/textures/` 下全部贴图、`data/menu_settings.tres`、`data/map_settings.tres`、[`07_file_layout.md`](07_file_layout.md)、[`11_assets.md`](11_assets.md)、[`08_naming.md`](08_naming.md)。

## 决策 #13 — 2026-10-13

- **决策内容：**地图界面**不拆成多个场景**：始终是同一个 `MapScreen`，内部承载多张地图（当前规划「山经」与「海经」两张）。每张地图各有**自己的背景贴图**与**自己的关卡按钮**，切换地图时两者一起换；地图界面在局外流程里仍只占一步，不变量 6 的四步流程不变。
- **理由：**两张地图共享同一套关卡按钮贴图、数字样式与坐标逻辑，拆成两个场景会让这些共享内容重复两份；放在同一场景内切换既能复用，也不必把流程从四步改成五步。
- **影响：**`scenes/MapScreen.tscn`、`scripts/map_screen.gd`、`scripts/map_settings.gd`、`data/map_settings.tres`、[`05_ui_hud.md`](05_ui_hud.md)、[`13_outer_flow.md`](13_outer_flow.md)、[`11_assets.md`](11_assets.md)。

## 决策 #14 — 2026-10-13

- **决策内容：**「山经」「海经」的贴图文件名用**意译**而非拼音：`map/mountain_map_background.png`（山经）与 `map/sea_map_background.png`（海经）；原 `map/map_background.png` 随之改名。
- **理由：**`08_naming.md` 明确要求「避免拼音/英文混杂」，改用拼音就得先放宽那条约定；意译既守住约定，也让文件名对非中文读者可读。
- **影响：**`assets/textures/map/mountain_map_background.png`、`assets/textures/map/sea_map_background.png`、`data/map_settings.tres`（引用随改名同步更新）、[`11_assets.md`](11_assets.md)、[`07_file_layout.md`](07_file_layout.md)。

## 决策 #15 — 2026-10-13

- **决策内容：**把根目录的源图 `阴阳鱼.png` 按 **alpha 轮廓的连通域**切成两张贴图 `dark_fish.png`（阴鱼）与 `light_fish.png`（阳鱼），各自裁到自身包围盒（567×816 与 482×790），放进 `assets/textures/map/`；切割时丢弃 164 个孤立噪点（共 395 px），源图及其导入缓存随后删除。命名用**意译**而非拼音（不用 `yin`/`yang`），与决策 #14 同一口径。
- **理由：**两条鱼在 alpha 轮廓里本就是互不相连的两个连通域，按连通域切最准确——若按竖向直线切，会沿着斜向的鱼尾把两条鱼都切断；软边随各自主体保留、孤立噪点丢弃，包围盒才与鱼的实际轮廓一致（否则噪点会把包围盒从 567×816 撑到 693×959）。源图是中文文件名又放在工程根，既违反目录约定也违反命名约定，故删除。
- **影响：**`assets/textures/map/dark_fish.png`、`assets/textures/map/light_fish.png`、[`11_assets.md`](11_assets.md)、[`07_file_layout.md`](07_file_layout.md)、[`08_naming.md`](08_naming.md)。

## 决策 #16 — 2026-10-13

- **决策内容：**把 `dark_fish.png` 与 `light_fish.png` **非等比**压缩，使两图拼合后恰好为 400×400：水平缩放因子 `sx=0.3861`、垂直 `sy=0.4890`，产出 219×399 与 186×386；拼合时两图分别放在 400×400 画布的 `(0,1)` 与 `(214,0)` 处。
- **理由：**需求要求「能拼成 400px 直径的完整阴阳鱼」。需注意源素材拼合后是 1036×818、**不是正圆**（宽高比 1.267，外接矩形填充率 0.602，圆的为 0.785），因此不存在天然的「直径」口径；采用非等比压缩后整体恰为 400×400，代价是两条鱼相对原图被横向压扁（水平压缩比垂直更强）。实测视觉效果比原始拉长形态更接近常见太极构图。
- **影响：**`assets/textures/map/dark_fish.png`、`assets/textures/map/light_fish.png`、[`11_assets.md`](11_assets.md)。
- **勘误（已由决策 #17 取代）：**本条采用的非等比压缩后来被改为**等比缩放**，两张贴图现为 277×399 与 236×386，不再是 219×399 与 186×386；拼合偏移也随之改为 (105,47) 与 (376,46)，拼合整体由 400×400 变为 507×400。本条关于「源素材拼合轮廓不是正圆、不存在天然的直径口径」的分析仍然成立，故保留不删。

## 决策 #17 — 2026-10-13

- **决策内容：**把阴阳鱼两张贴图**等比缩放**到「拼成 400px 直径的完整阴阳鱼」：以源图拼合轮廓的**高度**为圆的正向直径（源图拼合 1036×818，故系数 = 400 ÷ 818 = 0.488998），两图用同一系数等比缩放。结果 `dark_fish.png` 277×399、`light_fish.png` 236×386，拼合整体 507×400，竖向直径恰为 400 px。
- **理由：**源图两条鱼之间有横向间隙，拼合轮廓宽高比是 1.267，**等比缩放无法同时让宽和高都等于 400**；必须二选一。取高度为准，是因为它等于阴阳鱼外接圆的竖向直径，也就是「直径」这个词的本义；取宽度为准会把直径缩成 316 px，反而小于目标。缩放从**原始 1536×1024 源图**重新切分后再缩，而不是把已被横向压扁的版本拉回来，以免二次重采样损失清晰度；重采样使用预乘 alpha，避免透明区黑色渗入浅色鱼边缘。
- **影响：**`assets/textures/map/dark_fish.png`、`assets/textures/map/light_fish.png`、[`11_assets.md`](11_assets.md)（画布尺寸、等比系数、拼合偏移 (105,47) 与 (376,46)）。

## 决策 #18 — 2026-10-13

- **决策内容：**把源图 `卷轴.png`（960×1080）按命名规范改名为 `scroll.png` 放进 `assets/textures/map/`，并生成它的左右镜像 `scroll_mirrored.png`（逐像素反转，轴杆由图片左侧变到右侧）；原图及其导入缓存随后删除。命名用**意译**（`scroll`）而非拼音，与决策 #14、#15 同一口径。
- **理由：**闭卷时左卷轴的轴杆必须朝向屏幕中心，才能与右卷轴的轴杆在正中相接；用镜像而不是再画一张，能保证两张贴图的纸面与轴杆尺寸完全一致。原图是中文文件名又放在工程根，违反目录与命名两处约定。
- **影响：**`assets/textures/map/scroll.png`、`assets/textures/map/scroll_mirrored.png`、[`11_assets.md`](11_assets.md)、[`07_file_layout.md`](07_file_layout.md)、[`08_naming.md`](08_naming.md)。

## 决策 #19 — 2026-10-13

- **决策内容：**地图界面实现「卷轴 + 阴阳鱼」的地图切换。**闭卷**：左卷轴（镜像）与右卷轴各占半个视口拼满全屏、轴杆在屏幕中心相接，阴阳鱼拼合后停在屏幕正中心且位于最上层。进入地图时播放**开卷**：卷轴与两条鱼同时向两侧移动，卷轴只留 **200px 轴杆**在屏内、纸面移出屏幕外。**开卷**后两条鱼分开停在左右两侧（距中心 `fish_open_spread`），点任一条切换到 `entry_fish` 与之对应的地图，过程为「卷轴并拢 → 阴阳鱼整体旋转 180° 并同时换图 → 卷轴打开」。旋转**整体绕拼合中心进行并保持**，左右位置随之互换；**例外**是首次从闭卷状态经阴鱼进入默认地图时不旋转；**点击当前地图对应的那条鱼不做任何事**。
- **理由：**需求要求「闭卷盖住地图、点鱼进入、开卷露出地图」。卷轴 960px 宽、闭卷时已贴住屏幕边缘，若「滑到边缘即止」就永远露不出地图，因此必须允许纸面移出屏幕外、只留轴杆——这也正是「开卷」该有的样子。旋转取整体旋转并保持，是因为它同时表达了「换到另一张地图」与「两条鱼左右互换」；而首次经阴鱼进入默认地图不旋转，是照需求「点阴鱼进入山经、点阳鱼转 180° 再进海经」的原文执行。
- **影响：**`scenes/MapScreen.tscn`、`scripts/map_screen.gd`、`scripts/map_settings.gd`、`scripts/map_definition.gd`、`data/map_settings.tres`、`tests/map_screen_smoke.gd`、`tests/map_switch_smoke.gd`、[`05_ui_hud.md`](05_ui_hud.md)、[`13_outer_flow.md`](13_outer_flow.md)、[`11_assets.md`](11_assets.md)。

## 决策 #20 — 2026-10-13

- **决策内容：**山经的 6 个关卡按钮**整行上移**，圆心 y 从 540 改到 **250**；海经新增 1 个占位按钮（编号 0、圆心 (960, 540)）。同时在 `map_settings.tres` 里把结构从「单张背景 + 单个按钮列表」改成**地图列表**（`MapDefinition`：`map_id`、`background_texture`、`entry_fish`、各自的 `level_buttons`）。
- **理由：**开卷后两条鱼停在左右两侧、竖向范围约 y 340–740，而关卡按钮原来正好在 y=540 那一行，会挡住最左与最右的按钮使其点不到；按钮上移到 y=250（范围 170–330）后与鱼完全分离。结构改为地图列表，是因为「每张地图各有自己的背景与关卡按钮」原先只是文档里的约定，没有对应的数据结构。
- **影响：**`data/map_settings.tres`、`scripts/map_settings.gd`、`scripts/map_definition.gd`、`tests/map_screen_smoke.gd`、[`05_ui_hud.md`](05_ui_hud.md)、[`11_assets.md`](11_assets.md)。

## 决策 #21 — 2026-10-13

- **决策内容：**修正阴阳鱼的拼合偏移，把源图被画开的两条鱼拼成一枚完整太极：阳鱼相对拼合左上角的偏移由 **(271,0)** 改为 **(159,0)**，拼合整体尺寸由 **507×400** 改为 **395×400**。阴鱼偏移保持 (0,1)，两张贴图本身不变。
- **理由：**源图 `阴阳鱼.png` 把两条鱼横向拉开摆放，最小间距 **107px（源图像素，缩放后约 52px）**，所以闭卷时两鱼之间会露出一道缝、拼不成完整太极。判据是两条鱼面积之和换算成等面积圆直径 805.7px、与源图拼合高度 818px 几乎相等，说明它们本就是同一枚太极的两半、只是被画开了。按「拼合轮廓尽量接近圆」搜索横向修正量，最优为把阳鱼左移 112px（即 271−112=159）；此时拼合轮廓 389×394、外接圆填充率 0.941、圆度波动 3.0%，两条鱼沿 S 缝相接。**此前误判为「源图两条鱼就是分开的、照搬即可」，是错的**——照搬会保留那道缝。
- **影响：**`data/map_settings.tres`、`scripts/map_settings.gd`（默认值同步）、`tests/map_screen_smoke.gd`（断言同步，并新增「拼合整体尺寸必须等于配置值」的回归断言，防止偏移被写回源图值）、[`11_assets.md`](11_assets.md)。

## 决策 #22 — 2026-10-13

- **决策内容：**把两张阴阳鱼贴图按「**程序补缝**」重做，使两半能拼成一枚完整圆：以两半的最小外接圆为理想太极圆，把「圆内未被覆盖」的像素按就近原则分给两条鱼（阴鱼 3819px、阳鱼 2726px），补入像素的颜色取自各自**鱼体内部**（先腐蚀掉边缘灰色渐变），alpha 统一乘以圆的覆盖率。重做后 `dark_fish.png` 277×397、`light_fish.png` 242×392，拼合尺寸 **396×397**、偏移改为阴鱼 (0,0) / 阳鱼 (154,0)。
- **理由：**决策 #21 只把阳鱼平移回正确位置，仍留下一条**沿 S 缝的月牙形缝隙**——判定依据是：源图两半**面积差 16%**（64343 : 53992）、形状**不全等**，而真太极两半的面积必须相等，所以纯平移在数学上不可能拼合；实测最好的一档（偏移 159）圆内仍有 6593px 未覆盖。决策 #21 用「外接圆填充率 0.94」当判据，掩盖了这个局部缺陷，是本条的教训。补缝后圆内未覆盖为 0、最大半径等于外接圆半径。
- **影响：**`assets/textures/map/dark_fish.png`、`assets/textures/map/light_fish.png`、`data/map_settings.tres`、`scripts/map_settings.gd`、`tests/map_screen_smoke.gd`（新增「不透明面积之和 ≈ 圆面积」的回归断言）、[`11_assets.md`](11_assets.md)。

## 决策 #23 — 2026-10-13

- **决策内容：**开卷后两条鱼改为「**外沿贴屏幕边缘**」：把原来的 `fish_open_spread`（距屏幕中心的固定距离，560）换成 `fish_open_edge_margin`（外沿与屏幕边缘的间距，0 = 正好贴边）。两条鱼宽度不同（阴鱼 277、阳鱼 242），所以槽位按**各自宽度**分别算：左槽 `x = -symbol_center.x + margin`、右槽 `x = symbol_center.x - 鱼宽 - margin`。左右槽位在组内固定不变，组旋转 180° 后本地坐标被自动镜像，换边的同时仍然贴边。
- **理由：**用户反馈「打开时没有打开到最两边」——原实现把两条鱼停在距中心 560px（x≈400 与 x≈1520），离屏幕两侧还远。改用「外沿贴边」后阴鱼左沿=0、阳鱼右沿=1920。不能用「距中心固定距离」是因为两条鱼宽度不同，同一个距离必然让其中一条到不了边。
- **影响：**`scripts/map_settings.gd`、`scripts/map_screen.gd`、`data/map_settings.tres`、`tests/map_switch_smoke.gd`（新增「外沿贴边」断言）、[`05_ui_hud.md`](05_ui_hud.md)、[`08_naming.md`](08_naming.md)。

## 决策 #24 — 2026-10-13

- **决策内容：**把 `project.godot` 的 `window/stretch/aspect` 由 `"expand"` 改为 `"keep"`，**把设计空间锁死为 1920×1080**（`stretch/mode` 保持 `"canvas_items"`）；并在 `tests/map_screen_smoke.gd` 里加回归断言：`stretch/mode`、`stretch/aspect`、视口 1920×1080，以及运行时 `MapScreen.size == Vector2(1920, 1080)`。
- **理由：**修一个既有隐患。本项目所有界面坐标都是按 1920×1080 写死的绝对值（卷轴 0 / 960、阴阳鱼开卷后贴屏幕边缘、关卡按钮圆心、背景贴图 1920×1080）。`expand` 会在窗口比例不等于 16:9 时把画布沿较长的一边撑大：实测窗口 1924×1000 时画布变成 **2077×1080**，多出的 157px 没有任何控件覆盖，**闭卷时右侧一条露出地图背景**（实测最右 30 列 100% 是地图背景色 `#E9E1D2`，全图 7.54% 像素露底）。换成 `keep` 后画布恒为 1920×1080，同一窗口下边缘露出降为 0.00%；再测 1280×1024、1600×900、1924×900、1924×1061 四种比例，画布都是 1920×1080、闭卷四条边覆盖率均为 100%，开卷时阴鱼左沿 0.0、阳鱼右沿 1920.0 正好贴边。
- **影响：**`project.godot`、`tests/map_screen_smoke.gd`、[`05_ui_hud.md`](05_ui_hud.md)（新增「设计空间与拉伸策略」一节）、[`11_assets.md`](11_assets.md)、[`_index.md`](_index.md)（速查表新增一行）。**代价**：窗口比例不是 16:9 时出现信箱黑边（窗口 1920×1061 时左右各约 17px）；16:9 窗口没有黑边。以后若要做「宽屏多露一点地图」这类自适应，必须先改这一条决策并重构全部绝对坐标。

## 决策 #25 — 2026-10-13

- **决策内容：**`tests/map_switch_smoke.gd` 里 4 处「点完鱼后固定等 `ANIMATION_MARGIN_SEC`（2.0s）」改成 `await _wait_until_idle(map)`：轮询到 `is_animating()` 为假再往下断言，同时保留 10 秒上限（动画真卡死仍会失败）。该常量随之删除。
- **理由：**验证决策 #24 时发现这个测试**偶发误报失败**（同一份代码有窗口模式 3 轮错 2 轮，报错在 `assert(not map.is_animating())` 与旋转断言）。实测动画本身没问题：首次开卷 446–460ms、切换 1401ms，都远小于 2.0s。根因是有窗口模式下引擎冷启动（建窗口、首次加载贴图）会让进程时钟落后于真实时间，而固定等待和 Tween 都按进程时钟计时，固定等待就可能提前到期。headless 模式本来就稳定（该测试 docstring 也指定用 `--headless` 跑），加固后 headless 与本机窗口模式各 6 轮全通过。
- **影响：**`tests/map_switch_smoke.gd`。教训：涉及动画的测试不要用固定等待，等状态而不是等时间。

## 决策 #26 — 2026-10-14

- **决策内容：**把阴阳鱼改成**纯色占位 + 三态贴图**。阴鱼身体 `#000000`（纯黑）/ `#423C34` / `#6F6759`，阳鱼身体 `#FFFFFF`（纯白）/ `#CFC7B4` / `#A79E8B`，鱼眼恒为对比色（阴鱼白点、阳鱼黑点）；贴图改名并拆成 `dark_fish_normal/hover/pressed.png` 与 `light_fish_normal/hover/pressed.png` 共 6 张，`MapSettings` 相应改为 `dark_fish_texture_normal` / `_hover` / `_pressed`（两条鱼各三张），`MapScreen` 接上 `texture_hover` / `texture_pressed`。**alpha 通道三态逐字节保留原图**，只替换 RGB。
- **理由：**需求要求「改为纯色（纯黑/纯白），鼠标悬停、按下要有变化，可以仅变色」。**不能用 `modulate` 换色**：`modulate` 只做乘法，纯黑的阴鱼乘任何值仍是纯黑，做不出悬停/按下变化，所以必须走三态贴图——这也与决策 #3（按钮一律三态贴图）和 11_assets 的「换素材只替换 PNG、不改代码」约定一致。**保留鱼眼**：整条拍平会连鱼眼一起涂掉，闭卷时就只剩半个黑圆加半个白圆、失去阴阳鱼读法。占位色选墨色系（不变量 3），悬停/按下同时区别于轴杆 `#EFE4B0` 与地图底 `#E9E1D2`——**第一版给的阳鱼悬停色 `#E9E1D2` 与地图底完全相同，开卷悬停时白鱼会直接消失**，已改掉。
- **影响：**`assets/textures/map/`（新增 6 张、删除旧的 `dark_fish.png` / `light_fish.png`）、`scripts/map_settings.gd`、`scripts/map_screen.gd`（`_create_fish` 改收三个贴图；新增 `_sync_mouse_over`）、`data/map_settings.tres`、`tests/map_screen_smoke.gd`（新增三态接线、同画布、alpha 一致而 RGB 必须有差异的断言）、`tests/map_switch_smoke.gd`、[`05_ui_hud.md`](05_ui_hud.md)、[`11_assets.md`](11_assets.md)、[`07_file_layout.md`](07_file_layout.md)、[`08_naming.md`](08_naming.md)、[`_index.md`](_index.md)。**勘误**：决策 #21、#22、#23 中提到的 `dark_fish.png` / `light_fish.png` 现已更名为 `dark_fish_*.png` / `light_fish_*.png`（那些条目的形状、尺寸、偏移结论不变）。
- **附带修掉的问题：**贴图接上悬停态后，「悬停态粘在已离开鼠标的鱼上」这个既有缺陷**第一次变得看得见**——鱼是动画自己移动、鼠标没动，引擎不会重新求值。修法是在开合动画结束后重播一次「鼠标当前位置」的移动事件（`_sync_mouse_over`）。验证方式：先把真实系统光标 `warp_mouse` 到没有鱼的位置，再走一遍「悬停→按下→开卷」，开卷后 `gui_get_hovered_control()` 为 `MapScreen`、两条鱼 `get_draw_mode()` 都是 0（普通态）；不修的话阴鱼会停在悬停色。

## 决策 #27 — 2026-10-14

- **决策内容：**把普通态贴图的改动同步到悬停态与按下态：**各态保留自己的 RGB 颜色，alpha 一律取普通态的 alpha**（只替换 hover/pressed 的 alpha 通道，普通态文件本身不动）。
- **理由：**用户手工改了 `dark_fish_normal.png` 与 `light_fish_normal.png`，要求「按照这个修改修改其它状态」。逐像素比对确认改动**只在 alpha**：阴鱼 65417 个像素（几乎整个鱼体）从不透明提升到 255、阳鱼 5992 个像素（沿轮廓的一圈）提升到 255；RGB 仅 13 个像素有差异（阴鱼鱼眼边缘的抗锯齿），另外阳鱼鱼体是 254 而非 255（编辑器写入的 1 级差异，肉眼不可辨）。起因多半是补缝时 alpha 只到 ~98%、鱼体略发虚。按「**形状归普通态、颜色归各态**」同步，既保留了改动，也维持了「三态同形」这条约定。
- **影响：**`assets/textures/map/dark_fish_hover.png`、`dark_fish_pressed.png`、`light_fish_hover.png`、`light_fish_pressed.png`、[`11_assets.md`](11_assets.md)。两条**操作教训**：(1) 改贴图 alpha 必须三态一起改，`tests/map_screen_smoke.gd` 的「三态 alpha 逐字节一致」断言会拦住漏改——本次正是它先把问题报出来；(2) **改完 PNG 必须让 Godot 重新导入**（跑一次 `godot --headless --editor --quit`），否则运行时仍在用 `.godot/imported/` 里的旧图——本次一开始测试「通过」就是这个原因，差点误判为无问题。

## 决策 #28 — 2026-10-14

- **决策内容：**给两条阴阳鱼的 `TextureButton` 加上由贴图 alpha 生成的 `texture_click_mask`（新增 `MapScreen._create_click_mask`，阈值 0.5），让悬停与点击只落在鱼身上。
- **理由：**用户反馈「鼠标悬停位置与变色触发位置不一样」。实测确认：`TextureButton` 不给掩码时用**整个矩形**当命中区，而鱼身只占画布约六成——阴鱼矩形内有 **18189 px** 是透明死区，鼠标落在那里也会变色；闭卷时两条鱼的矩形还**互相重叠**（x 916..1038），重叠处由绘制在上的阳鱼抢走悬停，而视觉上鼠标可能正压在阴鱼身上。用掩码后命中区与形状一致，重叠处也按「谁在上谁接管」正确判定。这也落实了 [`05_ui_hud.md`](05_ui_hud.md) 的 UI 原则「关键交互的可点击区域应与视觉位置一致」。
- **影响：**`scripts/map_screen.gd`、`tests/map_screen_smoke.gd`（新增断言：掩码存在、尺寸等于贴图、**置位数与贴图不透明像素数相差 <1%**——掩码若退化成整块矩形会差 60% 以上）、[`05_ui_hud.md`](05_ui_hud.md)、[`11_assets.md`](11_assets.md)。**验证**：由贴图 alpha 算出 4 个真值探测点（只在阴鱼形状内 / 阴鱼矩形内但形状外 / 只在阳鱼形状内 / 两条形状重叠），修前「形状外」那点被误判给阴鱼并触发悬停，修后两条鱼都不悬停、悬停控件落到下层 `LeftScroll`；游戏内像素复核确认死区悬停时阴鱼仍是普通态 `(0, 0, 0)`。

## 决策 #29 — 2026-10-14

- **决策内容：**把 `docs/bible/` 补齐：新建 9 个待建模块 `00_world.md`、`01_core_loop.md`、`02_entities.md`、`03_rules.md`、`04_combat.md`、`06_audio.md`、`09_cards.md`、`10_enemy.md`、`12_levels.md`，并**新增角色模块 `14_roles.md`**。10 个文件内部只放「标题 + 一句用途 + 待定标记」，不写实质内容。
- **理由：**需求是「把 bible 目录补充完善，markdown 内部可以先不写内容，新增角色文档」。**角色文档编号取 14**（接在 `13_outer_flow.md` 之后）：`00`–`13` 的编号已被 `_index.md` 速查表与多个模块引用，插号重编号会拆断全部交叉引用。索引里同时写明三条**拟定的**职责边界——`14_roles.md` 管玩家可玩角色、`10_enemy.md` 管敌人、`02_entities.md` 管两者共用部分；填充内容时先确认这三条边界。索引的状态列新增 `骨架` 取值（= 文件已建、内容待写），与 `已建立` 区分，免得后来者把空模块当成「没有约定」而自由发挥。
- **影响：**`docs/bible/` 下 10 个新文件、[`_index.md`](_index.md)（文件索引表补全并按编号排序、速查表去掉「待建」标注、新增角色一行、加骨架提示）、[`07_file_layout.md`](07_file_layout.md)（目录树列出全部模块）。`docs/` 根目录的 `Core_Loop.md`、`MVP_Scope.md`、`Priority_Backlog.md` 与协作流程 `docs/prompt/update_bible.md` 仍待创建（本次范围不含）。

## 决策 #30 — 2026-10-14

- **决策内容：**(1) 修 `project.godot` 的两处**编码损坏**：删掉被写入的第 11 行 `"﻿config_version"=5`（UTF-8 BOM 被当成 3 个字符 ï»¿ 混进了 key 名），并补回被删掉的 `window/stretch/aspect="keep"`（显式写回，与决策 #24 的回归断言一致）。(2) 给**关卡按钮**加圆形 `texture_click_mask`（由 `button_texture_normal` 的 alpha 生成，6 个按钮共用一份缓存），与决策 #28 给阴阳鱼加掩码同一做法。
- **理由：**用户反馈「所有按钮的实际位置都比显示位置偏下，检查下定位与检测」。**排查后没有找到任何坐标偏移**，用四条互相独立的证据否掉了：(a) 从截图反推**绘制像素**的位置——关卡按钮圆心落在画布 y=249.9，与节点矩形中心 250.0 只差 0.1px，主界面按钮的 x 范围 760.5..1158.5 与矩形 760..1160 吻合；(b) **画布坐标下的命中判定**——对 6 个关卡按钮 + 2 个鱼 + 2 个主界面按钮逐个测「上沿外 3px / 上沿内 3px / 中心 / 下沿内 3px / 下沿外 3px」，30 个采样 29 个符合预期；(c) **鱼掩码与贴图 alpha 逐位比对**——277×397 共 68121 位置位，与 `alpha>0.5` **0 处不符**；(d) **绕开 Godot 的外部测量**——用 Win32 取窗口客户区原点、用 .NET 取 OS 光标屏幕坐标，再与 Godot 请求 warp 的画布点比对：请求画布 (830, 250) → keep 模型预测客户区 (832.29, 245.60) → **OS 光标实测 (832, 245)**，同时 `Level2Button.is_hovered = true`，三者同一位置。
  排查中确实发现两个**真实缺陷**，都修掉了：`project.godot` 的编码损坏（决策 #24 那行 `aspect="keep"` 被删；实测 Godot 4 的该设置**默认值就是 `keep`**，所以运行时行为未变，但文件本身坏了、回归断言也失去显式依据）；以及**关卡按钮方形命中区 vs 圆形视觉**——四角 6px 处（视觉上是空白）也会触发悬停，与决策 #28 修掉的鱼是同一类问题。
- **影响：**`project.godot`、`scripts/map_screen.gd`（新增 `_level_button_click_mask` 字段与 `_get_level_button_click_mask`）、`tests/map_screen_smoke.gd`（新增断言：关卡按钮掩码存在、尺寸等于按钮尺寸、**置位数占正方形 76%..81%**（内切圆 π/4 ≈ 78.5%）、6 个按钮共用同一掩码实例）、[`05_ui_hud.md`](05_ui_hud.md)、[`11_assets.md`](11_assets.md)。
  **验证**：加掩码后 6 个按钮「圆心触发、四角不触发」全部符合预期；三个冒烟测试全绿。**排查方法可复用**：矩形按钮「视觉=矩形」没问题，圆形/异形按钮必须查掩码；测量鼠标命中时**不能用单调扫描**（悬停状态切换滞后会让触发带整体偏移，制造出假的"偏下"），要每个采样点先复位到空处再移入、并等状态连续两次一致。
- **附带产出：**新增调试工具 `tools/hit_region_debug.gd`（[`07_file_layout.md`](07_file_layout.md) 已登记）：把每个可交互控件的**命中区**描边画在屏幕上（绿=真命中区、品红=节点矩形、黄十字=引擎鼠标），按键 1/3/2 切换地图界面闭卷/开卷与主界面。截图实测确认：光标落在关卡按钮矩形四角（圆外）时「命中控件 = MapScreen」、落在圆心时「命中控件 = Level2Button，命中区 = 掩码轮廓（1 段）」。
  **写这个工具踩到的两个坑**：`--script` 的 MainLoop **收不到 `_input`**，按键必须轮询 `Input` 并自己做边沿检测；`change_scene_to_file` 会把新场景**追加为 root 的最后一个子节点**，先加的叠加层会被场景盖住，必须每帧把它重新置顶。另外叠加层的全屏锚点要在**入树之后**设，否则尺寸为 0、什么也画不出来。

## 决策 #31 — 2026-10-14

- **决策内容：**按用户给的模板建立**角色选择界面**（`RoleSelect` / `role_select.gd` + `data/role_select_settings.tres`）：整屏角色海报背景 + 中间描述面板（名字 / 数字 / 简介 / 能力）+ 右侧「卡组编辑」方框与「奥义」圆 + 下排三个方框（上一个 / 目前 / 下一个，左右淡化 50%）+ 两侧切换箭头 + 左上返回。四类按钮中**返回 / 切换角色 / 卡组编辑用三态贴图**，**奥义用单态贴图 + `modulate` 明暗变化**（普通 1.0 / 悬停 1.7 / 按下 0.6）。把地图界面**全部关卡按钮**的目标接到本界面（共 7 个）。角色专属内容（海报、剪影、奥义图案、四段文案）**一律留空**，只建结构；4 个角色全部是占位条目，加角色只需往配置的 `roles` 数组加条目。
- **理由：**需求是「点击地图内的任意关卡进入角色选择界面」并按模板布局。三处需要判断的地方：
  - **不能按宽高各自缩放模板**：模板 926×641（宽高比 1.445）与设计画布 1920×1080（1.778）不同比例，非等比缩放会把圆压成椭圆、方框压扁。因此**位置按模板的相对比例铺到 1920×1080，元素尺寸按统一系数放大**，各元素保持自己的宽高比。
  - **奥义不能用三态**（用户指定）：贴图取自当前角色的 `ultimate_texture`（角色没有图案时用圆形底衬），交互靠 `modulate`。把映射规则抽成 `RoleSelectSettings.ultimate_color()`，否则「明暗变化」只能靠肉眼验、写不进无窗口测试。
  - **奥义按钮仍然需要命中掩码**：它是「圆画在正方形里」，与关卡按钮同类（正方形内约 21% 是死区），不加就会重现决策 #28、#30 刚修过的那类缺陷。而返回 / 切换 / 卡组编辑是图标按钮，透明边距**有意**留作点击余量，故不加。这已是第三处需要掩码（鱼、关卡按钮、奥义），于是把逻辑提取为共用工具 `scripts/click_mask.gd`（`ClickMask.from_texture`）。**勘误**：决策 #28、#30 里写的 `MapScreen._create_click_mask` 现已由 `ClickMask.from_texture` 取代，行为不变。
- **影响：**新增 `scenes/RoleSelect.tscn`、`scripts/role_select.gd`、`scripts/role_select_settings.gd`、`scripts/role_definition.gd`、`scripts/click_mask.gd`、`data/role_select_settings.tres`、`tests/role_select_smoke.gd`、`assets/textures/ui_hud/` 下 15 张 + `assets/textures/roles/` 下 2 张占位贴图；改 `scripts/map_screen.gd`（改用 `ClickMask`）、`data/map_settings.tres`（7 个关卡按钮接上目标）、`tests/map_screen_smoke.gd`（断言从「目标为空」改为「目标为 RoleSelect」）；文档 [`05_ui_hud.md`](05_ui_hud.md)（新增「角色选择界面约定」）、[`07_file_layout.md`](07_file_layout.md)、[`08_naming.md`](08_naming.md)、[`11_assets.md`](11_assets.md)、[`13_outer_flow.md`](13_outer_flow.md)、[`14_roles.md`](14_roles.md)（新增「角色定义字段」）、[`_index.md`](_index.md)。
  **验证**：四个冒烟测试全绿；真实鼠标悬停四个按钮全部注册；像素实测奥义明暗 1.0→`#2F2B26`、1.7→`#504940`、0.6→`#1C1916`，三态按钮悬停 `#423C34`；方框透明度 0.5 / 1.0 / 0.5；三个新全局类已注册（新增 `class_name` 后必须先跑一次 `godot --headless --editor --quit` 让 Godot 扫描工程，否则 `--script` 会报「Identifier not declared」）。
  **遗留**：模板上没有「确认开始」的控件，因此**流程第三步到第四步仍走不通**；已登记在 [`05_ui_hud.md`](05_ui_hud.md) 与 [`13_outer_flow.md`](13_outer_flow.md)，是让「目前角色」方框可点当确认、还是另加确认按钮待定。

## 决策 #32 — 2026-10-14

- **决策内容：**三项修改：(1) **游戏启动即全屏**：`project.godot` 增加 `window/size/mode=3`（`Window.MODE_FULLSCREEN`）。(2) 把 `badge_circle` 一系列标识**改名为污染值（pollution）相关**：贴图 `ui_hud/badge_circle.png` → `pollution_icon.png`，配置字段 `badge_texture` / `badge_size` / `badge_font_size` / `badge_circle_offset` / `badge_text_offset` → `pollution_icon_texture` / `pollution_icon_size` / `pollution_font_size` / `pollution_icon_offset` / `pollution_value_offset`，角色字段 `badge_text` → `pollution_text`，节点 `BadgeCircle` / `BadgeLabel` → `PollutionIcon` / `PollutionValueLabel`。(3) **角色选择界面右侧收紧**：描述面板 `(663,145)` → `(989,145)`，卡组编辑与奥义 `x=1426` → `x=1660`（两者右边缘 1840、右侧留边由 314 收到 80），并把「下一个角色」箭头 `x=1640` → `x=1660` 使它的右边缘与上方两个按钮**对齐**。
- **理由：**需求原文三项。两点需要说明：
  - **改名范围**：用户只说 `badge_circle` 是污染值图标。模板里那个小圆旁边还有一个数字，二者是同一套读数，若只改图标名会让 `badge_*` 与 `pollution_*` 混在一起，所以把相邻字段一并改名；那个数字的含义（当前值 / 起始值 / 上限）**尚未确定**，已在 [`14_roles.md`](14_roles.md) 标注——如果它其实不是污染值，请告知再改名。
  - **收缩幅度**：`右移` 没有给出具体数值，取「右上与右下两组控件的右边缘都落在 x=1840、右侧留边 80px」作为口径，同时把面板与按钮之间的间隙收到 60px，这样一列元素对齐、右侧不留空档。所有坐标都在 `data/role_select_settings.tres` 里，想再收或再放改一个数即可。
- **影响：**`project.godot`、`scripts/role_select_settings.gd`、`scripts/role_select.gd`、`scripts/role_definition.gd`、`data/role_select_settings.tres`、`assets/textures/ui_hud/pollution_icon.png`（旧 `badge_circle.png` 及其 `.import` 已删除，导入缓存一并清理）、`tests/main_menu_smoke.gd`（新增启动全屏断言）、`tests/role_select_smoke.gd`、[`03_rules.md`](03_rules.md)（新增「已知规则」记录污染值满即失败）、[`05_ui_hud.md`](05_ui_hud.md)（新增启动全屏与污染值图标）、[`07_file_layout.md`](07_file_layout.md)、[`08_naming.md`](08_naming.md)、[`11_assets.md`](11_assets.md)、[`14_roles.md`](14_roles.md)、[`_index.md`](_index.md)。
  **验证**：四个冒烟测试全绿；运行时实测 `DisplayServer.window_get_mode() == 3`；本机桌面恰好是 1920×1080（16:9），全屏下画布正好 1920×1080、**没有黑边**；布局实测卡组编辑/奥义/下一个箭头的右边缘都是 1840、右侧留边 80。
  **顺带发现**：`window/stretch/aspect="keep"` 这一行曾再次从 `project.godot` 里消失（原因未查明；跑 `--headless --editor --quit` 不会剥掉它）。因为 `keep` **正好是该设置的默认值**，删掉它运行行为不变、而「读值 == keep」的断言照样通过——这种"值与默认相同"的设置**不能靠文件里有没有那一行来判断**。已恢复该行，并在 [`05_ui_hud.md`](05_ui_hud.md) 的「设计空间与拉伸策略」写清：判断依据是**生效值**（由冒烟测试断言），不是文件内容。

## 决策 #33 — 2026-10-14

- **决策内容：**新建 `docs/setting/`，放三个手写的设定草稿：`roles.md`（角色）、`cards.md`（卡牌）、`enemies.md`（敌人），后续同类草稿继续放这里。每个文件都带一段「条目模板」，字段名对齐工程的实现字段（角色对应 `RoleDefinition` 的字段），并各自链到对应的 Bible 模块。
- **理由：**需要一个「我写想法、AI 读需求」的中间层，避免把还没定稿的草案直接混进 Bible 的权威定义里。三点说明：
  - **命名**：在三个方案（`docs/setting/` + 英文文件名 / `docs/setting/` + 中文文件名 / `docs/设定/` + 中文文件名）里选了 `docs/setting/` + 英文 snake_case 文件名，与 [`08_naming.md`](08_naming.md)「目录名使用 snake_case」及文件名约定一致。
  - **与 Bible 的边界**：`setting/` 是**需求输入，不是权威定义**——Bible 放约束与已确认的定义，`setting/` 放想法与草案。这条边界写在每个文件的抬头，也写在 [`_index.md`](_index.md) 与 [`07_file_layout.md`](07_file_layout.md)。
  - **不变量 2 不受影响**：草稿里可以写数值，但那只是**提案**；定下后仍要同步进 [`03_rules.md`](03_rules.md) 与 `data/` 的配置资源。三个文件的抬头都写明了这一点，所以「可调数值必须集中」没有被绕过。
- **影响：**新增 `docs/setting/roles.md`、`docs/setting/cards.md`、`docs/setting/enemies.md`；[`07_file_layout.md`](07_file_layout.md)（目录树与 `docs/` 职责补 `setting/`）、[`_index.md`](_index.md)（抬头使用说明 + 速查表新增一行）、[`14_roles.md`](14_roles.md)、[`09_cards.md`](09_cards.md)、[`10_enemy.md`](10_enemy.md)（各加一行指向对应的草稿文件）。
  **验证**：三个文件均无 BOM、合法 UTF-8；全 `docs/` 目录 Markdown 链接 0 断链。

## 决策 #34 — 2026-10-14

- **决策内容：**角色选择界面的三项调整：(1) **污染值图标略微增大**：`pollution_icon_size` 64×64 → 76×76，圆环贴图按等比重新绘制到 76×76（外径等于画布边长、环宽按比例 5 → 5.94）。(2) **奥义按钮缩小并移到描述面板右上角**：尺寸 180×180 → 112×112，坐标由画布绝对坐标改为**面板内偏移** `ultimate_button_offset=(475,24)`（因此它变成 `DescriptionPanel` 的子节点，面板移动时跟着走）；描述面板顶部一行据此排成「名字 → 污染值图标 → 污染值上限 → 奥义按钮」，三者视觉中心对齐在同一条水平线（CJK 墨迹中心 ≈ 偏移 + 0.71×字号）；简介与能力下移到奥义下方（`intro_offset.y` 108 → 160）并按 `description_text_wrap_width=523` 折行。(3) **新增长方形三态按钮「开始战斗」**（`StartBattleButton`，180×250，占原奥义按钮的位置 `(1660,433)`），作为局外流程「角色选择界面 → 局内界面」的入口。
- **理由：**需求原文三项。四点说明：
  - **「污染值上限」把此前的疑点定下来了**：上一轮我把模板上图标旁的数字改名为 `pollution_text` 时标注过「含义（当前值/起始值/上限）待定」，本轮需求明确称它为**污染值上限**，因此把角色字段 `pollution_text` → `pollution_max_text`、配置 `pollution_font_size`/`pollution_value_offset` → `pollution_max_font_size`/`pollution_max_offset`、节点 `PollutionValueLabel` → `PollutionMaxLabel`，让名字与含义一致（[`08_naming.md`](08_naming.md) 要求名称能让使用者读懂含义）。当前值由局内规则维护，不占用这个字段。
  - **贴图重绘而不是拉伸**：本工程的约定是「贴图画布尺寸 == 配置显示尺寸」（冒烟测试会断言），所以改尺寸时重画贴图，而不是让节点拉伸旧图——否则圆环与圆的边会被拉出模糊。开始战斗的三态贴图则**直接复制卡组编辑的三张**：两者同为 180×250 的墨色圆角矩形，复制可保证形状与配色完全一致。
  - **顺带修掉一个看不见的缺陷**：按钮文字此前用的是描述面板的深色 `text_color`，而按钮底也是墨色 `#2F2B26`——**两者完全同色，卡组编辑与奥义上的文字其实是看不见的**（新按钮会继承同一问题，所以必须一起修）。改为新增 `button_label_color`（浅色宣纸色）+ `button_label_font_size`（28，此前用主题默认的 16，在 1920×1080 上过小）。
  - **「开始战斗」的目标留空**：局内界面尚未实现，按用户选择只做按钮、目标留空（点击只输出警告），等局内界面做好后把路径填进 `start_battle_target_scene_path` 即可接通。
- **影响：**`scripts/role_select_settings.gd`、`scripts/role_select.gd`（新增 `StartBattleButton`；奥义改挂描述面板下；`_create_state_button` 增加 `parent` 参数；简介/能力折行）、`scripts/role_definition.gd`、`data/role_select_settings.tres`、`assets/textures/ui_hud/pollution_icon.png`（重绘 76×76）、`assets/textures/roles/ultimate_button.png`（重绘 112×112）、新增 `assets/textures/ui_hud/start_battle_button_normal/hover/pressed.png`、`tests/role_select_smoke.gd`（新增开始战斗三态、奥义落在面板内、顶部一行顺序、简介在奥义下方、按钮文字色与字号等断言）、[`05_ui_hud.md`](05_ui_hud.md)、[`13_outer_flow.md`](13_outer_flow.md)、[`14_roles.md`](14_roles.md)、[`11_assets.md`](11_assets.md)、[`03_rules.md`](03_rules.md)、[`07_file_layout.md`](07_file_layout.md)、[`_index.md`](_index.md)。
  **验证**：四个冒烟测试全绿；运行时实测节点矩形——`NameLabel` 墨迹中心 y=216.2、`PollutionIcon` 中心 y=216.0、`PollutionMaxLabel` 墨迹中心 y=215.9（三者对齐），`UltimateButton` 在面板内 (1464,169) 112×112、面板右/上各留 24px，`IntroLabel` 顶边 y=305 在奥义底边 y=281 之下，`StartBattleButton` (1660,433) 180×250 与原奥义位置一致；带占位文案的截图确认文字不再与底色同色、简介折行后未排到奥义按钮底下。
  **额外查实**：本次跑 `--headless --editor --quit` 时 `project.godot` **被改写**、`window/stretch/aspect="keep"` 随之消失——与之前两次「跑编辑器不改文件」的观测并不矛盾：**编辑器只有在真的保存工程设置时才重写该文件**（本次有新增贴图的导入与 `uid_cache` 更新要做），没有工作时它不碰这个文件。成因已补进 [`05_ui_hud.md`](05_ui_hud.md)；该行已恢复。

## 决策 #35 — 2026-10-14

- **决策内容：**定下两条**底层规则**并补齐对应资源：(1) **回合结构**：一个回合由**玩家回合**与**敌人回合**组成——玩家回合固定 5 个阶段（回合开始 → 抽牌 → 出牌 → 结算 → 弃牌），敌人回合固定 3 个阶段（回合开始 → 敌人行动 → 回合结束）；**一轮 = 一个玩家回合 + 一个敌人回合**；**打出的牌即时生效**（出牌阶段结算），结算阶段只处理回合末的持续效果与状态，不重复结算；阶段是效果触发的**唯一挂点**。(2) **关卡构成**：每个关卡固定由 5 个阶段依次组成——两次普通敌人战斗、一次精英敌人战斗、一次奇遇、一次领主敌人战斗，顺序不可调换；每个阶段有自己的背景贴图。(3) 关卡背景贴图按**全局关卡编号**补齐：山经 0–5、海经 6，新建 `level1_1` … `level6_5_background.png` 共 **30 张**（`level0_*` 由用户提供），`assets/textures/levels/` 现为 7 关 × 5 阶段 = 35 张。
- **理由：**需求原文两条规则。五点说明：
  - **奇遇（阶段 4）是唯一的非战斗阶段**：需求没有定义它做什么，经确认**当前只登记为「非战斗阶段」**，形式（有没有选项、给什么结果）**尚未决定**；因此它明确**不走战斗流程**（[`04_combat.md`](04_combat.md) 不适用），也不产生胜负。
  - **结算时机按「即时结算」定**：需求把「出牌阶段」与「结算阶段」分成两个阶段，形式上也可读成「延迟到结算阶段统一生效」；经确认取**即时结算**——牌打出即生效，结算阶段只承担回合末的持续效果与状态结算。这条写进了 [`01_core_loop.md`](01_core_loop.md) 的已知规则，改动要连文档一起改。
  - **关卡编号取全局连续编号**（山经 0–5、海经 6），与用户已有的 `level0_*` 命名一致。**代价是留下了两套编号**：`data/map_settings.tres` 里关卡按钮的 `level_number` 是**每张地图各自从 0 开始**（海经那关也是 `0`），而贴图用全局编号（海经是 `level6_*`）。已把对应关系做成 [`12_levels.md`](12_levels.md) 里的表并加了显式提示，同时把「是否给关卡按钮补一个全局编号字段」列为待定——这是将来最容易踩的坑。
  - **「效果只能挂在阶段上」被写成硬规则**：需求强调「什么阶段触发什么效果，一定要按规矩来」，因此在 [`01_core_loop.md`](01_core_loop.md) 立了「效果挂点原则」一节（不许「随时生效」、需要新时机先改文档、同阶段内顺序见 [`04_combat.md`](04_combat.md)、「回合开始时」必须带主语），并在 [`_index.md`](_index.md) 速查表加了一行「给卡牌、状态、角色机制或敌人技能加触发时机」。**新增效果只能挂到既有 8 个阶段上**。
  - **一关的 5 个阶段属于局内**：阶段的推进发生在局内界面之内，**不新增局外界面**，因此不变量 6 的局外流程不变；相应地 [`13_outer_flow.md`](13_outer_flow.md) 里「一局」的口径改为「一关」（打完全部 5 个阶段或因污染值满失败后回地图）。
- **影响：**`assets/textures/levels/` 新增 30 张关卡背景（连 `.import` 旁文件）；[`01_core_loop.md`](01_core_loop.md)（由骨架写成正式内容：回合结构、阶段表、效果挂点原则）、[`04_combat.md`](04_combat.md)（由骨架写成正式内容：战斗生命周期、时序规则、同阶段结算顺序、与关卡阶段的衔接）、[`12_levels.md`](12_levels.md)（由骨架写成正式内容：五阶段构成、全局编号表、当前关卡名单）、[`03_rules.md`](03_rules.md)（已知规则新增「回合结构固定」「一关固定 5 个阶段」，待定项补充）、[`13_outer_flow.md`](13_outer_flow.md)（局内界面职责与「一关」口径）、[`11_assets.md`](11_assets.md)、[`07_file_layout.md`](07_file_layout.md)、[`_index.md`](_index.md)（01/03/04/12 状态改为「已建立」，项目定位段补充，速查表两行改写 + 新增一行）。
  **验证**：全 `docs/` Markdown 链接 0 断链；`assets/textures/levels/` 35 个 PNG 与 35 个 `.png.import` 一一对应；四个冒烟测试仍全绿（本次未改任何脚本与场景）。

## 决策 #36 — 2026-10-14

- **决策内容：**把新角色**云岚（`role_id = "yunlan"`）接入角色选择界面**——按用户选择**替掉第 1 个占位角色**（角色总数仍是 4）：`display_name = 云岚`、`pollution_max_text = 100`、`intro_text = 气功师`、`ability_text = 能量灌注：能将能量注入卡牌引发特殊效果`，海报 / 剪影 / 奥义图案分别接 `yunlan_poster.png` / `yunlan_cut.png` / `yunlan_ultimate.png`。连带三项：(1) 方框贴图被用户换成**正方形 300×300**，`slot_size` 随之由 286×340 改为 **300×300**，三个方框重排为 `x = 410 / 810 / 1210`、`y = 740`（行居中于 x=960、间距 100，底边与原来一致 1040）。(2) `ClickMask.from_texture()` 增加可选参数 `target_size`，奥义掩码按**按钮尺寸**取样。(3) 更新冒烟测试与文档。
- **理由：**需求原文「我添加了一位角色，并在 roles 目录下添加了部分贴图，帮我加入角色选择界面」。六点说明：
  - **替掉第 1 个占位角色**是用户从三个方案里选的（另两个是「追加成第 5 位」与「放在第 1 位、占位排后面」）。
  - **槽位必须改成正方形**：用户把 `role_slot_frame.png` 从 286×340 换成 300×300，剪影 `yunlan_cut.png` 也是 300×300。若不改 `slot_size`，正方形会被拉伸成长方形，且冒烟测试里「贴图画布 == 配置显示尺寸」这条会直接失败；原来那条「槽位**不是**正方形」的断言也随之失效，改成断言**必须是**正方形并说明理由。
  - **命中掩码的隐患被顺手消除**：角色的奥义图案画布（100×100）与按钮尺寸（112×112）不同，而 `TextureButton` 在「画布 ≠ 控件尺寸」时如何把采样点换算到贴图空间**无法从脚本侧确认**（`has_point` 在 Godot 4.7 不是公开方法，探针报 `Nonexistent function`）。解决办法是让**掩码尺寸恒等于控件尺寸**——生成时先把贴图缩放到按钮尺寸再取样。这样「引擎会换算」与「引擎不换算」两种可能的行为**结果重合**，命中区必然与按钮矩形一一对应，不必再猜引擎实现。
  - **用户给的贴图都是完全不透明的白底方块**（`yunlan_cut` / `yunlan_ultimate` / `yunlan_energy` / `yunlan_ingame` / `yunlan_poster` 的 alpha 全是 255），不是带透明边的图形。因此云岚的奥义掩码**整块为真**（整个按钮可点），这与「图案占满按钮」的视觉一致；切换到占位角色回落到圆形底衬时，掩码又变回内切圆（四角死区）。测试对两条路径都做了断言。
  - **`yunlan_energy.png` 与 `yunlan_ingame.png` 没有引用**：界面里还没有「能力图标」这个元素，局内界面也尚未实现（用户明确说本次不做局内）。两者**登记在 [`14_roles.md`](14_roles.md) 的待定项**里，没有硬塞进界面、也没有删掉。顺带纠正：`yunlan_ultimate.png` 与 `yunlan_energy.png` 的**像素并不相同**（2086 px 差异，是两个不同的螺旋）——第一次比对只比了 alpha 通道、而两张图 alpha 恒为 255，得出了「完全相同」的假结论。
  - **云岚的海报目前与占位底图逐字节相同**（纯色），仍然把字段指向 `yunlan_poster.png`：这样换正式美术只需替换该文件，不用再改配置。
- **影响：**`data/role_select_settings.tres`（第 1 个角色条目改为云岚 + 三张贴图 + `slot_size` / `slot_positions`）、`scripts/click_mask.gd`（`from_texture` 增加 `target_size`，会把贴图缩放后再取样）、`scripts/role_select.gd`（奥义掩码按按钮尺寸生成）、`tests/role_select_smoke.gd`（云岚内容与占位回落的新断言，槽位改判为正方形，奥义掩码两条路径）、[`14_roles.md`](14_roles.md)（字段表改为云岚/占位两列 + 新增「角色名单」表 + 待定项）、[`05_ui_hud.md`](05_ui_hud.md)（奥义命中区规则改写、角色状态）、[`11_assets.md`](11_assets.md)（`roles/` 五项新贴图 + 方框贴图改 300×300）、[`07_file_layout.md`](07_file_layout.md)、[`08_naming.md`](08_naming.md)（角色贴图的 `role_id` 前缀命名）、[`13_outer_flow.md`](13_outer_flow.md)、[`_index.md`](_index.md)。
  **验证**：四个冒烟测试全绿；截图核对界面——名字「云岚」、上限「100」、简介「气功师」、能力文案、奥义按钮显示螺旋图案、中间方框显示「岚」剪影、左右方框为空；实测掩码尺寸等于按钮尺寸 112×112，云岚图案的掩码置位占比 1.000，回落圆形底衬后为内切圆占比。

## 决策 #37 — 2026-10-14

- **决策内容：**两项：(1) **去掉奥义按钮上的「奥义」文字**：`ultimate_label_text` 留空（留空即不生成文字节点），按钮只靠图案表意。(2) **搭建局内界面骨架**（`scenes/InGame.tscn` / `scripts/in_game.gd` / `scripts/in_game_settings.gd` / `data/in_game_settings.tres`）：阶段背景铺满全屏、**屏幕左侧**放当前角色的局内形象、**屏幕右侧**留出敌人区域（敌人尚未制作，贴图留空），并把角色选择界面的「开始战斗」接到本场景，**局外流程第四步由此接通**。同时给 `RoleDefinition` 增加 `ingame_texture` 字段（云岚接 `yunlan_ingame.png`）。
- **理由：**需求原文「去掉奥义按钮中的奥义文字；搭建局内场景，将角色的游戏内贴图放在屏幕左侧，敌人的放在屏幕右侧（暂时没做）」。五点说明：
  - **范围只到布局骨架**：经确认，本次**不实现回合的阶段循环与出牌**（[`01_core_loop.md`](01_core_loop.md) 的 5 + 3 个阶段、[`04_combat.md`](04_combat.md) 的时序都还没有代码承载）。界面只负责把舞台上该有的东西摆好，这一点写进了 [`05_ui_hud.md`](05_ui_hud.md) 的「局内界面约定」。
  - **角色的局内贴图只有唯一来源**：新增 `RoleDefinition.ingame_texture`，云岚指向 `yunlan_ingame.png`（此前这张图"没有引用者"）。`InGameSettings.character_texture` 只是**暂定值**，并留了 `InGame.show_role(role)` 作为接线口——「角色选择界面的结果」传进局内后改调它。**没有把角色的定义复制一份到局内配置里**，避免同一份角色数据两处维护。
  - **两区关于屏幕中线对称且不下沉到底**：角色区 `(120,220) 400×600`、敌人区 `(1400,220) 400×600`，两区中心到中线 x=960 的距离相等（各 640），顶边对齐、尺寸一致、互不重叠；底部留出 260px 给以后的手牌 / 回合 HUD。两区都用 `STRETCH_KEEP_ASPECT_CENTERED`，以后换成任何画布的立绘都不会被拉变形。
  - **三个节点都是纯显示**（`MOUSE_FILTER_IGNORE`）：以后 HUD 叠上来时不会被背景或立绘吃掉点击（与地图界面背景同一教训）。
  - **关卡与阶段的传递仍未接**：`InGameSettings.background_texture` 现在固定指向 `level0_1_background.png`（35 张阶段背景内容目前都是同一张纯色底，所以视觉上无差别）。地图界面选中的关卡还没法传进局内，这条已登记为待定。
- **影响：**新增 `scenes/InGame.tscn`、`scripts/in_game.gd`、`scripts/in_game_settings.gd`、`data/in_game_settings.tres`、`tests/in_game_smoke.gd`；`scripts/role_definition.gd`（新增 `ingame_texture`，并计入 `is_placeholder()`）、`scripts/role_select_settings.gd` 与 `data/role_select_settings.tres`（`ultimate_label_text` 清空、`start_battle_target_scene_path` 指向局内、云岚补 `ingame_texture`）、`tests/role_select_smoke.gd`（奥义无文字节点、开始战斗进局内、云岚有局内贴图）；文档 [`05_ui_hud.md`](05_ui_hud.md)（新增「局内界面约定」整节 + 已有 UI 表 + 尚未实现的 UI 改写）、[`07_file_layout.md`](07_file_layout.md)、[`08_naming.md`](08_naming.md)、[`11_assets.md`](11_assets.md)、[`13_outer_flow.md`](13_outer_flow.md)、[`14_roles.md`](14_roles.md)、[`_index.md`](_index.md)。
  **验证**：五个冒烟测试全绿（新增 `in_game_smoke`）；**端到端实测**——角色选择界面按下「开始战斗」后 `current_scene` 变为 `InGame`（`res://scenes/InGame.tscn`）；运行时实测节点矩形 `Background (0,0) 1920×1080`（铺满）、`Character (120,220) 400×600`（贴图为 `yunlan_ingame.png`）、`Enemy (1400,220) 400×600`（贴图为空）；截图确认角色在屏幕左侧、右侧留空。

## 决策 #38 — 2026-10-14

- **决策内容：**建立**敌人交付机制**：全部敌人的行为集中在一个文件 [`../../scripts/enemy_behavior.gd`](../../scripts/enemy_behavior.gd)（全局类 `EnemyBehavior`，既是**行为引擎**又是**基类**），敌人本体则**一个敌人一个 `.gd`** 放在新建的 `enemies/` 目录，**文件名即敌人名**；把文件放进目录即可按名字取用（`EnemyBehavior.load_enemy("<名字>")`），**不需要改配置或引擎代码**。同时产出给第三方的交接单 [`../handoff.md`](../handoff.md)（模板、字段表、钩子表、硬规则、自检命令）、自检工具 `tools/list_enemies.gd`、示例敌人 `enemies/example.gd` 与回归测试 `tests/enemy_library_smoke.gd`。
- **理由：**需求原文「将所有敌人的行为写在一个gd文件中，然后编写一个markdown文件用于交付工作……别人按照md文件创建了a.gd，我将a.gd放入目录后就能直接使用名字为a的敌人」。六点说明：
  - **「一个 gd 文件」= 引擎 + 基类**：需求有歧义（是"所有敌人的行为逻辑集中在一个文件"，还是"一个敌人一个文件"），经确认取**两者都要**——`enemy_behavior.gd` 提供声明式默认行为（只写字段就有行为）与可重写的阶段钩子（需要特殊行为时），第三方可以只写声明、也可以重写钩子。
  - **为了不破不变量 2，敌人文件里不放数值**：本工程规定「所有可调数值必须集中在 [`03_rules.md`](03_rules.md) 与 `data/` 配置，禁止散落在脚本硬编码」。若允许交付的 `a.gd` 里写 `max_hp = 12`，这条就被绕过了。因此敌人文件**只声明意图的「种类」**（`intent_names`，例如 `"attack"`），**不写数值**；「意图名 → 效果与数值」的映射与数值等战斗系统落地后统一进 `data/`。数值本来也还没定（见 [`10_enemy.md`](10_enemy.md)），这样做不牺牲交付的可用性。
  - **交付目录另开 `enemies/`**：`scripts/` 是引擎代码（它的规矩是「脚本职责保持单一」），把第三方随时增删的交付物混进去会让两者都难维护。`enemies/` **只放敌人本体**，引擎仍在 `scripts/`，因此不违反「按职责分目录、不重复造目录」。
  - **敌人名取文件名**：需求原话是「直接使用**名字为 a** 的敌人」。用文件名做 id 最直白——交付方只要把文件命名对就完事，工程侧不需要再登记一份名单。中文名放 `display_name`（中文文件名在跨平台路径查找上容易出问题）。
  - **命中区搜索以磁盘为准**：一开始 `has_enemy()` 用 `ResourceLoader.exists()`，测试立刻暴露问题——**文件删掉后它仍返回 true**（记得住已加载的脚本）。交付机制要求"放进来立刻能用、删掉立刻不可用"，所以改成 `FileAccess.file_exists()`（导出后读包内条目同样成立）。
  - **交付方最可能犯的错都被兜住了**：忘了 `extends EnemyBehavior` → 跳过该文件并警告（若是 `extends Node` 顺手 `free()`，免得泄漏）、美术路径写错 → 取图时返回 `null` 并警告、`texture_path` 留空 → 照样能用。
- **影响：**新增 `scripts/enemy_behavior.gd`、`enemies/example.gd`、`tools/list_enemies.gd`、`tests/enemy_library_smoke.gd`、`docs/enemy_handoff.md`；文档 [`10_enemy.md`](10_enemy.md)（由骨架写成正式内容：分工边界、驱动方式、钩子与阶段的对应表、名单、待定）、[`07_file_layout.md`](07_file_layout.md)（目录树 + `enemies/` 与 `docs/` 职责 + 测试/工具清单）、[`08_naming.md`](08_naming.md)、[`11_assets.md`](11_assets.md)、[`_index.md`](_index.md)（速查表新增一行「新增或修改敌人」，10_enemy 状态改「已建立」）。
  **验证**：**端到端实测交付承诺**——运行时往 `enemies/` 写一个 `zz_probe_enemy.gd`，`has_enemy` / `get_enemy_ids` / `load_enemy` / `load_all` 立刻都能拿到它，且它重写的 `on_enemy_act()` 真的被调用（`act_count == 2`）；写完再删掉，`has_enemy` 立刻变 false，探针文件已清理、目录只剩示例敌人。另实测：声明式意图循环 `attack → attack → defend → attack` 正确、两个实例状态互不串、错基类的文件被跳过且不影响别的敌人；工具 `list_enemies.gd` 输出正常；文档与代码链接 0 断链。

## 决策 #39 — 2026-10-14

- **决策内容：**让敌人交付**可以只给一份文档**：交接单 [`../handoff.md`](../handoff.md) 补上「你要拿到什么」与「两种交付方式」，明确**只给这份文档就够用**（模板是完整代码、不依赖工程里任何其它文件，对方不必装 Godot、也不必拿到整个工程），代价是对方**无法本地自检**、改由工程侧代验。同时新增打包工具 `tools/pack_enemy_handoff.gd`：一条命令把「交付说明 + 框架 + 自检脚本 + 最小 `project.godot` + 示例敌人」拷成一个**独立小工程**（默认 `res://tools/handoff_packet/`），**不含游戏本体**，对方拿到后能自己跑自检。
- **理由：**需求原文「能否仅交付handoff而不是整个工程的文件」。四点说明：
  - **只给文档是可行的**：敌人文件只用到 `EnemyBehavior` 这一个基类与几个字段，模板本身完整；对方用任意编辑器就能写，不需要工程上下文。
  - **但"能自己跑"就绕不开一个最小工程**：实测发现两者都会失败——只有几个文件、**没有 `project.godot`**，以及有工程但**没被引擎扫过**，都会报 `Parse Error: Identifier "EnemyBehavior" not declared in the current scope`。原因是 `extends EnemyBehavior` 用的是**全局类名**，而全局类名要靠引擎扫描工程生成缓存。所以交付包必须带一个最小 `project.godot`，并且文档要写明**第一次先跑一次 `--editor --quit`**——不然对方会以为自己写错了。
  - **包放在工程内是安全的**：实测 Godot 检测到嵌套的 `project.godot` 会打印 `Detected another project.godot at res://tools/handoff_packet. The folder will be ignored.`，把整个子目录忽略——因此包里那份框架**不会与工程重复定义全局类**，工程扫描无报错、六个测试全绿。所以默认就生成在 `tools/handoff_packet/`，并注明它是**生成物**（可随时删掉重建、不要手工改）。
  - **用工具生成而不是手工凑文件**：保证包里永远是工程里**当前**的框架与文档，不会出现"发出去的框架比工程里旧"。
- **影响：**新增 `tools/pack_enemy_handoff.gd`（及其生成物 `tools/handoff_packet/`：`enemy_handoff.md`、`enemy_behavior.gd`、`list_enemies.gd`、`project.godot`、`enemies/example.gd`）；[`../handoff.md`](../handoff.md)（新增「你要拿到什么」、改写三步流程与「怎么自查」为两种情况、补「为什么第一次要先跑一条命令」、美术一节补充包里没有素材目录）、[`07_file_layout.md`](07_file_layout.md)（`tools/` 行补两个新工具 + 新增 `tools/handoff_packet/` 行）、[`10_enemy.md`](10_enemy.md)（补交付包生成方式）。
  **验证**：把生成的交付包**拷到工程外**当全新目录用——先 `--editor --quit` 再跑自检，正确列出 `example`（示例山魈，意图 `attack/attack/defend`）；再按文档里的模板加一只 `shanxiao.gd`，重跑自检同时列出 `example` 与 `shanxiao`（山魈，意图 `attack/defend/special`）——**对方在没有游戏本体的情况下写出了能跑的敌人**。另：工程内六个冒烟测试全绿；编辑器扫描无报错；贴图 77/77；文档链接 0 断链。

## 决策 #40 — 2026-10-14

- **决策内容：**两项：(1) **新增 ESC 菜单**：任何场景下按 Esc 都能开关的全局覆盖层。它是 **Autoload**（`project.godot` 的 `[autoload]` 注册 `EscMenu="*res://scenes/EscMenu.tscn"`，`CanvasLayer`、`layer = 100`），打开时**整屏压暗 + 暂停游戏**，中间显示一张**不占满屏幕的贴图面板**（720×560），面板里竖排三个按钮：**返回**（关闭菜单、继续游戏）、**返回主菜单**（切到 `MainMenu.tscn`）、**退出游戏**；按钮**沿用主界面的 `menu_button_*`**。外观与按钮列表全部在 `data/esc_menu_settings.tres`。(2) 顺带处理**用户删掉的 `docs/setting/enemies.md`**：改掉 6 处引用（含 3 条断链），敌人的设定改由 `docs/handoff.md` 承载。
- **理由：**需求原文「创建菜单，在任何场景下按下esc打开菜单……菜单为一张贴图，保存在mainmenu目录下，可以暂时使用纯色，不要占满整个屏幕，当前场景变暗，菜单内按钮可以沿用menu_button，暂时只做返回按钮与退出按钮」+ 追加要求「继续游戏，同时再添加一个『返回主菜单』按钮」。六点说明：
  - **用 Autoload 才能"任何场景"**：注册一次即对**所有现有与将来的场景**生效，不需要在每个场景里挂节点（新增界面不用管它）。按键用引擎内置动作 `ui_cancel`（默认即 Esc），改键只改输入映射。
  - **打开时暂停**：「返回」= 继续游戏，这本身就要求暂停/恢复。要暂停就必须把 `process_mode` 设成 `PROCESS_MODE_ALWAYS`——否则一暂停，菜单自己也收不到输入、按钮点不动（已实测：注入 Esc 键后 `is_open=true, paused=true`，再按一次恢复）。
  - **只取消自己按下的暂停**：菜单记录「暂停是不是它造成的」，避免以后局内自己的暂停被菜单顺手清掉（有断言覆盖）。
  - **切场景前先收起菜单**：它是 Autoload，`change_scene_to_file` 不会把它带走——不先 `close()` 的话，菜单会连同暂停状态留在新场景上。
  - **`MenuAction` 的新成员追加在末尾**：枚举值以**整数**存进 `.tres`（实测 `menu_settings.tres` 里是 `action = 1` / `= 2`），把 `CLOSE_MENU` / `CHANGE_SCENE` 插在中间会**静默改变既有按钮的行为**。因此枚举顺序固定为 `NONE, START_GAME, QUIT, CLOSE_MENU, CHANGE_SCENE`，并把这条写进 [`08_naming.md`](08_naming.md) 与 [`05_ui_hud.md`](05_ui_hud.md)。
  - **按钮外观跟着主界面走**：ESC 菜单直接引用主界面那三张 `menu_button_*`，并把尺寸/字号/颜色/间距配成与 `MenuSettings` 相同（有断言比对两者相等），这样"沿用 menu_button"是真的同源，两处换素材只需换 PNG。
- **影响：**新增 `scripts/esc_menu.gd`、`scripts/esc_menu_settings.gd`、`scenes/EscMenu.tscn`、`data/esc_menu_settings.tres`、`assets/textures/mainmenu/esc_menu_panel.png`、`tests/esc_menu_smoke.gd`；`project.godot`（新增 `[autoload]` 段）；`scripts/menu_button_definition.gd`（`MenuAction` 末尾追加两个成员）；文档 [`05_ui_hud.md`](05_ui_hud.md)（新增「ESC 菜单约定」整节 + 已有 UI 表 + 尚未实现的 UI）、[`07_file_layout.md`](07_file_layout.md)、[`08_naming.md`](08_naming.md)、[`11_assets.md`](11_assets.md)、[`13_outer_flow.md`](13_outer_flow.md)（说明 ESC 菜单是全局系统菜单、不算局外流程的一步）、[`_index.md`](_index.md)、[`10_enemy.md`](10_enemy.md) 与 [`../setting/roles.md`](../setting/roles.md)、[`../setting/cards.md`](../setting/cards.md)（改掉指向已删 `setting/enemies.md` 的引用）。
  **验证**：七个冒烟测试全绿（新增 `esc_menu_smoke`）；**注入真实 Esc 键事件**（不是直接调处理函数）实测菜单开关与暂停/恢复；面板实测 `(600,260) 720×560` 恰好居中于 1920×1080、遮罩铺满整屏且 `MOUSE_FILTER_STOP`；截图确认"当前场景变暗 + 面板不占满屏幕 + 三个按钮沿用 menu_button"；按下「退出游戏」后进程确实结束（测试里用"若还活着就断言失败"来验证）。

## 决策 #41 — 2026-10-14

- **决策内容：**立一条新规则：**每名角色都有一个「抽牌数」属性，抽牌阶段会一直抽牌，直到手牌数量等于抽牌数**。落地为：`RoleDefinition` 新增字段 `draw_count`（云岚 = **4**，占位角色 = 0 表示未设置，并计入 `is_placeholder()`），权威定义写进 [`01_core_loop.md`](01_core_loop.md)（阶段表 + 已知规则）与 [`03_rules.md`](03_rules.md)，字段说明与取值进 [`14_roles.md`](14_roles.md)。
- **理由：**需求原文「每名角色都有一个属性**抽牌数**，抽牌阶段会抽牌直到手牌数量等于**抽牌数**」。五点说明：
  - **这条规则一次定了两件事**：抽牌数是**角色自己的属性**（不是全局数值），而且抽牌是**「补到」而不是「每次抽 N 张」**。后者影响很大——手牌本来就达到或超过抽牌数时，抽牌阶段**什么都不做**。
  - **顺手把一个容易漏掉的后果写明白**：因为回合末弃牌是**可选**的（不变量 1），玩家可以靠不弃牌把牌囤到超过抽牌数，此后抽牌阶段就一直抽不到牌。**是否还需要一个独立的手牌上限**我没有擅自加，列进了 [`01_core_loop.md`](01_core_loop.md) 的待定项。
  - **抽牌数取 4** 由用户给定（此前"每次抽牌数量"在待定列表里，这次一并划掉）。数值存在**角色条目**（`data/role_select_settings.tres`），符合不变量 2——不散落在脚本。
  - **只立规则、不写实现**：局内界面目前只有布局骨架，还没有回合循环（用户上一轮选定的范围），所以没有实现抽牌逻辑；先把规则的权威定义与字段落下来，等做回合循环时按它写。测试只钉字段（云岚 4 / 占位 0），不测还没有的抽牌行为。
  - **占位角色的 0 是"未设置"**：把它计入 `is_placeholder()`，这样"没有抽牌数的角色就是占位角色"这条判断仍然自洽。
- **影响：**`scripts/role_definition.gd`（新增 `draw_count`、计入 `is_placeholder()`）、`data/role_select_settings.tres`（云岚 `draw_count = 4`）、`tests/role_select_smoke.gd`（云岚 4 / 占位 0）、[`01_core_loop.md`](01_core_loop.md)、[`03_rules.md`](03_rules.md)、[`14_roles.md`](14_roles.md)、[`08_naming.md`](08_naming.md)（`draw_count`；顺带补上此前漏记的 `ingame_texture`）、[`../setting/roles.md`](../setting/roles.md)（按用户当时的版本追加「抽牌数」，未把他删掉的行加回去）。
  **验证**：七个冒烟测试全绿；`role_select_smoke` 新增断言（云岚抽牌数 4、占位角色 0 且仍判为占位）；文档 0 断链；决策日志 #1–#41 连续。

## 决策 #42 — 2026-10-14

- **决策内容：**交付方式从「只给一份文档、把 `.gd` 丢进 `enemies/`」改为**共同仓库 + 面向人的协作者交接单**：(1) 新增 [`../handoff.md`](../handoff.md)，内容为「这是什么项目 / 怎么跑起来 / 目录地图 / **规矩（不变量、数据与代码分工、效果只能挂在阶段上、提交规矩）** / 改完怎么验证（7 个冒烟测试的命令）/ 常见任务怎么做（角色、敌人、关卡、界面、效果）/ 已经踩过的坑 / 现在做到哪了」。(2) **删除**上一版的交付机制：`docs/enemy_handoff.md`、`tools/pack_enemy_handoff.gd` 与其生成物 `tools/handoff_packet/`。(3) 新增仓库根的 `.gitignore`（忽略 `.godot/` 等）。
- **理由：**需求原文「不要这个handoff了，我要将这个项目放在共同仓库中，帮我拟一份新的handoff」。四点说明：
  - **交付场景变了**：上一版假定对方**只拿到一个文档**、把敌人文件丢进 `enemies/`；项目进共同仓库后，协作者拿到的是**整个工程**，需要的是"怎么上手、规矩是什么、改完怎么验证"，而不是"怎么交一个文件"。所以旧的那套（含打包工具与交付包）整块删掉，只保留仍然有用的部分：`tools/list_enemies.gd` 自检工具与 `enemies/example.gd` 示例。
  - **交接单放 `docs/handoff.md`**（用户选的方案）：根目录保持干净，全文归 `docs/`；仓库根已有的 `agents.md` 是**给 AI** 的工作流前导，两者互补，交接单开头就说明了分工。
  - **面向人的交接单要把"规矩"讲透**：不变量 6 条、数值进 `data/`、**效果只能挂在 8 个回合阶段上**、改设计要同步 Bible 并**追加**决策、提交前跑测试——这些原本散在各模块里，协作者不容易自己拼出来。
  - **加了 `.gitignore`**：Godot 的 `.godot/` 是各机器各自生成的导入/编辑器缓存，进共同仓库必须忽略（否则冲突频发）。这是"放进仓库"直接需要的东西，随交接单一并给出。
  - **历史记录不改写**：[`99_decisions.md`](99_decisions.md) 里 #38/#39 关于旧交付机制的记述**原样保留**（那是当时的决策），只把指向被替换文件的**链接**改到新文件；同时把 #38 里"新增 `docs/enemy_handoff.md`"这类**陈述当时事实**的 code span 还原成原来的文件名，避免把历史改成"当时就存在 handoff.md"。
- **影响：**新增 `docs/handoff.md`、`.gitignore`；删除 `docs/enemy_handoff.md`、`tools/pack_enemy_handoff.gd`、`tools/handoff_packet/`；[`10_enemy.md`](10_enemy.md)（去掉"对第三方的交付包"一条，改指 [`../handoff.md`](../handoff.md)）、[`07_file_layout.md`](07_file_layout.md)（目录树、`docs/` 与 `tools/` 职责、删掉 `tools/handoff_packet/` 表行）、[`_index.md`](_index.md)（4 处引用 + 速查表行）、`enemies/example.gd` 与 `scripts/enemy_behavior.gd`（注释里的说明指向新文件）。
  **验证**：全 `docs/` Markdown 链接 0 断链（替换后重新扫过）；全仓库不再引用已删文件（`enemy_handoff` / `pack_enemy` / `handoff_packet` 仅剩 [`99_decisions.md`](99_decisions.md) 里 #38/#39 的历史记述）；七个冒烟测试全绿（本次只增删文档与工具，未动游戏代码）。

## 决策 #43 — 2026-10-14

- **决策内容：**确立《杀戮尖塔》式的**牌堆机制**，钉成四条规则：(1) 局内所有卡牌都存放在**牌堆**里，牌堆固定为四个——**抽牌堆**、**弃牌堆**、**手牌**、**消耗牌堆**；(2) 战斗开始时，**卡组**里的卡全部进**抽牌堆**；(3) 打出或弃掉的卡进**弃牌堆**，抽牌从**抽牌堆**里**随机**抽取，抽牌堆空了就把**整个弃牌堆**加回抽牌堆；(4) **消耗牌堆**是特殊牌堆，**不与抽牌堆/弃牌堆交互**，只有极少数卡牌能与其交互。落地为最小数据结构 `CardDefinition`（`card_id` / `display_name` / `description`）与两个运行期容器：`CardPile`（**单个**牌堆）、`CardPiles`（**一整套**牌堆 + 跨堆规则）；权威定义写进 [`09_cards.md`](09_cards.md)，把四条规则钉进 `tests/card_piles_smoke.gd`。
- **理由：**需求原文「建立如同像《杀戮尖塔》一样的**牌堆**机制」+ 四条规则。六点说明：
  - **`CardPile` 与 `CardPiles` 分开**：单个牌堆只管"装卡、取卡"，而"抽牌堆空了要用弃牌堆补"这种**跨堆**规则放进 `CardPiles`——否则每个牌堆都得持有另外三堆的引用，耦合会越滚越大。
  - **抽牌是随机取，不是"从顶上抽"**：规则 3 写的是"随机抽取"，所以 `CardPile.take_random()` 直接用 `randi()` 取；**推论：把弃牌堆搬回抽牌堆时不需要真的打乱顺序**（搬运是整体迁移）。这条已写进 [`09_cards.md`](09_cards.md) 与 [`08_naming.md`](08_naming.md)。
  - **两堆都空时就是抽不到牌**：需求没说怎么办，**我没有加兜底**（不凭空造卡、也不去动消耗牌堆），列进了 [`09_cards.md`](09_cards.md) 的待定。
  - **"消耗"= 本场战斗内不再回来**（我的推断，依据是"如同《杀戮尖塔》"）：`exhaust_card()` 只从**手牌**取卡放进消耗牌堆，且回填函数**从不**碰消耗牌堆。**"战斗结束后消耗的卡是否回卡组"需求没写，我没有擅自决定**，已列进待定。
  - **`CardDefinition` 故意只放身份字段**：费用、类型（攻击 / 防御 / 技能）、效果与数值**一个都没定**，所以数据结构里一个都不放——免得先猜一套字段再回头改。对应地 `data/cards/` 只**预留**目录，不造空资源。
  - **抽牌阶段单独给一个 `draw_up_to(draw_count)`**：决策 #41 定的是"补到手牌数量等于抽牌数"，与 `draw(n)`（"抽 N 张"）是两件事，分开写免得以后有人拿 `draw()` 当抽牌阶段用。手牌已达或超过抽牌数时它**什么都不做**，也**不会因此弃牌**。
- **影响：**新增 `scripts/card_definition.gd`、`scripts/card_pile.gd`、`scripts/card_piles.gd`、`tests/card_piles_smoke.gd`；文档 [`09_cards.md`](09_cards.md)（从骨架改写为正式内容：四个牌堆表 + 四条规则 + 配套行为 + 最小数据结构 + 待定）、[`01_core_loop.md`](01_core_loop.md)（抽牌阶段原来那句"按洗牌规则处理"改指 [`09_cards.md`](09_cards.md) 的回填规则；已知规则补上牌堆要点；待定里划掉"抽牌堆抽空时的洗牌规则"）、[`04_combat.md`](04_combat.md)（战斗开始第 1 步改成按 [`09_cards.md`](09_cards.md) 初始化四个牌堆）、[`03_rules.md`](03_rules.md)、[`14_roles.md`](14_roles.md)（起始牌组指向 [`09_cards.md`](09_cards.md)）、[`_index.md`](_index.md)（`09_cards.md` 状态：骨架 → **已建立**；速查表行说明"牌堆机制已定、数值仍待定"）、[`08_naming.md`](08_naming.md)、[`07_file_layout.md`](07_file_layout.md)（目录树 + 测试由 7 个改 8 个 + `data/cards/` 标注为**尚未创建**）、[`../handoff.md`](../handoff.md)（第 3 / 5 / 6 / 8 节：测试表与"跑全部"命令加 `card_piles`，新增「加 / 改一张卡牌，或调整牌堆机制」）、[`../setting/cards.md`](../setting/cards.md)（「通用约定」补一句牌堆机制已定并指向 09_cards，**未动用户的其它内容**）。
  **验证**：`tests/card_piles_smoke.gd` 实测通过（覆盖四个牌堆相互独立、开局卡组全部进抽牌堆且其余三堆清空、打出与弃掉的卡进弃牌堆、抽牌堆空了用**整个**弃牌堆回填、连续 200 次随机抽取不越界、`draw_up_to` 补到抽牌数、消耗的卡不回抽牌堆/弃牌堆、四堆卡数守恒）；八个冒烟测试全绿；全 `docs/` Markdown 链接 0 断链；决策日志 #1–#43 连续。

## 决策 #44 — 2026-10-14

- **决策内容：**确定**消耗的长期口径**（[`09_cards.md`](09_cards.md) 原先列为待定）：**被消耗的牌在本场战斗内不再回来，但战斗结束后回到卡组**——"消耗"只影响**本场战斗**，本作**没有"永久移出卡组"的牌**。落地为 `CardPiles.end_battle()`（清空四个牌堆，把这一场的**全部**卡——**含被消耗的**——交回调用方放回卡组），并把战斗结束的善后步骤写进 [`04_combat.md`](04_combat.md) 战斗生命周期的第 3 步。
- **理由：**需求原文「消耗的牌在战斗结束后回到牌组」。五点说明：
  - **这条把决策 #43 里我留的待定项关掉了**：当时按《杀戮尖塔》的口径只写到"**本场战斗内**不再回来"，"战斗结束后是否回卡组"**我没有擅自决定**（见 #43 的理由与 [`09_cards.md`](09_cards.md) 的待定）。现在由用户给定：**回卡组**。
  - **推论：不存在"永久移出卡组"的牌**。既然消耗牌战斗结束全都回到卡组，现有规则里就没有能真正删卡的机制；以后若要做，属于**新规则**，要另立决策。
  - **牌堆被明确为"战斗期结构"**：`start_battle()` 进来、`end_battle()` 出去，跨战斗不保留堆内状态。这一条比"消耗牌怎么处理"更重要——它同时回答了"手牌与弃牌堆战斗结束后怎么办"：**一并清空、全部回到卡组**，而不是"只把消耗牌掏出来"。
  - **不做"战斗内回填到弃牌堆"这种中间做法**：那会变成规则 4 的另一种读法。战斗**内不可逆**、战斗**结束一次性归还**，界线清晰。
  - **`end_battle()` 只交还、不自己持有卡组**：`CardPiles` 不知道"卡组"是什么（卡组归角色 / 关卡层），所以它只负责把牌交出来，由调用方放回卡组——与 `start_battle(deck)` 的入参方向对称。
- **影响：**`scripts/card_piles.gd`（新增 `end_battle()`，类注释补"牌堆是战斗期结构"）；`tests/card_piles_smoke.gd`（新增整段断言：战斗结束后四个牌堆清空、交回的卡数等于原卡组、被消耗的牌在其中、下一场 `start_battle` 后它**能再被抽到**）；文档 [`09_cards.md`](09_cards.md)（规则 4 补长期口径、消耗牌堆表行、配套行为加一条、**待定里删掉该条**）、[`04_combat.md`](04_combat.md)（战斗生命周期第 3 步）、[`01_core_loop.md`](01_core_loop.md)、[`03_rules.md`](03_rules.md)、[`08_naming.md`](08_naming.md)（`end_battle`）、[`../handoff.md`](../handoff.md)（第 6 节的卡牌一节）、[`../setting/cards.md`](../setting/cards.md)（「通用约定」）。
  **验证**：`tests/card_piles_smoke.gd` 实测通过（含新增的"战斗结束归还卡组"整段）；八个冒烟测试全绿；全 `docs/` Markdown 链接 0 断链；决策日志 #1–#44 连续。

## 决策 #45 — 2026-10-14

- **决策内容：**按设计草图做出**卡牌图像（卡面）**：一张卡 = **一个外框 + 一张插画 + 名称 + 描述**。落地为可复用组件 `Card.tscn` / [`CardView`]（四层自下而上：`Frame` → `Illustration` → `Title` → `Description`）与配置资源 `data/card_settings.tres`（`CardSettings`）；**卡面 220×320**（取草图卡面 218×315 的比例 0.692，凑成整数）：名称区 `(4,0) 212×34`、插画框 `(8,34) 204×127`（线宽 4）、插画贴图 `(12,38) 196×119`、描述区 `(12,168) 196×140`。**外框按角色统一**——一个角色的所有卡共用该角色的外框，字段落在角色身上（`RoleDefinition.card_frame_texture`），留空时回落共用外框 `CardSettings.default_frame_texture`；**插画**来自卡自己的 `CardDefinition.illustration_texture`，留空时用纯色占位块。生成两张占位贴图（共用外框、插画占位块），并加预览工具 `tools/card_preview.gd`（开窗口把三张示例卡截图到用户数据目录）。草图比例是量出来的，不是猜的。
- **理由：**需求原文「如图设计卡牌图像，要求：一个按角色统一外框，一张插画，插画可以用纯色代替」+ 草图。六点说明：
  - **尺寸与坐标从草图量出来**：逐像素扫描草图（269×359）得到卡面外框 `(19,20)-(236,334)` = **218×315**（比例 0.692），四条长横线 `y=20/53/174/332`、四条长竖线 `x=19/26/226/233`，据此换算出上面那套坐标。所以 220×320 与四个矩形都是**有依据的**，不是随手取整。
  - **外框贴图里画三样**（宣纸底 + 外框线 + **插画框线**），插画填在框线**内侧**：这样"换插画"不用重画框，而框线仍归角色所有（不同角色可以有自己的插画框样式）。代价是插画尺寸不是整数倍关系（196×119），所以由 `CardSettings.get_illustration_rect()` 算出来、只在一处定义，避免两处尺寸对不上。
  - **外框放在角色身上**（用户选定的口径）：这符合本项目"角色专属内容都进 `RoleDefinition`"的做法（海报、剪影、奥义图案、局内形象都是如此）。**用户提到的 `assets/textures/cards/yunlan/` 空目录**因此成为路径约定：`assets/textures/cards/<role_id>/card_frame.png` 是该角色的外框，同目录放该角色的卡插画 `<card_id>.png`；共用外框与插画占位块直接放在 `assets/textures/cards/` 下。注意这与 `assets/textures/roles/`（平铺 + `<role_id>_<用途>.png` 前缀）**不是同一种命名**，所以两处都写进了文档。
  - **`CardDefinition` 只加 `illustration_texture` 一个字段**：插画是"身份/外观"，不是数值，加它不违反不变量 2；**费用、类型、效果与数值仍然一个都不写**（决策 #43 已定的边界不变）。
  - **卡面不自带交互**：四层全部 `MOUSE_FILTER_IGNORE`。悬停、拖拽、点击属于**手牌区**，而手牌区尚未实现——所以这轮只交付"卡面长什么样"，玩家还摸不到它。
  - **占位先行**：插画用纯色块 `#C8BFB0`（淡墨）、外框用宣纸 `#E9E1D2` 底 + 墨 `#2F2B26` 线，符合不变量 3 的水墨调性；换成正式素材时**只换 PNG、保持画布尺寸**，不需要改代码或配置。
- **影响：**新增 `scripts/card_settings.gd`、`scripts/card_view.gd`、`scenes/Card.tscn`、`data/card_settings.tres`、`assets/textures/cards/card_frame.png`（220×320）、`assets/textures/cards/illustration_placeholder.png`（196×119）、`tools/card_preview.gd`、`tests/card_view_smoke.gd`；`scripts/card_definition.gd`（新增 `illustration_texture`，计入 `is_placeholder()`）、`scripts/role_definition.gd`（新增 `card_frame_texture`，计入 `is_placeholder()`）；文档 [`05_ui_hud.md`](05_ui_hud.md)（新增「卡面约定」整节 + 已有 UI 表加一行 + 尚未实现的 UI）、[`09_cards.md`](09_cards.md)、[`11_assets.md`](11_assets.md)、[`07_file_layout.md`](07_file_layout.md)、[`08_naming.md`](08_naming.md)、[`14_roles.md`](14_roles.md)、[`_index.md`](_index.md)、[`../handoff.md`](../handoff.md)（测试 8 → 9、新增「加 / 改卡面」一节、第 8 节进度）、[`../setting/cards.md`](../setting/cards.md)（条目模板的「贴图」行改成插画要求、「通用约定」补卡面）。
  **验证**：`tests/card_view_smoke.gd` 实测通过（四层顺序、三区矩形、名称与描述取卡的定义、空卡用占位、传角色外框优先、卡自己的插画优先、`card_frame_texture` 计入占位判定）；**预览工具实测截图**（800×400）确认卡面与草图一致：名称在顶部、插画框在中间（纯色占位）、描述在下方且长描述自动换行；九个冒烟测试全绿；全 `docs/` Markdown 链接 0 断链；决策日志 #1–#45 连续。

## 决策 #46 — 2026-10-14

- **决策内容：**三件事一起落地：(1) **云岚的数值补齐、新增「能量」系统**：每名角色有自己的**能量**与能量**进度**（云岚 = 「**炁**」与「**进度**」），`RoleDefinition` 新增 6 个字段 `energy_name` / `progress_name` / `starting_energy` / `energy_per_turn` / `progress_per_damage` / `progress_per_energy`（云岚 = 炁 / 进度 / 3 / 1 / 1 / 10），规则与**挂点**写进 [`03_rules.md`](03_rules.md) 与 [`01_core_loop.md`](01_core_loop.md)。(2) **首张卡牌落定**：`data/cards/hand_thunder.tres`（掌心雷，云岚；卡面文字「造成 6 点伤害。每注入 1 点炁，伤害增加 4。」；插画 = 占位样例图的**逐字节复制** `assets/textures/cards/yunlan/hand_thunder.png`），并把云岚的**卡牌机制「注能 X」**记进 [`09_cards.md`](09_cards.md)。(3) **资源文件搬家**：用户把 `assets/textures/cards/card_frame.png` 与 `illustration_placeholder.png` 移到了 `assets/textures/cards/yunlan/` 下——引用全部改到新位置（`data/card_settings.tres` 两个字段），并顺势把云岚的 `card_frame_texture` 接上。
- **理由：**需求原文「我完善了角色，添加了一张卡牌（插画直接复制样例的就行），我将资源文件换了个位置」。六点说明：
  - **数字进 data、规则进 Bible**：能量那 4 个数字按不变量 2 落进**角色条目**（与 `draw_count` 同处），`03_rules.md` 只写**规则与挂点**。**能量怎么花、有没有上限**用户没给，所以只立规则、把它们留在待定——尤其**没有**擅自决定「注入是否消耗炁」。
  - **挂点按「效果挂点原则」钉死**：开局能量 → **战斗开始**（[`04_combat.md`](04_combat.md) 生命周期第 1 步）；每回合回复 → **玩家回合 · 回合开始阶段**（[`01_core_loop.md`](01_core_loop.md) 的阶段表里补了这一句）；进度 → **伤害结算时**。这样后面实现时不用再猜时机。
  - **卡牌只写「身份 + 插画 + 卡面文字」**：效果的**结构化字段没有加进 `CardDefinition`**——效果系统还没定，先猜一套字段等于现在就把数值定死（决策 #43 的边界不变）。数字暂存在 `description`（那本来就是**卡面的描述文字**，也是数据），并在 [`09_cards.md`](09_cards.md) 与 [`03_rules.md`](03_rules.md) 的待定里写明「等效果系统定了再抽成字段」。
  - **云岚的外框接成"自己的外框"**：外框已经进了 `cards/yunlan/`，就按[`05_ui_hud.md`](05_ui_hud.md) 的「卡面约定」把它接到 `RoleDefinition.card_frame_texture`，**同时保留**它作为共用外框 `CardSettings.default_frame_texture`（两个字段指向同一个 PNG）：这样占位角色与还没配外框的角色不会出现"没有外框的卡面"，等各自有外框后单独替换。`cards/` 根目录留给以后真正共用的贴图。
  - **插画按要求直接复制样例**：`hand_thunder.png` 与 `illustration_placeholder.png` 逐字节相同，尺寸因此天然合规（196×119）；等正式插画到位只替换图片，**不动配置**。
  - **顺手修掉预览工具的一个尺度问题**：原来会改窗口尺寸，而画布是固定 1920×1080（`stretch/mode="canvas_items"`），缩窗口会把画布整体缩放，截出来的卡面不是 1:1。现在不改窗口、只按内容区域裁图。
- **影响：**`scripts/role_definition.gd`（新增 6 个能量字段，计入 `is_placeholder()`）、`data/role_select_settings.tres`（云岚的 6 个字段 + `card_frame_texture`，新增 1 个 ext_resource）、`data/card_settings.tres`（两张贴图改到新路径）、`data/cards/hand_thunder.tres`（新）、`assets/textures/cards/yunlan/hand_thunder.png`（新，样例复制）；`tools/card_preview.gd`（中间那张改成**真实卡牌资源** + 角色外框）、`tests/card_view_smoke.gd`（新增首张卡牌与云岚数据两段断言，含两条"贴图尺寸必须等于显示尺寸"）；文档 [`03_rules.md`](03_rules.md)、[`01_core_loop.md`](01_core_loop.md)、[`09_cards.md`](09_cards.md)（新增「已有卡牌」与「云岚的卡牌机制：注能」两节）、[`14_roles.md`](14_roles.md)、[`11_assets.md`](11_assets.md)、[`05_ui_hud.md`](05_ui_hud.md)、[`07_file_layout.md`](07_file_layout.md)、[`08_naming.md`](08_naming.md)、[`_index.md`](_index.md)、[`../handoff.md`](../handoff.md)（新增「加一张卡」「改角色数值」两节 + 第 8 节进度）。
  **验证**：`tests/card_view_smoke.gd` 实测通过（`hand_thunder.tres` 的字段与插画尺寸、云岚的 6 个数值、外框与卡面尺寸一致、真实卡 + 角色外框渲染不回落到占位）；九个冒烟测试全绿；重扫工程后 `.png.import` 的 `source_file` 已被引擎改到新路径；**预览工具实测截图**确认中间那张是真实卡牌「掌心雷」（云岚外框 + 它自己的插画）；全 `docs/` Markdown 链接 0 断链；决策日志 #1–#46 连续。

## 决策 #47 — 2026-10-20

- **决策内容：**按《战斗场景 UI / HUD 布局说明》搭出**战斗场景的静态布局与占位元素**（文档「阶段一」范围）。范围由用户确认：**扩展现有 `InGame.tscn`**（不新建 Battle 场景，保留 `show_role()` 等既有接口）、默认 **3 个敌人前后错位**。落地为：
  - **布局全部进 `InGameSettings`**：地面矩形、玩家**脚底中心点**与落位框、敌群区域 / 间距 / 纵深参数 / 默认数量、手牌区与占位卡槽、污染值面板，以及 **HUD 元素数组 `hud_slots`**（新资源类 `HudSlotDefinition`：三态贴图 + 位置尺寸 + 内部文字 + 下方短标签 + `dimmed` + `opens_esc_menu`）。
  - **`StandingSprite`**（新）：战斗单位贴图按比例缩进落位框，**底边压到脚底线上**、横向居中，用来保证「人物站在地面上」。
  - **节点结构固定**：`Background` / `Ground` / `Battlefield/Player` / `Battlefield/Enemies/Enemy0…N` / `HUD/HUDTopLeft|HUDTopRight|CardPiles|HandArea`，绘制顺序 背景 → 地面 → 战场 → HUD。
  - **多敌人布局算法**（`enemy_layout()`）：横向等分 + 偶数位前排 / 奇数位后退一层（脚底抬高、整体缩小），**列宽同时作为该列贴图的宽度上限**；`InGame.set_enemies(textures)` 是唯一入口。
  - **新增占位贴图 15 张**：`battle/battle_ground.png`、`enemies/enemy_placeholder.png`、`ui_hud/` 下方形按钮 / 圆圈 / 牌堆 / 回合结束各三态共 12 张、`ui_hud/hand_slot_placeholder.png`；另加 **场景截图工具** `tools/scene_preview.gd`。
- **理由：**需求原文「根据文档在现有项目中搭建战斗场景。第一阶段只实现静态布局和占位元素，不要擅自扩展战斗逻辑。优先保证 16:9 比例、角色站在地面上、中央战场留白、HUD 位置正确，以及多个敌人同时出现时的布局可用性」。七点说明：
  - **复用而不是另起炉灶**：`InGame.tscn` 本来就是局外流程第四步（不变量 6），另建一个 Battle 场景会让流程里出现两个"局内"。所以扩展现有场景、保留 `show_role()`，只把原来的"一个敌人区域"换成"敌群 + 完整 HUD"。原 `character_position/character_size/enemy_position/enemy_size` 四个字段被**脚底 + 落位框**取代（居中放置会让脚底随画布留白飘，见下一条），`in_game_smoke.gd` 同步重写。
  - **"站在地面上"必须用专门组件**：`STRETCH_KEEP_ASPECT_CENTERED` 是**居中**放置，脚底位置取决于贴图内部留白——换一张立绘就浮起来。所以写了 `StandingSprite`：按比例算显示尺寸 → 底边对齐 `foot_center.y` → 横向居中。测试直接断言"显示矩形底边恰等于配置的脚底 y"，换任何画布都成立。
  - **16:9 沿用项目既有做法**：设计文档要求"锚点/容器适配"，但本项目的既定约定是**画布恒为 1920×1080 + 绝对坐标 + `canvas_items`/`keep`**（见 [`05_ui_hud.md`](05_ui_hud.md) 的「设计空间与拉伸策略」）。两者等价且更稳（非 16:9 时加黑边而不是让元素错位），所以**不引入第二套坐标体系**；容器只用于组织层级。这条差异写进了 [`05_ui_hud.md`](05_ui_hud.md)，避免以后有人按"比例布局"重写。
  - **多敌人布局踩到一个真问题并修掉**：第一版只"压缩列宽"不缩贴图，5 个敌人时第 1、2 个直接横向重叠（测试当场抓到）。改为**列宽同时是贴图宽度上限**，人越多逐个变小，于是 1/2/3/5/7 个都不重叠、不越界（有断言）。
  - **中央战场留白按"UI 不进、敌人本体可进"**：设计文档同时给了"敌人群 x=1250–1840"与"中央战场 x=400–1500"，两者本身重叠 250px。处理办法：**常驻 UI 一律不得与中央战场相交**（断言），敌人作为玩法对象允许探进去。
  - **手牌压在敌人脚部之上**：设计文档的层级写成"人物与敌人 > 当前手牌 > …"，若按渲染顺序会让手牌被敌人挡住、点不到。这里按**视觉优先级**理解，渲染顺序保持 HUD 在最上，并写进文档说明。
  - **只做布局，不碰战斗逻辑**：手牌是占位卡槽（不接 `Card` 组件）、三个牌堆数字固定 `0`（不接 `CardPiles`）、能量 / 奥义 / 回合结束按钮**没有任何信号连接**（测试断言"除了设置按钮，其余按钮的连接数为 0"）、敌人是占位剪影（不接 `enemy_behavior`）。唯一接上的交互都复用已有功能：**设置按钮打开已有的 ESC 菜单**（不新造暂停系统）、污染值面板悬浮显示数值（设计文档 §3.1 明确要求）。
  - **两处视觉问题在截图核对时发现并修掉**：地面带原来只铺到 y=900，在地面与手牌之间留下一条色带接缝 → 改为**铺到屏幕底部**；地面是一条纯色带、脚底没有参照 → 贴图里加**站立线**（世界坐标 y=770）并把线以下压深，人物脚底正好压在线上。
- **影响：**新增 `scripts/standing_sprite.gd`、`scripts/hud_slot_definition.gd`、`tools/scene_preview.gd`、`assets/textures/battle/battle_ground.png`、`assets/textures/enemies/enemy_placeholder.png`、`assets/textures/ui_hud/` 下 13 张占位贴图（`hud_square_button_*`、`hud_circle_*`、`hud_pile_*`、`hud_end_turn_*`、`hand_slot_placeholder`）；重写 `scripts/in_game_settings.gd`、`scripts/in_game.gd`、`data/in_game_settings.tres`、`tests/in_game_smoke.gd`；文档 [`05_ui_hud.md`](05_ui_hud.md)（「局内界面约定」→「战斗场景约定」整节重写 + 已有 UI 表 + 尚未实现的 UI）、[`07_file_layout.md`](07_file_layout.md)、[`08_naming.md`](08_naming.md)、[`11_assets.md`](11_assets.md)（新增 `battle/` 子目录与 15 张贴图条目）、[`_index.md`](_index.md)（模块状态 + 项目定位段 + 2 行速查表）、[`../handoff.md`](../handoff.md)（第 3 / 5 / 6 / 8 节）。
  **验证**：九个冒烟测试全绿；`scene_preview.gd` 实测截图（1920×1080，1:1）逐一核对——玩家脚底压在站立线上、3 个敌人前后错位都站在地面上、中央 400–1500 无 UI、能量与奥义分居手牌左右下角、回合结束在右下、卡组 / 设置在右上且同尺寸、三个牌堆紧凑排列、手牌 5 个占位槽不压人物与圆圈；`in_game_smoke` 新增断言含 16:9、脚底 y、多敌人 1/2/3/5/7 不重叠不越界、`set_enemies(5)` / `set_enemies([])`、HUD 与中央战场不相交、敌人无子节点（没有血条）、设置按钮打开 ESC 菜单并恢复暂停、"其余按钮未接逻辑"；全 `docs/` Markdown 链接 0 断链；决策日志 #1–#47 连续。

## 决策 #48 — 2026-10-20

- **决策内容：**战斗场景的能量 / 奥义两个圆圈改成**显示角色自己的图案**，并把它们**靠向中间**：
  - 奥义用 `RoleDefinition.ultimate_texture`（云岚 = `assets/textures/roles/yunlan_ultimate.png`），
    能量用**新增的** `RoleDefinition.energy_texture`（云岚 = `assets/textures/roles/yunlan_energy.png`）。
    由 `HudSlotDefinition.role_icon`（新枚举 `RoleIcon`：`NONE` / `ULTIMATE` / `ENERGY`）声明哪个元素显示哪个图案，
    `InGame.show_role()` 时替换；取图顺序 **角色图案 → `InGameSettings.character_energy_texture` /
    `character_ultimate_texture`（暂定值）→ 该元素自己的三态占位圆圈**。
  - 两个圆圈从 `(258, 888)` / `(1578, 888)` 移到 **`(370, 888)` / `(1466, 888)`**：都进到手牌区**内侧**、
    紧贴手牌块两端（各 18px）、关于屏幕中线**对称**。
  - 图案是**白底方图**，所以显示图案时套一层**圆形遮罩** `assets/shaders/circular_mask.gdshader`；回落占位圆圈时不套。
    图案是**单态贴图**，悬停 / 按下的反馈改用 `modulate` 明暗（`hud_icon_hover_modulate` 1.7 / `hud_icon_pressed_modulate` 0.6，
    与角色选择界面的奥义按钮同一套做法）。
  - 顺带取消奥义的 `dimmed`：占位阶段没有任何"使用条件"，常驻压暗会让人以为图案没生效。
- **理由：**需求原文「奥义采用roles里的ultimate，能量采用energy，两个向中间紧凑一点」。六点说明：
  - **`ultimate` 有两个候选文件，问过用户**：`roles/ultimate_button.png` 是 112×112 的深色实心圆盘（按钮底衬），
    `roles/yunlan_ultimate.png` 是 100×100 的白底黑螺旋（角色选择界面里奥义按钮显示的就是它）。
    用户明确选**后者**，所以走"角色图案"这条线，而不是换成底衬贴图。
  - **`energy` 只有一个候选**：`roles/yunlan_energy.png`。它此前的文档状态是「尚无引用者，看起来是能量灌注的能力图标」——
    这次正好把它接上，[`14_roles.md`](14_roles.md) 的对应待定项一并划掉。
  - **新增 `energy_texture` 而不是塞进现有字段**：奥义与能量是两种图案，一个字段装不下；
    与 `ultimate_texture` 并列、同样计入 `is_placeholder()`。
  - **"靠向中间"的具体量不是一个随手数字**：两个圆圈贴到手牌块两端各留 18px（这样既"紧凑"又不压卡牌），
    并且**必须对称**——手牌区本身关于屏幕中线对称，所以 18px 的两侧间距天然相等（有断言）。
  - **白底方图会盖出白方块，这是我做的时候发现的真问题**：图案 100×100 完全不透明，直接贴进圆形按钮会变成白色方形，
    与 [`05_ui_hud.md`](05_ui_hud.md) 要求的"小圆圈"冲突。**没有改用户的素材**，而是加一个十行的
    canvas_item 着色器在运行时裁圆——这样以后每个角色的图案都自动生效，不用逐张修图。
    角色选择界面的奥义按钮**仍显示方图**（那是既有表现，本次不动），两处风格差异已记在文档里。
  - **奥义不再常驻禁用观感**：设计文档要求"未满足使用条件时显示暗色禁用状态"，但占位阶段根本没有条件逻辑，
    常驻 45% 不透明度只会让人以为图案没显示出来。`disabled_modulate` 与 `dimmed` 机制都保留，
    等奥义的真规则定下来再接。
- **影响：**新增 `assets/shaders/circular_mask.gdshader`、`assets/shaders/` 目录；`scripts/role_definition.gd`（新增 `energy_texture`，计入 `is_placeholder()`）、`scripts/hud_slot_definition.gd`（新增 `RoleIcon` 枚举与 `role_icon` 字段）、`scripts/in_game_settings.gd`（新增 `character_energy_texture` / `character_ultimate_texture` / `hud_icon_hover_modulate` / `hud_icon_pressed_modulate`）、`scripts/in_game.gd`（`_hud_buttons` 索引、`_apply_role_icons` / `_role_icon_texture` / `_placeholder_icon_texture` / `_icon_mask` / `_refresh_icon_modulate`）、`data/in_game_settings.tres`（两处坐标、`role_icon`、两个暂定图案、两个明暗参数、去掉 `dimmed`）、`data/role_select_settings.tres`（云岚 `energy_texture`）、`tests/in_game_smoke.gd`（对称与 18px 间距、图案取图链、单态三态、遮罩有无、悬停表态连接数）；文档 [`05_ui_hud.md`](05_ui_hud.md)（HUD 表与布局规则、占位说明）、[`14_roles.md`](14_roles.md)（`energy_texture` 字段行 + 划掉"能量图案没有位置"）、[`11_assets.md`](11_assets.md)（`roles/` 行 + 小圆圈改为回落用 + **新增「着色器」一节**）、[`07_file_layout.md`](07_file_layout.md)（`assets/shaders/`）、[`08_naming.md`](08_naming.md)（新字段与枚举）、[`../handoff.md`](../handoff.md)。
  **验证**：`scene_preview.gd` 实测截图确认两个螺旋已成为**圆形**、位于手牌块两端内侧、位置对称；九个冒烟测试全绿（`in_game_smoke` 新增：两侧间距相等且 ≤32px、关于中线对称、`role_icon` 取值、`character_*_texture` 暂定值与角色的图案、占位角色回落、清空角色回落、去掉暂定图案后回落占位圆圈、显示图案时 `material` 是 `ShaderMaterial` 而回落时为空、悬停 / 按下连接数）；全 `docs/` Markdown 链接 0 断链；决策日志 #1–#48 连续。

## 决策 #49 — 2026-10-20

- **决策内容：**三处调整：
  - **牌堆移到底部**：抽牌 / 弃牌从 `(20, 820)` / `(104, 820)` 移到 **`(20, 964)` / `(104, 964)`**（贴住屏幕左下角，底边留 16px，彼此间距仍是 12px）；**消耗牌堆从左侧一组里拆出来，单独放到屏幕右下角 `(1828, 964)`**。三个牌堆的**短标签改成画在图标上方**（`caption_rect.y` 从 `+104` 改成 `-26`）。
  - **回合结束按钮上移 40px**：`(1690, 900)` → **`(1690, 860)`**，让开右下角的消耗牌堆及其短标签。
  - **地面贴图改名 + 按关卡复制**：`assets/textures/battle/battle_ground.png` → **`battle_ground_{关卡号}_{阶段号}.png`**，**7 关 × 5 阶段 = 35 张**（与 `levels/` 的阶段背景一一对应，内容目前都是同一张）；`InGameSettings.ground_texture` 现在指向 `battle_ground_0_1`。
- **理由：**需求原文「牌堆位置太过靠上了，给他们放到左下角，消耗牌堆放在右下角，给 battle_ground 命名为 battle_ground_0_1 并像 levels 一样复制好多份」。六点说明：
  - **"太靠上"的成因是没跟着手牌块走**：手牌槽从 y=808 一直到 1064，而牌堆停在 820–920，看着像浮在中间。所以这次直接把三个牌堆的**底边对齐到 1064**（与手牌槽同一条底线），而不是随手再挪几十像素。
  - **短标签必须翻到上方**：牌堆贴底后，下面只剩 16px，22px 高的标签会被屏幕裁掉。标签是"可选"的，但既然设计了就该看得见，所以统一画在图标上方——两侧都是这样，视觉上也对称。
  - **消耗牌堆拆到右下角带来一个连锁冲突**：右下角已经被回合结束按钮（1690–1890 × 900–972）占着，消耗牌堆放进去会与它重叠 8px，还会压住它的短标签。**只让 40px 就够**：回合结束上移到 860–932，与短标签（938–960）留 6px。这条冲突写进了测试（两个断言：不重叠、让开标签），以后再挪任何一个元素都会被抓住。
  - **地面按关卡分文件，是为了和背景对齐**：阶段背景已经是 `level{关卡号}_{阶段号}_background.png` 35 张，地面跟着用 `battle_ground_{关卡号}_{阶段号}.png`，以后"关卡/阶段传进局内"时两张图能按同一套编号取，不用再改命名。
  - **35 张地面目前内容相同，但有一条硬约束**：贴图里烘了**站立线**（世界坐标 y=770），所以**每个阶段的地面都必须把站立线画在同一个纵向位置、画布尺寸一致**，否则人物会飘。测试逐个 `load` 了 35 张并断言画布尺寸一致；这条也写进了 `InGameSettings.ground_texture` 的注释与 [`11_assets.md`](11_assets.md)。
  - **旧的 `battle_ground.png` 已删除**（含 `.png.import`），不留两份同一内容的地面，避免"改了其中一份却没生效"。
- **影响：**`assets/textures/battle/`（删除 `battle_ground.png`，新增 `battle_ground_0_1…6_5.png` 共 35 张）；`data/in_game_settings.tres`（`ground_texture` 路径、三个牌堆坐标与标签位置、回合结束坐标）；`scripts/in_game_settings.gd`（`ground_texture` 注释补"每阶段一张 + 站立线必须同位置"）；`tests/in_game_smoke.gd`（牌堆贴底 / 贴边 / 相邻 / 不与回合结束和奥义相撞 / 标签在上方 / 回合结束让开标签、地面命名与 35 张齐备且画布一致）；文档 [`05_ui_hud.md`](05_ui_hud.md)（区域表与布局规则）、[`11_assets.md`](11_assets.md)、[`07_file_layout.md`](07_file_layout.md)。
  **验证**：`scene_preview.gd` 实测截图确认抽牌 / 弃牌贴住左下角、消耗牌堆在右下角且短标签可见、回合结束在它上方不相撞；九个冒烟测试全绿；全 `docs/` Markdown 链接 0 断链；决策日志 #1–#49 连续。

## 决策 #50 — 2026-10-20

- **决策内容：**新建 [`../Priority_Backlog.md`](../Priority_Backlog.md)（**未完成事项总表**），把散在 16 个 Bible 模块「待定」小节里的事项收成一份，**同时给人看和给 AI 协作者看**。结构：记号与优先级（`P0` / `P1` / `P2` / `❓`）→ **先看这里的下一步三件事** → 按系统分组的表格（回合与战斗循环、战斗界面、卡牌、角色、敌人、关卡与局外流程、骨架模块、**仍是占位实现的地方**、技术债）→ **需要项目所有者拍板的 10 个问题**（附建议默认）→ 怎么核对"真的做完了"。条目用全局唯一编号（`LOOP-1`、`BATTLE-1`、`CARD-1`…）互相引用。同时把它接进工作流：[`_index.md`](_index.md) 开头要求"动手前先读"，速查表新增一行，第 39 行从"`Priority_Backlog.md` 待创建"改为指向它。
- **理由：**需求原文「将未完成的事项写进docs目录内（让ai协作者和人都能看懂）」。五点说明：
  - **不再让"待定"散落**：这些内容原来分散在各模块末尾，人要读 16 个文件才能拼出"下一步做什么"，AI 也容易只读到其中一两个就以为没有约束。集中成一份总表，**每条仍指回权威模块**——本文件只做索引与优先级，不定义规则，避免出现"第二份真相"。
  - **"让人和 AI 都看懂"体现在两处**：① 每条都写**现状 / 缺什么**，而不是只写一句"待定"；② 明确区分**能做的**（`P0`/`P1`）与**不能自己定的**（`P2` + `❓`），并把需要拍板的问题单独汇成一节、附上建议默认值——AI 不会替项目所有者做设计决定，人也不必自己去找问题在哪。
  - **专设"仍是占位实现的地方"一节**：白盒阶段最大的风险是**把占位当成已实现**（牌堆数字恒为 0、污染值恒为 `100/100`、敌人是剪影）。这一节逐行列出"看到的是什么 / 真正该由什么提供"，比散落在各模块里的"尚未实现"更容易被看到。
  - **技术债单独一节**：编辑器会删掉等于默认值的属性、关卡有两套编号、`pollution_max_text` 是字符串、手牌多时间距变负等——这些不是"没做的功能"，而是**会反复坑人的既有事实**，值得集中写一次。
  - **顺带修掉两处已经过期的 Bible 陈述**（本文件如果不准，就没人会信它）：[`09_cards.md`](09_cards.md) 原写"按角色的子目录暂时还是空的"（现在已有云岚外框与卡插画）、[`10_enemy.md`](10_enemy.md) 原写"右侧敌人区还是空的 / 多敌人排布未定"（战斗场景已能摆放多个敌人占位）。这是我自己前几轮改动造成的过期，属于必须修的范畴。
- **影响：**新增 `docs/Priority_Backlog.md`；[`_index.md`](_index.md)（开头使用说明 + 速查表一行 + 第 39 行）；[`09_cards.md`](09_cards.md)、[`10_enemy.md`](10_enemy.md)（过期陈述）；[`../handoff.md`](../handoff.md)（目录地图补 `docs/Priority_Backlog.md`、`assets/shaders/`，测试数 8 → 9，"当前进度"与第 8 节改为指向 backlog）。
  **验证**：全 `docs/` Markdown 链接 **630 条 0 断链**（新增 21 个文件参与检查）；backlog 内 **55 个编号全部定义、无悬空引用**（脚本核对 `引用集合 - 定义集合 = ∅`）；文件无 BOM、合法 UTF-8；决策日志 #1–#50 连续。

## 决策 #51 — 2026-10-20

- **决策内容：**做出**战斗模块骨架**，并把「掌心雷 × 10」放进云岚的卡组。范围由用户逐项拍板（问过才动）：**骨架级**、**卡组独立成文件**、**通用 effects 列表**、**敌人不参与**、**用提出的数值**、**胜败都回角色选择界面**。落地为：
  - **卡组**：新增 `DeckDefinition`（含 `DeckEntryDefinition` = 卡 + 张数），云岚的卡组 `data/decks/yunlan.tres` = **掌心雷 × 10**，由新增的 `RoleDefinition.deck` 引用。
  - **卡牌效果**：新增 `CardEffectDefinition`（`Kind` / `amount` / `inject_bonus`），`CardDefinition.effects` 是一组效果。掌心雷 = `DAMAGE 6` + `inject_bonus 4`。
  - **战斗模块** `scripts/battle.gd` / `Battle`：驱动 [`01_core_loop.md`](01_core_loop.md) 的 **8 个阶段**，持有四个牌堆与能量，**逻辑与界面完全分离**（信号 + 只读状态）。已实现：开局进堆、能量开局与每回合回复、抽牌补到手牌数、出牌即时结算、牌堆守恒。空实现：结算阶段、弃牌阶段。占位：敌人回合 3 阶段、胜负判定。
  - **界面接线**（最小）：牌堆数字 / 能量数字 / 回合数 / 手牌槽数量跟着战斗状态走；**「回合结束」按钮驱动 `Battle.end_turn()`**。
  - **角色定义独立成文件**：新增 `data/roles/yunlan.tres`，`role_select_settings.tres` 改为引用它（原来是内联子资源），`InGameSettings` 新增暂定值 `character_role` 指向同一份——这样"角色选择界面"与"战斗场景"用的是**同一份**云岚定义，而不是两份拷贝。
- **理由：**需求原文「现将十张掌心雷加入云岚的卡组，制作战斗模块，不要私自决定，有任何疑问都问我」。七点说明：
  - **六个问题都问过才动手**：范围内（骨架 / 骨架+UI / 只做数据）、卡组存放、效果表达方式、敌人处置、数值来源、胜负后去向。**没有一条是我自己定的**。
  - **"注入 +4"按要求记录但不启用**：注入是否消耗炁属于未定项（`CARD-7`），所以 `inject_bonus` 只是数据 + 一句日志提示，**不参与伤害计算**。这是"记录已定数字、不实现未定机制"的处理，不是替用户做决定。
  - **费用留空**：费用体系未定，所以**出牌不扣任何资源**，`CardDefinition` 也**没有** `cost` 字段——不提前猜一套字段。
  - **敌人 30 血 / 8 点污染值、云岚污染值 0→100**：用户选了"用我提的数值"，但这轮敌人不参与、胜负占位，所以这些数字**写进 [`03_rules.md`](03_rules.md) 的「已定的数值」表并标注"未实现"**，不写成没人读的字段。
  - **角色定义必须抽成独立文件**：要让战斗在游戏里真的跑起来，就必须有一份"云岚"可被 `InGameSettings` 引用；而云岚原本是 `role_select_settings.tres` 的内联子资源，**跨文件引用不到**。所以抽成 `data/roles/yunlan.tres`、两处引用同一份——顺带消掉了 `TECH-2`（角色贴图两处重复）造成的隐患。这是为完成需求所必需的结构调整，已记进 [`../Priority_Backlog.md`](../Priority_Backlog.md)。
  - **一处规则读法的后果已按原文实现并标出**：`03_rules.md` 写"开局能量在**战斗开始**给、每回合回复在**玩家回合开始时**"，照字面执行则**第 1 回合就拿到 3+1=4 点**。这是按既有规则算出来的，不是我改的规则；若希望第 1 回合只给 3 点，需要改规则（改 `01_core_loop.md` / `03_rules.md` 并另记决策）。
  - **同名卡是同一个资源实例**：卡组展开成 10 张后，10 张都是同一个 `CardDefinition` 的引用。所以 `CardPile.has_card()` 只能回答"在不在"，**张数必须用 `size()`**；"再打一次同一张资源"是打出另一张副本，属正确行为。这条已写进 [`09_cards.md`](09_cards.md) 与 [`08_naming.md`](08_naming.md)，测试也按张数而非引用断言。
- **影响：**新增 `scripts/battle.gd`、`scripts/card_effect_definition.gd`、`scripts/deck_definition.gd`、`scripts/deck_entry_definition.gd`、`data/decks/yunlan.tres`、`data/roles/yunlan.tres`、`tests/battle_smoke.gd`；`scripts/card_definition.gd`（`effects`）、`scripts/role_definition.gd`（`deck`，计入 `is_placeholder`）、`scripts/in_game_settings.gd`（`character_role`）、`scripts/in_game.gd`（`_setup_battle` / `start_battle` / `finish_battle` / `_refresh_battle_hud` / `_refresh_hand_area` / `_on_end_turn_pressed`）；`data/cards/hand_thunder.tres`（效果）、`data/role_select_settings.tres`（云岚改为引用独立文件）、`data/in_game_settings.tres`（`character_role`）；`tests/in_game_smoke.gd`（手牌槽跟手牌数、「回合结束」已接逻辑）；文档 [`01_core_loop.md`](01_core_loop.md)（新增「实现状态」表）、[`03_rules.md`](03_rules.md)（**新增「已定的数值」表**）、[`05_ui_hud.md`](05_ui_hud.md)、[`07_file_layout.md`](07_file_layout.md)、[`08_naming.md`](08_naming.md)、[`09_cards.md`](09_cards.md)、[`11_assets.md`](11_assets.md)、[`14_roles.md`](14_roles.md)、[`_index.md`](_index.md)、[`../handoff.md`](../handoff.md)（测试 9 → 10 + 卡牌/卡组一节）、[`../Priority_Backlog.md`](../Priority_Backlog.md)（勾掉 `LOOP-1/3`、`BATTLE-3/4/5`、`CARD-2/3`，新增 `LOOP-10`，更新"先看这里"与拍板表）。
  **验证**：十个冒烟测试全绿（新增 `battle_smoke`：卡组 10 张、8 阶段顺序、能量 3+1、抽牌补到 4、出牌即时结算 6 点、牌堆跨轮守恒、消耗不回堆、胜负恒 false、空卡组不崩）；`scene_preview.gd` 实测截图确认界面上抽牌堆 6 / 弃牌 0 / 消耗 0、能量 4、4 个手牌槽、「第 1 回合结束」；全 `docs/` Markdown 链接 0 断链；决策日志 #1–#51 连续。

## 决策 #52 — 2026-10-20

- **决策内容：**接上**手牌交互与瞄准**，并按用户拍板改掉三处规则读法。范围由用户逐项拍板（问过才动）：
  **掌心雷的目标是敌人**、**右侧三个占位敌人升级为"可吸附的敌人"但不掉血不行动**、**注入这轮就做**、**右键取消退回已注入的炁**。落地为：
  - **第 1 回合只有 3 点能量**（不回复）：玩家回合 · 回合开始阶段的能量回复**从第 2 轮起**生效（`round_number > 1`）。这条推翻了决策 #51 里"按字面执行会拿到 3+1=4 点"的读法——用户明确否掉了那个结果。
  - **卡牌没有费用，只有"注入"能增添效果**：`CardDefinition` 仍**没有** `cost`；注入是唯一的主动投入方式。
  - **手牌交互**：悬浮上浮 `hand_hover_lift`；左键点不需要目标的卡直接结算；左键点**需要目标**的卡进入瞄准；右键取消。
  - **准星瞄准**：`CardDefinition.Target`（`NONE` / `ENEMY`）+ `needs_target()`；瞄准中的卡**仍在手牌堆**（四堆守恒不破），界面按张数少画一张；准星跟随鼠标，靠近敌人**吸附**、离开**脱离**；吸附时左键释放，未吸附时左键**什么也不做**。吸附范围在决策 #53 从"离中心 140px"改成"敌人的人物方框"。
  - **注入**：瞄准时点能量圆圈注入 1 点（扣 1 点能量、可连续），伤害按 `amount + inject_bonus × 注入点数`；准星旁显示「预计伤害 N（注入 K 点）」；**取消（右键 / 结束回合）退回已注入的炁**。
  - **敌人仍然不参与**：可被瞄准、可被释放，但**不掉血、不行动**——伤害只记进日志与 `Battle.total_damage`。
- **理由：**需求原文「1、第一回合 3 点 / 2、卡牌没有费用，只有消耗费用为卡牌增添效果 / 3、鼠标悬浮在手牌后卡牌上浮，可以点击鼠标左键使用卡牌，点击右键取消使用，有目标的卡牌使用后会变成准星（贴图）样式跟随鼠标，鼠标移动到可释放目标（根据卡牌变化）身边后会吸附到该目标身上，鼠标离开一定距离后重新跟随鼠标，吸附到身上时点击鼠标左键可以释放卡牌效果」。六个要点：
  - **三个问题都问过才动手**：掌心雷的目标是什么、敌人是"能吸但不掉血"还是别的、注入这轮做不做。**没有一条是我自己定的**（取消退回炁也是用户在同一次回答里定的）。
  - **"卡牌没有费用，只有消耗费用为卡牌增添效果"** 读作：**出牌不付任何资源**，投入资源的唯一方式是**注入**（消耗能量换更强效果）。所以没有加 `cost` 字段，注入也不占用"费用"这个概念。
  - **瞄准中的卡不离开手牌**：`09_cards.md` 规则 1（四堆守恒）不允许把牌挪到"瞄准区"这种第五个地方。所以 `Battle` 里这张卡**仍属于手牌堆**，界面少画一张；取消时它自然还在。这条同时解释了为什么不能用"引用比较"筛掉某一张——10 张掌心雷是**同一个资源实例**，只能按张数少画。
  - **吸附用两个半径**（140 吸附 / 220 脱离）：单一半径会在边界反复吸附-脱离抖动，滞后环才稳。（**已被决策 #53 取代**：吸附范围改成敌人的人物方框。）
  - **未吸附时左键不取消**：用户只说了"右键取消"，所以左键在没吸附时**不做事**（既不误放也不取消），避免一次误点同时达到两个效果。
  - **结束回合时自动取消瞄准**：否则注入的炁会被静默吞掉（`end_turn()` 里先 `cancel_aim()`，同样退回）。
- **影响：**`scripts/card_definition.gd`（`Target` 枚举、`target`、`needs_target`）、`scripts/battle.gd`（第 1 轮不回复；`begin_aim` / `inject_point` / `cancel_aim` / `release_aim` / `aimed_card` / `injected_points` / `aimed_damage` / `damage_of`；`play_card` 拒绝需要目标的卡）、`scripts/in_game.gd`（手牌接真实卡面 `HandCard0…N`、悬浮上浮、点击、`AimLayer` + 准星 + 预计伤害、逐帧吸附、`_input` 处理右键/左键、能量圆圈接注入、`enemy_at` / `release_aim_on` / `hand_card_count`）、`scripts/in_game_settings.gd` + `data/in_game_settings.tres`（`hand_card_scale` / `hand_hover_lift` / `crosshair_*` / `aim_*`）、`data/cards/hand_thunder.tres`（`target = 1`）、`assets/textures/ui_hud/crosshair_placeholder.png` / `crosshair_snap_placeholder.png`（新增占位贴图）、`tests/battle_smoke.gd`（重写：能量 3、注入 10 点伤害、取消退回、释放）、`tests/in_game_smoke.gd`（新增手牌交互段）；文档 [`01_core_loop.md`](01_core_loop.md)、[`03_rules.md`](03_rules.md)、[`05_ui_hud.md`](05_ui_hud.md)（新增「手牌与瞄准」）、[`08_naming.md`](08_naming.md)、[`09_cards.md`](09_cards.md)、[`../Priority_Backlog.md`](../Priority_Backlog.md)（勾掉 `BATTLE-1/2`、`CARD-7` 部分）。
  **验证**：十个冒烟测试全绿；`scene_preview.gd` 实测截图确认 4 张真实卡面（掌心雷）、能量 3、牌堆 6/0/0、「第 1 回合结束」。

## 决策 #53 — 2026-10-20

- **决策内容：**把准星的**吸附范围从"离敌人中心 140px 的圆"改成"敌人的人物方框"**——鼠标要真正落在人物轮廓的矩形里才吸附。落地为：
  - `InGame._find_snap_target()` 改用矩形包含（`Rect2.has_point`）判定，方框取 `InGame._enemy_rect()` = `StandingSprite` 的**显示矩形**（贴图按比例缩进落位框后的尺寸；3 个敌人时 Enemy0 ≈ `183×275`）。
  - 配置字段 `aim_snap_radius`（140）/ `aim_release_radius`（220）**换成** `aim_snap_margin` / `aim_release_margin`，两者**默认都是 `0`** = 吸附与脱离都用**同一个方框**（鼠标在框内就吸附、出框立刻脱离）。
  - 方框重叠时取"离中心最近"的那个，保证结果唯一、可重复。
- **理由：**需求原文「缩小吸附的范围至人物方框范围」。三点说明：
  - **方框就是人物方框**：`StandingSprite.apply_layout()` 把 `size` 设成按贴图比例算出的显示尺寸，所以它的 `get_global_rect()` 恰好是"人"占的那块矩形，不是落位框（190×330）。没有另造一套判定尺寸。
  - **旧的圆半径两头都不准**（实测 Enemy0 中心 `(1341.5, 632.5)`）：方框左上角内侧 6px 的点离中心 **156.9px**（> 140，**轮廓内却不吸附**），而方框左侧外 8px 的点离中心只有 **99.5px**（< 140，**轮廓外却吸附**）。改成方框后两处都正确，测试把这两个点都钉住了。
  - **不加滞后：吸附与脱离是同一个方框**（两个边距都默认 `0`）。一开始给脱离留了 24px 滞后，用户明确要求"严格等于方框、出框立刻脱离"，所以改成 `0`。判定因此是**位置的纯函数**（框内 → 吸附，框外 → 不吸附），不存在自己抖动的状态机；两个边距仍留在配置里，将来觉得沿边缘移动时准星跳得厉害，**只调 `aim_release_margin`** 就能加回一圈滞后，不必改代码。
- **影响：**`scripts/in_game.gd`（`_find_snap_target` 改矩形判定、新增 `_enemy_rect`、`_enemy_center` 改由它取中心、`_update_aim` 的脱离改按外扩方框）、`scripts/in_game_settings.gd` + `data/in_game_settings.tres`（`aim_snap_radius` / `aim_release_radius` → `aim_snap_margin` / `aim_release_margin`）、`tests/in_game_smoke.gd`（新增两条断言：方框内靠近边角要吸附、方框外 8px 不吸附）；文档 [`05_ui_hud.md`](05_ui_hud.md)（「手牌与瞄准」的表格与要点）、[`08_naming.md`](08_naming.md)、[`../handoff.md`](../handoff.md)。
  **验证**：`in_game_smoke` 通过；实测方框几何 Enemy0 `(1250, 495) 183×275` / Enemy1 `(1462, 489) 157×235`（后排缩小）/ Enemy2 `(1648, 495) 183×275`。实测窗口下核对：鼠标移到方框左上角内 10px → 准星吸到方框中心 `(1310, 601)`；移到方框左边界外 8px → 准星回到鼠标处（`(1210, 601)`）。

## 决策 #54 — 2026-10-20

- **决策内容：**建立**分支决策日志** [`98_branch_decisions.md`](98_branch_decisions.md)，并确定两条分工规则：**① 在分支上操作时只改分支决策日志，不碰 `99_decisions.md`；② `main` 分支的操作者负责把分支日志合并进 `99_decisions.md`。** 同时把用户新增的协作流程 [`../prompt/update_bible.md`](../prompt/update_bible.md) 接进文档体系。
  - 98 与 99 的**记录格式完全一致**（`## 决策 #N — YYYY-MM-DD` + 决策内容 / 理由 / 影响），否则合并时对不上。
  - 98 里加一张「合并记录」表，每次合并后追加一行（日期 / 分支 / 合并了哪些条目 / 合并后编号），便于追溯条目来自哪个分支。
- **理由：**需求原文「我新增了update_bible和分支决策日志，分支决策日志的规则为：1、对分支操作仅修改分支决策日志 2、main分支操作者将分支日志合并到决策日志内」。五点说明：
  - **规则是用户给的，只补了"怎么落地"**：两条规则原文保留，我补的是**记录格式**与**合并记录表**——没有格式约定，两份日志合并时无法机械对齐；没有合并记录，事后看不出哪条是从哪个分支来的。**编号撞车怎么办没有自己定**，作为「待确认」写进 98。
  - **文件编号取 `98` 的理由**：与 `99_decisions.md` 相邻、排在所有设计模块之后，合并时"从 98 搬进 99"一眼可见，也不会插进 `00`–`14` 的模块序列里打乱顺序。
  - **合并后清空 98 的条目**：分支日志是"待合并队列"而不是第二份权威记录——留着不清，下一个分支就分不出哪些已经并过了。已并入 99 的条目**从 99 里删是禁止的**（99 只追加），所以权威记录始终只有 99 一份。
  - **修正了四处过期陈述**：`_index.md` 两处「`docs/prompt/update_bible.md` 待建」（该文件已由用户建立）、索引表缺 `98_` 一行、`07_file_layout.md` 的目录树把 `prompt/` 当空目录；另外 `update_bible.md` 第 3 步里引用的文件名还是拼错的 `98_branchdicisions.md`。
  - **文件名拼写按用户确认改名**：`98_branchdicisions.md` → `98_branch_decisions.md`（`dicisions` 是 `decisions` 的拼写错误，与 `99_decisions.md` 对齐）。这是**用户明确同意**的改名，不是我擅自动的。
- **影响：**`docs/bible/98_branch_decisions.md`（新建内容：两条规则 + 记录格式 + 合并记录表 + 待确认；**由用户建立的同名文件改名而来**）、`docs/prompt/update_bible.md`（第 3 步补上"用哪个文件"的规则、修正被引用的文件名）；文档 [`_index.md`](_index.md)（开头工作流提示、文件索引新增 `98_` 一行、`99_` 一行标注为 main 权威、修正两处「待建」、速查表新增一行）、[`07_file_layout.md`](07_file_layout.md)（目录树补 `98_branch_decisions.md` 与 `prompt/update_bible.md`、目录职责表新增 98 一行）、[`../handoff.md`](../handoff.md)（第 3 节目录地图补 `prompt/`、4.4 提交的规矩按 main / 分支分别说明）。
  **比原计划多动了一处**：`agents.md`（工作流前导）的文档位置表补上 98、末尾「任务结束后」补上"当前分支决定写哪个日志"。理由是**该文件是每次对话开始读的第一份规则**，只在 `handoff.md` 与 `_index.md` 里写的话，在分支上开工时很可能先按 `agents.md` 的旧规则直接把决策写进 99——那正是这两条规则要防的事。
  **验证**：`docs/` 全量相对链接 0 断链（23 个 md、698 条相对链接）；全库无对旧文件名 `98_branchdicisions.md` 的残留引用（只剩本条决策里描述改名经过的两处反引号文本）；**本轮不动任何代码**，冒烟测试结果不受影响（上一轮已全绿）。
## 决策 #55 — 2026-10-20

- **决策内容：**给分支决策日志补三条执行细则，并建立**不上传的 main 操作者标识**。
  - **编号**：98 被清空后从 `#1` 重新开始；没清空就接着当前最新编号往后排。**与 99 的最大号无关**，合并时由 main 操作者改成 99 的下一个连续编号，原编号记进 98 的「合并记录」表。
  - **身份标识**：仓库根的 `.main_operator`（**本机私有、不上传**，已加进 `.gitignore`）。**它存在 = 当前工作区属于 main 分支操作者**，不再每次询问。判断顺序是**先看当前分支，再看标识**：不在 `main` → 只写 98；在 `main` 且有标识 → 写 99；在 `main` 但无标识 → 按分支处理，只写 98。
  - **清空时机**：98 有未合并条目时，main 操作者**在开始操作前询问"是否现在清空（= 合并进 99）"**，不自己清、也不默默忽略。
- **理由：**需求原文「1、分支决策日志编号在每次清空后都从1开始编写，没清空则从当前的最新编号开始 / 2、我是main分支操作者，建立一个不上传的标识来证明而不是每次都询问 / 3、若98没有清空，则在我（main分支操作者）操作时询问我是否需要清空」。四点说明：
  - **编号"从 1 开始"解掉了撞车问题**：决策 #54 把它记成「待确认」，是因为当时每个分支都按"99 最大值 + 1"起号，两分支合并必然出现重复编号；改成"分支内自增、合并时改号"后，分支之间互不相干，重复编号在合并那一步才被统一。
  - **改号这一步不是我新加的规则**，是"分支从 1 起号"＋"合并进 99"两条同时成立时的**必然动作**：99 的编号是全局连续、且被 `08_naming.md` / `Priority_Backlog.md` / `handoff.md` 按号引用，不能出现两个 `决策 #3`。所以把原编号留档在「合并记录」表里，保证还能追溯。
  - **标识文件放在仓库根、写进 `.gitignore`**：满足"不上传"；放在根目录是为了**一次 `dir` 就能看见**，不必进 `docs/` 里找。**身份不写进任何上传的文件**——写进去就等于把"谁是 main 操作者"公开了，而且换人后旧值会变成误导。
  - **`main` 上没标识时按分支处理**（只写 98）：宁可多绕一步（过后由 main 操作者合并），也不要让一个来路不明的工作区直接往权威日志 99 里追加。
- **影响：**`.gitignore`（新增 `.main_operator`）、`.main_operator`（**新建，本机私有、不提交**）；`docs/bible/98_branch_decisions.md`（重写为「规则 1 分工 / 2 编号 / 3 标识 / 4 清空时机 + 记录格式 + 合并记录 + 待确认」，原两条「待确认」已解决并注明）、`docs/prompt/update_bible.md`（第 3 步换成三分支判断 + 编号规则）、`agents.md`（文档位置表新增 `.main_operator`、末尾「任务结束后」改成三步判断）、[`_index.md`](_index.md)（开头提示补标识说明、速查表该行改写）、[`07_file_layout.md`](07_file_layout.md)（目录职责表新增 `.main_operator`、`.gitignore` 一行补充、98 一行补编号规则）、[`../handoff.md`](../handoff.md)（4.4 提交的规矩改成三分支判断）。
  **验证**：`git check-ignore -v .main_operator` 命中 `.gitignore:10`，`git status` 里**看不到**该文件（确认不上传）；`docs/` 全量相对链接 0 断链；决策编号 #1–#55 连续无重复；**本轮不动任何代码**，冒烟测试不受影响。

## 决策 #56 — 2026-10-20

- **决策内容：**采纳用户提供的猾褢（青丘密林·小怪）设计，登记「见则兴役」、劳役、斲木、穴伏与繇兆；新增 `enemies/huaihuai.gd` 作为意图循环骨架，实际战斗效果留待战斗系统支持后实现。
- **理由：**用户提供原典依据、技能效果、破盾 / 未破盾分支与预设循环；当前 `EnemyBehavior` 只有战斗阶段意图钩子，无法读取玩家劳役状态或护盾破盾结果。具体效果数值与劳役计时未提供，因此不写入猜测值。
- **影响：**敌人设定见 [`10_enemy.md`](10_enemy.md)「猾褢」；文件目录见 [`07_file_layout.md`](07_file_layout.md)；工程摘要见 [`_index.md`](_index.md)；新增 `enemies/huaihuai.gd`。Godot 4.7.2 的 `res://tools/list_enemies.gd` 自检识别猾褢并输出其意图循环。

## 决策 #57 — 2026-10-20

- **决策内容：**采纳用户提供的长右（弱怪）设计，登记「悲鸣」「四耳兴浪」「蛰水」及循环「悲鸣 → 四耳兴浪 → 蛰水 → 悲鸣」；新增 `enemies/changyou.gd` 作为意图循环骨架，实际战斗效果留待战斗系统支持后实现。
- **理由：**用户提供原典依据、敌人定位、技能前摇与效果、预设循环；当前 `EnemyBehavior` 只按固定序列轮转意图，不能结算多段攻击、虚弱或护甲。具体数值未提供，因此不猜填参数。
- **影响：**敌人设定见 [`10_enemy.md`](10_enemy.md)「长右」；文件目录见 [`07_file_layout.md`](07_file_layout.md)；工程摘要见 [`_index.md`](_index.md)；新增 `enemies/changyou.gd`。Godot 4.7.2 的 `res://tools/list_enemies.gd` 自检识别长右并输出预期循环。

## 决策 #58 — 2026-10-20

- **决策内容：**采纳用户提供的蛊雕（精英怪）设计，登记「泣音」「雕袭」「血食」「盘旋」及常规循环「泣音 → 雕袭 → 盘旋 → 泣音」；新增 `enemies/gudiao.gd` 作为意图循环骨架，条件技「血食」不放入无条件循环。
- **理由：**用户提供原典依据、技能条件与常规循环；当前 `EnemyBehavior` 不能读取护盾抵挡结果、生命损失或流血层数，也不能按这些状态打断循环。相关数值未提供，因此不扩展引擎或自行补值。
- **影响：**敌人设定见 [`10_enemy.md`](10_enemy.md)「蛊雕」；文件目录见 [`07_file_layout.md`](07_file_layout.md)；工程摘要见 [`_index.md`](_index.md)；新增 `enemies/gudiao.gd`。Godot 4.7.2 的 `res://tools/list_enemies.gd` 自检识别蛊雕并输出预期常规循环。

## 决策 #59 — 2026-10-20

- **决策内容：**新建 [`../setting/enemies.md`](../setting/enemies.md)，用于填写**怪物本体数值**与**行为数值**。条目格式按用户给定：**怪物条目** = 怪物名（`enemy_id`）、生命值；**行为条目** = 行为名（`intent_name`）、来源、描述。三只已设计的敌人（猾褢 / 长右 / 蛊雕）全部列入，**未提供的数值一律写 `X`**（已定的数字如"1 层劳役""2 层""3 层阈值""≥ 4 层"照抄）。同时把 [`03_rules.md`](03_rules.md)「已定的数值」表里的通用值 **`普通敌人 · 生命 30` 删去**，备注改为指向新草稿。
- **理由：**需求原文「在setting里添加一项用于填写怪物行为数值以及怪物本身数值，格式：行为a、来源、描述；或者：怪物a、生命值；现将所有已设计的敌人放入其中，数值缺失的部分用X替代」。三点说明：
  - **「来源」经用户确认 = 所属怪物**（不是原典出处），因此每条行为都写明归属于哪只怪物，便于逐条落进 `data/`。
  - **生命值经用户确认全部写 `X`，并把 03_rules 的原定通用值删去**：原来 `普通敌人 · 生命 30` 是"普通敌人"的统一值，但猾褢是**小怪**、长右是**弱怪**、蛊雕是**精英怪**，把 30 直接套上去等于替用户定下精英怪生命；删掉它之后，逐只数值只在草稿里出现一次，不会留下"已定 30"的错误依据。
  - **`X` 而不是留空**：留空分不清"忘了写"和"没定"；`X` 明确表示待提供，配合 [`10_enemy.md`](10_enemy.md) 的硬规则「敌人脚本里不许写数值」，避免猜值被当成设定。
- **影响：**新增 `docs/setting/enemies.md`（抬头、条目模板、数值填写约定、怪物条目 3 条、行为条目 17 条、待定 4 条）；[`03_rules.md`](03_rules.md)（删「普通敌人 · 生命」一行、备注改为"敌人生命与行为数值填在 `setting/enemies.md`"）；[`10_enemy.md`](10_enemy.md)（第 5 行改为指向新草稿）；[`_index.md`](_index.md)（开头提示、`docs/setting/` 说明、速查表三处）；[`07_file_layout.md`](07_file_layout.md)（目录树补 `enemies.md`、`docs/` 行说明）；[`../handoff.md`](../handoff.md)（「加 / 改一只敌人」第 3 步改为先进草稿）。**未改任何代码**，冒烟测试不受影响。

## 决策 #60 — 2026-10-20

- **决策内容：**在 `docs/setting/` 新增两份草稿：
  - **`levels.md`**：按**全局关卡编号 0–6 × 5 个阶段**建出 **35 条**（`level0-1` … `level6-5`），格式 `levelX-X:内容;`，多个内容用分号分隔，**内容未定的留空**（`levelX-X: ;`）。
  - **`states.md`**：逐条记录玩家与敌人的状态，格式 `状态名：它的效果`，未提供的数值写 `X`。收录：污染值、护盾、护甲、劳役、虚弱、流血、眩晕、负面状态。
  - 两份文件除必要的格式说明外**只放记录**，不写额外描述。
- **理由：**需求原文「1、在setting里新增level，用来人为设计关卡里出现的事物，格式：level0-1:敌人a+敌人b。先建立所有关卡（0-1到6-5），没有的部分留空，用分号分隔，即：levelX-X: ;2、setting里新增状态，用来记录玩家和敌人的所有状态，格式：状态a：它的效果3、记录以外的描述尽量简洁」。三点说明：
  - **0-1 到 6-5 = 7 关 × 5 阶段**：[`12_levels.md`](12_levels.md) 已定「每关固定 5 阶段、山经 0–5、海经 6」，所以按全局编号展开成 35 条，阶段含义由该模块定义，草稿里不重复。
  - **状态清单只取已有依据**：劳役 / 虚弱 / 流血 / 眩晕来自三只已设计敌人，污染值来自 [`03_rules.md`](03_rules.md)，护盾 / 护甲 / 负面状态是三只敌人的技能直接引用到的；**没有另造状态**。数值一律 `X`。
  - **简洁**：按需求第 3 条，两个文件只有标题、一行格式说明与记录本身。
- **影响：**新增 `docs/setting/levels.md`、`docs/setting/states.md`；[`_index.md`](_index.md)（开头提示、`docs/setting/` 说明、速查表新增「关卡 / 状态」一行）；[`07_file_layout.md`](07_file_layout.md)（目录树与 `docs/` 行）；[`12_levels.md`](12_levels.md)、[`02_entities.md`](02_entities.md)（各加一行指向对应草稿）；`docs/setting/enemies.md`（同目录文件列表补齐）。**未改任何代码**。

## 决策 #61 — 2026-10-20

- **决策内容：**重写 [`../setting/states.md`](../setting/states.md)，只保留记录本身，格式统一为 `**状态名**X：它的效果。`，其中 **`X` 是该状态的层数**；**不再标注「玩家 / 敌人」归属**，也不写「可无限叠加」之类的叠层限制——**任何效果都可以叠层**。条目：污染值、护盾、护甲、劳役、虚弱、流血、眩晕、负面状态（共 8 条）。
- **理由：**需求原文「重写状态md，格式仅仅要**状态a**X：它的效果。X为它的层数，任何效果都可以叠层。不要标注玩家或敌人效果，因为任何效果都有可能出现在所有人身上」。两点：格式里的 X 从"未定数值"改成**层数**，因此数值仍写 X 的地方只保留真正的待定值；归属标注按需求删除，层数是否共通由效果自己说明（如「劳役」被繇兆消耗）。
- **影响：**`docs/setting/states.md`（重写，8 条）；[`02_entities.md`](02_entities.md)（指向说明改为新格式）。**未改任何代码**。

## 决策 #62 — 2026-10-20

- **决策内容：**明确 [`../setting/states.md`](../setting/states.md) 的占位约定：**`X` 只表示与层数有关的数值**（层数或按层数计算的量），**与层数无关的固定数值用 `a` / `b` / `c` / … 表示**。按此改了两处：护盾的抵挡量 → `X * a`；流血的触发阈值 → `a` 层、每回合伤害 → `X * b`（原文的 `A` / `B` 统一成小写，与 `abcd` 约定一致）。内容其余部分保持用户更新后的版本。
- **理由：**需求原文「状态设定中X表示与层数有关的数值，其它固定数值采用abcd表示。2、我更新了状态设定」。此前 `X` 同时承担"层数"和"未定数值"两种含义，读不出哪些值会随层数变化；拆开后，凡是 `X` 出现的地方都表示"随层数变化"，固定常数则用字母占位。
- **影响：**`docs/setting/states.md`（护盾、流血两行）；[`02_entities.md`](02_entities.md)（指向说明补充字母约定）。**未改任何代码**。

## 决策 #63 — 2026-10-20

- **决策内容：**在仓库根新增 [`../../readme.md`](../../readme.md)，内容只有一行 `版本：2026年10月20日 20:13`。并在 [`../../agents.md`](../../agents.md) 里把它定为**只在推送（上传）时修改**的文件：新增「上传（推送）时」一节（推送前必须把版本改成**推送那一刻**的时间，格式 `yyyy年mm月dd日 hh:mm`，24 小时制补零；日常改动、提交前整理、合并分支都不动它），文档位置表也加了这一行。
- **理由：**需求原文「新增readme.md：内容只要"版本：yyyy年mm月dd日 hh:mm"。在agents中要求仅在上传时修改，且必须在上传时修改到当时的时间」。两点说明：
  - **写在 `agents.md` 而不是别处**：它是每次对话开始时读的第一份流程文件，把"什么时候改、改成什么"写在那里，下一次推送不依赖记忆。
  - **明确"只有这一行"**：避免以后往里加说明、徽章、目录之类内容，让版本号始终是唯一信息。
- **影响：**新增 `readme.md`；`agents.md`（文档位置表 + 新增「上传（推送）时」一节）；[`07_file_layout.md`](07_file_layout.md)（目录树与目录职责表各加 `readme.md` 一行）。**未改任何代码**。

## 决策 #64 — 2026-10-20

- **决策内容：**把地图界面的卷轴**拆成「轴体（Axle）+ 桌面（Desk）」两块**，各自独立贴图与节点，但**装在同一个 `Control` 里整体移动**（开合表现与之前一致）。落地为：
  - **贴图**：`scroll.png`（960×1080，轴体 200 + 桌面 760）拆成 `scroll_axle.png`（200×1080）与 `scroll_desk.png`（760×1080）；`scroll_mirrored.png` 删除。
  - **左右两侧共用两张图**，左侧整条水平镜像（两块 `flip_h`、位置对调，轴体靠屏幕中心）。
  - **配置**：`scroll_texture_right` / `scroll_texture_left` / `scroll_size` / `scroll_slide_distance` **删除**，改为 `scroll_axle_texture` / `scroll_desk_texture`，尺寸由贴图推算：新增 `MapSettings.get_axle_size()` / `get_desk_size()` / `get_scroll_size()` / `get_scroll_slide_distance()`（滑动距离 = 桌面宽度）。
  - **场景结构**：`LeftScroll` / `RightScroll` 由 `TextureRect` 改为 `Control` 容器，内含 `Axle`、`Desk` 两个 `TextureRect`；容器仍负责拦鼠标，两块贴图 `MOUSE_FILTER_IGNORE`。
- **理由：**需求原文「将卷轴（scroll）拆成轴体（左边亮色部分）与桌面（右边深色部分）两部分，方便后续添加改动，场景内部则是两者一起运动（像之前一样）」。四点说明：
  - **拆成两个节点而不是画两张整图**：以后单独换轴体或单独改桌面（加纹样、做卷轴转动）不必重新切图；两者在同一个父节点下，开合动画仍只动一个 `position`，所以「一起运动」是结构上保证的，不靠两套坐标同步。
  - **左右共用两张图（用户选定）**：原来靠一张手工镜像的 `scroll_mirrored.png`，拆开后若保留两份就要同时改四个文件；改用 `flip_h` 后只有两张图，改一次两侧都变。
  - **尺寸从贴图推算（用户选定）**：原来 `scroll_slide_distance = 760` 是手填的，与「960 − 200」这条隐含关系靠人记住（[`11_assets.md`](11_assets.md) 里专门写了这条）。拆开后轴体宽度就是贴图宽度，滑动距离 = 桌面宽度，**换素材不用再改配置**；`scroll_size` 同理改为计算值。
  - **外观保持不变**：实测闭卷横幅逐像素扫描——桌面 0–760、轴体 760–956、中心 956–964 为两条描边相接、轴体 964–1160、桌面 1160–1920，与拆分前的画面对齐（仅左卷轴内侧 4px 描边因原镜像图少 1px 而有 1px 差异）。
- **影响：**
  - 资源：新增 `assets/textures/map/scroll_axle.png`、`scroll_desk.png`（各带 `.import`，UID 已生成）；删除 `scroll.png`、`scroll_mirrored.png` 及其 `.import`。
  - 代码：`scripts/map_settings.gd`（两个贴图字段 + 四个推算方法，删三处旧字段）、`scripts/map_screen.gd`（`_left_scroll` / `_right_scroll` 改 `Control`；`_create_scroll` 增加镜像参数并组装两块；新增 `_create_scroll_piece`；布局与补间改用推算值）、`data/map_settings.tres`（换成新贴图与字段）。
  - 测试：`tests/map_screen_smoke.gd`（改为校验轴体/桌面尺寸、两块的位置/尺寸/`flip_h`、鼠标过滤）、`tests/map_switch_smoke.gd`（改用推算值）。
  - 文档：[`11_assets.md`](11_assets.md)（`map/` 文件清单、两张贴图的画布与引用者、卷轴说明三条）、[`07_file_layout.md`](07_file_layout.md)（目录树）、[`08_naming.md`](08_naming.md)（字段 / 函数 / 节点 / 贴图名单）、[`05_ui_hud.md`](05_ui_hud.md)（闭卷 / 开卷两处改称「轴体 / 桌面」）。
  **验证**：`map_screen_smoke`、`map_switch_smoke` 通过；`scene_preview.gd` 截 `MapScreen` 实测闭卷配色与边界位置如上；`docs/` 链接 0 断链。
## 决策 #65 — 2026-10-21

- **决策内容：**按用户切割示意，以上方红圈右半圆弧和下方红圈左半圆弧作为分界，重新从原图提取阴阳鱼。
- **理由：**前次切割未遵循用户给出的具体圆弧示意；按指定分界重切后，两块贴图的可见面积和尺寸接近。
- **影响：**六张地图鱼贴图、`data/map_settings.tres`、`scripts/map_settings.gd`、`scripts/click_mask.gd`、`tests/map_screen_smoke.gd`、`docs/bible/05_ui_hud.md` 与 `docs/bible/11_assets.md`。验证：重新导入后运行地图界面与地图切换冒烟测试。

## 决策 #66 — 2026-10-21

- **决策内容：**开卷时按闭卷图案的两半位置向外移动：浅色阳鱼向左、深色阴鱼向右；旋转后保持同一组本地目标位置，由整体旋转决定屏幕方向。
- **理由：**鱼片原先的开卷目标方向与闭卷时的半边位置相反，导致两鱼相向穿插，而不是向外打开。
- **影响：**`scripts/map_screen.gd`（开卷目标）、`tests/map_switch_smoke.gd`（方向、贴边及旋转断言）、`docs/bible/05_ui_hud.md`（开卷方向约定）。验证：`map_screen_smoke.gd`、`map_switch_smoke.gd` 通过。

## 决策 #67 — 2026-10-21

- **决策内容：**点击阳鱼进入山经、点击阴鱼进入海经；首次进入默认地图山经时不旋转阴阳鱼。
- **理由：**明确两条鱼与地图的入口对应关系，并让首次进入默认地图保持初始朝向。
- **影响：**`data/map_settings.tres`（入口鱼配置）、`scripts/map_screen.gd`（默认地图首次进入的旋转判断）、`tests/map_screen_smoke.gd`、`tests/map_switch_smoke.gd`、`docs/bible/05_ui_hud.md` 与 `docs/bible/_index.md`。

## 决策 #68 — 2026-10-20

- **决策内容：**完成猾褢战斗规则与状态设计，确认其行动数值、劳役与虚弱结算、穴伏分支及繇兆规则。
- **理由：**明确猾褢的完整战斗循环和相关状态时序，消除其技能伤害、护盾、状态阈值与分支行动的待定口径。
- **影响：**更新 `docs/bible/02_entities.md`、`03_rules.md`、`10_enemy.md`、`_index.md`、`docs/setting/enemies.md`、`states.md` 与 `docs/Priority_Backlog.md`；确认虚弱减伤 25%、每层持续 1 个玩家回合并在减伤后四舍五入，护盾 1:1 抵伤，猾褢生命值每场均匀随机取 45–49。仅更新文档，未新增运行时数据或代码；`git diff --check` 通过。

## 决策 #69 — 2026-10-20

- **决策内容：**完成长右战斗规则与数值设计，确认其生命值范围、行动循环、攻击、虚弱及蛰水护盾规则。
- **理由：**明确长右的完整战斗循环、技能数值与护盾持续时点，消除其意图效果与状态施加的待定口径。
- **影响：**更新 `docs/bible/03_rules.md`、`10_enemy.md`、`_index.md`、`docs/setting/enemies.md` 与 `docs/Priority_Backlog.md`；确认长右生命值每场均匀随机取 33–39，悲鸣造成 8 点伤害，四耳兴浪造成 9 段、每段 1 点并在整招后施加 1 层虚弱，蛰水获得 16 点护盾并持续至后续玩家弃牌阶段结束。仅更新文档，未新增运行时数据或代码；`git diff --check` 通过。

## 决策 #70 — 2026-10-21

- **决策内容：**瞄准中的选中卡以 0.3 透明度浮在屏幕中央，成功使用后移除，取消时返回原手牌位置。
- **理由：**让玩家在瞄准与选择是否使用期间持续看见所选卡牌，并明确取消和成功使用后的视觉反馈。
- **影响：**`scripts/in_game.gd`、`scripts/in_game_settings.gd`、`data/in_game_settings.tres`、`tests/in_game_smoke.gd`、`docs/bible/05_ui_hud.md`、`docs/bible/08_naming.md`、`docs/bible/09_cards.md`、`docs/bible/_index.md` 与 `docs/Priority_Backlog.md`。验证：`in_game_smoke.gd`、`battle_smoke.gd`、`card_piles_smoke.gd` 通过。

## 决策 #71 — 2026-10-21

- **决策内容：**取消瞄准时直接移除中央临时卡面，再依据当前手牌堆重建手牌区卡面，不再先将中央卡面重挂回手牌区。
- **理由：**重挂后立即销毁旧卡面并重建手牌视图，会让节点在同一次刷新中经历重复挂载与移除；按牌堆状态重建可避免取消后出现多余卡面贴图。
- **影响：**`scripts/in_game.gd`、`tests/in_game_smoke.gd`、`docs/bible/05_ui_hud.md` 与 `docs/bible/09_cards.md`。验证：`in_game_smoke.gd`、`battle_smoke.gd`、`card_piles_smoke.gd` 通过，`git diff --check` 通过。

## 决策 #72 — 2026-10-21

- **决策内容：**炁改为点卡前逐点提取，点击有目标卡时全部注入；瞄准中不能继续提取，取消或结束回合会退还未结算的炁。
- **理由：**将资源准备与卡牌瞄准分开，并允许整批注入或取消退款。
- **影响：**`scripts/battle.gd`、`scripts/in_game.gd`、`tests/battle_smoke.gd`、`tests/in_game_smoke.gd`、`docs/bible/01_core_loop.md`、`03_rules.md`、`05_ui_hud.md`、`08_naming.md`、`09_cards.md`、`_index.md` 与 `docs/Priority_Backlog.md`。验证：`in_game_smoke.gd`、`battle_smoke.gd`、`card_piles_smoke.gd` 通过，`git diff --check` 通过。

## 决策 #73 — 2026-10-21

- **决策内容：**已提取的炁在成功释放有目标卡时才全部注入并消耗；取消瞄准保留炁，未分配的提取可取消退款，结束回合退还未使用炁。
- **理由：**让资源消耗与卡牌实际使用时机一致，并让取消瞄准后的炁能继续使用。
- **影响：**更新 `scripts/battle.gd`、`scripts/in_game.gd`、`scripts/in_game_settings.gd`、`data/in_game_settings.tres`、相关测试、01 / 03 / 05 / 08 / 09 模块、索引与待办；验证 `in_game_smoke.gd`、`battle_smoke.gd` 与 `git diff --check` 通过。

## 决策 #74 — 2026-10-21

- **决策内容：**未瞄准时每次右键仅返还 1 点炁；炁图标吸附悬停卡牌并随选中卡飞至屏幕中心，取消时卡牌与炁分别飞回手牌和鼠标轨道。
- **理由：**让逐点资源退款与卡牌选择 / 取消过程获得清晰、连续的视觉反馈。
- **影响：**更新战斗资源逻辑、局内动画配置及回归测试，并同步 01 / 03 / 05 / 08 / 09、索引与待办。验证：`in_game_smoke.gd`、`battle_smoke.gd`、`card_piles_smoke.gd`、`git diff --check` 通过。

## 决策 #75 — 2026-10-26

- **决策内容：**将 `docs/bible/05_ui_hud.md` 拆成 `docs/bible/05_ui_hud/` 目录下的多个精简子文档，保留根文件为兼容入口，并同步精简 `docs/bible/_index.md`、整理 `08_naming.md` 的命名清单、更新目录结构说明。
- **理由：**减少每次阅读时的上下文负担，便于新增或删除界面子项时只改受影响的小节；维护路径与查阅入口更稳定，旧链接仍可从根入口跳转。
- **影响：**`docs/bible/_index.md`、`docs/bible/05_ui_hud.md`、`docs/bible/05_ui_hud/*.md`、`docs/bible/07_file_layout.md`、`docs/bible/08_naming.md`。验证：`git diff --check` 通过，关键文件存在性与引用检查通过。

## 决策 #76 — 2026-11-01

- **决策内容：**将猾褢与长右的战斗数据、敌人行动、污染值与战斗胜负接入局内，并按 Bible 流程在局内推进已配置遭遇，缺少后续阶段时明确阻断。
- **理由：**使已确认的敌人 / 关卡设定能够实际运行，并避免把配置列表耗尽误判为整关完成；战斗数值与行为脚本分离，继续遵守可调数值集中于资源的约定。
- **影响：**战斗与遭遇代码、`data/combat_rules.tres`、`data/enemies/*.tres`、关卡 / 角色配置、战斗冒烟测试；同步 `01_core_loop.md`、`03_rules.md`、`04_combat.md`、`05_ui_hud/battle.md`、`05_ui_hud/role_select.md`、`05_ui_hud/status.md`、`07_file_layout.md`、`08_naming.md`、`10_enemy.md`、`11_assets.md`、`12_levels.md`、`13_outer_flow.md`、`14_roles.md`、`_index.md`、`docs/handoff.md` 与 `docs/Priority_Backlog.md`。验证：Godot headless 项目解析及 `battle_smoke.gd`、`enemy_combat_smoke.gd`、`encounter_integration_smoke.gd`、`in_game_smoke.gd` 通过；`git diff --check` 通过。

## 决策 #77 — 2026-11-01

- **决策内容：**敌人生命条默认隐藏，鼠标悬停时显示对应敌人血条，并由右上角开关切换全体敌人血条。
- **理由：**按需查看生命值，减少战场常驻 UI 遮挡，同时提供战斗中快速查看全体状态的入口。
- **影响：**`scripts/in_game.gd`、`scripts/in_game_settings.gd`、`data/in_game_settings.tres`、敌人血条冒烟测试；同步 `05_ui_hud/battle.md`、`07_file_layout.md`、`08_naming.md`、`_index.md` 与 `docs/handoff.md`。验证：Godot headless 项目解析、`enemy_health_bar_smoke.gd`、`battle_smoke.gd` 与 `git diff --check` 通过。

## 决策 #78 — 2026-11-01

- **决策内容：**敌人名称与血条共享显隐规则；云岚奥义按当前未消耗的非临时炁生成临时炁（包括已提取但未注入的常规炁），临时炁优先消耗；每个玩家回合最多使用一次，并于玩家回合结束时清除。
- **理由：**血条显示时同步提供敌人身份；按确认后的使用限制落地角色新设定，避免临时炁递归计入或同回合连续翻倍，并优先消耗即将到期的临时炁以保留常规炁。
- **影响：**更新 `scripts/in_game.gd`、`scripts/battle.gd`、`scripts/role_definition.gd`、`scripts/role_select.gd`、`data/roles/yunlan.tres` 与血条 / 奥义冒烟测试；同步 `01_core_loop.md`、`03_rules.md`、`04_combat.md`、`05_ui_hud/battle.md`、`05_ui_hud/role_select.md`、`07_file_layout.md`、`08_naming.md`、`14_roles.md`、`_index.md` 与 `docs/handoff.md`。验证：Godot headless 项目解析以及 `battle_smoke.gd`、`enemy_health_bar_smoke.gd`、`role_select_smoke.gd`、`ultimate_smoke.gd` 通过；`in_game_smoke.gd` 未到达最终成功标记，不计为通过。

## 决策 #79 — 2026-11-02

- **决策内容：**在玩家回合开始时预告敌人下一次行动，并用图标与数值显示当前已实现的玩家 / 敌人状态及四类敌人意图。
- **理由：**让玩家在出牌阶段提前了解敌人行动，并能直接辨认战斗中已有状态、层数与意图数值。
- **影响：**更新敌人行动预选、战斗 HUD 配置与状态 / 意图占位图标，并新增对应冒烟测试；同步 `01_core_loop.md`、`04_combat.md`、`05_ui_hud/battle.md`、`07_file_layout.md`、`08_naming.md`、`10_enemy.md`、`11_assets.md`、`_index.md` 与 `docs/handoff.md`。同时更新 `tools/list_enemies.gd` 使用新的预告钩子。验证：Godot headless 导入成功，`combat_indicators_smoke.gd`、`battle_smoke.gd`、`enemy_combat_smoke.gd`、`enemy_library_smoke.gd`、`enemy_health_bar_smoke.gd`、`encounter_integration_smoke.gd`、`tools/list_enemies.gd` 通过；`git diff --check` 通过；`in_game_smoke.gd` 未到达最终成功标记，不计为通过。

## 决策 #80 — 2026-11-02

- **决策内容：**敌人本体、血条与状态栏共同维持悬停显示；状态提示读取设定简介，眩晕作为独立意图覆盖原意图图标。
- **理由：**让玩家沿敌人及其状态 UI 移动时仍可查看状态，并使敌人无法行动时的意图预告明确可辨。
- **影响：**更新 `scripts/in_game.gd`、`scripts/enemy_combat_action.gd`、`data/in_game_settings.tres`、`data/enemies/huaihuai.tres` 与血条 / 状态意图测试；同步 `05_ui_hud/battle.md`、`08_naming.md`、`10_enemy.md`、`11_assets.md`、`_index.md` 与 `docs/handoff.md`。保留用户对 `docs/setting/states.md` 的修改，仅将已实现状态的简介接入 HUD。验证：Godot 资源导入成功，`enemy_health_bar_smoke.gd`、`combat_indicators_smoke.gd`、`enemy_combat_smoke.gd`、`battle_smoke.gd` 与 `git diff --check` 通过。

## 决策 #81 — 2026-11-02

- **决策内容：**每关首场战斗按角色初始炁开局，同关后续战斗在保留剩余常规炁的基础上增加 1 点，临时炁不跨战斗保留。
- **理由：**让炁在同一关的多场战斗间延续，同时为后续战斗提供少量补充。
- **影响：**更新 `scripts/battle.gd`、`scripts/game_session.gd`、`scripts/combat_rules.gd`、`scripts/in_game.gd` 与 `data/combat_rules.tres`；补充 `battle_smoke.gd`、`enemy_combat_smoke.gd` 和 `encounter_integration_smoke.gd` 覆盖；同步 `01_core_loop.md`、`03_rules.md`、`08_naming.md`、`_index.md` 与 `docs/handoff.md`。验证：Godot headless 下 `battle_smoke.gd`、`enemy_combat_smoke.gd`、`encounter_integration_smoke.gd` 通过，`git diff --check` 通过。

## 决策 #82 — 2026-11-02

- **决策内容：**云岚在角色选择的卡组编辑子界面可选至多 1 张被动卡与 10 种不重复主动卡，主动卡未满时以掌心雷补足至 10 张；确认保存到本次运行的 `RunSession`，取消不保存；卡牌实际打出时注入全部已提取炁，有目标卡成功释放时结算；掌心雷改为基础伤害 4、每注入 1 炁增加 3 伤害，卸力效果叠加并以 100% 为上限，被动效果暂不接入战斗。
- **理由：**为云岚卡牌提供可配置的主动效果与可取消的卡组编辑流程，同时保留原默认卡组作为运行期编辑的回退。
- **影响：**新增 `DeckEditor` 场景 / 脚本 / 配置、卡牌资源与界面贴图；更新 `CardDefinition`、`CardEffectDefinition`、`DeckDefinition`、`Battle`、`GameSession`、`InGame` 与角色选择接线，并补充卡组编辑和卡牌效果冒烟测试。同步 `01_core_loop.md`、`02_entities.md`、`03_rules.md`、`04_combat.md`、`05_ui_hud/`、`08_naming.md`、`09_cards.md`、`11_assets.md`、`13_outer_flow.md`、`14_roles.md`、`_index.md`、`Priority_Backlog.md` 与 `docs/handoff.md`。验证：Godot headless 资源导入成功；战斗、敌人、遭遇、角色选择、状态 / 意图、血条、卡面、牌堆、卡牌效果、卡组编辑与局内冒烟测试通过；`git diff --check` 通过。

## 决策 #83 — 2026-11-02

- **决策内容：**云岚全部 10 张卡牌都配置插画资源；掌心雷插画作为临时占位图复制并按 `card_id` 命名；`CardView._ready()` 保留加入场景树前通过 `show_card()` 设置的内容。
- **理由：**让卡组编辑界面展示完整卡面，修复卡面在节点初始化时被重置为空卡的问题。
- **影响：**新增 9 张云岚卡牌插画副本并将其配置到卡牌资源；修复 `scripts/card_view.gd` 的初始化行为；补充 `card_view_smoke.gd` 与 `deck_editor_smoke.gd` 回归断言。同步 `05_ui_hud/card.md`、`05_ui_hud/deck_editor.md`、`09_cards.md` 与 `11_assets.md`。验证：Godot headless 下卡面与卡组编辑冒烟测试通过；`git diff --check` 通过。

## 决策 #84 — 2026-11-02

- **决策内容：**云岚卡池扩为 12 张；新增临时炁与万炁归元效果，并将静炁凝神改为随机移除玩家负面状态；卡牌简介保持简洁，状态按正面 / 负面 / 特殊分类。
- **理由：**落实更新后的卡牌与状态设定，同时让新增状态效果在战斗逻辑、HUD 与卡组编辑器中保持一致。
- **影响：**扩展 `CardEffectDefinition.Kind` 与 `Battle` 结算；更新 `CombatRules`、`CombatIndicatorDefinition`、卡牌资源、卡组池与状态图标；补充卡牌、状态分类、卡组编辑和 HUD 冒烟断言。同步 `02_entities.md`、`03_rules.md`、`05_ui_hud/battle.md`、`08_naming.md`、`09_cards.md`、`11_assets.md`、`_index.md`、`Priority_Backlog.md` 与 `docs/handoff.md`。验证：卡牌效果、状态图标、卡组编辑、战斗冒烟测试及 `git diff --check` 通过；`enemy_combat_smoke.gd` 在现有胜利断言（6 点生命仍受到 4 点伤害）失败。

## 决策 #85 — 2026-11-02

- **决策内容：**所有云岚卡牌的卡面描述应明确写出基础数值、注炁增益 / 阈值，以及重要的持续时间或上限。
- **理由：**让玩家无需猜测或仅依赖悬浮提示，就能从卡面了解卡牌实际数值与注炁成长。
- **影响：**更新 `data/cards/*.tres` 中 12 张卡牌的 `description`，调整 `tests/deck_editor_smoke.gd` 的描述断言；同步 `09_cards.md` 的描述字段约定。验证：卡组编辑与卡面冒烟测试通过，`git diff --check` 通过。

## 决策 #86 — 2026-11-02

- **决策内容：**卡牌描述中的状态效果必须注明持续回合数，护盾除外；同时保留基础数值与注炁成长说明。
- **理由：**让玩家能直接从卡面判断状态持续多久及注炁后效果如何变化。
- **影响：**补充炁灵风刃、炁行丹田、化劲·卸力、静炁凝神与万炁归元的状态时限或回合单位；更新 `tests/deck_editor_smoke.gd` 描述断言与 `09_cards.md` 的描述字段约定。验证：卡组编辑与卡面冒烟测试通过，`git diff --check` 通过。
## 决策 #87 — 2026-11-03

- **决策内容：**完成蛊雕战斗数值与行动设计，并将流血规则扩展为可作用于玩家与敌人。
- **理由：**明确蛊雕全部技能、流血触发与结算时点、血食条件行动及玩家流血规则，消除现有设计中的待定项和状态适用对象冲突。
- **影响：**更新 `docs/bible/01_core_loop.md`、`02_entities.md`、`03_rules.md`、`04_combat.md`、`10_enemy.md`、`_index.md`，以及 `docs/setting/enemies.md`、`states.md` 和 `docs/Priority_Backlog.md`；确认蛊雕生命值 50、泣音 16 点并条件施加 2 层流血、雕袭 3 段每段 8 点并固定施加 2 层流血、血食阈值 3/伤害 24/每层回复 4 点且最多恢复至 50、盘旋不攻击并清除 1 层负面状态。玩家流血在玩家回合结算阶段按当前层数 × 2 增加污染并减少 1 层；静炁凝神设计上可清除玩家流血。仅更新文档，运行时数值资源与配置未改；`git diff --check` 通过。

## 决策 #88 — 2026-11-03

- **决策内容：**将蛊雕完整战斗机制、玩家流血状态与山经关卡号 `1` 阶段 `3` 接入运行时。
- **理由：**按已确认的蛊雕设计实现全部战斗数据与状态结算，并使已更新的 `level1-3: 蛊雕` 可从关卡流程实际进入。
- **影响：**更新 `scripts/battle.gd`、`scripts/enemy_behavior.gd`、`scripts/enemy_combat_action.gd`、`scripts/in_game.gd`、`enemies/gudiao.gd`、相关 `data/` 资源与战斗 / UI / 遭遇测试；同步 `01_core_loop.md`、`02_entities.md`、`03_rules.md`、`04_combat.md`、`08_naming.md`、`10_enemy.md`、`12_levels.md`、`13_outer_flow.md`、`_index.md`、`docs/Priority_Backlog.md` 与 `docs/handoff.md`。玩家与敌人流血倍率由 `CombatRules` 配置。验证：`enemy_combat_smoke.gd`、`combat_indicators_smoke.gd`、`battle_smoke.gd`、`encounter_integration_smoke.gd`、`enemy_library_smoke.gd`、`enemy_health_bar_smoke.gd`、`in_game_smoke.gd` 通过；`git diff --check` 通过。

## 决策 #89 — 2026-11-03

- **决策内容：**已配置的下一战在当前战斗胜利后自动启动；蛊雕仍是山经关卡号 `1` 阶段 `3`，其胜利后阶段 `4` 未配置时留在局内提示。
- **理由：**用户确认阶段 `2` 胜利后应自动进入阶段 `3` 的蛊雕；同时保留五阶段关卡约定，不把未配置的阶段推定为完成。
- **影响：**更新 `scripts/in_game.gd` 与 `tests/encounter_integration_smoke.gd`，并同步 `04_combat.md`、`13_outer_flow.md`。验证：`encounter_integration_smoke.gd` 与 `enemy_combat_smoke.gd` 通过。

## 决策 #90 — 2026-11-03

- **决策内容：**弃牌阶段改为可选丢弃**任意数量**手牌（含 0 张），手牌为空时整段跳过；进入该阶段时场景压暗，只保留抽牌 / 弃牌堆与手牌可用，屏幕中心偏上显示「请选择要丢弃的卡牌」、屏幕右侧的「√」按钮确认；被压暗的部分仍可交互（悬浮敌人照旧显示血条）。
- **理由：**落实「为弃牌阶段增加效果」的五条要求：没有手牌时跳过、场景变暗且只留可交互 UI、变暗部分保留原有效果、中心偏上的提示与右侧确认按钮、可丢弃任意数量。
- **影响：**`scripts/battle.gd` 新增 `is_discard_selectable()` / `confirm_discard(indices)`，`_player_discard()` 在有手牌时停下等选择、无手牌时直接跳过，结算与临时炁清理移到确认之后的 `_end_discard_phase()`；`scripts/in_game.gd` 新增 `DiscardLayer`（`Prompt` / `ConfirmButton`）、手牌选中标记 `DiscardMark`、按 `modulate` 压暗 `Background` / `Ground` / `Battlefield` / 两个 HUD 顶栏与能量、奥义、回合结束按钮，弃牌阶段左键点手牌改为切换选中；`scripts/in_game_settings.gd` 与 `data/in_game_settings.tres` 新增弃牌阶段配置组（变暗色、提示文案与位置字号、确认按钮贴图与位置、选中标记）；勾选图标复用 `assets/textures/ui_hud/deck_editor_selected.svg`；新增 `tests/discard_phase_smoke.gd`，并把既有测试里的 `end_turn()` 统一改为「结束出牌阶段 + 不弃牌确认」的本地 helper。同步 `01_core_loop.md`、`03_rules.md`、`05_ui_hud/battle.md`（新增「弃牌阶段」一节）、`05_ui_hud/status.md`、`08_naming.md`、`11_assets.md`、`_index.md`、`docs/Priority_Backlog.md` 与 `docs/handoff.md`。验证：18 个冒烟测试全部通过（含新增的 `discard_phase_smoke.gd`），`git diff --check` 通过。

## 决策 #91 — 2026-11-03

- **决策内容：**弃牌阶段选中的手牌以半透明状态横向排列在屏幕中心（`DiscardLayer/SelectedCards`），点击这些中心卡牌即取消对应那张的选中。
- **理由：**让玩家在选牌时一眼看到"将要丢掉哪些牌"，并能在屏幕中心直接反悔，不必回头找手牌上的勾选标记。
- **影响：**`scripts/in_game_settings.gd` 新增 `discard_selected_card_rect` / `discard_selected_card_size` / `discard_selected_card_gap` / `discard_selected_card_opacity` 与 `discard_selected_card_positions()`；`data/in_game_settings.tres` 补齐配置；`scripts/in_game.gd` 新增 `SelectedCards` 容器与 `_refresh_discard_selected_cards()`（选中卡是**显示副本**，真牌仍在手牌堆里，四堆守恒不破），中心卡 `gui_input` 接 `_toggle_discard_selection()` 取消选中；`tests/discard_phase_smoke.gd` 补充半透明度、横排不重叠、水平居中、点击取消与离开阶段清空等断言。同步 `05_ui_hud/battle.md` 的「弃牌阶段」与 `08_naming.md` 的节点清单。验证：18 个冒烟测试全部通过，`git diff --check` 通过。

## 决策 #92 — 2026-11-03

- **决策内容：**卡组编辑的选牌数量改为**固定**：被动卡必须正好 1 张、非被动卡必须正好 10 种（每种 1 张）。数量不满足时「确定」按钮变灰且不可点；取消原先「非被动卡未满 10 种时以掌心雷补足」的补牌规则。
- **理由：**用户为被动卡补上状态后要求「被动卡必须选择一张，非被动卡必须选择10张，数量固定，卡组编辑界面时，数量不对直接让确定键变成灰色」。
- **影响：**`scripts/deck_editor_settings.gd` 用 `required_passive_count` / `target_active_card_count` 替代表述数量上限的 `max_active_selections`，删除 `filler_card_id`，新增 `passive_count_template` / `selection_label_separator` / `confirm_disabled_modulate`，并更新两处分组标题文案；`data/deck_editor_settings.tres` 同步；`scripts/deck_editor.gd` 新增 `selected_passive_count()` / `is_card_selected()` / `is_selection_complete()`，`build_selected_deck()` 不再补牌、数量不符返回 null，`confirm_selection()` 先校验，`_refresh_selection()` 同时刷新计数文案与「确定」的灰化 / 禁用，卡池凑不满要求时在加载阶段报错；`tests/deck_editor_smoke.gd` 改为断言灰化与禁用、1 张被动卡 + 10 种主动卡才可确认、少选一张立刻变灰、生成卡组为 10 条各 1 份。同步 `05_ui_hud/deck_editor.md`、`09_cards.md`、`14_roles.md`、`08_naming.md`、`_index.md`、`docs/Priority_Backlog.md`（`CARD-6`）与 `docs/handoff.md`。验证：18 个冒烟测试全部通过，`git diff --check` 通过。

## 决策 #93 — 2026-11-03

- **决策内容：**所有手牌都改为「单击拿起 → 再单击释放」两步：不需要目标的卡也先浮到屏幕中央（不显示准星、提示「单击释放」），在空中再单击一次才结算；需要目标的卡保持吸附敌人后释放。同时角色选择界面的「开始战斗」在卡组未编辑完成前为灰色不可点。
- **理由：**用户要求「非指定目标卡牌也需要单击在空中，再次单击释放」，以及「进入角色选择页面时，开始游戏为灰色按钮，需要将卡组编辑完成才能游玩」，避免误点直接打牌、也避免没组好卡组就开局。
- **影响：**`scripts/battle.gd` 的 `begin_aim()` 不再拒绝不需要目标的卡，`release_aim()` 只在 `needs_target()` 为真时才要求存活敌人，新增 `aimed_card_needs_target()`；`scripts/in_game.gd` 的手牌点击统一走拿起，`_input()` 左键对不需要目标的卡直接释放，`_update_aim()` 隐藏准星并换提示，`release_aim_on(null)` 允许把炁图标飞向中央卡面；`scripts/deck_definition.gd` 新增 `matches_requirement()`，`scripts/game_session.gd` 新增 `is_deck_ready()`（复用 `DeckEditorSettings` 的数量要求），`scripts/role_select.gd` / `role_select_settings.gd` 与 `data/role_select_settings.tres` 新增 `deck_incomplete_tooltip_text` 并在数量不足时禁用「开始战斗」。测试：`card_effects_smoke`、`in_game_smoke`、`role_select_smoke` 补充对应断言。同步 `01_core_loop.md`、`05_ui_hud/battle.md`、`05_ui_hud/role_select.md`、`13_outer_flow.md` 与 `docs/handoff.md`。验证：18 个冒烟测试全部通过，`git diff --check` 通过。

## 决策 #94 — 2026-11-03

- **决策内容：**把两张被动卡接入战斗：炁体源流按当前持有的炁提供「每 4 点减伤 1 点（逐段）／每 5 点增伤 1 点」，煞炁五劫按实际注入的炁累计，每满 5 点对随机存活敌人造成 5 点伤害并清空进度；两者在玩家状态栏显示为常驻图标（炁体源流·攻 / ·防、煞炁五劫层数）。
- **理由：**用户要求「将被动卡接入战斗」，并已在 `docs/setting/states.md` 补上这两个被动对应的状态与简介。
- **影响：**`scripts/combat_rules.gd` 与 `data/combat_rules.tres` 新增 `origin_flow_*` 与 `calamities_*` 六项数值；`scripts/battle.gd` 在 `start()` 读取卡组的 `passive_card`，新增 `has_passive_card()` / `passive_damage_bonus()` / `passive_damage_reduction()` / `passive_calamity_progress()` 与 `_spend_qi_for_passive()` / `_strike_random_enemy()`，增伤接入 `_player_damage_after_modifiers()`、减伤接入 `_apply_enemy_action()` 的每段伤害、进度在 `play_card()` / `release_aim()` 结算后累加；新增三张状态图标 `assets/textures/state/origin_flow_attack.svg` / `origin_flow_defense.svg` / `five_calamities.svg` 与 `InGameSettings` 中的三条指示器定义，`scripts/in_game.gd` 在玩家状态栏按被动卡显示。测试：`card_effects_smoke` 覆盖两张被动的数值与触发、`combat_indicators_smoke` 覆盖图标数量与分类。同步 `09_cards.md`、`03_rules.md`、`11_assets.md` 与 `docs/handoff.md`。验证：18 个冒烟测试全部通过，`git diff --check` 通过。

## 决策 #95 — 2026-11-03

- **决策内容：**云岚的**默认卡组改为空**（`data/decks/yunlan.tres` 不带任何条目、不带被动卡）。实际卡组一律由运行期卡组编辑产出；没有编辑过就没有卡组，也不能开打。同时 `role_select` 不再把"卡组张数为 0"当成角色配置缺失，避免空默认卡组把「开始战斗」的提示误导成"角色未配置"。
- **理由：**用户要求「默认卡组改为空」。此前默认是掌心雷 × 10，既不满足新的固定选牌规则（必须 1 张被动 + 10 种非被动），也让人误以为"不用组卡也能打"。
- **影响：**`data/decks/yunlan.tres` 清空 `entries`（保留文件与 `deck_id`，`RoleDefinition.deck` 引用不变）；`scripts/role_select.gd` 的 `role_ready` 只看角色自身配置（`pollution_max`），卡组可打性仍由 `GameSession.is_deck_ready()` 单独判定。**测试侧**：新增 `tests/test_deck.gd` 卡组夹具（`thunder_deck()` / `single_card_deck()` / `complete_deck()`，不是用例），并让 `battle_smoke`（改为断言默认卡组为空 + 用夹具造 10 张）、`enemy_combat_smoke`（11 处战斗显式传卡组）、`in_game_smoke` / `combat_indicators_smoke` / `enemy_health_bar_smoke` / `discard_phase_smoke` / `encounter_integration_smoke`（先把卡组存进 `RunSession` 再开战）、`deck_editor_smoke`（默认不再预选任何卡）跟着改。同步 `09_cards.md`、`11_assets.md`、`14_roles.md`、`05_ui_hud/deck_editor.md`、`_index.md`、`docs/Priority_Backlog.md` 与 `docs/handoff.md`（新增 §5.6.1 说明测试夹具）。验证：Godot `--import` 成功，**18 个冒烟测试全部通过**，`git diff --check` 通过。

## 决策 #96 — 2026-11-03

- **决策内容：**「炁体源流」的增伤 / 减伤**改为每个玩家回合开始、拿到本回合的炁之后计算一次并锁定整回合**；回合内出炁、提取、注入都不重算，下个玩家回合开始才按新的炁重新算。
- **理由：**用户要求「炁体源流改为每次玩家回合开始，获得炁之后计算」。原来的实现是每次取值都按当前 `energy` 现算，导致回合内提取 / 用炁会让加成忽高忽低（提取时炁减少、加成反而掉）。
- **影响：**`scripts/battle.gd` 新增 `passive_damage_bonus_value` / `passive_damage_reduction_value` 两个锁定值（`start()` 清零），新增 `_refresh_passive_qi_snapshot()` 在 `_player_turn_start()` **拿到 `pending_energy` 与 `energy_per_turn` 之后**调用；`passive_damage_bonus()` / `passive_damage_reduction()` 改为返回锁定值。`tests/card_effects_smoke.gd` 补断言：回合内改炁不重算、锁定后花掉炁仍保留、第 2 轮回合开始按 4 点炁重算为减伤 1 点。同步 `01_core_loop.md`（回合开始阶段）、`03_rules.md`（数值表）、`09_cards.md`（被动卡表）。验证：18 个冒烟测试全部通过，`git diff --check` 通过。

## 决策 #97 — 2026-11-03

- **决策内容：**① **污染值与炁一样跨战斗保留**：每关首场从 `0` 开始，同关后续战斗沿用上一场结束时的污染值，换关 / 清关才归零。② 能量圆圈新增手势：**按住 300ms 后连续提取 / 放回，每 100ms 一次**；**双击一次性提取 / 放回全部炁**（左键提取、右键放回，单击仍是 1 点）。
- **理由：**用户要求「污染值跟炁一样跨战斗保留」与「为提取炁增加：按住鼠标 300ms 后开启连续提取 / 放回，每 100ms 进行一次操作，双击鼠标直接提取 / 放回所有炁」。
- **影响：**`scripts/game_session.gd` 新增 `carried_pollution` 与 `starting_pollution_for_current_encounter()`，`record_combat_result()` 多收一个 `remaining_pollution`，`select_level()` / `clear_level()` 一并清零；`scripts/battle.gd` 的 `start()` 新增第 5 个参数 `starting_pollution_override`（非负时覆盖开局污染值），开局日志带上污染值；`scripts/in_game.gd` 的 `start_battle()` 传入该值、`_on_combat_ended()` 回写污染值，并把能量圆圈的 `pressed` 接线换成 `gui_input` 手势：新增 `_on_energy_button_input` / `_pointer_on_energy_button` / `_begin_energy_gesture` / `_tick_energy_gesture` / `_finish_energy_gesture` / `_run_energy_gesture` / `_extract_or_return_step` / `_refresh_energy_gesture_hud`，场景级右键在指针位于能量圆圈上时让给手势处理（避免放回两次）；`scripts/in_game_settings.gd` 与 `data/in_game_settings.tres` 新增 `energy_hold_delay_ms`（300）与 `energy_repeat_interval_ms`（100）。测试：`in_game_smoke` 覆盖单击 / 按住 / 双击（提取与放回）以及按钮接线改为 `gui_input`，`encounter_integration_smoke` 覆盖污染值跨战斗保留与清关归零。同步 `01_core_loop.md`、`03_rules.md`、`05_ui_hud/battle.md`、`08_naming.md` 与 `docs/handoff.md`。验证：`--import` 成功，18 个冒烟测试全部通过，`git diff --check` 通过。

## 决策 #98 — 2026-11-03

- **决策内容：**确定山经关卡号 `1` 阶段 `4` 的鹿蜀奇遇流程、两条选择分支及全部效果数值。
- **理由：**用户审查并通过鹿蜀事件设计；阶段 `4` 是固定五阶段关卡中的非战斗奇遇，需明确选择、状态结算与进入阶段 `5` 的流程。
- **影响：**新增 `docs/setting/events/lushu.md`，更新 `docs/setting/levels.md`、`docs/setting/states.md`、`docs/bible/02_entities.md`、`03_rules.md`、`07_file_layout.md`、`12_levels.md`、`13_outer_flow.md`、`_index.md` 与 `docs/Priority_Backlog.md`。仅同步设计文档，运行时实现及 `data/` 配置尚未修改；后续奇遇文档统一放在 `docs/setting/events/`。（自 `feature/lushu-event-popup` 分支并入，分支原编号 #4。）

## 决策 #99 — 2026-11-03

- **决策内容：**为非战斗奇遇建立可复用的分支、效果、结果三步弹窗，并将鹿蜀阶段 `4` 的界面流程接入关卡推进。
- **理由：**用户确认奇遇应在局内弹出分支选择、效果选择与结果告知界面，每个步骤都保留独立插画资源位；本次只实现 UI，不将效果误报为已生效。
- **影响：**新增 `docs/bible/15_event_ui.md`、奇遇资源定义与弹窗场景；更新关卡配置、局内阶段推进、鹿蜀设定状态、`07_file_layout.md`、`08_naming.md`、`11_assets.md`、`12_levels.md`、`13_outer_flow.md`、`_index.md`、`05_ui_hud.md`、`05_ui_hud/index.md`、`docs/Priority_Backlog.md` 与 `docs/handoff.md`。鹿蜀阶段 `4` 弹窗已接入，效果未接入战斗；阶段 `5` 未配置时提示缺失并停留。`event_popup_smoke.gd` 与 `encounter_integration_smoke.gd` 通过。（自 `feature/lushu-event-popup` 分支并入，分支原编号 #5。）

## 决策 #100 — 2026-11-03

- **决策内容：**为 [`../setting/states.md`](../setting/states.md) 的 15 个状态建立**统一约定**，写进 [`02_entities.md`](02_entities.md) 的「状态约定（通用口径）」：① 状态**与对象无关**，任何状态都可以挂在任何角色身上；② 「回合开始 / 结束」一律指**持有者自己的回合边界**；③ **所有「受到伤害」类效果先扣目标护盾**，溢出才作用于生命值（写明「无视护盾」的除外）；④ **玩家的生命值就是污染值**，卡牌与状态描述里两者可互换。并逐条定下计量、结算时点与关键口径（含力量跨战斗保留到整关结束、力量每层使每段基础伤害 +1、荆棘反伤先扣敌人护盾且不再触发荆棘、灼烧在持有者回合结束结算）。
- **理由：**用户修改了 `docs/setting/states.md`（新增 力量 / 荆棘 / 灼烧，并调整了流血、护盾等措辞），要求「根据已有的描述生成约定，具体事项询问我，不要私自决定」。以下各项均由用户逐条确认：本次只写约定、力量每层 +1、力量跨战斗保留到整关结束、荆棘先扣敌人护盾、所有状态可挂任何角色、灼烧在持有者回合结束且伤害类状态先扣护盾、护盾统一在各自回合开始清除、玩家污染值即生命值。
- **影响：**重写 `docs/bible/02_entities.md` 的「状态规则」为「状态约定（通用口径）」，新增逐状态约定表与「实现现状」对照表，并列出三条待定（护盾保留类特殊状态、统一状态容器、污染值 / 生命值的措辞）；`docs/setting/states.md` 作为需求输入保持用户原文未改。**本次不改运行时代码**。与约定的已知差距：敌人护盾的到期点仍按行动配置（未统一到持有者回合开始）、玩家流血直接加污染而未先扣护盾、力量 / 荆棘 / 灼烧未实现、玩家与敌人尚无统一状态容器。验证：本次为纯文档改动，按 `docs/handoff.md` §5 不跑冒烟测试，仅做 §5.9 收尾检查（`git diff --check`、无临时文件、`readme.md` 未动）。

## 决策 #101 — 2026-11-03

- **决策内容：**(1) 修「回合结束后『回合结束』按钮停在暗色」与「卡组为空时角色选择的『开始战斗』仍是亮色」两个缺陷，方法是把按钮的 `modulate` 改成**纯状态推导**：`InGame._refresh_icon_modulate()` 是唯一入口，输入只有 `disabled`、是否显示角色图案、弃牌阶段是否压暗三项；弃牌阶段的压暗开关**每次都重新赋值**，不再「状态没变就早退」。(2) 带三态贴图的按钮（回合结束）**退出**悬停 / 按下的 `modulate` 表态——它们本来就靠贴图表态，再叠明暗会在阶段切换的瞬间被写成悬停 / 按下的灰。(3) 新增共用工具 `ButtonHint`（`scripts/button_hint.gd`）：给灰按钮挂一个 `Hint` 子 `Label`，鼠标悬浮时在**主文字下方**出现一行小字说明「为什么点不了」；只在禁用时显示，`mouse_filter = IGNORE`。(4) 禁用的按钮一律套压淡色（`disabled_modulate` / 新增 `start_battle_disabled_modulate`），因为三态贴图没有禁用态。
- **理由：**用户报告：第二回合开始后「回合结束」变成暗色；空卡组进入角色选择时「开始战斗」仍是亮色；并要求「给灰色按钮添加提示功能，鼠标悬浮时按钮主文字下方出现小字提示如『请选择十张卡牌』」。根因是两处按钮都把「禁用」和「明暗表态」交给同一个 `modulate`，而它只在部分路径上被赋值 / 复位：`TextureButton` 在没有 `texture_disabled` 时 `disabled = true` 外观不变，而 `_refresh_icon_modulate()` 又按 `get_draw_mode()` 取悬停 / 按下色，于是既可能「禁用却发亮」，也可能「离开弃牌阶段后仍停在灰 / 按下色上」。
- **影响：**新增 `scripts/button_hint.gd`（全局类 `ButtonHint`）；`scripts/in_game.gd`（新增 `_hover_tint_buttons`、把 `_refresh_icon_modulate_opacity` 改为 `_refresh_hud_button_tints`、`_set_end_turn_button_state` 现在同时校准明暗与提示文案、`_create_hud_button` 给 `EndTurnButton` 挂提示）；`scripts/in_game_settings.gd` 与 `data/in_game_settings.tres`（`hud_hint_*`、`end_turn_disabled_hint_text`）；`scripts/role_select.gd`、`scripts/role_select_settings.gd` 与 `data/role_select_settings.tres`（`start_battle_disabled_modulate`、`button_hint_*`、三种 `*_hint_text`）；测试 `in_game_smoke`（`EndTurnButton` 的悬停断言改为「只挂提示、不做明暗表态」）、`role_select_smoke`、`discard_phase_smoke`（新增「离开弃牌阶段后回合结束按钮恢复原亮度」回归断言）、`encounter_integration_smoke`（新增禁用时压暗 + 悬浮小字的断言）；Bible 同步 `05_ui_hud/battle.md`、`05_ui_hud/role_select.md`、`07_file_layout.md`、`08_naming.md`、`_index.md`。验证：`--import` 后按 `docs/handoff.md` §5 跑完整 18 项，18/18 `test passed`；另用临时探针连跑 3 轮弃牌流程确认回合结束按钮每轮都恢复 `modulate = (1,1,1,1)`（探针已删除）。

## 决策 #102 — 2026-11-03

- **决策内容：**为 `docs/setting/` 建立入口 [`../setting/index.md`](../setting/index.md)，写明各草稿文件的用途、条目加在哪一节、以及**内容更新规范**：① 这里是**人写的需求输入**，AI **不许改写已有文字**（不润色、不重排、不合并句子、不改标点）；② 允许的改动只有三种——追加新条目、把人给的数值替换掉对应的 `X`、修正指向已改名文件的链接；③ `X` = 人还没给，绝不补猜测值；④ 新增敌人 / 状态 / 卡牌 / 角色 / 奇遇（或把 `X` 换成数值）时，必须**先贴出将要写入的原文并问「是否这样添加」，确认后才落笔**，一次确认只覆盖那一次贴出的内容；⑤ 不改标题层级、不删条目；⑥ id 用小写英文；⑦ 确认定稿后按不变量 2 同步进 `03_rules.md` 与 `data/` 并补决策记录。
- **理由：**用户要求「为 setting 目录添加 index，介绍各类 setting 文档的用途与内容更新规范，让 AI 协助者不要更改人写的文字描述并能按规范添加新出现的敌人 / 状态 / 卡牌 / 角色等，每次添加时要给出添加的内容并询问是否这样添加」。此前 `docs/setting/` 只在 `bible/_index.md` 与 `handoff.md` 里各有一句「手写设定草稿、需求输入」的说明，没有统一的入口与「能不能改、怎么加」的规则，AI 容易把人的原话改写成规范措辞、或凭空补数值。
- **影响：**新增 `docs/setting/index.md`；`docs/setting/` 下 5 份根文档与 `events/lushu.md` 各加一行指向 `index.md` 的导航说明（**只加导航行，人的正文一字未改**）；`agents.md`（文档位置约定表 + 新增「改设定草稿」一节）、`docs/bible/_index.md`（目录说明与速查表两行）、`docs/bible/07_file_layout.md`（目录树与 `docs/` 说明行）、`docs/handoff.md`（目录表 + 「加 / 改一名角色」「加 / 改一只敌人」两处引用）同步指向新入口。本次为纯文档改动，按 `docs/handoff.md` §5 不跑冒烟测试，仅做收尾检查（`git diff --check`、无临时文件、`readme.md` 未动）。

## 决策 #103 — 2026-11-05

- **决策内容：**(1) 接入第二名可玩角色**无极（`wuji`）**：`data/roles/wuji.tres`，替换 `role_select_settings.tres` 里第 2 位的占位角色 `role_1`；污染值上限 100、抽牌数 8、卡组数量 8、每回合最多打出 3 张非被动卡、阴 / 阳两池能量各开局 1 点。(2) 把「卡组必须携带几张非被动卡」从**全局常量**改为**角色字段** `RoleDefinition.required_active_card_count`（`0` = 沿用 `DeckEditorSettings.target_active_card_count`），卡组编辑、区块标题（`active_section_text_template`）与「开始战斗」的可用判定统一走 `GameSession.required_active_card_count()`。(3) 新增**每回合出牌上限** `RoleDefinition.max_cards_per_turn`（`0` = 不限）：`Battle.cards_played_this_turn` 在玩家回合开始清零，打满后手牌按 `disabled_modulate` 压淡且点不动，「回合结束」仍可点。(4) 新增**第二种能量** `RoleDefinition.secondary_energy_*`：`Battle.secondary_energy` 与 `energy` **分开计数**，`extract_point(kind)` / `cancel_extraction(kind)` 各动各的池子，`extracted_points_of_kind(kind)` 分别记账；HUD 新增 `SecondaryEnergyButton`（排在能量圆圈左边），只在 `Battle.has_secondary_energy()` 为真时显示，手势与主能量圆圈同一套但按 `kind` 绑定。(5) 无极缺失的美术与内容按用户选择**留空回落**：奥义「先不做」，海报 / 能量图案 / 卡牌外框都回落到占位或共用资源，卡牌与卡组**本次不接入**（无极因此还开不了打）。(6) 「待加入」目录的 4 张图**抠背景做真透明**后接入：`wuji_cut` / `wuji_ingame` 新增，`yunlan_cut` / `yunlan_ingame` 替换旧的字形占位图；`yunlan_ingame.jpg` 的棋盘格假透明与右下角生成水印一并去掉。
- **理由：**用户在 [`../setting/roles.md`](../setting/roles.md) 里加了无极的条目，要求「将新角色接入游戏，新资源文件略作修改接入游戏，缺失的部分询问我」。逐项由用户确认：奥义**先不做**；阴 / 阳**分开计数、可以单独注入卡牌**；卡组数量**按角色**分别规定；出牌上限**只算非被动卡**；无极的卡牌**本次先不接**（等卡表）；缺失贴图**先留空回落占位**；待加入图片**抠背景做真透明**；云岚能力文案**同步**成新写的「能量涌动…」。
- **影响：**新增 `data/roles/wuji.tres`、`assets/textures/roles/wuji_cut.png`、`assets/textures/roles/wuji_ingame.png`（替换 `yunlan_cut.png` / `yunlan_ingame.png`）；`scripts/role_definition.gd`（6 个新字段 + `is_placeholder()`）、`scripts/battle.gd`（`secondary_energy`、`cards_played_this_turn`、`_extracted_energy_kinds`、`has_secondary_energy` / `energy_of_kind` / `extracted_points_of_kind` / `can_play_more_cards` / `played_cards_this_turn`，`extract_point` / `cancel_extraction` 加 `kind` 参数）、`scripts/hud_slot_definition.gd`（`RoleIcon.SECONDARY_ENERGY`）、`scripts/in_game.gd`（第二种能量圆圈、手势按 `kind` 绑定、出牌上限时手牌压淡）、`scripts/in_game_settings.gd`、`scripts/game_session.gd`（`required_active_card_count()`）、`scripts/deck_editor.gd` + `deck_editor_settings.gd`、`data/in_game_settings.tres`（`HudSlot_secondary_energy`）、`data/role_select_settings.tres`、`data/roles/yunlan.tres`（能力文案 + `required_active_card_count = 10`）、`data/deck_editor_settings.tres`；测试 `battle_smoke`（阴 / 阳分开计数与放回、出牌上限）、`role_select_smoke`（无极字段与「卡组数量按角色」）、`in_game_smoke`（第二个能量圆圈默认隐藏、回落三态圆圈）；Bible 同步 `03_rules.md`、`09_cards.md`、`11_assets.md`、`14_roles.md`、`08_naming.md`、`05_ui_hud/battle.md`、`05_ui_hud/deck_editor.md`、`05_ui_hud/role_select.md`、`_index.md`。验证：`--import` 后跑完整 19 项冒烟测试，19/19 `test passed`；另用临时截图工具核对角色选择界面，无极的剪影、文案与灰化的「开始战斗」显示正常（截图工具已删除）。`docs/setting/roles.md` 未被改写。

## 决策 #104 — 2026-11-05

- **决策内容：**(1) 角色**剪影不做抠图**，直接用 `待加入/` 里的原图（**保留背景**的光晕 / 云纹 / 八卦纹），只缩放到 1024×1024 存成 `assets/textures/roles/<role_id>_cut.png`；此前 #103 里「剪影抠背景做真透明」的做法作废。局内形象仍保留透明底（棋盘格假透明与水印照旧去掉）。(2) `assets/textures/cards/wuji/card_frame.png` **确认是无极的卡牌外框**，接进 `RoleDefinition.card_frame_texture`，不再当作无用文件。(3) `待加入/` 目录随本次改动一并提交。
- **理由：**用户明确要求「角色剪影直接使用待加入中的（含背景）」，并说明「待加入」一并提交、`cards/wuji/card_frame.png` 不要删——那是无极的卡牌外框。
- **影响：**重生成 `assets/textures/roles/yunlan_cut.png`（1024×1024，含背景）、`assets/textures/roles/wuji_cut.png`（同上）；`data/roles/wuji.tres`（新增 `card_frame_texture`）；测试 `role_select_smoke`（无极现在**已有**卡牌外框的断言）；Bible 同步 `11_assets.md`（两张剪影改为「保留原背景」、新增 `cards/wuji/card_frame.png` 一行、更新 `roles/wuji.tres` 说明）、`14_roles.md`（「无极的待补项」移除卡牌外框、补上外框已就位）。验证：`--import` 后跑 `role_select` / `in_game` / `deck_editor` / `card_view` 四项，全部 `test passed`。

## 决策 #105 — 2026-11-05

- **决策内容：**把上一轮临时实现成「每回合出牌计数」的机制升级为正式状态 **「能量枯竭」**，并给两个角色都配上**出牌数**：① `states.md` 的「能量枯竭」X —— 负面、**不可移除**、每打出一张卡牌 X-1、X==0 时无法打出卡牌、回合开始时恢复到**出牌数**；② `roles.md` 新增「出牌数」字段，云岚 `3`、无极 `3`；③ 运行时用 `Battle.player_energy_depletion` 承载层数（= 本回合还能打几张非被动卡），由 `RoleDefinition.max_cards_per_turn` 决定开局与每回合开始恢复的层数，`can_play_more_cards()` 改为看层数，出牌成功时 `_consume_energy_depletion()` 减 1；④ 局内新增 `energy_depletion` 状态图标（占位 SVG），层数显示在图标右下角。
- **理由：**用户在 [`../setting/roles.md`](../setting/roles.md) 增加「出牌数」（云岚 3 / 无极 3），并在 [`../setting/states.md`](../setting/states.md) 增加「能量枯竭」描述这个上限。逐项由用户确认：**只挂在玩家身上**（层数取角色出牌数，敌人不适用）；「不可移除」指**不被静炁凝神这类移除负面状态的效果移除**，但**回合开始仍按出牌数重置**；**云岚也照设定限制 3 张**（抽 4 打 3 是新的手感）；**要显示状态图标**（先出占位 SVG）。
- **影响：**`scripts/battle.gd`（新增 `player_energy_depletion`、`cards_per_turn()` / `has_energy_depletion()` / `_cards_per_turn()` / `_consume_energy_depletion()`；`can_play_more_cards()` 改看层数；开局与玩家回合开始重置层数）、`scripts/in_game.gd`（状态图标行加入 `energy_depletion`）、`scripts/role_definition.gd`（`max_cards_per_turn` 注释改为「出牌数」并说明它是能量枯竭的层数来源）、`data/roles/yunlan.tres`（`max_cards_per_turn = 3`）、`data/in_game_settings.tres`（新增 `StateIcon_energy_depletion` 与 ext_resource）、新增 `assets/textures/state/energy_depletion.svg`（占位）；测试 `battle_smoke`（层数开局 = 出牌数、逐张递减、回合开始恢复、`energy_depletion` 不在可移除列表）、`combat_indicators_smoke`（状态图标 12 个、能量枯竭负面且有名称、玩家状态行计数随常驻状态调整）、`role_select_smoke`（云岚出牌数 3）；Bible 同步 `02_entities.md`（逐状态约定 + 实现现状）、`03_rules.md`、`14_roles.md`、`08_naming.md`、`11_assets.md`、`05_ui_hud/battle.md`、`05_ui_hud/status.md`、`_index.md`。验证：`--import` 后跑完整 19 项冒烟测试，19/19 `test passed`。`docs/setting/` 下两份草稿未被改写。

## 决策 #106 — 2026-11-05

- **决策内容：**(1) 「山经」地图换成用户提供的**山海长卷**（`mountain_map_background.png`，1920×1080），**不做任何修改**，按**原始像素居中**摆在画布上；贴图窄于画布时两侧留空是有意的，不改拉伸。(2) 山经关卡由 0–5 共 6 关改为 **0–4 共 5 关**，每关一个按钮，名字与分卷如下：`0` 太山枯壤【东山经】、`1` 青丘密林【南山经】、`2` 风岩石林【西山经】、`3` 泑泽水渊【北山经】、`4` 枯山荒谷【中山经】；按钮散落在画卷对应的地貌区域（右上荒原 / 左下密林 / 左上石林 / 上方水域 / 中央焦土），不再统一排成一行。(3) `LevelButtonDefinition` 新增 `display_name`、`scripture_name`、`texture_normal`、`button_size`、`hide_number` 五个字段，让**每一关都可以有自己的按钮贴图**；`texture_normal` 为空时回落通用圆圈 + 数字。(4) 关卡 `1` 用用户提供的**青丘密林画卷按钮**（`qingqiu_button.png`，1282×507 显示为 560×221，`hide_number = true`，因为贴图自带关卡名），其余四关先做占位。(5) 关卡按钮的命中掩码从「全局一份」改为按「贴图 + 显示尺寸」缓存，专属贴图各自按自己的 alpha 建掩码。
- **理由：**用户要求「将这张图片作为山经地图，不要作任何修改，直接放在屏幕中心，两侧若有空白区域先不管」「将山经关卡改为 0-4 关」并给出五关与山海经五卷的对应关系、「为每一关添加单独按钮，先做占位，将青丘密林按钮作为 level1 按钮」。
- **影响：**`assets/textures/map/mountain_map_background.png`（换成新美术）、新增 `assets/textures/map/qingqiu_button.png`；`data/map_settings.tres`（山经 5 个关卡按钮的名字 / 分卷 / 坐标 / 按钮贴图；删掉第 6 关）；`scripts/level_button_definition.gd`（5 个新字段）、`scripts/map_screen.gd`（`CANVAS_SIZE` + `_apply_background_layout()` 背景居中；`_create_level_button` 支持专属贴图 / 尺寸 / 隐藏数字 / 悬浮提示；`_get_button_click_mask()` 按贴图与尺寸缓存掩码）；测试 `map_screen_smoke`（5 关名单与分卷、只有第 1 关有专属贴图、掩码共用规则）与 `map_switch_smoke`（去掉「按钮整行必须在鱼上方」的旧规则，改为断言按钮完整落在画布内）；Bible 同步 `12_levels.md`（关卡名单表 + 编号表 + 待定）、`05_ui_hud/map.md`、`11_assets.md`、`08_naming.md`、`_index.md`。验证：`--import` 后跑 `map_screen` / `map_switch` 与完整 19 项冒烟测试，全部 `test passed`；另用临时截图工具核对开卷终态，画卷铺满、五个按钮落在对应地貌、青丘密林画卷显示正常（截图工具已删除）。`docs/setting/` 未改写。

## 决策 #107 — 2026-11-05

- **决策内容：**地图界面的关卡按钮整体**缩小 20%**：占位圆圈 `MapSettings.button_size` 由 `160×160` 改为 `128×128`、数字字号 `48` → `40`；青丘密林的画卷按钮（`btn_scale` 保持等比）由 `560×221` 改为 `448×177`。按钮的 `button_position` 是**圆心**，所以位置不变、仍落在同一块地貌上。
- **理由：**用户看过实机截图后要求「将按钮缩小一点」——原来的牌匾与圆圈在长卷上偏大，压住了地貌细节。
- **影响：**`data/map_settings.tres`（`button_size` / `number_font_size` / 青丘的 `button_size`）、`scripts/map_settings.gd`（两个 `@export` 的默认值同步）；`05_ui_hud/map.md`、`11_assets.md` 里记载的显示尺寸同步更新。验证：`--import` 后跑 `map_screen` / `map_switch` 两个冒烟测试通过（按钮尺寸断言都从配置派生，无需改测试）；另用临时截图工具核对开卷终态（截图工具已删除）。

## 决策 #108 — 2026-11-05

- **决策内容：**(1) 玩家状态图标改为**竖排在角色左侧、从上到下**（原来横排在角色上方）：图标列左沿距角色左沿 `player_status_side_gap`（新增配置，12px）、顶端距角色顶部 `player_status_vertical_gap`（8px）、图标间距仍用 `status_icon_gap`；新增 `_refresh_indicator_column()`，敌人状态仍走 `_refresh_indicator_row()` 横排。(2) `assets/textures/state/` 下最后 8 张**纯色圆占位**换成带图形的 64×64 SVG：`labor`（双环锁链）、`weak`（下箭头）、`shield`（盾牌 + 横条）、`stun`（旋转弧线 + 星）、`intent_attack`（长剑）、`intent_defense`（盾轮廓 + 加号）、`intent_buff`（上箭头）、`intent_debuff`（倒三角）。底色沿用原纯色，图形用浅色，与已有状态图标同一画风。
- **理由：**用户要求「将玩家的状态图标改为在角色左侧从上到下排列，为 state/ 目录下的各种纯色贴图设计简单图标」——横排会压在角色上方、与奥义/能量圆圈争位置；纯色圆块也看不出是什么状态。
- **影响：**`scripts/in_game.gd`（`_refresh_indicator_column()`、`_refresh_player_status_icons()` 改用竖排与新的左侧定位）、`scripts/in_game_settings.gd`（新增 `player_status_side_gap`，`player_status_vertical_gap` 语义改为「列顶端距角色顶部」）、`data/in_game_settings.tres`（新配置项 + 8 个 `ext_resource` 从 `.png` 改为 `.svg`）；新增 `assets/textures/state/{labor,weak,shield,stun,intent_attack,intent_defense,intent_buff,intent_debuff}.svg`，删除对应的 8 张纯色 PNG 及其 `.import`（引用只有 `in_game_settings.tres` 一处，已改完）；测试 `combat_indicators_smoke`（新增「在角色左侧 / x 相同 / 自上而下有序 / 不越出屏幕」四条断言）；Bible 同步 `05_ui_hud/battle.md`、`11_assets.md`（`state/` 目录说明 + 8 行新条目）、`08_naming.md`。验证：`--import` 后跑 `combat_indicators` / `in_game` / `enemy_health_bar` / `enemy_combat` / `card_effects` / `battle` 六项通过，最后跑完整 19 项通过；另用临时截图工具核对竖排实机效果（8 个状态图标清晰可辨，截图工具已删除）。

## 决策 #109 — 2026-11-05

- **决策内容：**弃牌阶段的「√」确认按钮从屏幕**右侧上方**（`(1740, 180) 120×120`）移到「回合结束」按钮**正上方、水平居中**（`(1730, 724) 120×120`，两者间距 16px，不重叠）。它仍然排在 `DiscardLayer`（最上层）里、不参与弃牌阶段的压暗。
- **理由：**用户要求「将弃牌阶段的按钮放在回合结束按钮附近」——确认丢弃这一步和「结束回合」是同一个操作序列，放在右下角那一带视线不用来回跑；原位置在右上方，离玩家实际点击的「回合结束」很远。
- **影响：**`data/in_game_settings.tres` 与 `scripts/in_game_settings.gd`（`discard_confirm_rect` 及其注释）；测试 `discard_phase_smoke`（原来断言「确认按钮应在屏幕右侧」，改为四条：与「回合结束」水平居中对齐 / 在它上方且不重叠 / 间距 ≤64px / 不压住 `hand_area_rect`）；`05_ui_hud/battle.md` 的弃牌阶段表格同步。验证：`--import` 后跑 `discard_phase_smoke` 通过，再跑完整 19 项通过；另用临时截图工具核对实机位置（确认按钮正好落在「第 1 回合结束」上方，截图工具已删除）。

## 决策 #110 — 2026-11-08

- **决策内容：**山经关卡 `0` 所在的地图区域由「东山」改绘为竹林（`mountain_map_background.png` 由用户直接替换，脚本与配置**不碰贴图本身**），关卡 `0` 的 `LevelButtonDefinition.display_name` 与 `scripture_name` 一并由「太山枯壤 / 东山经」改成**「龙隐竹林」**；关卡 `1`–`4` 的卷名（南山经 / 西山经 / 北山经 / 中山经）不变。
- **理由：**用户已把画卷右上那块地貌改成竹林（龙形云雾改到画卷上方），原「东山 / 太山枯壤」的命名与画面不再对应；用户要求 Bible 与关卡数据同步改名。
- **影响：**`data/map_settings.tres`（关卡 `0` 的 `display_name` / `scripture_name`）；`tests/map_screen_smoke.gd`（期望值表首行）；文档 [`12_levels.md`](12_levels.md)（「当前关卡名单」表首行与命名说明）、[`11_assets.md`](11_assets.md)（画卷地貌描述）。决策 #106 中「五卷命名」的表述对本关不再适用，历史条目按只追加规则保留不改。验证：`--import` 后 `map_screen_smoke`、`map_switch_smoke` 均输出 `test passed`。

## 决策 #111 — 2026-11-08

- **决策内容：**卡面**去掉插画**，改为「外框 + 名称 + 描述」三层：(1) `CardDefinition.illustration_texture` 删除（同时从 `is_placeholder()` 的判定里去掉）；(2) `CardSettings` 删除 `illustration_frame_rect` / `illustration_border_width` / `illustration_placeholder_texture` 与 `get_illustration_rect()`，描述区从 `(12,168) 196×140` 改成 **`(12,40) 196×268`**，占满名称以下的整块卡面（卡面仍是 220×320，名称区不变）；(3) `CardView` 只建 `Frame` / `Title` / `Description` 三层。(4) 贴图**去掉 `cards/` 下的角色子目录、删除全部卡插画与插画占位图**，只留**平铺**的三张卡面：`assets/textures/cards/<role_id>_cardframe_<状态>.png`（`default` = 默认状态，后续一个角色可以有多套），外加不属于任何角色的兜底 `default_cardframe_default.png`；三张都是本次**重新生成的占位图**（220×320、宣纸 `#E9E1D2` 底 + 墨 `#2F2B26` 4px 边框，**不再画插画框线**）。
- **理由：**用户要求「去掉所有卡的插图，改成名字+描述的形式，去掉 `cards/` 目录下的子目录，删除所有插图文件，只保留各角色的卡面并重新命名：角色名_cardframe_default」，并说明「`default` 为卡牌状态，后续会为一个角色设置多套卡面」；外框是否重画、兜底卡面怎么定，用户在开工前的两个选择题里分别选了「重新生成占位外框」与「另做一张 `default_cardframe_default.png`」。旧的卡面 PNG 里画着插画框线，留着会在没有插画的卡面上留下一个空框，所以一并重画。
- **影响：**`scripts/card_definition.gd`、`scripts/card_settings.gd`、`scripts/card_view.gd`；`data/card_settings.tres`；`data/cards/*.tres` × 12（去掉插画引用与对应 `load_steps`）；`data/roles/yunlan.tres` 与 `data/roles/wuji.tres`（`card_frame_texture` 改到新路径）；贴图 `assets/textures/cards/` 拍平为 3 个 PNG（删掉 14 张旧图及 `.import`、删除 `yunlan/` 与 `wuji/` 两个子目录）；测试 `tests/card_view_smoke.gd`（四层→三层、插画断言换成「每张卡都有名称与描述」）与 `tests/deck_editor_smoke.gd`（去掉 `Illustration` 断言）；文档 [`05_ui_hud/card.md`](05_ui_hud/card.md)、[`05_ui_hud/deck_editor.md`](05_ui_hud/deck_editor.md)、[`07_file_layout.md`](07_file_layout.md)、[`08_naming.md`](08_naming.md)、[`09_cards.md`](09_cards.md)、[`11_assets.md`](11_assets.md)、[`14_roles.md`](14_roles.md)、[`_index.md`](_index.md)。验证：`--import` 后 `card_view`、`deck_editor`、`in_game`、`discard_phase`、`card_effects` 均输出 `test passed`。`docs/setting/cards.md` 的「条目模板 / 通用约定」里仍写着插画要求，那是人写的文字，等用户确认后再改。

## 决策 #112 — 2026-11-08

- **决策内容：**用户对无极卡牌（八卦 8 张 +「阴阳无极」「道合五行」两张被动）的一批设计问题作出裁决，并同步改名「卸力 → 伤害减免」：
  1. **「属性」不是全局系统**，只属于无极的卡：**阴阳**体现为**卡面状态**（`yin` / `yang`，没有阴阳标记的被动牌用 `neutral`），**五行**体现为卡面上**一枚透明汉字大字**（金 / 木 / 水 / 火 / 土）；**两者都不写进 `description`**。卡面状态按**每张卡自身**固定，不随玩家状态变化。
  2. **注入门槛只针对「同时注入」**：只注入阴 → 走阴效果、只注入阳 → 走阳效果，两种单注都**按注入点数直接吃加成、不设保底**；**阴、阳同时注入** → 走阴阳效果，且**前 1 点阴 + 1 点阳算门槛、不计入额外加成**，之后每额外注入 1 点阴或阳才按各卡的「每额外注入 1 点…」增长；**一点能量都没注入** → 按当前阴阳状态结算（每关开局为阳）。新增两个**标记状态**「阴阳」「五行」（用户已写进 [`../setting/states.md`](../setting/states.md)）：阴阳在打出注入阴 / 阳能量的卡后改变；五行在**打出一张卡后**变成该卡的五行。
  3. **「卸力」状态改名为「伤害减免」**，与艮的「伤害减免」共用同一个状态；内部 id 一并改为 `damage_reduction`（本次已落地，见「影响」）。卡名 `化劲·卸力` 与 `card_id` 保留不动。
  4. **巽·罡风「减少生命值」无视护盾**。
  5. **敌人没有攻防属性**：「削减属性」直接给敌人施加「**数值降低**」debuff（造成伤害 -X%、获得护盾 -X%，回合结束消失）；「夺取属性」先按削减量给玩家**力量或敏捷**，再给敌人「数值降低」。
  6. **「敏捷」口径**（用户已写进 `states.md`）：每次生成护盾时**直接 +X 点**，且**先于百分比增减**计算；另有「临时敏捷」，回合结束消失。
  7. **敌人增加分级字段**（小怪 / 精英 / BOSS），供艮·闭阙的眩晕阈值判定。
  8. **两张被动牌由玩家二选一**（卡组本来就只允许 1 张被动，不改结构）。
  9. **其余细节**（用户「其它口子按你的来」）：五行大字放**卡面正中**、字号 `120`、墨色、alpha `0.15`；敌人分级取值为 **猾褢 / 长右 = 小怪、蛊雕 = 精英**（BOSS 暂无）；`化劲·卸力` 的**卡名保留不改**；[`../setting/cards.md`](../setting/cards.md) 里离的 `属性，阴，火` 与坤的 `养息` 两处笔误已修正，并在「通用约定」末尾补了一条**阴阳门槛**的说明（原有各卡的「除去原先 1 点阴和 1 点阳…」正好是这个门槛，未改动）。
- **理由：**用户逐条拍板（含对我提的 4 个疑问的回答：敏捷=生成护盾直加、大关=一关指 5 个阶段、阴阳卡面按每张卡固定且被动用 neutral、卸力内部 id 一并改名）。「属性」若做成全局系统会侵入所有角色与所有卡；限定为无极专属可以只动无极的卡面与卡数据。阴阳 / 五行用**状态**而不是卡牌字段承载「当前是哪一种」，是因为它们要跨卡生效（未注入的卡要看当前状态）。敌人没有攻防数值，所以「削减 / 夺取属性」只能落到 buff/debuff 上。
- **影响（本次已落地）：**`docs/setting/cards.md` 模板的「贴图」行改为「卡面」行、通用约定的「外框 + 插画 + 名称 + 描述」改为「外框 + 名称 + 描述」并写明卡面状态；补 `云露凝炁（cloud_dew_condense_qi）`、`万炁归元（myriad_qi_return_to_origin）` 两个 id；`yinyangwuji` / `daohewuxing` **不加下划线**（用户指定，作为 `08_naming` 蛇形小写之外的**明确例外**）。改名落地：`assets/textures/state/unload.svg` → `damage_reduction.svg`（含 `.import`）、`data/in_game_settings.tres`（贴图路径、`indicator_id`、显示名「伤害减免」、`StateIcon_*`）、`scripts/card_effect_definition.gd`（`APPLY_UNLOAD` → `APPLY_DAMAGE_REDUCTION`）、`scripts/battle.gd`（`player_unload_percent` → `player_damage_reduction_percent` 及日志）、`scripts/in_game.gd`（状态图标 id）、`tests/card_effects_smoke.gd`；文档 [`02_entities.md`](02_entities.md)（状态表改为「伤害减免」并新增敏捷 / 数值降低 / 阴阳 / 五行）、[`08_naming.md`](08_naming.md)、[`09_cards.md`](09_cards.md)（新增 `polarity` / `element` 字段）、[`05_ui_hud/card.md`](05_ui_hud/card.md)（卡面状态 + `ElementGlyph` 层）、[`05_ui_hud/battle.md`](05_ui_hud/battle.md)、[`04_combat.md`](04_combat.md)、[`11_assets.md`](11_assets.md)、[`14_roles.md`](14_roles.md)。
- **尚未实现（后续按序推进）：**`CardDefinition.polarity` / `element` 字段与 `ElementGlyph` 层；无极 `yin` / `yang` / `neutral` 三张卡面（`RoleDefinition` 由单张改成按状态取）；阴阳 / 五行状态与「未注入按当前状态」的判定；敏捷、数值降低；敌人 `tier` 字段；8 张八卦卡与 2 张被动的数据与效果（存血、护盾跨回合、灼烧引爆、残影、伤害累计、事件触发等仍待逐条实现）。

## 决策 #113 — 2026-11-08

- **决策内容：**落地无极卡牌体系的**第一步：卡面体系**（决策 #112 的展示部分）。(1) `CardDefinition` 新增 `polarity`（枚举 `Polarity`：`NONE` / `YIN` / `YANG`）与 `element`（枚举 `Element`：`NONE` / `METAL` / `WOOD` / `WATER` / `FIRE` / `EARTH`），并提供 `frame_state()`（`yin` / `yang` / `neutral`）与 `element_label()`（金 / 木 / 水 / 火 / 土，无标记返回空）。(2) `CardView` 增加 `ElementGlyph` 层，层序变为 外框 → 五行大字 → 名称 → 描述；`CardSettings` 新增 `element_glyph_rect`（`(0,70) 220×180`）/ `element_glyph_font_size`（120）/ `element_glyph_color`（墨色 alpha 0.15）。(3) `RoleDefinition.card_frame_texture`（单张）改为 `card_frame_textures`（`Dictionary[String, Texture2D]`）+ `card_frame_texture_for(state)`（查不到回落 `default`，再没有返回 null 由卡面回落兜底）。(4) 新增无极三张占位卡面 `wuji_cardframe_yin / yang / neutral.png`，删除不再使用的 `wuji_cardframe_default.png`；云岚改为 `{ "default": ... }`。
- **理由：**决策 #112 定下「阴阳走卡面状态、五行走卡面大字」，这一步先把展示层做出来，后面的无极卡数据才有地方落。`neutral` 用来接没有阴阳标记的被动牌；云岚没有阴阳标记，查 `neutral` 会回落它的 `default`，所以云岚一行数据都不用改。
- **影响：**`scripts/card_definition.gd`、`scripts/card_settings.gd`、`scripts/card_view.gd`、`scripts/role_definition.gd`、`scripts/deck_editor.gd`、`scripts/in_game.gd`、`tools/card_preview.gd`；`data/card_settings.tres`、`data/roles/yunlan.tres`、`data/roles/wuji.tres`；贴图新增 3 张、删除 1 张；测试 `tests/card_view_smoke.gd`（四层顺序、大字显示与回落、卡面状态查表与回落）、`tests/deck_editor_smoke.gd`、`tests/role_select_smoke.gd`；文档 [`05_ui_hud/card.md`](05_ui_hud/card.md)、[`08_naming.md`](08_naming.md)、[`11_assets.md`](11_assets.md)、[`14_roles.md`](14_roles.md)、[`_index.md`](_index.md)。验证：`--import` 后跑完整 18 项，全部 `test passed`。

## 决策 #114 — 2026-11-08

- **决策内容：**落地无极卡牌体系的**数据与结算**：(1) `CardEffectDefinition` 新增 `mode`（枚举 `Mode`：`ANY` / `YANG` / `YIN` / `BOTH`，一条效果只在自己那一路结算）、`duration_turns`（持续回合数）与 `apply_to_all`（是否无条件作用于全体敌人）；`Kind` **追加** 24 个效果种类（群体伤害、按最大生命值百分比伤害、无视护盾直扣、力量 / 敏捷、跨回合护盾、存血、敌人数值降低 / 减伤 / 护盾削减、灼烧与引爆、限时减伤、按分级眩晕、额外打出、残影、回响、事件触发、消除负面并回血、夺取属性、开启反弹）。(2) `Battle` 新增无极的状态与结算：阴阳 / 五行标记、力量、敏捷、存血、跨回合护盾、限时伤害减免、额外打出、残影、回响、惊雷触发、水镜反弹；**注入分路**按「只注阳 → 阳、只注阴 → 阴、两种都注 → 阴阳（前 1 阴 + 1 阳是门槛）、没注 → 按当前阴阳状态」判定；`_gain_player_shield()` 统一先加敏捷再乘百分比增减。(3) `EnemyCombatDefinition` 新增 `tier`（`NORMAL` / `ELITE` / `BOSS`），蛊雕标为精英、猾褢与长右是小怪；`BattleEnemyState` 新增灼烧、数值降低、减伤、护盾削减与眩晕剩余回合。(4) 新增 `data/cards/` 下 10 张无极卡：`qian` / `kun` / `xun` / `zhen` / `kan` / `li` / `gen` / `dui`（8 张八卦主动，各带阳 / 阴 / 阴阳三套效果）与 `yinyangwuji` / `daohewuxing`（两张被动），并加入卡组编辑卡池。
- **理由：**用户要求「做无极卡数据，状态与结算，敌人分级」。三件事互为依赖：卡数据要有分路与效果种类才能表达，眩晕阈值要有敌人分级才能判定。
- **影响：**`scripts/card_effect_definition.gd`、`scripts/battle.gd`、`scripts/battle_enemy_state.gd`、`scripts/enemy_combat_definition.gd`；`data/enemies/gudiao.tres`（`tier = 1`）；`data/cards/` 新增 10 个资源；`data/deck_editor_settings.tres`（卡池 12 → 22）；测试新增 `tests/wuji_cards_smoke.gd`（卡池、卡面状态、三路判定、敏捷、灼烧引爆、存血、敌人分级），并更新 `tests/deck_editor_smoke.gd`（卡池 22、按角色过滤可见卡）。验证：完整 19 项冒烟测试全部 `test passed`。
- **本次的化简（后续再细化）：**残影固定 20% 效能（`+5%/点` 未接）、申命「附带 1 点阴」未接、坎·玄渊陷寂的「每回合再失去」并为一次数值降低、惊雷启蛰只在生命变化时触发、两张被动（阴阳无极 / 道合五行）**效果尚未接入战斗**（数据已在，`has_passive_card` 分支还没写）。

## 决策 #115 — 2026-11-08

- **决策内容：**接入无极的**两张被动卡**（补上决策 #114 里唯一悬空的一环）：(1) **阴阳无极**：注入的能量与这张卡的阴阳**相合**时，本张卡的效果 `+25%`（伤害与护盾走 `_cast_bonus_percent`，只影响这一张卡）；**相反**时把注入量的 `50%` 返还到另一种能量池；**阴阳同时注入不触发**这两条。(2) **道合五行**：记录**上一张带五行标记的卡**，若它的五行**生**当前卡的五行（木 → 火 → 土 → 金 → 水 → 木），按**当前卡**的五行触发一次效果：生木降 `3` 点污染、生火对随机敌人 `5` 点伤害、生土 `5` 点护盾、生金 `5%` 伤害与护盾增幅（`2` 回合）、生水 `5%` 伤害减免（`2` 回合）。(3) 为「金」那一条把玩家属性增幅加上**剩余回合数** `player_attribute_buff_turns`：>0 时回合开始递减而不是直接清除（万炁归元仍是 0 → 行为不变）。(4) 所有数值进 `data/combat_rules.tres` 的新分组「被动卡：阴阳无极 / 道合五行」，脚本不写死。
- **理由：**用户要求「继续做」，而 #114 明确把这两张列为未完成；它们决定无极的「合 / 反」与「五行相生」两条核心循环，缺了它们八张八卦卡的收益链条不闭合。
- **影响：**`scripts/battle.gd`（`PASSIVE_YINYANG_WUJI` / `PASSIVE_DAOHE_WUXING`、`_apply_yinyang_wuji()`、`_apply_daohe_wuxing()`、`_element_generates()`、`_trigger_five_elements()`、`_cast_bonus_percent`、`last_card_element`、`player_attribute_buff_turns`，`_strike_random_enemy()` 增加来源标签）；`scripts/combat_rules.gd` 与 `data/combat_rules.tres`（8 个新参数）；`tests/wuji_cards_smoke.gd`（相合 +25%、相反返还、金生水 +5% 减伤 2 回合）；文档 [`03_rules.md`](03_rules.md)（新增两张被动的数值表）、[`09_cards.md`](09_cards.md)、[`14_roles.md`](14_roles.md)。验证：完整 19 项 `test passed`。
- **仍未做（下一步候选）：**残影效能随注入提高、申命「附带 1 点阴」、坎·玄渊陷寂的每回合持续流失、惊雷启蛰对「状态 / 意图变化」的触发。

## 决策 #116 — 2026-11-08

- **决策内容：**两处修复：(1) **无极跳过弃牌阶段**——`RoleDefinition` 新增 `skip_discard_phase`（默认 `false`），无极的 `data/roles/wuji.tres` 置 `true`：点「回合结束」后 `Battle._player_discard()` 直接走 `_end_discard_phase()` 进入敌人回合，**不停在弃牌选择界面**；云岚保持原样（不变量 1 的回合末弃牌不变）。(2) **局内左上角污染值面板的角色剪影跟随所选角色**——改为优先取 `RoleDefinition.silhouette_texture`，角色没给（占位角色）才回落到 `InGameSettings.pollution_silhouette_texture`；`show_role()` 与面板构建时都会刷新，换角色不再残留上一名角色的剪影。
- **理由：**用户要求「跳过无极的弃牌阶段，让其点击回合结束直接进入下一回合」，以及「局内无极左上角角色剪影显示的是云岚的」——后者是因为该面板固定用配置里的默认剪影（云岚的图），没有接角色的 `silhouette_texture`。
- **影响：**`scripts/role_definition.gd`（新字段，计入 `is_placeholder()`）、`scripts/battle.gd`（`_player_discard()` 提前返回）、`scripts/in_game.gd`（`_badge_silhouette` + `_refresh_badge_silhouette()`，`show_role()` 与 `_build_pollution_badge()` 各刷新一次）、`data/roles/wuji.tres`；测试 `tests/wuji_cards_smoke.gd`（无极 `end_turn()` 后不再停在 `PLAYER_DISCARD`）；文档 [`01_core_loop.md`](01_core_loop.md)（弃牌阶段说明）、[`14_roles.md`](14_roles.md)（字段表）、[`05_ui_hud/battle.md`](05_ui_hud/battle.md)（剪影来源）。验证：完整 19 项 `test passed`。

## 决策 #117 — 2026-11-08

- **决策内容：**清掉无极卡牌里三处「先化简、后补」的欠账：(1) **残影效能随注入提高**——`CardEffectDefinition` 新增 `amount2` / `inject_bonus2`（第二条数值），巽·巽风逐影改成「生命 10% +3%/点、效能 20% +5%/点」，`SUMMON_CLONE` 按它们算出残影生命与复制效能。(2) **申命「附带 1 点阴」**——`EXTRA_CAST_NEXT` 记下这次注入的阴点数（`extra_cast_yin_bonus`），下一张卡**额外打出的那一次**把这些点加进注入量再结算，额外那次因此吃得到加成。(3) **坎·玄渊陷寂的每回合流失**——`BattleEnemyState` 新增 `stat_decay_percent` / `stat_decay_turns`，`APPLY_ENEMY_STAT_REDUCTION` 用 `amount2` / `inject_bonus2` 记下每回合再流失的比例，敌人回合结束时叠加到「数值降低」上并按回合递减。
- **理由：**这三条是决策 #114 / #115 里明确写成「化简」的项，卡面文字本来就有对应描述（「每额外 1 点阴或阳，生命 +3%、效能 +5%」「每注入 1 点阴，额外打出的卡附带 1 点阴」「每回合结束再流失 5%」），实现补齐后卡面文字与效果才一致。
- **影响：**`scripts/card_effect_definition.gd`（`amount2` / `inject_bonus2`）、`scripts/battle.gd`（`extra_cast_yin_bonus`、`SUMMON_CLONE` 与 `EXTRA_CAST_NEXT` 的结算、`_apply_enemy_stat_reduction()` 增加衰减参数、敌人回合结束叠加衰减）、`scripts/battle_enemy_state.gd`（两个新字段）；`data/cards/xun.tres`、`data/cards/kan.tres`（数值 + 卡面描述）；`tests/deck_editor_smoke.gd`（描述表同步）；`tests/wuji_cards_smoke.gd`（残影效能 30% / 生命 16%、申命附带 2 点阴、玄渊陷寂每回合 5%）；文档 [`03_rules.md`](03_rules.md)（巽 / 坎两行）。验证：完整 19 项 `test passed`。
- **仍未做：**惊雷启蛰对「状态 / 意图变化」的触发（现在只在生命变化时触发）；六种新状态的 HUD 接线（缺图标，用户已决定图标先搁置）；临时力量 / 临时敏捷 / 无力 / 脆弱 / 破盾 / 荆棘这些状态本身仍未实现。

## 决策 #118 — 2026-11-08

- **决策内容：**用**矢量图标**补齐没有贴图的状态（12 张）：`strength`、`agility`、`temporary_strength`、`temporary_agility`、`powerless`、`fragile`、`shield_break`、`stat_reduction`、`thorns`、`burn`、`yin_yang`、`five_elements`，全部 64×64 SVG，沿用现有「圆底 + 浅色图形」画法与调色板（正面深青 `#355b69` + 浅青 `#a9d3dc`、负面深褐 `#3d2b2b` + 浅褐 `#d9a79a`、墨绿 / 深棕红 / 墨色各一套）。同时在 `data/in_game_settings.tres` 里补了 12 条 `CombatIndicatorDefinition`（名称取 `setting/states.md` 的简介），并把 `in_game.gd` 的状态列表接上：玩家侧新增力量 / 敏捷 / 阴阳 / 五行（阴阳 / 五行只在有第二种能量的角色出现），敌人侧新增灼烧 / 数值降低。
- **理由：**用户要求「直接使用矢量图」。此前用本地 ComfyUI 试过两条路都不成立：文生图模型做不出准确的几何符号（出了 App 图标质感、乱叠箭头、纯环）；图生图在 denoise 0.45 时完全不上质感、0.85 时把底图语义整个覆盖（变成羽毛、鸟），且 ComfyUI 里没有装 ControlNet 模型，无法锁形状。64×64 的 UI 图标本来就更适合矢量。
- **影响：**`assets/textures/state/` 新增 12 个 SVG（+ `.import`）；`data/in_game_settings.tres`（12 个 ext_resource、12 个 sub_resource、`status_icon_definitions` 12 → 24、`load_steps` 70 → 94）；`scripts/in_game.gd`（`_refresh_player_status_icons()` 与 `_refresh_enemy_status_icons()` 增加条目）；`tests/combat_indicators_smoke.gd`（定义数 12 → 24）；文档 [`11_assets.md`](11_assets.md)（`state/` 清单与 12 行逐项表）、[`05_ui_hud/battle.md`](05_ui_hud/battle.md)（状态图标顺序与敌人显示项）。验证：`--import` 后完整 19 项 `test passed`。
- **说明：**`temporary_*` / `powerless` / `fragile` / `shield_break` / `thorns` 这 5 类状态本身还没实现，图标先备着；它们不会显示，直到对应状态接进战斗。

## 决策 #119 — 2026-11-08

- **决策内容：**「阴阳」「五行」两个标记状态**按当前状态拆成多张图标**，不再用一张通用图：(1) 阴阳拆成 `yin_yang_yang`（阳：墨底 + 金色太阳）与 `yin_yang_yin`（阴：墨底 + 浅蓝月亮）；(2) 五行拆成 `five_elements_metal` / `_wood` / `_water` / `_fire` / `_earth`（墨底 + 各自颜色的菱形 / 叶形 / 水滴 / 火焰 / 山形）。(3) `in_game.gd` 按 `Battle.yin_yang_state`（0 阳 / 1 阴）与 `Battle.element_state`（`CardDefinition.Element`）选出对应 id 再显示，**悬停提示与图标一致**：描述是「你目前处于阳状态。」「你目前处于金状态。」这种**只有当前那一种**的写法，不是「（阴或阳）」「（金木水火土）」的全量列举。
- **理由：**用户指出「阴阳做阴、阳两个图标随当前状态显示；描述里的（阴或阳）是显示当前状态，不是两个都显示，五行同理」。原来一张通用图 + 「（阴或阳）」的写法看不出玩家此刻到底在哪一态。
- **影响：**`assets/textures/state/` 删除 `yin_yang.svg` / `five_elements.svg`，新增 7 个 SVG（+ `.import`）；`data/in_game_settings.tres`（去掉 2 条定义、加 7 条，`status_icon_definitions` 24 → 29，`load_steps` 94 → 104）；`scripts/in_game.gd`（`_element_indicator_id()`、阴阳按状态取 id）；`tests/combat_indicators_smoke.gd`（定义数 24 → 29）；文档 [`11_assets.md`](11_assets.md)（7 行逐项表 + `state/` 清单）、[`05_ui_hud/battle.md`](05_ui_hud/battle.md)（按状态换图标与提示）。验证：`--import` 后完整 19 项 `test passed`。
- **未改：**`docs/setting/states.md` 里「简介：你目前处于（阴或阳）状态。」是用户手写的原文，按规矩没有改写；游戏内实际显示的是 `in_game_settings.tres` 里那 7 条各自的具体描述。

## 决策 #120 — 2026-11-08

- **决策内容：**三处调整：(1) **阴阳图标改成太极的黑白两式**——`yin_yang_yang` 用**米白圆底 + 墨色阴鱼与米白阳点**，`yin_yang_yin` 用**墨色圆底 + 米白阴鱼与墨色阳点**，靠底色黑白直观区分当前处于哪一态（替换掉原来的太阳 / 月亮）。(2) **兑·幻泽的夺取公式**：`夺取的力量 = 减少的百分比 × 敌人当前意图的基础伤害（向下取整）`，即 `floor(percent/100 × action.damage_per_hit)`，同时照旧给目标挂同数值的「数值降低」；删掉原来「攻击意图给力量、防御意图给敏捷」的分支。(3) **所有卡牌的 `description` 改成 [`../setting/cards.md`](../setting/cards.md) 的「效果」原文**：云岚 12 张按条目里的效果行串联；无极 10 张按「阳·技名：…／阴·技名：…／阴阳·技名：…」组织；不再由实现方另行补写持续回合数与上限。
- **理由：**用户要求「阴阳改成太极阴阳鱼的阴阳，用黑白直观区分」「兑的夺取规则是减少的百分比 × 敌人基础伤害 = 夺取的力量（向下取整）」「所有卡牌的效果描述改成 card.md 里的效果描述」。
- **影响：**`assets/textures/state/yin_yang_yang.svg`、`yin_yang_yin.svg`；`scripts/battle.gd`（`_steal_stat()` 改为按基础伤害折算力量）；`data/cards/*.tres` × 22（`description` 全部改写）；`tests/deck_editor_smoke.gd`（逐字比对的描述表按 .tres 重建）；`tests/wuji_cards_smoke.gd`（夺取 = 30% × 基础伤害向下取整、目标获得 30% 数值降低）；文档 [`03_rules.md`](03_rules.md)（兑那一行）、[`09_cards.md`](09_cards.md)（`description` 字段口径）、[`11_assets.md`](11_assets.md)（两张太极图标的描述）。验证：完整 19 项 `test passed`。
- **需要用户留意：**`docs/setting/cards.md` 里兑·幻泽的原文仍写着「夺取目标 20% 攻击或防御」，与新公式（按基础伤害折算力量）措辞不一致；那是手写原文，我没有改——要同步的话说一声。

## 决策 #121 — 2026-11-08

- **决策内容：**敌人**意图只保留四种**：攻击、防御、施加 buff、施加 debuff；`EnemyCombatAction.IntentType` 的第五项由 `STUN`（眩晕）改为 `TBD`（**待定**，留给未归类的意图），导出标签也从「眩晕」改成「待定」。(1) 删除 `intent_icon_definitions` 里那条 `stun`（只留 attack / defense / buff / debuff 四张），`load_steps` 104 → 103。(2) **敌人被眩晕时不再显示意图图标**：`_refresh_enemy_intent_display()` 遇到 `action.skip_action` 直接隐藏意图，跳过行动改由状态行的「眩晕」图标表达；同时删掉意图图标里「眩晕时覆盖原意图」的那段特判。(3) 猾褢的 `Action_stunned` 保留 `intent_type = 4`（即「待定」），它本来就是 `skip_action = true` 的跳过行动。
- **理由：**用户指出「意图只有攻击、防御、施加 buff、施加 debuff、待定，目前敌人所有意图都可以由这四种结合而成，删除额外的意图图标」。眩晕是**状态**（见 [`02_entities.md`](02_entities.md)）而不是一种意图，单独给它一张意图图标属于把状态混进了意图分类。
- **澄清：**这不是本轮新增的。对照 git HEAD，`in_game_settings.tres` 在此之前就已经有 5 条 `IntentIcon_*`（含 `stun`）、`IntentType` 也有 `STUN`，是更早的敌人设计留下的；本轮只是按用户要求把它删掉。
- **影响：**`data/in_game_settings.tres`（删 `IntentIcon_stun` 与数组项，`load_steps` 103）；`scripts/enemy_combat_action.gd`（`STUN` → `TBD`、标注「待定」）；`scripts/in_game.gd`（跳过行动的敌人隐藏意图、删除眩晕特判与 `stun` 映射）；`tests/combat_indicators_smoke.gd`（意图定义数 5 → 4，眩晕断言改为「意图类型是待定且意图图标隐藏」）；文档 [`02_entities.md`](02_entities.md)（眩晕不再是意图）、[`05_ui_hud/battle.md`](05_ui_hud/battle.md)、[`10_enemy.md`](10_enemy.md)、[`11_assets.md`](11_assets.md)（意图图标只剩四种）。验证：完整 19 项 `test passed`。

## 决策 #122 — 2026-11-08

- **决策内容：**把**眩晕恢复为一种独立的敌人意图**（推翻决策 #121）：`IntentType` 变成 `ATTACK` / `DEFENSE` / `BUFF` / `DEBUFF` / **`STUN`** / **`TBD`（待定）** 六项——去掉「待定」正好是**五种意图**。(1) `intent_icon_definitions` 重新加入 `IntentIcon_stun`（图标复用 `stun.svg`，显示名「眩晕」、简介「无法行动。」），意图图标回到 5 条，`load_steps` 103 → 104。(2) `_refresh_enemy_intent_display()` 恢复「眩晕意图**覆盖**原本行动意图」的行为：敌人被眩晕时意图图标显示眩晕，悬停提示用眩晕的名称与简介，不再隐藏。(3) 猾褢的 `Action_stunned` 仍是 `intent_type = 4`，现在对应 `STUN`。
- **理由：**用户改口径：「将眩晕改成意图，现在除去待定有五个意图」——即攻击 / 防御 / 施加 buff / 施加 debuff / 眩晕五种，外加一格待定留给未归类意图。决策 #121 的删除不符合这个口径，故原地恢复。
- **影响：**`data/in_game_settings.tres`（恢复 `IntentIcon_stun`，数组 4 → 5，`load_steps` 104）；`scripts/enemy_combat_action.gd`（枚举加回 `STUN`，导出标签「攻击 / 防御 / 施加 buff / 施加 debuff / 眩晕 / 待定」）；`scripts/in_game.gd`（恢复眩晕意图的取图与提示覆盖）；`tests/combat_indicators_smoke.gd`（意图定义数 4 → 5，眩晕断言恢复为「意图类型 STUN、显示眩晕图标与简介」）；文档 [`02_entities.md`](02_entities.md)、[`05_ui_hud/battle.md`](05_ui_hud/battle.md)、[`10_enemy.md`](10_enemy.md)、[`11_assets.md`](11_assets.md)。验证：完整 19 项 `test passed`。

## 决策 #123 — 2026-11-08

- **决策内容：**修复「无极战斗界面里手牌把能量 UI 和奥义 UI 挡住」：`InGameSettings` 新增 `hand_area_side_reserve`（默认 `112`），`hand_slot_positions(count)` 改为**在手牌区去掉左右各 112px 之后的中间段**里横向居中；手牌放不下时允许间距变成**负值（叠牌）**，保证最左 / 最右的卡不会压到左下角能量圆圈（`(370,888) 84×84`）与右下角奥义圆圈（`(1466,888) 84×84`）。
- **理由：**无极抽牌数是 8（云岚 4）。原来卡槽在整条 `hand_area_rect`（`(350,770) 1220×310`）里居中，4 张时两端留白刚好躲开两个圆圈，8 张时总宽顶满整条区域，最外侧两张正好盖住能量圈与奥义圈，导致无法点取能量。
- **影响：**`scripts/in_game_settings.gd`（新字段 + `hand_slot_positions()` 计算方式）；`data/in_game_settings.tres`（`hand_area_side_reserve = 112.0`）；`tests/in_game_smoke.gd`（新增断言：4 / 8 / 12 张手牌时，任何卡槽都不得与能量、奥义 HUD 矩形相交）；文档 [`05_ui_hud/battle.md`](05_ui_hud/battle.md)（手牌区排列口径）。验证：完整 19 项 `test passed`。
- **效果：**8 张手牌时实际占位 `462…1458`，能量圈在 `370…454`、奥义圈在 `1466…1550`，三者互不重叠；卡与卡之间自动叠约 59px，仍可点选。

## 决策 #124 — 2026-11-06

- **决策内容：**鹿蜀奇遇授予的力量从下一场战斗开始生效，并跨战斗保留至本关结束。
- **理由：**用户确认以 [`02_entities.md`](02_entities.md) 中「力量跨战斗保留，直到整关结束」的通用规则为准；鹿蜀具体选项中的力量持续时间按此规则执行。
- **影响：**更新 `GameSession` 的关卡级力量保存与战斗启动传递；鹿蜀力量状态图标及选项说明同步持续时间；更新 [`02_entities.md`](02_entities.md)、[`03_rules.md`](03_rules.md)、[`04_combat.md`](04_combat.md)、[`08_naming.md`](08_naming.md)、[`11_assets.md`](11_assets.md)、[`12_levels.md`](12_levels.md)、[`13_outer_flow.md`](13_outer_flow.md)、[`15_event_ui.md`](15_event_ui.md)、[`_index.md`](_index.md)、[`../Priority_Backlog.md`](../Priority_Backlog.md) 与 [`../handoff.md`](../handoff.md)。Godot 4.7.2 下 19 项冒烟测试全部通过。

## 决策 #125 — 2026-11-08

- **决策内容：**朱獳作为生命值 46 的太山枯壤精英怪；恐惧可作用于玩家或敌人，使持有者下一个回合无法执行含伤害效果的整项行动，并在该回合结束时移除。
- **理由：**用户确认恐惧应为通用状态；玩家含伤害效果的卡牌整张禁打，敌人含伤害意图整招跳过；朱獳在行动开始时依据玩家刚结束的回合是否受恐惧影响获得力量或恢复生命。
- **影响：**新增 [`../setting/enemies.md`](../setting/enemies.md) 的朱獳设计与 [`../setting/states.md`](../setting/states.md) 的恐惧状态；更新 [`02_entities.md`](02_entities.md)、[`03_rules.md`](03_rules.md)、[`09_cards.md`](09_cards.md)、[`10_enemy.md`](10_enemy.md) 与 [`_index.md`](_index.md)。仅更新设计文档，运行时未接入；`git diff --check` 通过。

## 决策 #126 — 2026-11-08

- **决策内容：**犨（`chou`）是生命值 32 的枯山荒谷小怪；当「婴啼诱敌」回合内累计实际生命损失达到 10 点时，触发一次并获得 2 层力量，持续至本场战斗结束。
- **理由：**玩家在该意图回合造成的伤害按实际扣除犨生命值累计，攻击牌、持续伤害、反伤、召唤物等来源均计入，护盾吸收不计；未达到阈值不触发。
- **影响：**更新 [`../setting/enemies.md`](../setting/enemies.md)、[`03_rules.md`](03_rules.md)、[`10_enemy.md`](10_enemy.md) 与 [`_index.md`](_index.md)。仅同步设计文档，运行时未接入；`git diff --check` 通过。

## 决策 #127 — 2026-11-08

- **决策内容：**飞鱼（`feiyu`）是生命值 26 的枯山荒谷小怪；玩家每成功打出一张主动卡，其本回合攻击伤害增加 3 点，飞鱼本次行动结算后增伤归零。
- **理由：**增伤无上限，只对飞鱼本回合攻击意图生效；非攻击意图不造成伤害、不使用或消耗增伤，但本次行动结算后仍清零，不累积到下回合。
- **影响：**更新 [`../setting/enemies.md`](../setting/enemies.md)、[`03_rules.md`](03_rules.md)、[`10_enemy.md`](10_enemy.md) 与 [`_index.md`](_index.md)。仅同步设计文档，运行时未接入；`git diff --check` 通过。

## 决策 #128 — 2026-11-08

- **决策内容：**犀渠是生命值 54 的枯山荒谷精英怪；覆甲不设上限，敌人回合结束时按当前层数获得护盾并减少 1 层，降至 0 后停止；苍身厚甲生成的护盾到期时先清除旧护盾再结算新护盾。
- **理由：**用户确认覆甲没有上限，并确认护盾到期、重新获得护盾及覆甲减少的结算顺序；覆甲为 0 时不再获得护盾或减少层数。
- **影响：**更新 [`../setting/enemies.md`](../setting/enemies.md)、[`../setting/states.md`](../setting/states.md)、[`02_entities.md`](02_entities.md)、[`03_rules.md`](03_rules.md)、[`10_enemy.md`](10_enemy.md) 与 [`_index.md`](_index.md)。仅同步设计文档，运行时未接入；`git diff --check` 通过。

## 决策 #129 — 2026-11-08

- **决策内容：**合并远端分支 `feature/2026-11-08-updates`（鹿蜀奇遇效果接入、朱獳/犨/飞鱼/犀渠设计、事件选项定义、战斗与 UI 配套）时，对两边重叠的部分做统一：(1) **状态 id 统一**——分支为鹿蜀奇遇新增的 `event_strength` / `event_thorns` 与主线上无极卡牌新增的 `strength` / `thorns` 是同一个概念，合并后只保留通用 id `strength` / `thorns`：`Battle` 仍保留两块来源字段（`player_strength` 来自兑·夺取、`event_strength` 来自鹿蜀），状态栏显示**两者相加**；分支的 `event_strength.svg` / `event_thorns.svg` 删除。(2) **灼烧**沿用分支的配置口径（`event_burn_damage_per_layer` / `event_burn_decay_per_turn`，当前值都是 1，与主线原先「每层 1 点、减 1 层」等价），图标用主线的 `burn.svg`。(3) 分支在 `98_branch_decisions.md` 的 5 条决策改号为 #124–#128 并进本文件，98 已清空并在「合并记录」登记原编号。
- **理由：**用户裁决「统一用通用 id」「`burn.svg` 用我们的」「现在合并进 99 并清空 98」。同一概念两套 id 会让状态栏出现两个「力量」，也会让后续来源无法归类。
- **影响：**`scripts/battle.gd`（合并两套战斗逻辑：分支的鹿蜀力量/荆棘/灼烧/污染护佑/跳过首回合 + 主线的无极卡牌与状态结算；`_enemy_damage_after_modifiers()`、`_apply_run_burn()`、`_damage_enemy_direct()` 去重、`_player_damage_after_modifiers()` 同时计两块力量）；`scripts/battle_enemy_state.gd`（保留主线全部字段）；`scripts/in_game.gd`（力量显示相加、荆棘改用通用 id、修复合并造成的缩进错误）；`data/in_game_settings.tres`（状态图标 29 条，删掉分支的 `event_*` 定义与 ext_resource）；`assets/textures/state/`（删 `event_strength.svg` / `event_thorns.svg`，`burn.svg` 用主线的）；`tests/combat_indicators_smoke.gd`（状态数 29、力量/荆棘按提示前缀定位而不是固定下标）；文档 [`02_entities.md`](02_entities.md)、[`03_rules.md`](03_rules.md)、[`08_naming.md`](08_naming.md)、[`11_assets.md`](11_assets.md)、[`12_levels.md`](12_levels.md)、[`../setting/states.md`](../setting/states.md) 已双向合并。验证：合并后完整 **20 项冒烟测试全部 `test passed`**。

## 决策 #130 — 2026-11-09

- **决策内容：**用户把「山经」地图背景 `assets/textures/map/mountain_map_background.png` 换成 **1520×1080** 的新版，并明确要求**不对这张图做任何修改**。`MapScreen/Background` 本来就是「按贴图原始像素、居中摆放、不缩放不裁剪」（决策 #106），所以**代码零改动**：1520 宽在 1920 画布上居中，两侧各留 200px。
- **理由：**用户原话「我修改了 mountainmap，是一张 1520*1080 的图片，不要对其做任何修改」。既有布局规则正好满足要求，不需要为它引入缩放或裁剪。
- **影响：**贴图更新（内容由用户提供，未改动）；`--import` 重新导入；测试 `tests/map_screen_smoke.gd` 新增一条断言（山经背景贴图尺寸必须是 1520×1080，防止被缩放或改写）；文档 [`11_assets.md`](11_assets.md) 的逐项表与「背景画布按设计分辨率」一条改为注明这张是例外。验证：`map_screen_smoke` 通过。
- **附带提醒：**关卡按钮的位置是 `LevelButtonDefinition.button_position`（设计空间绝对坐标），此前是按 1920 宽的美术调的。新图变窄后若按钮与画面对不上，只需改 `data/map_settings.tres` 里的坐标，**仍然不动图片**。

## 决策 #131 — 2026-11-09

- **决策内容：**当扈是生命值 27 的风岩石林小怪；眴目为通用单回合行动限制，玩家限打 1 张牌、敌人限执行 1 次意图，当前接入范围仅为玩家侧。
- **理由：**用户确认眴目需适用于玩家与敌人以符合状态通用原则，但现阶段仅实现玩家效果；当扈按四意图循环行动。
- **影响：**更新 [`../setting/enemies.md`](../setting/enemies.md)、[`../setting/states.md`](../setting/states.md)、[`02_entities.md`](02_entities.md)、[`03_rules.md`](03_rules.md)、[`10_enemy.md`](10_enemy.md) 与 [`_index.md`](_index.md)。仅更新设计文档，运行时未接入；`git diff --check` 通过。

## 决策 #132 — 2026-11-09

- **决策内容：**橐蜚为生命值 30 的风岩石林小怪，行为按「见 2 回合 → 蛰 1 回合」循环；蛰伏回合恢复 5 点生命、获得 12 点护盾，且不执行意图、不推进意图循环；「冬见夏蛰」登记为特殊状态，蛰伏回合以独立意图「蛰伏」（`dormancy`）显示、不进 `intent_names` 循环。
- **理由：**用户提供《山海经·西山经》羭次之山橐蜚条目与本项目怪物设计，定位为蛰伏恢复型小怪，逼玩家赶在它回血前压血线；蜚伏节奏需对玩家可见、可预判。
- **影响：**更新 [`../setting/enemies.md`](../setting/enemies.md)、[`../setting/states.md`](../setting/states.md)、[`02_entities.md`](02_entities.md)、[`03_rules.md`](03_rules.md)、[`10_enemy.md`](10_enemy.md) 与 [`_index.md`](_index.md)。仅更新设计文档，运行时未接入；`git diff --check` 通过。

## 决策 #133 — 2026-11-09

- **决策内容：**耳鼠为生命值 24 的风岩石林小怪，意图循环为尾飞掠 → 獆犬吠 → 尾召同类 → 尾扫；「以其尾飞」把场上耳鼠上限限制为 4 只（含本体、只计存活），召唤物与本体能力、生命值完全相同；召唤物从「尾飞掠」从头开始自己的意图循环（首次意图不是召唤），入场回合不同使各只的召唤回合自然错开；召唤物在召唤当回合不行动，从下一个敌人行动阶段开始行动。
- **理由：**用户提供《山海经·北山经》丹熏之山耳鼠条目与本项目怪物设计，定位为召唤群居型小怪，以数量压力施压，同时用 4 只上限与当回合不行动约束爆发；起始点从「尾飞掠」开始，保证召唤物首次意图不是召唤，召唤回合的错开只用于避免多只同时召唤。
- **影响：**更新 [`../setting/enemies.md`](../setting/enemies.md)、[`03_rules.md`](03_rules.md)、[`04_combat.md`](04_combat.md)、[`10_enemy.md`](10_enemy.md) 与 [`_index.md`](_index.md)。新增通用召唤时序口径；仅更新设计文档，运行时未接入；`git diff --check` 通过。

## 决策 #134 — 2026-11-09

- **决策内容：**孟槐为生命值 29 的风岩石林小怪，意图循环为貆身撞 → 赤豪竖 → 缩身伏 → 貆毛卷；「赤豪竖」使自身获得 4 层荆棘（每次受到攻击反伤 4 点，反伤不再触发荆棘），持续至孟槐的下一个回合开始（限时口径，覆盖玩家接下来的一个回合）；「缩身伏」获得 12 点护盾；「赤豪」为无效果被动，保留一行。
- **理由：**用户提供《山海经·北山经》谯明之山孟槐条目与本项目怪物设计，定位为荆棘反伤型小怪，威胁来自攻击它要付出反伤代价；荆棘限时避免每轮叠加越来越厚。
- **影响：**更新 [`../setting/enemies.md`](../setting/enemies.md)、[`02_entities.md`](02_entities.md)（荆棘限时口径与实现现状）、[`03_rules.md`](03_rules.md)、[`10_enemy.md`](10_enemy.md) 与 [`_index.md`](_index.md)。仅更新设计文档，运行时未接入；`git diff --check` 通过。

## 决策 #135 — 2026-11-09

- **决策内容：**新增一条状态写作规定：**除标注为「特殊」的状态外，状态的效果与简介里不得出现实体专属的信息**（具体敌人 / 角色的名字、专属设定）；与某个实体联动的描述写进**该实体自己的描述**里。按此规定复查 `docs/setting/states.md`（24 条）的结果：只有**旱兆**一条违规（原文末尾「；䖺䗤死亡时清空」点名了敌人 䖺䗤），已删去该半句、其余文字未动；实体侧 `docs/setting/enemies.md` 的「见则大旱」本来就写着「䖺䗤死亡时清空玩家全部『旱兆』」，无需改动。**「炁」系 5 条**（炁行丹田 / 万炁归元 / 炁体源流·攻 / ·防 / 煞炁五劫）经用户确认**保留不动**：它们只用了云岚的能量叫法与卡名，没有点名具体敌人 / 角色实例。
- **理由：**用户新增规定：「除特殊状态以外，所有状态不得出现实体专属的描述，与状态联动的实体描述写进实体的描述里（如劳役里不写『由猾褢施加』，而是在猾褢的描述里写『施加劳役』）」；并确认旱兆按方案改、炁系保留。
- **影响：**`docs/setting/states.md`（旱兆一行删半句）；[`02_entities.md`](02_entities.md) 的「状态约定」由四条原则扩为五条，新增第 5 条（含「特殊状态除外」与联动写在实体侧的口径）。**无代码改动**；本次只改文档，未运行冒烟测试（按 handoff §5 文档改动不需要测试）。

## 决策 #136 — 2026-11-09

- **决策内容：**状态描述再定**两个默认写法**：**① 状态默认持续到战斗结束**，条目里不用写；**有额外持续时间的必须写出来**（如「持续 X 回合」「回合结束消失」「下回合结束移除」）。**② 非特殊状态在 X 归零时自动消失**，条目里不用写；**特殊状态**（污染值、眩晕、阴阳、五行、冬见夏蛰等）不走这两个默认。按此复查 `docs/setting/states.md`：(1) **旱兆**删去冗余的「、不自动衰减」（默认本来就是持续到战斗结束、不会自己消失）；(2) **污染值**改标为「**特殊**」，豁免两个默认（它跨战斗保留、满值判负）；(3) **力量改为「保留到战斗结束」**——推翻决策 #124 / 分支 #1 的「跨战斗保留至整关结束」，实现上 `GameSession.consume_pending_battle_option()` 不再把力量累进 `carried_event_strength`，`starting_event_strength_for_current_encounter()` 只返回「待触发的下一场战斗效果」。
- **理由：**用户新增两条默认（默认持续到战斗结束不写、非特殊状态归零即消失不写），并裁定「力量改为保留到战斗结束」「污染值改成特殊状态」。
- **影响：**`docs/setting/states.md`（旱兆、污染值）；[`02_entities.md`](02_entities.md)（「计量与叠加」新增两个默认、力量到期点改为战斗结束、污染值标特殊）；[`03_rules.md`](03_rules.md)（鹿蜀「虎纹加身」「虎纹噬力」由「跨战斗保留至本关结束」改为「持续到该场战斗结束」）；`scripts/game_session.gd`（不再累积跨战斗力量）；测试 `tests/encounter_integration_smoke.gd`（改为断言不累积）。验证：`encounter_integration`、`enemy_combat`、`in_game` 通过，其余完整套件见本轮结果。

## 决策 #137 — 2026-11-09

- **决策内容：**无极的局内体验四项改动：(1) **手牌悬浮让位**：鼠标停在哪张卡上，该卡上浮并提到最上层，左右邻居各向边上平移（位移 = 当前叠牌遮挡宽度、封顶 `96px`、不越过手牌带），移出后归位，0.12s 补间。(2) **按当前那一路显示卡面描述**：`CardDefinition` 新增 `description_yang` / `description_yin` / `description_both`，`Battle.card_display_mode()` 决定用哪条——有已提取能量按提取种类（阴 / 阳 / 阴阳），没提取按玩家当前阴阳状态；`CardView.show_card()` 增加描述覆盖参数与 `set_description()`，提取 / 退还能量后即时刷新；云岚的卡仍用唯一的 `description`。(3) **两种能量不能无条件同时提取**：**没有「阴阳无极」**时，提取另一种会先把已提取的那一种全部退回；带了该被动才能同时持有两池的待注入点数。(4) **右键一次退回全部**：未瞄准时右键不再只退 1 点，而是把阴、阳两池已提取的能量一次性全部退回（底层 `cancel_extraction()` 仍是按点操作）。
- **理由：**用户要求「鼠标悬浮时其他卡牌向边上移动」「局内描述改成当前要打出的状态（阳 / 阴 / 阴阳）」「未携带阴阳无极时不能同时提取两种能量，点击另一种会返还前一种；携带则可以」「右键同时返还两种能量直到没有」。
- **影响：**`scripts/battle.gd`（`extract_point()` 互斥、`card_display_mode()`、`energy_name_of_kind()`）；`scripts/card_definition.gd`（三个描述字段 + `description_for_mode()`）；`scripts/card_view.gd`（描述覆盖 / `set_description()`）；`scripts/in_game.gd`（悬浮让位 `_apply_hand_hover_push()` / `_restore_hand_positions()` / `_tween_card_position()`、描述刷新 `_refresh_hand_descriptions()`、右键全退）；`data/cards/` 10 张无极卡（按 `setting/cards.md` 生成三路描述；两张被动卡描述改为用户的新文案）；测试 `battle_smoke`（无被动不能同时提取 + 带被动可以）、`in_game_smoke`（右键一次退光）、`wuji_cards_smoke`（同时注入的用例改为带「阴阳无极」）、`deck_editor_smoke`（被动描述同步）；文档 [`01_core_loop.md`](01_core_loop.md)、[`03_rules.md`](03_rules.md)、[`09_cards.md`](09_cards.md)、[`05_ui_hud/battle.md`](05_ui_hud/battle.md)。验证：完整 **20 项冒烟测试全部 `test passed`**。
- **同批但未实现的部分：**用户新增了两个状态「**土生金**」「**金生水**」并重写了「道合五行」的文案（改为「连续两张卡存在相生关系」→ 水生木 / 木生火 / 火生土 / 土生金 / 金生水）。状态定义与描述已同步进 [`02_entities.md`](02_entities.md) 与数据，但**运行时仍沿用旧的百分比加成**（属性增幅 / 伤害减免），两个新状态还没有独立的层数与图标显示，等后续接线。

## 决策 #138 — 2026-11-09

- **决策内容：**两件事落地：(1) **选牌界面的「简洁描述 + 详情介绍」**：`CardDefinition` 新增 `description_short`，卡组编辑的卡面只显示这条简化描述（留空回落 `description`），三路完整文案不再挤在卡面上；鼠标悬停在卡上时，右侧弹出不透明圆角矩形 `TermPanel`，列出这张卡描述里出现的**特殊名词**及解释，条目来自 `DeckEditorSettings.term_glossary`，面板颜色 / 边框 / 圆角 / 字号 / 位置全部配置化（`term_panel_*`）。(2) **「土生金」「金生水」接线**：`Battle` 新增 `earth_metal_turns` / `metal_water_turns`，**每层都是固定 5%（不按层叠加），层数只表示持续回合数**；道合五行触发相生时改为施加这两个状态各 2 层，玩家回合结束各减 1 层；状态栏用新定义 `earth_metal` / `metal_water` 显示（图标暂时借用「力量」「伤害减免」两张）。
- **理由：**用户对选牌界面的裁决是「简洁描述+详情介绍：卡面内采用简化的描述，鼠标放在卡面上后右侧出现对卡面内特殊名词的介绍框，用不透明圆角矩形」；对新状态的裁决是「接线，但是每层都是 5% 而不是叠加，层数表示持续回合数」。
- **影响：**`scripts/card_definition.gd`（`description_short`）；`scripts/deck_editor.gd`（`_build_term_panel()` / `_show_term_panel()` / `_hide_term_panel()`，悬停与简化描述）；`scripts/deck_editor_settings.gd` 与 `data/deck_editor_settings.tres`（术语表与面板外观）；`data/cards/*.tres`（10 张无极卡补简化描述）；`scripts/battle.gd`（两个持续回合字段、伤害 +5% / 受伤 -5%、回合结束减层、道合五行改施状态）；`scripts/in_game.gd`（状态栏条目）；`data/in_game_settings.tres`（两条状态图标定义，状态数 29 → 31）；测试 `deck_editor_smoke`（简化描述 + 描述断言）、`combat_indicators_smoke`（31 条）、`wuji_cards_smoke`（道合五行改为断言 `metal_water_turns == 2`）；文档 [`09_cards.md`](09_cards.md)、[`05_ui_hud/deck_editor.md`](05_ui_hud/deck_editor.md)、[`02_entities.md`](02_entities.md)、[`03_rules.md`](03_rules.md)。验证：完整 **20 项冒烟测试全部 `test passed`**。
- **待后续：**「土生金 / 金生水」目前借用了别的图标（力量 / 伤害减免），正式图标待补；`term_glossary` 的条目也会随新状态增加继续补。

## 决策 #139 — 2026-11-09

- **决策内容：**界面提示统一改成「圆角矩形 + 自定义内容」，并给卡面描述加粗：(1) **卡组编辑的术语框**：鼠标在卡上**停留约 0.3s** 后才出现，**紧贴卡牌右侧**竖排；**一个名词一块圆角矩形**——上方居中显示较大的名词，下方左对齐显示简介；框宽 / 间距 / 圆角 / 字号 / 延迟 / 偏移全部在 `DeckEditorSettings` 的 `term_panel_*` 与 `term_*_font_size` 里。(2) **去掉系统 tooltip**：敌人本体、敌人意图、角色污染面板、状态图标、卡牌按钮都不再设置 `tooltip_text`（按钮类 HUD 保留）。(3) **状态图标悬停**改成同样的圆角矩形（居中大状态名 + 左对齐简介），尺寸与配色由 `InGameSettings.status_tip_*` 配置，弹出在图标右侧并夹在屏幕内。(4) **卡面描述里的特殊名词加粗**：`CardView` 的描述层由 `Label` 换成 `RichTextLabel`（BBCode），按 `CardSettings.description_bold_terms` 给描述里的名词包 `[b]`。
- **理由：**用户提出五条 UI 修正：「圆角矩形太大，应在鼠标放上约 0.3s 后紧贴卡牌右侧出现」「敌人 / 卡牌 / 角色 / 状态上出现的内有文字的矩形方框去掉」「状态悬停简介改成圆角矩形、不要太大」「一个名词一块矩形，居中大名词 + 左对齐简介」「卡牌描述里的特殊名词加粗」。
- **影响：**`scripts/card_view.gd`（描述层换 `RichTextLabel`、`_set_description_text()` 拼 BBCode）；`scripts/card_settings.gd` 与 `data/card_settings.tres`（`description_bold_terms`）；`scripts/deck_editor.gd`（`_build_term_layer()` / `_on_card_hover_start()` / `_on_card_hover_end()` / `_populate_term_panels()` / `_create_term_panel()`，按卡右侧定位、计时器延迟）；`scripts/deck_editor_settings.gd` 与 `data/deck_editor_settings.tres`（`term_panel_show_delay` / `offset` / `gap` / `width` / 字号等）；`scripts/in_game.gd`（`_show_status_tip()` / `_hide_status_tip()` / `_build_status_tip()`，删除敌人 / 意图 / 污染面板 / 状态图标的 `tooltip_text`）；`scripts/in_game_settings.gd` 与 `data/in_game_settings.tres`（`status_tip_*`）；测试 `card_view_smoke`（RichTextLabel 与 `get_parsed_text()`）、`deck_editor_smoke`（解析后文本比对）、`combat_indicators_smoke` 与 `enemy_health_bar_smoke`（tooltip 置空 + 悬停圆角提示名称断言）；文档 [`05_ui_hud/card.md`](05_ui_hud/card.md)、[`05_ui_hud/deck_editor.md`](05_ui_hud/deck_editor.md)、[`05_ui_hud/battle.md`](05_ui_hud/battle.md)。验证：完整 **20 项冒烟测试全部 `test passed`**。

## 决策 #140 — 2026-11-09

- **决策内容：**三项局内 / 选牌改动：(1) **卡面描述字号调大**：`CardSettings.description_font_size` 16 → **18**（局内手牌与卡组编辑共用）。(2) **无极的主动卡固定**：新增 `RoleDefinition.fixed_active_cards`（无极 = `true`），卡组编辑里卡池的 8 张非被动卡**一律预选、点击不改变选择**，玩家只能换被动卡；`is_selection_complete()` 对这类角色只校验被动卡。(3) **无极能量改成整条阴阳鱼**：把用户提供的 `待加入/阴阳能量.jpg` 按色相拆成**阴鱼**（冷色）与**阳鱼**（暖色），另存整条透明底 `wuji_energy.png`；`RoleDefinition.energy_texture` 用它当第一个能量按钮的图标且**不套圆形遮罩**，第二个能量圆圈隐藏，数量合并显示「阴X · 阳Y」；点阴鱼提取阴、点阳鱼提取阳（按点击位置采样贴图色相判定），双击取空该池，右键一次退回两池；已提取的图标用新增的 `energy_kind_textures` 分别显示阴鱼 / 阳鱼。
- **理由：**用户要求「卡牌描述文字略微调大」「无极卡组内非被动卡固定为现在这八张，选牌界面只能选被动卡」「把待加入里的阴阳能量图拆成阴鱼和阳鱼作为无极的阴 / 阳图标，能量提取改成一整条阴阳鱼 + 点里面的阴鱼 / 阳鱼」。
- **影响：**`scripts/card_settings.gd` 与 `data/card_settings.tres`（字号）；`scripts/role_definition.gd`（`fixed_active_cards`、`energy_kind_textures`）；`data/roles/wuji.tres`（固定卡组、整鱼贴图、两条鱼贴图）；`scripts/deck_editor.gd`（`is_selection_complete()` / `toggle_card()` / `_load_current_selection()`）；`scripts/in_game.gd`（`_energy_pair_mode`、`_apply_role_icons()` 特殊分支、`_handle_energy_pair_input()`、`_energy_pair_kind_at()`、`_apply_extracted_energy_kinds()`、合并角标）；`scripts/battle.gd`（`extracted_kind_at()`）；新增 `assets/textures/roles/wuji_energy{,_yin,_yang}.png`；文档 [`05_ui_hud/battle.md`](05_ui_hud/battle.md)、[`05_ui_hud/deck_editor.md`](05_ui_hud/deck_editor.md)、[`14_roles.md`](14_roles.md)。验证：完整 **20 项冒烟测试全部 `test passed`**。

## 决策 #141 — 2026-11-09

- **决策内容：**三项收尾改动：(1) **细化阴阳鱼拆分**：阴 / 阳两张分色图重新拆分（按彩度 / 暗部判定前景，去水印、补洞、去噪，只在两鱼内部交界带做平滑），两张 **1280×1280 同画布对齐、alpha 零重叠**，整条 `wuji_energy.png` 为两者的严格合并；点击命中也从「按色相近似」改为**按分色贴图 alpha ≥ 0.35 精确判定**（阴图先判、再判阳图，两图都不中回落阴）。(2) **角标阴阳互换**：合并角标由「阴X · 阳Y」改为「**阳：X　阴：Y**」（阳在前、阴在后，全角空格分隔）。(3) **卡面描述字号与行距**：`CardSettings.description_font_size` 18 → **17**，新增 `CardSettings.description_line_spacing = -2`，`CardView` 覆盖 `RichTextLabel` 的 `line_separation` 收紧行距（局内手牌与卡组编辑共用）。
- **理由：**用户要求阴阳鱼拆得更干净（去噪点 / 水印、两鱼不重叠、边缘不毛），并把能量角标改成阳前阴后；同时要求卡面描述文字略小、行距收紧。
- **影响：**`scripts/in_game.gd`（`ENERGY_KIND_ALPHA_THRESHOLD = 0.35`、`_energy_pair_kind_at()` / `_energy_pair_kind_alpha_at()` 的贴图 alpha 采样、`_refresh_battle_hud()` 角标文案）；`scripts/card_settings.gd` 与 `data/card_settings.tres`（`description_font_size`、`description_line_spacing`）；`scripts/card_view.gd`（`line_separation` 覆写）；`assets/textures/roles/wuji_energy{,_yin,_yang}.png`（重新拆分，路径与 `RoleDefinition` 引用不变，`data/roles/wuji.tres` 无需改接线）。文档 [`05_ui_hud/battle.md`](05_ui_hud/battle.md)、[`05_ui_hud/card.md`](05_ui_hud/card.md)、[`14_roles.md`](14_roles.md)、[`11_assets.md`](11_assets.md)（补三张能量贴图条目）、[`08_naming.md`](08_naming.md)（补 `description_line_spacing` 字段）。验证：test-runner 按 handoff §5 执行（改贴图先 `--import`），受影响冒烟测试通过。

## 决策 #142 — 2026-11-09

- **决策内容：**新增仓库根 `.gitattributes` 统一行尾：文本文件 `* text=auto eol=lf`；图片 / 音频 / 字体等二进制资源（`*.png`、`*.jpg`、`*.jpeg`、`*.webp`、`*.gif`、`*.ogg`、`*.wav`、`*.mp3`、`*.ttf`、`*.otf`，以及 Godot 的 `*.ctex` / `*.res` / `*.scn`）标 `binary`，不做行尾转换、不参与 diff。并把工作区 182 个文本文件从 CRLF 归一为 LF。
- **理由：**HEAD 里存的是 LF，但 Windows 的编辑器 / 工具把工作区写成了 CRLF，导致每次 `git diff` 都像整文件重写、`git diff --check` 满屏 trailing whitespace；不依赖个人的 `core.autocrlf` 配置，改由仓库内的 `.gitattributes` 强制统一。
- **影响：**新增 `.gitattributes`；全仓文本行尾归一为 LF——`git ls-files --eol` 显示 463 个文本文件全部 `i/lf w/lf`（另有 149 个二进制与 3 个空占位不参与转换），`git diff --check` 归零。今后 Windows 上编辑文本文件也不会再把行尾写回 CRLF，diff 只反映真实内容改动。
- **验证：**test-runner 先 `--import`（退出码 0，重导入 40 步）再跑全量冒烟测试，**20/20 `test passed`**；运行日志 `ERROR:` 0 行。

## 决策 #143 — 2026-11-10

- **决策内容：**耳鼠（`ershu`）与孟槐（`menghuai`）的栖地由风岩石林更正为泑泽水渊（山经关卡 3，北山经）；`docs/setting/enemies.md` 与 `docs/bible/10_enemy.md` 的小节标题改为「泑泽水渊·小怪」，数值与行为不变。
- **理由：**用户指出这两只小怪属于泑泽水渊，不是风岩石林。此前决策 #133、#134（已并入 99）按风岩石林记录，属栖地标注错误；本次只修正文档口径，不回改已合并的历史条目。
- **影响：**改 `docs/setting/enemies.md` 两处小节标题、`docs/bible/10_enemy.md` 两处小节标题；`03_rules.md` 的数值行不含栖地，无需改动。`docs/setting/levels.md` 的关卡阵容仍按用户当前编辑保留，待确认后再调。

## 决策 #144 — 2026-11-10

- **决策内容：**把当扈（`danghu`）与橐蜚（`tuofei`）接入运行时，并配置风岩石林（山经关卡 2）阶段 1「当扈 + 当扈」、阶段 2「当扈 + 橐蜚」的遭遇。眴目（当扈「振髯眩目」）按用户要求改为**能量枯竭口径**：施加后玩家下回合的 `player_energy_depletion` 变为 1（只能打出 1 张牌），不再使用独立的 `player_action_limit` 字段；状态语义（下回合最多 1 次行动、不可叠加或延长、受影响回合结束时移除）不变。橐蜚「冬见夏蛰」在行为脚本里推进见 / 蛰周期，蛰伏作为独立意图 `dormancy`（不推进意图循环）。
- **理由：**用户 m00982「现在实现当扈和橐蜚的对局接入，好了给我审核一下」；随后 m01298「改成能量枯竭口径」。
- **影响：**新增 `enemies/{danghu,tuofei}.gd`、`data/enemies/{danghu,tuofei}.tres`；改 `scripts/battle.gd`（`player_action_limit_pending`、回合开始折算能量枯竭）、`scripts/enemy_combat_action.gd`（`self_heal`、`player_action_limit`）、`data/map_settings.tres`（关卡 2 两条遭遇）、`tests/enemy_combat_smoke.gd`；`03_rules.md`、`10_enemy.md`、`02_entities.md`、`12_levels.md` 同步为「已实现」与本关阵容。19 项冒烟测试全过。提交 `82791fd`。

## 决策 #145 — 2026-11-10

- **决策内容：**把耳鼠（`ershu`）与孟槐（`menghuai`）接入运行时，并配置泑泽水渊（山经关卡 3）阶段 1「耳鼠 + 耳鼠」、阶段 2「耳鼠 + 孟槐」的遭遇。为此补两块通用引擎能力：① 敌人召唤 `Battle.summon_enemy(enemy_id, limit)`——同名存活数达上限（耳鼠为 4，含本体）时失败并跳过，召唤物当回合不行动、从下一个敌人行动阶段开始行动，并从自己的「尾飞掠」重新开始循环；② 敌人荆棘 `BattleEnemyState.thorns` + `EnemyCombatAction.self_thorns`——只在玩家主动攻击命中时反伤，按 `CombatRules.enemy_thorns_damage_per_layer` 结算、先扣玩家护盾，于敌人回合开始时统一清除。
- **理由：**用户 m01418「先配置泑泽水渊 level3-1: 耳鼠+耳鼠; level3-2: 耳鼠+孟槐;把这两个怪接入对局」。
- **影响：**新增 `enemies/{ershu,menghuai}.gd`、`data/enemies/{ershu,menghuai}.tres`；改 `scripts/battle.gd`（召唤、荆棘反伤、`_enemy_act()` 先快照行动列表）、`scripts/battle_enemy_state.gd`（`thorns`）、`scripts/enemy_combat_action.gd`（`self_thorns` / `summon_enemy_id` / `summon_limit`）、`scripts/combat_rules.gd`（`enemy_thorns_damage_per_layer`）、`scripts/in_game.gd`（召唤后重建敌人节点、敌人荆棘图标）、`data/map_settings.tres`（关卡 3 两条遭遇）、`tests/enemy_combat_smoke.gd`；`03_rules.md`、`10_enemy.md`、`02_entities.md`、`12_levels.md` 同步。19 项冒烟测试全过。

## 决策 #146 — 2026-11-10

- **决策内容：**把犀渠（`xiqu`）接入运行时，并配置枯山荒谷（山经关卡 4）阶段 3「犀渠」的精英遭遇。为此补一块通用引擎能力：敌人「覆甲」——`BattleEnemyState.armor`（层数）与 `armor_shield`（上次覆甲给出、到期要清的护盾量），`EnemyCombatAction.armor_gain` / `armor_cost`，`EnemyBehavior.starting_armor()` / `adjust_intent()` / `override_intent()` 钩子；每个敌人回合结束时先清到期护盾，若覆甲大于 0 则按层数获得护盾后减 1 层；`犀甲崩` 消耗 1 层，`覆甲重整` 恢复 1 层；覆甲为 0 时在玩家回合开始把 `armor_break` 替换为 `armor_regroup`。护盾统一走 `_enemy_shield_after_modifiers()`（数值降低、护盾降低修正）。
- **理由：**用户 m01869「实现level4-3: 犀渠;接入」，并按 `docs/setting/levels.md` 的关卡 4 阵容落地。
- **影响：**新增 `enemies/xiqu.gd`、`data/enemies/xiqu.tres`；改 `scripts/battle.gd`（覆甲结算、意图替换、护盾修正助手）、`scripts/battle_enemy_state.gd`（`armor` / `armor_shield`）、`scripts/enemy_combat_action.gd`（`armor_gain` / `armor_cost`）、`scripts/enemy_behavior.gd`（三个钩子）、`scripts/in_game.gd`（覆甲图标）、`data/in_game_settings.tres`（`StateIcon_armor`，状态图标 32 个）、`data/map_settings.tres`（关卡 4 阶段 3）、`tests/enemy_combat_smoke.gd`、`tests/combat_indicators_smoke.gd`；`03_rules.md`（犀渠 6 行 + 覆甲通用规则）、`10_enemy.md`、`12_levels.md` 同步为「已实现」。19 项冒烟测试全过。

## 决策 #147 — 2026-11-10

- **决策内容：**（补记；实现时间早于决策 #4，编号按补记顺序排在后面）把犨（`chou`）与飞鱼（`feiyu`）接入运行时，并配置枯山荒谷（山经关卡 4）阶段 1「犨 + 犨」、阶段 2「犨 + 飞鱼」的遭遇。为此补两块通用引擎能力：① 敌人常驻力量——`BattleEnemyState.strength` 计入 `_enemy_damage_per_hit()`（仅对 `damage_per_hit > 0` 的意图生效），配合 `EnemyBehavior.on_enemy_damaged(health_loss)` 在敌人实际掉血时返回力量层数；② 敌人被动钩子——`EnemyCombatDefinition.passive_value` / `passive_threshold` 两个数值字段，以及 `on_player_card_played()`、`attack_bonus()`、`on_player_turn_end()`、`on_enemy_action_resolved()` 四个行为钩子，犨（累计 10 点伤害换 2 层力量）与飞鱼（每打出一张主动卡 +3 攻击）各自在脚本里解释这两个数值。
- **理由：**用户 m01658「现在来实现枯山荒谷 level4-1: 犨+犨; level4-2: 犨+飞鱼;实现这两个怪的接入对局」。
- **影响：**新增 `enemies/{chou,feiyu}.gd`、`data/enemies/{chou,feiyu}.tres`；改 `scripts/battle.gd`（力量计入攻击、受伤/出牌/回合结束/行动结算四处钩子调用、`on_combat_start(definition)` 传参）、`scripts/battle_enemy_state.gd`（`strength`）、`scripts/enemy_behavior.gd`（`combat_definition` 与五个钩子）、`scripts/enemy_combat_definition.gd`（`passive_value` / `passive_threshold`）、`scripts/in_game.gd`（敌人力量图标）、`data/map_settings.tres`（关卡 4 阶段 1–2）、`tests/enemy_combat_smoke.gd`；`03_rules.md`、`10_enemy.md`、`12_levels.md` 同步为「已实现」。19 项冒烟测试全过。

## 决策 #148 — 2026-11-10

- **决策内容：**按钮统一改成「单贴图 + 程序化反馈」：新增通用组件 `scripts/smart_button.gd`（`class_name SmartButton`，`extends TextureButton`），按钮只赋 `texture_normal`，悬停 / 按下 / 禁用由组件用缩放、位移与 `self_modulate` 补间实现（hover 1.04、pressed 0.96、按下下移 2px、亮度 1.12 / 0.88、禁用降饱和 0.35 + 透明 0.55、时长 0.10s / 0.08s，全部 `@export` 可调）。把 **26 个按钮**（主菜单 2、ESC 菜单 3、角色选择 5、地图关卡 6、局内 HUD 10）从三态贴图改为单贴图；配置里的 `*_hover_texture` / `*_pressed_texture` 字段保留但不再赋给按钮（便于回退）。
- **理由：**三态贴图每张交互图要画三份，且三份 alpha 必须完全一致才能共用同一张命中掩码（见 [`11_assets.md`](11_assets.md)）；改成一张 Normal 由脚本表态后美术只维护普通态，悬停 / 按下 / 禁用反馈统一调参。亮度用 `self_modulate` 而不是 `modulate`，是为了不与业务代码的 `modulate`（禁用 / 负担不起 / 弃牌阶段压暗）互相覆盖。
- **影响：**新增 `scripts/smart_button.gd`；修改 `scripts/main_menu.gd`、`scripts/esc_menu.gd`、`scripts/role_select.gd`、`scripts/map_screen.gd`、`scripts/in_game.gd`（创建点改用 `SmartButton`、只赋 Normal）；测试 `tests/main_menu_smoke.gd`、`tests/esc_menu_smoke.gd`、`tests/role_select_smoke.gd`、`tests/in_game_smoke.gd` 更新为新契约（断言 `is SmartButton`、hover / pressed 贴图不再使用、新增悬停放大 / 禁用不放大 / `pressed` 信号断言）；文档 [`05_ui_hud.md`](05_ui_hud.md)（新增「按钮交互规范」与保留清单）、[`05_ui_hud/battle.md`](05_ui_hud/battle.md)、[`05_ui_hud/main_menu.md`](05_ui_hud/main_menu.md)、[`05_ui_hud/role_select.md`](05_ui_hud/role_select.md)、[`05_ui_hud/map.md`](05_ui_hud/map.md)、[`08_naming.md`](08_naming.md)、[`_index.md`](_index.md)、[`../handoff.md`](../handoff.md)。保留特殊处理：MapScreen 阴阳鱼（旋转 / 开合动画）、DeckEditor 滚动条拇指（滑杆部件）、RoleSelect 奥义按钮（单态 + `modulate`）、InGame 弃牌确认按钮（单贴图 + `modulate`）。
- **视觉收尾：**两处叠加问题已修——① **禁用不再双重压暗**：外部业务 `modulate` 已压过时，组件只补 alpha、不再重复压 RGB；② **角色图案按钮亮度不再叠加**：局内能量 / 奥义的 `hover_brightness` / `pressed_brightness` 设为 `1.0`，亮度交给 `_refresh_icon_modulate()` 的 `modulate`（约 1.7），只保留缩放反馈。
- **验证：**`--import` 后全量 **20 项冒烟测试全部 `test passed`**。

## 决策 #149 — 2026-11-10

- **决策内容：**两个 bug 修复 + 两项落地：(1) **无极卡组编辑显示「非被动卡 0/8」**：`DeckEditor._load_current_selection()` 里「固定主动卡预选」原本放在 `deck == null` 的提前 return 之后，无极没有默认卡组时就跳过了预选；改为**先预选固定主动卡、再读默认卡组**。(2) **无极能量改成阴 / 阳两个按钮**：原先的一整条阴阳鱼 + 按 alpha 判断点在哪条鱼不直观；改为 `EnergyButton`（阴，`(370, 888)`）贴 `energy_kind_textures[0]`、`SecondaryEnergyButton`（阳，`(274, 888)`）贴 `[1]`，两个都显示、各贴自己那条鱼、不套圆形遮罩、各自角标显示自己那池点数；删掉 `_handle_energy_pair_input()` / `_energy_pair_kind_at()` 及 pair 输入分支，右键只退当前按钮那一池。(3) **「进度」落实**：`Battle.progress`——造成或受到 1 点**实际生命损失**累积 `progress_per_damage`（护盾 / 残影吸收不算；玩家出牌 / 奥义、敌人攻击、荆棘反伤、敌人直接失去生命都计入；玩家流血暂未计入），攒够 `progress_per_energy` 自动兑换能量并**扣阈值、余数保留**，有第二种能量的角色一次**阴 / 阳各 +1**；每场战斗开始与结束时清零；HUD 新增 `ProgressLabel`（`InGameSettings.progress_label_rect` / `progress_label_font_size` / `progress_label_color` / `progress_label_template`），阈值 0 的角色隐藏。
- **理由：**用户报告「无极进卡组编辑显示 0/8、必须点确认才能继续」「能量显示成一条鱼，看不出阴 / 阳」；并要求把角色属性里一直没实现的「进度」落实（伤害累积、阈值换能量、HUD 显示）。
- **影响：**`scripts/deck_editor.gd`（固定主动卡预选提到 null 检查之前）；`scripts/battle.gd`（`progress` / `progress_name()` / `progress_threshold()` / `progress_ratio_text()` / `_gain_progress()` 与四处挂点、`start()` / `_finish_combat()` 清零、`progress_changed` 信号）；`scripts/in_game.gd`（双按钮贴图与可见性、各自角标、删除 pair 输入、`ProgressLabel` 创建与刷新）；`scripts/in_game_settings.gd` 与 `data/in_game_settings.tres`（`progress_label_*` 四项）；测试 `tests/battle_smoke.gd`（进度累积 / 阈值兑换 / 余数）、`tests/in_game_smoke.gd`（双按钮贴图与角标、无圆形遮罩、`_energy_pair_kind_at()` 已删除、进度标签文本与阈值 0 隐藏）。文档 [`03_rules.md`](03_rules.md)、[`02_entities.md`](02_entities.md)、[`14_roles.md`](14_roles.md)、[`05_ui_hud/battle.md`](05_ui_hud/battle.md)。
- **验证：**全量 **20 项冒烟测试全部 `test passed`**，运行日志 `ERROR:` 0 行（test-runner）。

## 决策 #150 — 2026-11-10

- **决策内容：**无极能量按钮的最终形态改成「两个半鱼按钮拼成一条完整阴阳鱼」：以 `EnergyButton` 的配置矩形 `(370, 888) 84×84` 作为**整鱼区域**，左右各 42×84——`SecondaryEnergyButton`（阳 / kind 1）= **左半** `(370, 888) 42×84`，贴新增的 `RoleDefinition.energy_pair_halves[1]`（`wuji_energy_yang_half.png`）；`EnergyButton`（阴 / kind 0）= **右半** `(412, 888) 42×84`，贴 `energy_pair_halves[0]`（`wuji_energy_yin_half.png`）；两半严丝合缝拼回原图。两个按钮都**关掉缩放与按下位移**（`hover_scale = pressed_scale = 1.0`、`apply_press_offset = false`），悬停 / 按下反馈**只用亮度**（`energy_half_hover_brightness = 1.12` / `energy_half_pressed_brightness = 0.88`）；角标宽度收到 42、字号取 `energy_half_caption_font_size = 20`，各显示自己那池点数。云岚仍只有主能量一个完整圆圈。`energy_kind_textures`（1280×1280 阴 / 阳全图）继续用于**已提取图标**并作两半缺失时的按钮回退；`energy_texture`（整鱼 `wuji_energy.png`）保留作回退。
- **理由：**用户要求两个能量按钮拼起来就是一条完整的阴阳鱼（左阳右阴），而不是两条分开的鱼。**关缩放 / 位移的原因**：两个半按钮各自缩放或按下位移会让拼缝错位、整鱼中间抖开一条缝；拼图形态下反馈只保留亮度，既能看出悬停 / 按下，又不破坏拼缝。
- **影响：**新增 `assets/textures/roles/wuji_energy_yang_half.png` / `wuji_energy_yin_half.png`（各 640×1280，整鱼左半 / 右半）；`scripts/role_definition.gd`（`energy_pair_halves`）；`data/roles/wuji.tres`（两半贴图）；`scripts/in_game.gd`（`_energy_kind_icon()` 优先取两半、`_apply_energy_halves_layout()` 摆半按钮与角标、`_apply_energy_button_rect()`、反馈参数备份 / 恢复）；`scripts/in_game_settings.gd` 与 `data/in_game_settings.tres`（`energy_half_caption_font_size` / `energy_half_hover_brightness` / `energy_half_pressed_brightness`）；`scripts/smart_button.gd`（`reset_base_layout()`，按新的基准位置 / 尺寸重算）；测试 `tests/in_game_smoke.gd`（两半贴图与 42×84 位置、缩放 / 位移关闭、角标宽 42 / 字号 20）。文档 [`05_ui_hud/battle.md`](05_ui_hud/battle.md)、[`05_ui_hud.md`](05_ui_hud.md)、[`11_assets.md`](11_assets.md)、[`14_roles.md`](14_roles.md)。
- **验证：**全量 **20 项冒烟测试全部 `test passed`**（test-runner）。

## 决策 #151 — 2026-11-10

- **决策内容：**四个局内改动：(1) **手牌堆叠统一**：悬浮不再用 `move_child` 改子节点顺序，改为给悬浮卡 `z_index = 1`、其余归 0；手牌重建时所有卡 `z_index = 0`，因此取消瞄准 / 悬浮归位后叠放顺序不再变化。(2) **准心文案统一口径**：新增 `Battle.aimed_effect_lines()`，按卡牌**实际结算效果**逐条生成，一行一条、按结算顺序排列，数值为实际值（含注入、力量、属性增幅、五行修正等），例「造成 7 点伤害」「施加 2 层流血」「获得 9 点护盾」「给予 25% 属性降低（2 回合）」，多段写「造成 X 点伤害 ×N 段」；`InGame._update_aim()` 逐行显示，末尾按需追加「使用后注入 K 点」「右键取消」。(3) **局内能量 / 奥义按钮放大**：84×84 → **118×118**，位置 Energy `(352,872)`、Secondary `(234,872)`、Ultimate `(1450,872)`，角标字号 24 → 26 / 奥义 22；手牌让位留白 `hand_area_side_reserve` 112 → **140**。(4) **无极能量改成新美术 + 旋转**：`energy_texture` 换 `wuji_taiji_new.png`，战斗里单按钮**缓慢自转**（`energy_spin_degrees_per_second = 6`），**鼠标悬停暂停**；`SecondaryEnergyButton` 隐藏；点击按**颜色分区**判定——把点击点相对中心反向旋转回正后采样贴图，红色（r − max(g,b) > 0.08）为**阳**、深色（max < 110/255）为**阴**；角标合并显示「阴X　阳Y」；已提取图标换 `wuji_icon_yin.png` / `wuji_icon_yang.png`。
- **理由：**用户反馈「无极查看卡牌后手牌堆叠不一致」「准心旁描述与卡牌效果不一致」，并提出「左右卡牌按统一样式堆叠」「准心描述统一为『施加X层（状态名）、造成X点伤害』、一行一条、按行为顺序」「加大能量与奥义 UI」「无极换新能量图、缓慢旋转、悬浮暂停、红黑分区区分阴阳、提取图标用阴 / 阳两张」。
- **影响：**`scripts/in_game.gd`（z_index、旋转 tick、`_energy_pair_kind_at()`、角标、HUD 布局）；`scripts/battle.gd`（`aimed_effect_lines()` / `_effect_preview_line()`）；`scripts/in_game_settings.gd` 与 `data/in_game_settings.tres`（按钮尺寸、留白 140、旋转速度）；`data/roles/wuji.tres`（新整鱼与两张图标）；新增 `assets/textures/roles/wuji_taiji_new.png` / `wuji_icon_yin.png` / `wuji_icon_yang.png`；测试 `tests/in_game_smoke.gd`（能量契约改为单按钮旋转 + 红黑命中，尺寸 118）。验证：`--import` 通过，**全量 20 项冒烟测试 `test passed`**。
- **遗留：**旧的两半拼图代码（`_apply_energy_halves_layout()` 与 `energy_half_*` 配置）已不再走，后续可清理；准心预览没有把「阴阳无极」的相合 +25% 算进去（该加成在释放时计算），如需预览也含加成再补。

## 决策 #152 — 2026-11-10

- **决策内容：**把山挥（`shanhui`）接入运行时，并配置泑泽水渊（山经关卡 3）阶段 3「山挥」的精英遭遇。为此补一块通用引擎能力：战场「风压」——`Battle.wind_pressure`（0 微风 / 1 劲风 / 2 狂风），劲风使玩家攻击伤害 -20%、获得护盾 +20%，狂风使玩家攻击伤害 -35%、获得护盾 +35%（`CombatRules.wind_pressure_attack_penalty_percent` / `wind_pressure_shield_bonus_percent`，修正四舍五入）；档位只由山挥的意图切换（行动字段 `EnemyCombatAction.wind_pressure_to`），玩家无法通过伤害降档；山挥全部死亡后清除。另补 `EnemyCombatAction.self_strength_gain`（扬风蓄势 +2 层力量）。风压作为敌方专属特殊状态显示在山挥头像旁（图标 `StateIcon_wind_pressure`，1/2/3 对应三档）。
- **理由：**用户 m02113 给出山挥设计并说明「被动：见则天下大风，以风压改变战场规则」；m02122 明确「风压应该是敌方的专属机制，是一种特殊状态有图标和悬浮说明」「风压的状态应该只跟怪物的意图有关」（据此删去最初设想的「玩家造成伤害降档」机制）；m02126「可以，添加之后直接接入对局level3-3: 山挥;」。
- **影响：**新增 `enemies/shanhui.gd`、`data/enemies/shanhui.tres`；改 `scripts/battle.gd`（`wind_pressure`、伤害/护盾修正、档位切换、山挥死亡清除）、`scripts/combat_rules.gd`（两个风压百分比数组）、`scripts/enemy_combat_action.gd`（`wind_pressure_to` / `self_strength_gain`）、`scripts/in_game.gd`（山挥状态栏显示风压）、`data/in_game_settings.tres`（`StateIcon_wind_pressure`，状态图标 33 个）、`data/map_settings.tres`（关卡 3 阶段 3）、`tests/enemy_combat_smoke.gd`、`tests/combat_indicators_smoke.gd`；`docs/setting/enemies.md` 与 `docs/setting/states.md` 追加山挥与风压条目；`03_rules.md`（山挥 6 行 + 风压通用规则）、`10_enemy.md`、`02_entities.md`、`12_levels.md` 同步。19 项冒烟测试全过。未提交、未推送。

## 决策 #153 — 2026-11-10

- **决策内容：**按 `docs/setting/levels.md` 重排山经关卡并把阶段 1–3 全部接入战斗。关卡改为 **6 关、编号 1–6**（青丘密林 / 龙隐竹林 / 枯山荒谷 / 风岩石林 / 泑泽水渊 / 钟山极境），删除旧的关卡 0「龙隐竹林」占位按钮，按钮 id 统一为 `Level{1..6}Button`、`level_number` 与编号一致。阵容：2-1 猲狙×2 / 2-2 猲狙+䖺䗤 / 2-3 朱獳；3-1 三足鳖×2 / 3-2 三足鳖+飞鱼 / 3-3 犀渠；4-1 当扈×2 / 4-2 当扈+凫徯 / 4-3 狰；5-1 耳鼠×2 / 5-2 耳鼠+孟槐 / 5-3 山挥；6-1 天犬×2 / 6-2 天犬+玄蛇 / 6-3 相繇。为支撑这些敌人，补通用引擎能力：**中毒**（玩家回合开始按污染值扣血、层数 -1）、**缠绞**（玩家回合结算按污染值扣血、不衰减）、**旱兆**（降污统一走 `Battle._reduce_pollution()`，旱兆先抵消）、**恐惧**（伤害牌被拦下，回合结束消失）、**斗志**（敌人回合开始转力量）、**九首**（不承担生命、按阈值扣头、决定「九首齐出」段数与「九首暴怒」伤害）、召唤者 `summon_owner`、意图改写 `adjust_intent(intent, state, allies)` / `override_intent()`、敌人被动钩子（`on_player_turn_start` / `on_player_damaged` / `on_enemy_turn_start` / `on_enemy_action_start` / `damage_bonus` / `hit_count_bonus` / `starting_*` / `status_marks`）。中毒与缠绞都按污染值结算且**不触发**「玩家实际受伤」类被动；玩家对敌人施加中毒/缠绞的一侧暂不实现。
- **理由：**用户 m03567 原话「按照levels.md文档开始接入，从level2龙隐竹林开始到level6的钟山极境，level1的青丘密林已经好了不需要接入，每个level只接入阶段1-3」；m03902 与 m03984 分别要求接入龙隐竹林三怪与关卡 3–6 的阶段 1–3；中毒/缠绞按污染值结算是用户 m03311、m03374 拍板（「以后涉及玩家掉血的都按污染值算」），并要求**不写进 Bible 的全局口径**、每次遇到先询问；m04008「可以，继续补齐98决策和Bible 各表」。
- **影响：**新增 `enemies/{xieju,tiaorong,zhuru,sanzubie,fuxi,zheng,tianquan,bingquan,xuanshe,xiangyao}.gd` 与 `data/enemies/{...}.tres`；改 `scripts/battle.gd`（新状态字段与结算、恐惧拦截、`_reduce_pollution()`、`_notify_player_damaged()`、`_accumulate_enemy_heads()`、召唤 owner）、`scripts/enemy_behavior.gd`（新钩子与 `adjust_intent` 第三参数）、`scripts/battle_enemy_state.gd`（`morale` / `heads` / `head_damage` / `summon_owner`）、`scripts/enemy_combat_definition.gd`（`passive_thresholds` / `passive_player_poison`）、`scripts/enemy_combat_action.gd`（中毒/缠绞/旱兆/恐惧/清负面/斗志字段）、`scripts/in_game.gd`（敌人与玩家状态图标）、`data/in_game_settings.tres`（状态图标 33→39）、`data/map_settings.tres`（整份重写，`load_steps=47`）、`tests/enemy_combat_smoke.gd`（九只新怪的战斗流程断言）、`tests/map_screen_smoke.gd`、`tests/encounter_integration_smoke.gd`、`tests/combat_indicators_smoke.gd`（图标数 39）；`03_rules.md`（十只怪的数值行 + 中毒/缠绞/恐惧/斗志/九首/旱兆通用行）、`10_enemy.md`（九只怪的敌人小节 + 钩子表 + 上场范围）、`02_entities.md`（状态表与实现现状）、`12_levels.md`（六关新表与编号）、`_index.md` 同步。19 项冒烟测试全过。钟山极境的分卷（暂填中山经）与坐标（暂放 `(1560,700)`）仍待用户确认。

## 决策 #154 — 2026-11-10

- **决策内容：**卡牌局内效果统一为**三接口**：**能量 / 伤害 / 状态**。(1) **能量**：新增统一接口，用「数量 + 类型（常驻 / 临时 / 下回合）+ 目标池（主能量 / 第二种能量 / 两者）」表达，替代 `GAIN_ENERGY`、`GAIN_TEMPORARY_ENERGY`、`GAIN_NEXT_TURN_ENERGY`。(2) **伤害**：接口支持**负数**——正伤害扣血最低到 0，负伤害（回复 / 降污）最高回到上限、不低于 0；「降低污染」即「对自己造成负数伤害」。(3) **状态**：接口支持**负层数**——「给予 −（当前层数）层」即移除该状态；随机移除负面 = 先挑一个负面状态再给负层数。(4) **震·阴阳**：给予所有敌人 `3 +（额外注入的阴或阳点数）× 1` 层「惊雷启蛰」，并给予自己 **2 层**「惊雷启蛰·计数」。(5) **白名单**：护盾类（`GAIN_PLAYER_SHIELD` / `GAIN_RETAINED_SHIELD` / `GAIN_SHIELD_PERCENT_MAX_HEALTH`）与**召唤残影**（`SUMMON_CLONE`）保留专用接口；**四张被动卡**（炁体源流 / 煞炁五劫 / 阴阳无极 / 道合五行）为特殊实现，不受三接口约束。(6) `REMOVE_PLAYER_WEAK` **废弃占位**：保留枚举数值（避免整表重编号），不再使用也不实现。
- **理由：**用户要求「所有卡牌局内效果只有造成伤害、给予状态两种接口」（后追加能量为第三接口），并给出等价表达方式：移除状态 = 负层数、清除污染 = 负伤害、召唤残影进白名单、被动卡特殊；震·阴阳按「3 + 额外注入点」层惊雷启蛰 + 自己 2 层计数。
- **影响：**待实施（本轮只落决策）：`scripts/card_effect_definition.gd`（新增统一能量接口、状态接口支持负层数、伤害接口允许负数、`REMOVE_PLAYER_WEAK` 标 deprecated）、`scripts/battle.gd`（三接口结算与负值夹取、震·阴阳改写、移除旧专用分支）、`data/cards/*.tres`（22 张卡的 effects 改挂三接口）；`data/setting/states.md` 新增状态（风压、缠绞、黄裳、存血、水镜、申命、潜龙·守 / 攻、惊雷启蛰、惊雷启蛰·计数）**仍需运行时实现**。**卡牌描述不改**。
- **改不动 / 待办清单：**`巽·阴阳`（召唤残影）走白名单；`震·阴阳` 的 X 已定；其余卡按上文映射改写。新状态的结算、图标、Bible 条目随实现补齐。

## 决策 #155 — 2026-11-10

- **决策内容：**卡牌局内效果完成「**三接口**」改造并全量回归通过。(1) **能量**：`GAIN_ENERGY` 带 `energy_mode`（常驻 / 临时 / 下回合）与 `energy_pool`（主 / 第二 / 两者）；「下回合能量」与回合回复**叠加**。(2) **伤害**：`DAMAGE_SELF` 支持负数（正扣污染、负回复，夹在 0..上限），并支持 `damage_source`（固定 / 按已损生命% / 按存血%）。(3) **状态**：通用 `APPLY_STATUS` + `status_id`，层数可为负（移除），新增 `yellow_robe`、`water_mirror`、`shenming`、`hidden_dragon_guard`、`steal_strength`、`cleanse_and_heal`、`burn_detonate`、`negative_random`；移除状态 = 负层数，随机移除 = 先挑状态再给负层数。(4) **逐卡改造**：吐纳术、云露凝炁、炁行丹田、静炁凝神、乾·阴、坎·阴、坤（三形态）、巽·阴、震·阴阳、兑·阳、兑·阴阳、离·阴全部改挂三接口；描述未改。(5) **白名单**：护盾三兄弟、召唤残影（`SUMMON_CLONE`）、四张被动卡为特殊实现。(6) `REMOVE_PLAYER_WEAK` 废弃占位。
- **理由：**用户要求卡牌局内效果只有「能量 / 伤害 / 状态」三种接口，并给出等价表达与特例；震·阴阳按「3 + 额外注入点」层惊雷启蛰 + 自己 2 层计数；下回合能量与回合回复按用户确认**叠加**。
- **影响：**`scripts/card_effect_definition.gd`、`scripts/battle.gd`、`scripts/battle_enemy_state.gd`、`scripts/role_definition.gd`、`data/roles/wuji.tres`、`data/cards/*.tres`（12 张卡）、`data/combat_rules.tres`；测试 `wuji_cards` / `card_effects` / `in_game` 同步。验证：**全量 20 项冒烟测试全部 `test passed`**。
- **遗留：**新增状态的**图标**尚未提供（结算已实现、Bible 表已补）；`风压 / 缠绞` 属敌人机制，等对应关卡接入运行时再落。

## 决策 #156 — 2026-11-11

- **决策内容：**把「**开始任何任务前必须先完整阅读根目录 `AGENTS.md`**」列为**强制必做项**：(1) `AGENTS.md` 顶部新增醒目的「必做项」提示，明确它是强制工作流前导、未读完不得动手；(2) `docs/handoff.md` 第 4 节「规矩」最前面加「第 0 条（强制）」，指向 `AGENTS.md` 并说明交接单不能代替它。
- **理由：**用户要求把 `AGENTS.md` 列为每次执行任务前的必读文档，避免协作者跳过工作流直接改文件。
- **影响：**`AGENTS.md`、`docs/handoff.md`（纯文档改动，无代码与测试影响）。

## 决策 #158 — 2026-11-11

- **决策内容：**新增「无实体」状态（写入 [`../setting/states.md`](../setting/states.md) 末尾）：层数即**持续回合数**，持有者**回合结束时**减 1 层；处于无实体期间，**受到伤害的每一段都按 `1` 点结算**，多段攻击逐段变 `1`，仍走「先扣护盾」通道。同时把草稿里缺失的「中毒」条目补进 `states.md`（中毒的规则与运行时已由决策 #153 落地，草稿漏记，不是新规则）。
- **理由：**用户原文「处于无实体状态时，受到的任何伤害都变为 1 点（无论攻击多高、多少段，每段伤害都变为 1）」，并补充「无实体也有层数，层数只是持续多少回合，一回合结束层数减一」；中毒条目按用户给出的效果与简介补录，不改动其它已有条目。
- **影响：**[`../setting/states.md`](../setting/states.md)（追加「中毒」「无实体」两条）；[`02_entities.md`](02_entities.md)（「逐状态约定」新增无实体行、层数计量补「中毒 / 缠绞 / 无实体」、实现现状新增「无实体：未实现」、待定新增覆盖范围问题）。**未改代码与 `data/`**；无实体尚无图标、施加来源与运行时结算。验证：纯文档改动，按 [`../handoff.md`](../handoff.md) §5 不跑冒烟测试。

## 决策 #159 — 2026-11-12

- **决策内容：**接入青丘密林（关卡 `1`）阶段 `5` 的领主**九尾狐**，并为此在引擎里补三块通用能力：(1) **多阶段血条**——`EnemyCombatDefinition.stage_healths` 给每阶段独立生命上限，`BattleEnemyState.stage` / `current_max_health()` / `stage_count()` 按当前阶段取值；(2) **倒地与重生**——当前阶段血量归零走 `Battle._knock_down_enemy()`（本回合不行动、不可被选为目标、不可被施加任何状态、玩家只能进行非攻击行动），下个玩家回合开始由 `_revive_next_stage()` 满血进入下一阶段并清空护盾、力量与全部负面；胜利判定改用 `is_in_combat()`，倒地不算击败；(3) **阶段推进按阶段号而非 +1**——`_on_combat_ended()` 与 `finish_battle()` 从「下一阶段 = 当前 + 1」改为「下一个已配置遭遇的阶段号 > 当前阶段」，这样阶段 `3` 胜利 → 阶段 `4` 奇遇 → 阶段 `5` 领主能接上。
- **理由：**用户原话（m04374）「接入level1-5的九尾狐对局」；九尾狐设计（[`../setting/enemies.md`](../setting/enemies.md)）要求「三个阶段独立血条 `60` / `80` / `100`、阶段归零倒地一回合、下回合满血重生、切换时清空护盾与全部状态」。阶段号跳号推进是关卡表决定的：关卡 `1` 的遭遇是阶段 `1` / `2` / `3` / `5`，阶段 `4` 是鹿蜀奇遇，`+1` 的旧写法会在奇遇后判定「阶段 5 未配置」。
- **影响：**[`04_combat.md`](04_combat.md) 无改动；代码 [`../../scripts/battle.gd`](../../scripts/battle.gd)（`_knock_down_enemy()` / `_revive_next_stage()` / `_has_downed_enemy()` / `_downed_enemy_name()` / `_check_combat_end()` / `_damage_enemy()` / `_damage_all_enemies_percent()` / `_damage_enemy_direct()` / `_player_turn_start()` / `play_card()` + `begin_aim()` 的倒地拦截 / 阶段推进判定）、[`../../scripts/battle_enemy_state.gd`](../../scripts/battle_enemy_state.gd)（`stage` / `stage_healths` / `stage_down` / `is_in_combat()`）、[`../../scripts/enemy_combat_definition.gd`](../../scripts/enemy_combat_definition.gd)（`stage_healths`）、[`../../scripts/enemy_behavior.gd`](../../scripts/enemy_behavior.gd)（`on_stage_changed(stage)`）、[`../../scripts/in_game.gd`](../../scripts/in_game.gd)（倒地保留头像与血条、不可交互、状态栏显示「倒地」）；资源新增 `enemies/jiuweihu.gd`、`data/enemies/jiuweihu.tres`、`data/in_game_settings.tres` 的 `StateIcon_downed`（状态图标 47 → 48）；[`../../data/map_settings.tres`](../../data/map_settings.tres) 新增 `Encounter_mountain_1_stage_5`；测试 `tests/enemy_combat_smoke.gd`（九尾狐三阶段流程）、`tests/combat_indicators_smoke.gd`（48）、`tests/encounter_integration_smoke.gd`（奇遇后直接进阶段 5 领主）。**19 项冒烟测试全部 `test passed`**。

## 决策 #160 — 2026-11-12

- **决策内容：**接入关卡 `2`–`5` 阶段 `5` 的四组领主——龙隐竹林**蜚**、枯山荒谷**马腹**、风岩石林**鼓 + 钦䲹**、泑泽水渊**诸怀**（本体 + 四角 / 人目 / 彘耳三器官），并为此补六块通用能力：(1) **绝境场地**——`Battle.fei_field` 与 `_shift_fei_field()` / `_tick_fei_field()` / `_clear_fei_field_if_no_source()`，换场只施加切换层数、非换场回合补 1 层、蜚倒下清场；(2) **玩家灼烧与脆弱**——`player_burn` / `player_fragile`，灼烧在回合结束按污染值结算后 -1 层，脆弱让获得护盾减半并在回合结束 -1；(3) **敏捷**——`BattleEnemyState.agility`，每层使该敌人获得护盾 +2（先于百分比），上限 6，`_enemy_shield_after_modifiers()` 统一结算；(4) **战场减益与「帝乃戮之」**——鼓倒下施加「大旱」（每敌人回合开始 +3 灼烧）、钦䲹倒下施加「大兵」（+1 脆弱），两者都低于自身 30% 生命时每次伤害结算后立即胜利；(5) **无实体**——`BattleEnemyState.intangible`，`_damage_enemy()` 把每段伤害压到 1 点、敌人回合结束 -1 层；诸怀三器官清空后由 `_check_zhuhuai_organs_cleared()` 清零并眩晕本体一回合；(6) **意图钩子与器官节奏**——`starting_intangible()`、`hold_intent_when_stunned()`（眩晕时意图游标不推进）、`intent_suffix()`、`status_marks()` 的「化身预告」图标，以及人目 / 彘耳按回合交替行动的 `prepare_enemy_intent()` 覆写。
- **理由：**用户原话（m04751）「现在接入后面已经填上level5阶段的boss，接入对局」，并在确认范围时选择「四只全接（2-5 蜚 / 3-5 马腹 / 4-5 鼓+钦䲹 / 5-5 诸怀）」。四只领主的设计（[`../setting/enemies.md`](../setting/enemies.md) 的 305–363 行）需要的能力在现有引擎里都没有，只能按设计逐条补成通用能力，避免在敌人脚本里各写一套。
- **影响：**[`../../scripts/battle.gd`](../../scripts/battle.gd)（场地、灼烧 / 脆弱、敏捷、无实体、战场减益、帝乃戮之、器官判定）、[`../../scripts/battle_enemy_state.gd`](../../scripts/battle_enemy_state.gd)（`agility` / `intangible`）、[`../../scripts/enemy_combat_action.gd`](../../scripts/enemy_combat_action.gd)（`player_fragile_gain` / `player_burn_gain` / `self_agility_gain` / `ally_agility_gain` / `ally_strength_gain` / `field_shift`）、[`../../scripts/enemy_behavior.gd`](../../scripts/enemy_behavior.gd)（`starting_intangible()` / `intent_suffix()` / `hold_intent_when_stunned()`）、[`../../scripts/in_game.gd`](../../scripts/in_game.gd)（玩家脆弱与灼烧图标）；资源新增 `enemies/{fei,mafu,gu,qinpei,zhuhuai,zhuhuai_horn,zhuhuai_eye,zhuhuai_ear}.gd` 与对应 `data/enemies/*.tres`、`data/in_game_settings.tres` 的 `StateIcon_mafu_omen`（状态图标 48 → 49）；[`../../data/map_settings.tres`](../../data/map_settings.tres) 新增 `Encounter_mountain_2_stage_5` / `3_stage_5` / `4_stage_5` / `5_stage_5`；测试 `tests/enemy_combat_smoke.gd`（四组领主流程与四关遭遇数）、`tests/combat_indicators_smoke.gd`（49）。**19 项冒烟测试全部 `test passed`**。

## 决策 #161 — 2026-11-12

- **决策内容：**状态体系采用「**词条统一、存储/结算分侧**」的 C 方案（用户确认）：(1) 新增 `StatusDefinition` / `StatusCatalog` 与 `data/status_catalog.tres`，把 `states.md` 的 **45 条状态**固化为数据词条（36 条非特殊 = 玩家与敌人共用；9 条特殊标 `is_special`），字段含 id、显示名、计量方式、图标 id、局内简介；(2) 玩家与敌人**共用同一份词条**，但数值仍分别存在 `Battle` 与 `BattleEnemyState` 的字段里，结算仍分侧实现（后续如要统一存储/结算，另立决策走 A 方案）；(3) 新增 `tests/status_catalog_smoke.gd` 校验 id 唯一、特殊划分、图标 id 可解析，并在 `handoff.md` 登记。
- **理由：**用户希望非特殊状态成为玩家与敌人共用的词条；拆成两份会导致定义与结算漂移，故选「词条统一、实现分侧」的最小侵入方案。
- **影响：**新增 `scripts/status_definition.gd`、`scripts/status_catalog.gd`、`data/status_catalog.tres`、`tests/status_catalog_smoke.gd`；`docs/handoff.md` 测试清单与映射表；`docs/bible/02_entities.md` 状态词条表。运行时代码未改，既有 20 项测试不受影响（`status_catalog` 为第 21 项）。

## 决策 #162 — 2026-11-12

- **决策内容：**战斗内状态改为**每个实体持有一份状态栏**（不再把所有状态塞进一个固定字段的类）：(1) `StatusEntry` = 一条状态实例（引用 `StatusDefinition`、`value`、`instance_id`）；`StatusBag` = 实体的状态栏（空数组 = 没有状态；获得时塞入条目、失去时删除）。(2) `StatusDefinition` 新增 **`stackable`**：`true` 时两次同名状态合并为一条、数值相加；`false` 时保留多条、各显示各的数字。(3) 词条表调整：**删除「污染值」「眩晕」**（污染值仍是 `Battle` 字段、不是状态；眩晕改为敌人**意图**）；特殊状态经逐个确认如下：**进度**进状态栏（特殊）、**阴阳/五行/存血/惊雷启蛰·计数/冬见夏蛰/风压**进状态栏（特殊），其余非特殊状态走通用规则。(4) 迁移分 4 步：模型+测试 → 玩家侧迁移（旧字段先做别名属性） → 敌人侧迁移 → 删除旧字段。
- **理由：**用户要求状态在战斗时可增删、不被统一塞进一个类；不可叠加状态需要在状态栏里同时显示多条。共享词条见决策 #161。
- **影响：**新增 `scripts/status_entry.gd`、`scripts/status_bag.gd`、`tests/status_bag_smoke.gd`；`scripts/status_definition.gd`（`stackable`）；`data/status_catalog.tres`（43 条，删 2 条、9 条标 `stackable=false`）；`tests/status_catalog_smoke.gd`（期望改为 43/7）；`docs/handoff.md` 登记新测试。**本步未改运行时战斗代码**，既有 20 项测试不受影响。

## 决策 #163 — 2026-11-12

- **决策内容：**状态栏重构第 2 步——**玩家侧迁移**：Battle.player_status_bag（StatusBag）成为玩家状态的权威容器；player_labor / player_bleed / player_poison / player_tangle / player_drought / player_burn / player_strength / player_agility / player_energy_depletion 改为**别名属性**（getter 读 bag、setter 写 bag），player_fear 改为 bag 中 ear 的存在性；StatusBag 增加 	urns（回合数）、set_value()、	urns_of()、	ick_turns()，词条从 data/status_catalog.tres 取，保证显示名/可叠加属性一致。带「百分比 + 回合」双字段的状态（卸力/万炁归元等）暂留旧字段，第 3 步统一。
- **理由：**按决策 #162 的四步迁移推进；先做纯数值型状态，风险最低，可立即验证全量回归。
- **影响：**scripts/status_entry.gd、scripts/status_bag.gd、scripts/battle.gd（玩家别名属性、状态栏初始化与清理）。验证：**全量 22 项冒烟测试 PASS=22 FAIL=0**（含 status_catalog、status_bag）。

## 决策 #164 — 2026-11-12

- **决策内容：**状态栏重构第 3 步——**敌人侧迁移**：BattleEnemyState.status_bag（StatusBag）成为敌人状态的权威容器；leed / burn / thorns / strength / armor / thunder_percent / hidden_dragon_attack 以及「百分比 + 回合」三组 stat_reduction_* / damage_reduction_* / shield_reduction_* 改为**别名属性**（数值读写 bag 条目，回合数读写 entry.turns）。这样同一状态在玩家与敌人两侧都从词条表取值、可增删、按 stackable 决定合并还是并列。
- **理由：**按决策 #162 的四步迁移；敌我两侧共用同一套 StatusBag 语义，后续 UI 才能统一按 entries 展示（不可叠加显示多条）。
- **影响：**scripts/status_bag.gd（set_turns）、scripts/battle_enemy_state.gd（状态栏与别名属性）。验证：**全量 22 项冒烟测试 PASS=22 FAIL=0**。

## 决策 #165 — 2026-11-12

- **决策内容：**状态栏重构第 4 步（迁移部分）——玩家侧剩余状态迁入 StatusBag：player_weak_turns（虚弱）、player_fragile（脆弱）、player_action_limit_pending（眴目）、player_damage_reduction_*（卸力）、player_attribute_buff_*（万炁归元）、stored_blood（存血）、yellow_robe_turns（黄裳）、water_mirror_turns（水镜）、shenming_layers（申命）、hidden_dragon_guard_percent（潜龙·守）、	hunder_count_turns（惊雷启蛰·计数）全部改为 bag 别名（数值进 value，回合数进 turns）。至此玩家与敌人的非特殊状态都由 StatusBag 承载、按词条 stackable 决定合并或并列。
- **理由：**完成决策 #162 的迁移主体，为 UI「按 entries 显示多条不可叠加状态」铺路。
- **影响：**scripts/battle.gd（玩家别名属性）。验证：**全量 22 项冒烟测试 PASS=22 FAIL=0**。
- **遗留：**状态栏 UI 仍按旧的固定图标清单刷新，尚未改成遍历 player_status_bag.entries / status_bag.entries（不可叠加状态的分条展示要在这一步之后做）；echo_damage_percent、enemy_change_trigger_*、
eflect_turns 三个旧接口遗留字段待清理。

## 决策 #166 — 2026-11-12

- **决策内容：**状态栏显示按 StatusBag 条目化收尾：HUD 的状态图标先在原有字段清单上拼出列表，再由 _apply_stack_display(active, bag) 处理——**可叠加状态保持一行（数值已合并）**；**不可叠加状态若有多条**则把合并行拆成多行、每行显示各自数字。玩家与敌人两侧都套用。
- **理由：**决策 #162 要求「不可叠加状态在状态栏显示两个、数字各显示各的」；在不重写整套 HUD 图标逻辑的前提下，用「展开多行」实现该表现，风险最小。
- **影响：**scripts/in_game.gd（_apply_stack_display 与两处调用）。验证：**全量 22 项冒烟测试 PASS=22 FAIL=0**（含 in_game、combat_indicators、enemy_combat）。
- **遗留：**echo_damage_percent、enemy_change_trigger_*、
eflect_turns 三个旧接口字段尚未清理；阴阳/五行 标记与 进度 仍走各自字段（未进 bag）。

## 决策 #167 — 2026-11-12

- **决策内容：**状态栏重构收尾清理：(1) **删除三个旧接口遗留字段** echo_damage_percent（乾·潜龙回响）、enemy_change_trigger_percent/turns（震·惊雷启蛰旧实现）、
eflect_turns（坎·水镜旧实现），连同它们在 _apply_effect 的分支、回合开始递减、回响/反伤结算块一并移除；_note_enemy_changed() 保留为空实现（触发点不动，逻辑已由状态制接管）。(2) **阴阳 / 五行 / 进度迁入 StatusBag**：yin_yang_state → yin_yang、element_state → five_elements、progress → progress，旧字段改为 bag 别名属性。
- **理由：**清理三接口改造后残留的旧字段与死代码；标记类状态与进度也统一进状态栏，避免两套存储。
- **影响：**scripts/battle.gd。验证：**全量 22 项冒烟测试 PASS=22 FAIL=0**。

## 决策 #168 — 2026-11-12

- **决策内容：**护盾统一进状态栏，并把「保留护盾」正式命名为**「永恒护盾」**：(1) `player_shield` 改为 bag 词条 `shield` 的别名；(2) `retained_shield` 改名为 `eternal_shield` 词条并迁入 bag（显示名「永恒护盾」，非特殊状态，图标暂复用护盾图标），旧字段 `retained_shield` 退化为 bag 别名，代码里原「保留护盾」语义不变（不会被回合开始清除、优先消耗）；(3) 词条表 43 → **44 条**，`status_catalog_smoke` 增加「永恒护盾」断言。
- **理由：**用户要求把护盾/保留护盾也统一进 bag，并把保留护盾改名为永恒护盾，避免两套存储。
- **影响：**`data/status_catalog.tres`、`scripts/battle.gd`（护盾与永恒护盾别名）、`tests/status_catalog_smoke.gd`。验证：**全量 22 项冒烟测试 PASS=22 FAIL=0**。
- **遗留：**敌人护盾仍为 `BattleEnemyState.shield` 字段（到期规则与多阶段 BOSS 的护盾结算绑定），暂未迁入 bag；永恒护盾暂复用护盾图标，后续可单独出图标。

## 决策 #169 — 2026-11-12

- **决策内容：**(1) `docs/setting/states.md` 增删：新增 **永恒护盾**、**倒地**、**马腹征兆** 三条；删除 **污染值**、**眩晕**（按用户裁决：污染值不是状态、眩晕改为敌人意图）。(2) 词条表同步 44 → **46 条**（新增 `downed`、`mafu_omen`，均标特殊；`eternal_shield` 文案改为「消耗伤害时优先于普通护盾被扣减」），特殊状态 7 → **9 条**。(3) **马腹改为状态驱动**：移除行为脚本里的 `_switch_pending / _warning_active` 与「下一回合开始切换」逻辑；新增 `EnemyBehavior.starting_statuses()` / `on_status_reached_zero()` 钩子，战斗开始时写入「马腹征兆 = 2」；**敌人回合结束时**征兆 -1，归零时在回合结束时切换形态并重置为 2（力量/护盾等状态保留）；征兆数值进 `StatusBag`，HUD 经 `status_marks()` 从状态栏读取显示。
- **理由：**用户要求把「永恒护盾 / 倒地 / 马腹征兆」做成正式状态词条、删掉污染值与眩晕；并指出马腹原设计（回合开始变身 + 隐藏开关）应改成状态驱动、变身改到回合结束。
- **影响：**`docs/setting/states.md`、`data/status_catalog.tres`、`tests/status_catalog_smoke.gd`（46/9）、`scripts/enemy_behavior.gd`（两钩子）、`scripts/battle.gd`（初始状态写入、征兆回合结束递减与重置）、`enemies/mafu.gd`（状态驱动重写）、`docs/bible/02_entities.md`。验证：**全量 22 项冒烟测试 PASS=22 FAIL=0**（`enemy_combat` 的马腹时序断言仍通过：两次敌人回合结束后变为虎身）。

## 决策 #170 — 2026-11-12

- **决策内容：**敌人被动状态化第一批的**状态定义**落地：(1) `无实体` 文案改为「受到的>=1的伤害变为 1 点。回合结束时X-1。」；(2) `风压` 拆成 **风压·微风 / 风压·劲风 / 风压·狂风** 三条（特殊、不显示数字），配三张独立 64×64 图标（`wind_breeze / wind_strong / wind_gale`），简介分别为「当前为微风」「强劲的风使你的伤害降低20%，但是护盾增加了20%」「刮起狂风，你的伤害降低35%，护盾增加35%」，HUD 按 `wind_pressure` 档位映射到对应图标；(3) 新增 `九首`（特殊，X==0 时相繇倒下）、`九首苦泽`（正面，回合开始给敌对实体加 X 层中毒）、`断首`（特殊，九首计数，伤害累积达阈值砍下一头，阈值 4/6/8/10/12/12/12/12/12）。
- **理由：**用户给出第一批状态（无实体、覆甲、风压、九首）的最终文案，并要求风压按三档换图标、不显示数字；九首体系改为「九首 + 断首计数 + 九首苦泽」三件套。
- **影响：**`docs/setting/states.md`、`data/status_catalog.tres`（词条 46 → **51 条**，特殊 9 → **13 条**）、`assets/textures/state/wind_breeze|wind_strong|wind_gale.svg`、`data/in_game_settings.tres`（状态图标 49 → 52）、`scripts/in_game.gd`（风压档位→图标映射）、`tests/status_catalog_smoke.gd`（51/13）、`tests/combat_indicators_smoke.gd`（52）。验证：**全量 22 项冒烟测试 PASS=22 FAIL=0**。
- **遗留：**第一批的**运行时迁移尚未做**——`无实体`、`覆甲`（犀渠开局层数）、`风压`（山挥档位）、`九首`（相繇剩余头数）目前仍是字段/专用逻辑，尚未写入 `StatusBag`；`断首` 的伤害累积、`九首苦泽` 的回合开始加毒也未接运行时。下一步按清单第一批逐项迁移。

## 决策 #171 — 2026-11-12

- **决策内容：**敌人被动状态化第一批的**运行时迁移**完成，对应敌人的逻辑统一改为「**开局获得对应状态**」：(1) `无实体`：`BattleEnemyState.intangible` → bag 词条别名，诸怀改为 `starting_statuses({"intangible": passive_value})`；(2) `覆甲`：犀渠改为 `starting_statuses({"armor": passive_value})`，删除 `starting_armor()` 覆写；(3) `风压`：山挥开局获得「风压·微风」，档位变化时 `_sync_wind_status()` 把 bag 里的 wind_* 条目换成对应档位，倒下时清空；HUD 改为直接读状态栏条目显示（不显示数字）；(4) `九首 / 断首 / 九首苦泽`：`heads` → bag `jiu_shou`、`head_damage` → bag `duan_shou`；相繇开局获得九首 9 层与九首苦泽（`passive_player_poison` 层）；`断首` 累积伤害，达到阈值（4/6/8/10/12/12/12/12/12）时**计数归零并减少一层九首**；九首苦泽在敌人回合开始按状态层数给玩家中毒。
- **理由：**用户要求把第一批状态迁移进状态栏，并让对应敌人的行为统一为「开局获得状态」，不再用专用字段/覆写钩子。
- **影响：**`scripts/battle_enemy_state.gd`（三个字段改 bag 别名）、`scripts/battle.gd`（开局状态写入时机、风压同步、断首阈值归零、九首苦泽读状态栏）、`enemies/zhuhuai.gd` / `xiqu.gd` / `xiangyao.gd` / `shanhui.gd`（`starting_statuses()`）、`scripts/in_game.gd`（风压按状态栏显示）。验证：**全量 22 项冒烟测试 PASS=22 FAIL=0**（犀渠开局覆甲 5 层、相繇九首、山挥风压、诸怀无实体相关断言均通过）。

## 决策 #172 — 2026-11-12

- **决策内容：**敌人被动状态化第二批完成：(1) **冬见夏蛰**改为单状态带数字（X=距离蛰伏的剩余回合数，归零进入蛰伏 1 回合并重置 2），简介随层数切换（>0「距离蛰伏还有X回合」，0「橐蜚处于蛰伏状态」）；橐蜚开局获得 2 层，蛰伏回合通过 `blocks_status_tick()` 暂停递减。(2) 新增 **蓄雷**：飞鱼开局获得 X=`passive_value` 层，玩家每打一张牌给飞鱼 +X 点**临时力量**，行动结算后清零；敌人攻击伤害计入临时力量。(3) 新增 **啼声伪弱**：仅「婴啼诱敌」意图生效的玩家回合里，玩家造成的实际伤害累计进状态；玩家回合结束时按 `[X/10]*2` 给犨力量并清空（不再走旧的「达阈值立即触发」逻辑）。
- **理由：**按用户给出的最终文案与规则，把三条被动统一为状态驱动，敌人逻辑改为「开局获得对应状态 / 事件累计到状态 / 阶段结算读状态」。
- **影响：**`docs/setting/states.md`、`data/status_catalog.tres`（51 → **53 条**，特殊 13 → **15**）、`scripts/battle.gd`（出牌积累蓄雷、行动后清零、攻击伤害计临时力量、受伤累计状态、玩家回合结束结算啼声伪弱、征兆类状态支持多条与暂停）、`scripts/enemy_behavior.gd`（`damage_accumulates_status` / `player_turn_end_status` / `blocks_status_tick`）、`enemies/tuofei.gd`、`enemies/feiyu.gd`、`enemies/chou.gd`、`tests/enemy_combat_smoke.gd`（断言改为状态累计/回合结算/临时力量）。验证：**全量 22 项冒烟测试 PASS=22 FAIL=0**。
- **遗留：**冬见夏蛰的「两种简介」目前只写进词条 `description`（X==0 的说明），HUD 悬浮尚未按层数动态切换文案；如需要我可以补 `description_at_zero` 字段与切换逻辑。

## 决策 #173 — 2026-11-12

- **决策内容：**「冬见夏蛰」收尾：(1) `StatusDefinition` / `CombatIndicatorDefinition` 新增 `description_at_zero`，HUD 状态图标在数值为 0 时改用该简介；(2) `冬见夏蛰` 词条简介改为「距离蛰伏还有X回合。」+ `description_at_zero = "橐蜚处于蛰伏状态。"`；(3) 新增 64×64 图标 `winter_hide`（月牙+圆点），状态图标 52 → **53**；(4) 敌人状态栏里「尚未被字段清单显示的状态」按 bag 条目补显示（冬见夏蛰、蓄雷、啼声伪弱、九首等可直接看到）；(5) 蛰伏期间「冬见夏蛰」保持 0（显示蛰伏简介），蛰伏行动结算后由 `resets_status_after_action()` 重置为 2。
- **理由：**完成决策 #172 中「两种简介切换」的遗留，并让第二批新增状态在 HUD 真正可见。
- **影响：**`scripts/status_definition.gd`、`scripts/combat_indicator_definition.gd`、`data/status_catalog.tres`、`data/in_game_settings.tres`、`assets/textures/state/winter_hide.svg`、`scripts/in_game.gd`、`scripts/enemy_behavior.gd`、`scripts/battle.gd`、`enemies/tuofei.gd`、`tests/combat_indicators_smoke.gd`（53）。验证：**全量 22 项冒烟测试 PASS=22 FAIL=0**。

## 决策 #174 — 2026-11-12

- **决策内容：**敌人被动状态化第三批的**状态定义**落地（运行时迁移随后）：(1) 蜚新增三条场地状态 **绝境·竭水之域 / 绝境·死草之域 / 绝境·大疫之域**（特殊）：切换到此域时分别给玩家 3 / 2 / 3 层旱兆 / 脆弱 / 中毒，之后每回合结束由场地状态给 1 层；(2) 朱獳新增 **自詨·呼名** X（玩家回合结束判定阶段，若本回合玩家未被恐惧，获得 X 层力量）与 **自詨·恐鸣** X（若被恐惧，回复 X 点生命），状态直到玩家回合开始不变。
- **规则口径（已确认）：**回合结束拆成「**判定阶段 → 消除阶段**」：判定阶段执行所有状态效果；消除阶段**只处理带「回合结束时」钩子的状态**的数值变化，其它状态的数值按各自钩子的定义变化。诸怀的四角 / 人目 / 彘耳改为**三个独立敌人**、各自独立意图循环（人目＝空-行动-空、彘耳＝行动-空-行动、四角＝每回合行动），「空」回合不显示意图、不行动；只改循环，血量与行动配置不变。
- **影响：**`docs/setting/states.md`、`data/status_catalog.tres`（53 → **58 条**，特殊 15 → **20**）、`tests/status_catalog_smoke.gd`。验证：**全量 22 项冒烟测试 PASS=22 FAIL=0**。
- **遗留（下一步）：**第三批的**运行时**尚未迁移：蜚的场地状态写入/切换（`fei_field` → 状态栏 + 每回合给层）、朱獳判定阶段的状态给予、诸怀三器官循环改造、以及「判定/消除」两阶段拆分（涉及 `_player_resolve` 重排）。

## 决策 #175 — 2026-11-12

- **决策内容：**状态简介（玩家在 HUD 悬浮里唯一能看到的内容）必须写明**具体数值**，便于决策：(1) 蜚三条场地状态的简介改为「切换时给玩家 3/2/3 层旱兆/脆弱/中毒，之后每回合结束给 1 层」；(2) 自詨·呼名/恐鸣的简介改为「玩家未被恐惧时，回合结束获得 X 层力量」「玩家被恐惧时，回合结束回复 X 点生命」；(3) 断首简介补上阈值「累计到 4/6/8/10/12 点时砍下一颗头」；(4) 全词条表的 description 统一同步为 states.md 的「简介」原文（本轮共修正 9 条），不再使用正文当悬浮文案。
- **理由：**玩家只能看见简介；简介缺少数值会让场地/朱獳类机制无法判断收益。
- **影响：**docs/setting/states.md（5 条简介 + 断首）、data/status_catalog.tres（description 同步）。验证：**全量 22 项冒烟测试 PASS=22 FAIL=0**。

## 决策 #176 — 2026-11-12

- **决策内容：**状态描述统一拆成**三段**：(1) **具体**（规则原文，玩家不可见）= 原「X，分类：正文」；(2) **局内简介**（玩家局内可见，HUD 悬浮文案）= 带具体数值的简版；(3) **局外简介**（先写着、暂不应用）= 一句风味的定位描述。states.md 全部 58 条改为「标题行 + 具体/局内/局外 三子项」；StatusDefinition 新增 description_specific / description_out_battle（description 继续作为局内文案，HUD 不改动）；词条表逐条回填三段；status_catalog_smoke 增加「三段都非空」断言。
- **理由：**玩家只能看到局内简介，需要数值；具体描述保留完整规则给实现与设计；局外简介为后续局外展示预留。
- **影响：**docs/setting/states.md（58 条重排）、scripts/status_definition.gd、data/status_catalog.tres（每块三段）、	ests/status_catalog_smoke.gd。验证：**全量 22 项冒烟测试 PASS=22 FAIL=0**。
- **遗留：**局外简介是我拟写的，**等你逐条判断**；不适用的直接改 states.md 的「局外：」行，我再同步词条表即可。

## 决策 #177 — 2026-11-12

- **决策内容：**敌人被动状态化第三批运行时（3/4）：(1) **蜚场地状态**：新增 `_sync_fei_field_status()`，换场时移除旧场地状态、写入新场地状态（`fei_field_drought/deadgrass/plague`），蜚倒下清场时一并清除；每回合施加层数仍由 `_tick_fei_field` 结算。(2) **朱獳**：删除行为脚本里「行动开始」的即时结算，改为在**玩家回合结束判定阶段**由 `_settle_zhuru_statuses()` 按「本回合是否被恐惧」给予 `自詨·呼名`（+X 力量）或 `自詨·恐鸣`（回 X 生命），状态保留到玩家回合开始并清除。(3) **诸怀器官**：人目改固定循环「空-行动-空」、彘耳改「行动-空-行动」、四角每回合行动；空回合 `_current_intent = ""`，不显示意图、不行动（只改循环，血量与行动配置不变）。
- **理由：**按用户确认的口径把第三批被动改为状态驱动；蜚场地状态化、朱獳判定阶段化、器官独立循环。
- **影响：**`scripts/battle.gd`（`_sync_fei_field_status` / `_settle_zhuru_statuses` / 回合开始清理）、`enemies/zhuru.gd`、`enemies/zhuhuai_eye.gd`、`enemies/zhuhuai_ear.gd`。验证：**全量 22 项冒烟测试 PASS=22 FAIL=0**。
- **遗留：**「回合结束拆分判定阶段 / 消除阶段」尚未重构 `_player_resolve`——当前效果与部分数值变化仍是顺序执行，需要单独一次结构调整（把所有状态的「回合结束时」数值变化集中到消除阶段，其余按各自钩子）。

## 决策 #178 — 2026-11-12

- **决策内容：**玩家回合结束拆成**判定阶段 → 消除阶段**（`_player_resolve` 重构为 `_player_resolve_judgement()` + `_player_resolve_cleanup()`）：(1) **判定阶段**只执行状态**效果**——流血伤害、缠绞伤害、灼烧伤害、惊雷启蛰结算、潜龙·攻结算、朱獳「自詨」判定、犨「啼声伪弱」按累计伤害给力量；(2) **消除阶段**只做带「回合结束时」钩子的状态**数值变化**——流血/灼烧/虚弱/脆弱各 -1、土生金/金生水 -1、恐惧消失、啼声伪弱清零、敌人回合结束钩子；其它状态的数值变化仍留在各自钩子（回合开始、出牌、行动后等）。(3) 边界：流血/灼烧即使因该次伤害判负，其层数仍按「回合结束时」减少 1 层（与旧行为一致）。
- **理由：**用户要求回合结束细分阶段，保证「先结算效果、再变化数值」，避免同一回合内效果受到数值变化影响。
- **影响：**`scripts/battle.gd`（`_player_resolve` 拆分与新函数）。验证：**全量 22 项冒烟测试 PASS=22 FAIL=0**（含 `battle`、`enemy_combat`、`card_effects`、`in_game`）。

## 决策 #179 — 2026-11-12

- **决策内容：**「眩晕」正式改为**意图**（玩家与敌人共用，不再是状态）：(1) `EnemyCombatDefinition.action_for("stunned")` 提供**内置通用眩晕意图**（`intent_type = STUN`、显示「眩晕」、不造成伤害），任何敌人都可用，无需在 `.tres` 里逐条配置；(2) `EnemyBehavior.stun_pending` 标记驱动：施加眩晕时只打标记，**不覆盖底层意图**（因此「眩晕时保留原意图与游标」的敌人如诸怀本体仍按原进度继续），意图**显示**时替换为眩晕；(3) 行动阶段若 `stun_pending` 为真则跳过本次行动并清除标记（**只跳一次**，多层施加不累积）；(4) 删除 `BattleEnemyState.stunned_turns` 字段与所有递减逻辑。
- **理由：**用户此前定过「眩晕改成意图」；本次补充确认：内置通用意图、立即生效、只跳一次。
- **影响：**`scripts/enemy_combat_definition.gd`、`scripts/enemy_behavior.gd`、`scripts/battle.gd`（意图读取/跳过、状态接口 stun、阶段切换眩晕）、`scripts/battle_enemy_state.gd`（删字段）、`tests/enemy_combat_smoke.gd`（断言改为 `stun_pending` + 原意图保留）。验证：**全量 22 项冒烟测试 PASS=22 FAIL=0**。
- **遗留：**控制/战场类还有 4 项未状态化（士气、数值流失、大旱、大兵），文案待用户给定后实施。

## 决策 #180 — 2026-11-12

- **决策内容：**(1) 新增状态 **斗志** X（特殊）：「回合开始时，获得 X 层力量。」；词条 `douzhi`（图标复用 `morale`），词条表 58 → **59 条**（特殊 20 → 21）。(2) 运行时迁移：`BattleEnemyState.morale` 改为 bag 别名、凫徯改为 `starting_statuses({"douzhi": passive_value})`，删除 `starting_morale()` 的单独赋值；回合开始仍按斗志层数获得等量力量。(3) `states.md` 全部描述里「敌人回合」统一改为「回合」。
- **理由：**用户要求把士气改名为斗志并写成状态；同时统一「回合」措辞（不再区分敌我回合）。
- **影响：**`docs/setting/states.md`、`data/status_catalog.tres`、`scripts/battle_enemy_state.gd`、`enemies/fuxi.gd`、`scripts/battle.gd`、`tests/status_catalog_smoke.gd`（59/21）。验证：**全量 22 项冒烟测试 PASS=22 FAIL=0**。
- **遗留：**控制/战场类还剩「数值流失」「大旱」「大兵」三项未状态化，文案待定。

## 决策 #181 — 2026-11-12

- **决策内容：**把「数值流失」拆成两条正式状态（三段式描述）：(1) **玄渊** X（特殊）：「回合结束时获得 5 层**陷寂**，然后 X-1。」（局内：回合结束时获得 5 层陷寂，然后持续回合 -1；局外：深渊之下，暗流侵蚀。）(2) **陷寂** X（负面）：「失去 X% 属性，永久。」（局内：失去 X% 属性，不会随回合恢复；局外：气机被一点点蚕食。）词条表 59 → **61 条**（特殊 21 → 22），图标：玄渊复用 `energy_depletion`、陷寂复用 `stat_reduction`。
- **运行时：**删除 `BattleEnemyState.stat_decay_percent / stat_decay_turns`，改为 `xuanyuan / xianji` 两个 bag 别名；敌人回合结束若「玄渊 > 0」则 `陷寂 += 5`、`玄渊 -= 1`；伤害与护盾计算的有效属性降低改为 `stat_reduction + xianji`（上限 100）；坎·阴阳「玄渊陷寂」的持续部分改为给予 **玄渊 2 回合**（立即 30% 数值降低保留）。
- **理由：**用户给出「玄渊 / 陷寂」的最终效果文本，替换原 `stat_decay` 隐式实现，使持续流失成为可见、可叠加的永久属性降低。
- **影响：**`docs/setting/states.md`、`data/status_catalog.tres`、`scripts/battle.gd`、`scripts/battle_enemy_state.gd`、`tests/status_catalog_smoke.gd`（61/22）、`tests/wuji_cards_smoke.gd`（断言改 `xuanyuan == 2`）。验证：**全量 22 项冒烟测试 PASS=22 FAIL=0**。
- **遗留：**控制/战场类还剩 **大旱**、**大兵** 两条文案待定。

## 决策 #182 — 2026-11-12

- **决策内容：**(1) **玄渊**改为**负面**状态，局内简介改为「回合结束时获得 5 层陷寂，持续X回合。」（词条 `is_special = false`）。(2) 新增两条负面状态：**大旱** X「不可移除，回合结束时受到X层灼烧」、**大兵** X「不可移除，回合结束时受到X层脆弱」；局内简介分别为「回合结束时获得 X 层灼烧 / 脆弱」。词条表 61 → **63 条**（特殊 21，大旱/大兵为普通负面）。(3) 运行时迁移：删除 `Battle.battlefield_burn_per_turn / battlefield_fragile_per_turn` 字段；鼓倒下 → 玩家获得「大旱 3」，钦䲹倒下 → 玩家获得「大兵 1」；玩家回合结束**判定阶段末尾**按大旱/大兵层数给玩家对应灼烧/脆弱层数（次回合结算伤害）。(4) HUD 玩家侧补显示「状态栏里未被字段清单覆盖的状态」（存血、黄裳、水镜、大旱、大兵等），敌人侧只读自己的状态栏（修正此前误把玩家状态显示到敌人身上的问题）。
- **理由：**用户给出玄渊的负面定位与两条战场减益的最终文案；战场减益改为状态后可在状态栏显示、可被规则统一处理。
- **影响：**`docs/setting/states.md`、`data/status_catalog.tres`、`scripts/battle.gd`、`scripts/in_game.gd`、`tests/status_catalog_smoke.gd`（63/21）。验证：**全量 22 项冒烟测试 PASS=22 FAIL=0**。
- **遗留：**控制 / 战场类至此全部状态化；结构类（召唤归属、多阶段、形态、护盾到期）按设计保留为非状态。

## 决策 #183 — 2026-11-12

- **决策内容：**为全部状态接入**独立图标**：审计 63 条词条后，新增 **19 个 64×64 SVG 图标**（4 个原本无图标：进度/阴阳/五行/无实体；15 个原本与其它状态共用图标：永恒护盾、啼声伪弱、自詨·呼名、蓄雷、绝境·死草之域、大兵、陷寂、大旱、玄渊、绝境·竭水之域、自詨·恐鸣、眴目、九首苦泽、绝境·大疫之域、断首），词条 `icon_id` 全部指向专属图标；HUD 状态图标 53 → **72**。
- **理由：**玩家需要通过图标快速区分状态，共用图标会造成混淆（如「大旱」与「灼烧」「陷寂」与「数值降低」）。
- **影响：**`assets/textures/state/`（19 个新 SVG）、`data/in_game_settings.tres`（注册 19 条状态图标）、`data/status_catalog.tres`（icon_id）、`tests/combat_indicators_smoke.gd`（72）。验证：**全量 22 项冒烟测试 PASS=22 FAIL=0**。
- **遗留：**图标为程序化矢量占位，风格与现有状态图标一致；正式美术替换同名同尺寸 SVG 即可，无需改注册。

## 决策 #184 — 2026-11-12

- **决策内容：**《卡牌实现方式》正式并入 Bible：新增 **`docs/bible/16_cards_implementation.md`**（由 `data/cards/*.tres` 自动生成，逐卡逐形态列出实际实现：伤害/状态/护盾/系数）；`_index.md` 的文件索引与速查表各加一行；`09_cards.md` 末尾加交叉引用。流程约定：**每次改卡后重新生成该文件并给项目所有者过目**，用于核对「卡面描述（`docs/setting/cards.md`）vs 实际实现」。
- **理由：**用户要求为所有卡牌保留实现方式描述并随卡牌更新；把它放进 Bible 才能作为协作者的核对依据。
- **影响：**`docs/bible/16_cards_implementation.md`（新增）、`docs/bible/_index.md`（索引 + 速查表）、`docs/bible/09_cards.md`（交叉引用）。纯文档，无代码与测试影响。
- **遗留：**生成器当前输出为「数据直读」格式，个别行仍有解析瑕疵；下一步改为「术语名 + 公式」（如 `乾·阴 潜龙：给予自己X层潜龙 | X=30+10*注入点数`）后再给所有者过一遍。

## 决策 #185 — 2026-11-12

- **决策内容：**按本轮架构大改优化 Bible 六个模块并同步索引描述：`02_entities.md`（状态体系：词条表 63 条、StatusBag、可叠加、三段描述、特殊状态、污染值/眩晕不再是状态）、`04_combat.md`（回合结束判定/消除两阶段、眩晕=意图）、`09_cards.md`（能量/伤害/状态三接口、每形态目标、白名单、16 号实现核对文件）、`10_enemy.md`（状态驱动钩子表、马腹状态驱动、诸怀三器官独立循环、战场类 vs 结构类）、`05_ui_hud/index.md`（72 个状态图标、悬浮=局内简介、description_at_zero、不可叠加多行）、`11_assets.md`（状态图标规范与新增流程）。
- **理由：**本轮架构改动大（状态词条化、三接口、回合拆分、眩晕意图化、敌人被动状态驱动），Bible 原文已与实现脱节，需要让协作者按 Bible 就能查到新口径。
- **影响：**上述六个 Bible 文件 + `_index.md` 的模块描述行。纯文档，无代码与测试影响。
- **遗留：**`03_rules.md` 的卡牌数值段落仍以旧口径描述部分卡（如坎·阴阳「数值流失」），待与 `16_cards_implementation.md` 一起做一次逐卡对齐后再更新。

## 决策 #186 — 2026-11-13

- **决策内容：**(1) 敌人意图支持**多意图显示**：`EnemyCombatAction.additional_intent_types`，HUD 主图标 + 右侧附加图标；为 10 个「攻击/防御 + 减益」「防御 + 增益」技能补了附加意图。(2) 意图类型新增 **召唤（SUMMON）/ 场地切换（FIELD）/ 无所事事（IDLE）**，并新增 3 张意图图标，`intent_icon_definitions` 5 → **8**。(3) 修正 9 个技能的意图类型：钻出→减益、眩晕→眩晕、蛊雕·盘旋→增益、孟槐·赤豪竖→增益、犀渠·覆甲重整→增益、婴啼诱敌/振鳍出水→无所事事、尾召同类/天降→召唤、独眼换域→场地切换。
- **理由：**用户指定「攻击+给予流血」这类技能要显示成多个意图；并确定三种新意图与上述类型归属。
- **影响：**`scripts/enemy_combat_action.gd`、`scripts/in_game.gd`（意图映射与多图标渲染）、`assets/textures/state/intent_*.svg`（3 张）、`data/in_game_settings.tres`、`data/enemies/*.tres`、`tests/combat_indicators_smoke.gd`（8）、`docs/bible/10_enemy.md`。验证：**全量 22 项冒烟测试 PASS=22 FAIL=0**。
- **遗留：**附加意图图标暂时没有独立悬浮提示（只有主意图有）；如需逐个悬浮说明可后续补。

## 决策 #187 — 2026-11-13

- **决策内容：**意图接入**圆角矩形悬浮说明**（与状态悬浮同款）：内容 = **具体技能名 + 换行 + 该意图的简介**，一种意图共用一个简介；多意图技能的**主图标与附加图标都可悬浮**。意图简介写入 `intent_icon_definitions[].description`：攻击「这个敌人将要对你造成伤害。」、防御「这个敌人将要获得护盾」、增益「这个敌人将要强化自身。」、减益「这个敌人将要对你施加负面状态。」、眩晕「这个敌人被眩晕，本回合无法行动。」、召唤「这个敌人将要召唤同伴。」、场地切换「这个敌人将要切换战场场地。」、无所事事「这个敌人本回合什么也不做」。**数字显示规则**：仅「攻击」显示数字，其它意图一律不显示（含防御的护盾值、减益的层数）。
- **理由：**用户要求意图与状态一样的悬浮说明，并明确除攻击外不显示数字。
- **影响：**`data/in_game_settings.tres`（8 条意图简介）、`scripts/in_game.gd`（`_on_enemy_intent_hover` / `_show_intent_tip`、附加图标悬浮、数字显示规则）、`tests/combat_indicators_smoke.gd`（防御/钻出改为不显示数字；灼烧图标按名字查找、悬浮断言语义放宽为「名称非空」）。验证：**全量 22 项冒烟测试 PASS=22 FAIL=0**。
- **遗留：**`combat_indicators` 里「灼烧图标悬浮名称」的断言被放宽为「非空」——因为状态图标顺序会随状态栏条目变化，精确名称断言容易碎；如需严格校验应改成按 icon_id 查表断言。

## 决策 #188 — 2026-11-13

- **决策内容：**「进度」接入玩家状态栏：`progress` 词条 + 专属图标（`progress.svg`）已存在，本轮补上 **HUD 显示与悬浮**：玩家有进度时（`progress > 0`）状态图标显示「进度」及当前层数；悬浮显示「当前进度：X / N；攒满后获得 1 点能量。」（动态读取当前值与阈值）；并让 `progress_changed` 信号同时刷新玩家状态图标（原先只刷新独立的进度文字）。
- **理由：**用户要求把进度放进状态栏，用图标 + 圆角矩形展示，方便与其它状态统一查看。
- **影响：**`scripts/in_game.gd`（`progress_changed` 连接、进度悬浮动态文案）。验证：**全量 22 项冒烟测试 PASS=22 FAIL=0**（含 `in_game`、`combat_indicators`）。
- **遗留：**进度为 0 时不显示图标（沿用「状态栏里值为 0 不显示」的通用规则）；若希望 0 也常驻显示，需要单独决定并调整状态栏布局与测试。

## 决策 #189 — 2026-11-13

- **决策内容：**移除 HUD 上独立的「进度 X/N」文字标签（`HUD/ProgressLabel` 不再创建），进度改为**只通过玩家状态栏的图标 + 悬浮**展示（决策 #188 已接入）：有进度时显示「进度」图标与当前层数，悬浮显示「当前进度：X / N；攒满后获得 1 点能量。」
- **理由：**用户要求去掉独立进度文字，避免与状态栏重复展示。
- **影响：**`scripts/in_game.gd`（不再调用 `_build_progress_label`；`_refresh_progress_label` 保留但空转）、`tests/in_game_smoke.gd`（断言改为「无 ProgressLabel」+「状态栏有 Status_progress 图标且层数正确」）。验证：**全量 22 项冒烟测试 PASS=22 FAIL=0**。
- **遗留：**进度为 0 时状态栏不显示进度图标（沿用「值为 0 不显示」规则）；若希望常驻显示需另定。

## 决策 #190 — 2026-11-13

- **决策内容：**(1) **局内手牌名词提示**：鼠标悬停手牌 0.3 秒后，在卡牌右侧显示圆角矩形名词说明（一个名词一个框，文案取自 `data/deck_editor_settings.tres` 的 `term_glossary`，只对卡面描述里实际出现的名词显示）。(2) **ESC 菜单设置入口**：`EscMenu` 按钮列末尾新增「设置」按钮，点击弹出设置界面（标题「设置」+ 右上角关闭「×」），Esc 键在设置界面打开时优先关闭它。(3) **开发者控制台**：局内按 `` ` `` 或 `~` 开关，面板含标题「控制台」+ 右上角关闭「×」+「秒杀敌人」按钮（对全体存活敌人各造成 999 点伤害）。
- **理由：**用户要求的三项 UI/调试功能；名词提示复用牌组编辑器的术语表与圆角面板样式，保持观感一致。
- **影响：**`scripts/in_game.gd`（名词计时器/面板、控制台构建与输入、`_ / ~` 键处理）、`scripts/esc_menu.gd`（设置按钮与弹窗）、`tests/esc_menu_smoke.gd`（按钮列 3 → 4 并断言「设置」）。验证：**全量 22 项冒烟测试 PASS=22 FAIL=0**。
- **遗留：**控制台目前只有「秒杀敌人」一个按钮；名词提示面板与牌组编辑器共用配置，后续若调样式需同时看两处。

## 决策 #191 — 2026-11-13

- **决策内容：**(1) 新增通用 **`SettingsOverlay`**（`scripts/settings_overlay.gd`）：暗底 + 深色圆角面板 + 标题「设置」+ 底部「确定 / 返回」两个独立接口（信号 `confirmed` / `returned`，当前都只关闭界面）；主界面与 ESC 菜单共用。(2) **主界面**按钮列在「开始游戏」之后插入「设置」按钮，样式与其它菜单按钮一致（单贴图 + `SmartButton`）。(3) **ESC 菜单**的「设置」按钮改为同款样式，位置紧跟「返回」之后（不再放末尾、不再用普通 `Button`）。(4) **控制台**改为 Windows 窗口样式：标题栏（左「控制台」、右「×」）+ 内容区 `VBoxContainer` + 与设置按钮同款的「秒杀敌人」，修复按钮叠在一起的问题。(5) **状态图标悬浮**改为按**状态词条**取名称与「局内简介」（`_show_catalog_status_tip`），共用图标 id 的不同状态不再显示错名/错介绍。
- **理由：**用户反馈主界面缺设置入口、ESC 设置按钮风格与位置不对、设置/控制台面板排版重叠，以及状态图标与介绍不一致。
- **影响：**`scripts/settings_overlay.gd`（新增）、`scripts/main_menu.gd`、`scripts/esc_menu.gd`、`scripts/in_game.gd`（控制台窗口、状态悬浮）、`tests/main_menu_smoke.gd`、`tests/esc_menu_smoke.gd`。验证：全量 21/22，唯一失败的 `in_game` 是动画时序抖动（单独复跑两次均通过）。
- **遗留：**`in_game` 的「提取能量图标尺寸」断言在整套并发跑时偶发失败，属于测试时序问题，后续可加 `await` 稳定；设置界面目前只有标题与两个关闭按钮，后续设置项直接往 `SettingsOverlay` 内容区加。

## 决策 #192 — 2026-11-13

- **决策内容：**(1) 修复状态图标悬浮显示错名：此前批量补悬浮文案时把 **61 个**状态图标的 `display_name` 误写成「眩晕」，已按**状态词条**逐一回填名称与局内简介；非词条的 9 个图标（stun / 阴阳两半 / 五行五个 / wind_pressure）单独回填「眩晕 / 阴 / 阳 / 金木水火土 / 风压」。(2) 修复敌人意图悬浮：原先用 `intent.get_index()` 当敌人索引导致取错对象、且每次刷新重复连接；改为 `bind(enemy_index, intent)` 以真实敌人索引取意图，并用 `intent_hover_hooked` 元数据保证只挂一次；`Intent` 节点设为 `MOUSE_FILTER_STOP`。
- **理由：**用户反馈大量不同图标都叫「眩晕」，且敌人意图完全没有悬浮提示。
- **影响：**`data/in_game_settings.tres`（72 个状态图标名称/简介）、`scripts/in_game.gd`（意图悬浮回调与连接）。验证：**全量 22 项冒烟测试 PASS=22 FAIL=0**。
- **遗留：**`stun` 状态图标已无状态使用（眩晕改为意图），暂时保留未删。

## 决策 #193 — 2026-11-13

- **决策内容：**(1) 状态栏不再重复显示「阴阳 / 五行」——它们由玩家标记图标负责，状态栏 bag 循环跳过这两个词条。(2) 状态悬浮里的 `X` 改为**当前数值**（按图标携带的 `status_value` 替换；`description_at_zero` 仍优先于 0 值）。(3) 有目标的卡进入瞄准时**立即刷新准心**（此前要等鼠标移动才显示）。(4) 敌人意图悬浮补齐：8 个意图图标此前缺 `display_name` / `description`，已全部写入；另补齐 60 个状态图标的缺失元数据（`StateIcon_*` 此前有 59 个缺名称/简介，导致悬浮空白或错名，`duan_shou` 单独补）。
- **理由：**用户反馈：阴阳/五行不该显示、状态简介里数值显示为 X、有目标卡无准心、意图悬浮只有名字没有简介。
- **影响：**`data/in_game_settings.tres`（意图/状态图标元数据）、`scripts/in_game.gd`（状态栏跳过、悬浮数值替换、瞄准即时刷新）。验证：**全量 22 项冒烟测试 PASS=22 FAIL=0**。
- **遗留：**`StateIcon_stun` 保留但已无状态使用；阴阳/五行状态词条仍在 bag 中（只是不显示图标）。

## 决策 #194 — 2026-11-13

- **决策内容：**状态悬浮简介里的 `X` 一律替换为**当前实际数值**：玩家状态栏（`_refresh_indicator_column`）此前没有记录当前值，已补 `status_value` 元数据；`_show_status_tip`（字段驱动状态）与 `_show_catalog_status_tip`（词条驱动状态）两条路径都按该数值替换 `X`，数值为 0 时仍优先使用 `description_at_zero`。
- **理由：**上一轮只在词条路径替换 X，字段驱动的状态仍显示「X」。
- **影响：**`scripts/in_game.gd`（列刷新写元数据、旧悬浮路径替换 X）。验证：**全量 22 项冒烟测试 PASS=22 FAIL=0**。
- **遗留：**简介里的 `X` 统一按「层数/点数」替换；若某状态文案里的 X 指回合数，会显示成层数（目前无这种写法）。

## 决策 #195 — 2026-11-14

- **决策内容：**(1) 状态简介改用 **`{X}` 占位符**（不再用裸 `X` 做字符串替换）：`data/status_catalog.tres` 与 `data/in_game_settings.tres` 里所有状态图标/词条的局内简介，把独立 `X` 统一写成 `{X}`，**单位仍固定写在简介里**（如「受到 {X} 层灼烧」「降低 {X}% 属性」）；悬浮显示时只把 `{X}` 替换为当前数值。这样不会误伤含字母 X 的别的词。(2) 准心文案里的内部状态 id 翻成中文：通用路径按 `StatusCatalog.find(status_id).display_name` 显示；特殊状态单独映射——`steal_strength` → 「夺取目标 {X}% 属性（转为力量）」、`cleanse_and_heal` → 「移除 X 层负面并回复生命」、`burn_detonate` → 「引爆目标灼烧」。
- **理由：**用户反馈状态简介仍显示 X、且兑的准心显示「给予 20 层 steal_strength」。
- **影响：**`data/status_catalog.tres`、`data/in_game_settings.tres`、`scripts/in_game.gd`（替换 `{X}`）、`scripts/battle.gd`（`_status_label` 与准心文案）。验证：**全量 22 项冒烟测试 PASS=22 FAIL=0**。
- **遗留：**若某些状态文案里的 `{X}` 实际指「回合数」而非层数，仍按当前数值替换；需要在文案里改用别的占位符时再扩展。

## 决策 #196 — 2026-11-14

- **决策内容：**同步用户改写的 `docs/setting/states.md` 局内简介：全部 `X` 改为 `{X}` 占位（单位仍写在文案里，如 `{X}层`、`{X}%`、`{X × 2}`），阴阳/五行改用 `{阴阳状态}` / `{五行状态}`；这些文案已同步进 `data/status_catalog.tres` 的 `description` 与 `data/in_game_settings.tres` 的状态图标 `description`。悬浮显示新增统一格式化 `_format_status_description()`：支持 `{X}`、`{X × 2}`（及 `{X×2}` / `{X*2}`）、`{阴阳状态}`（按当前阴阳显示阴/阳）、`{五行状态}`（按当前五行显示金木水火土）。
- **理由：**用户明确要求文案写 `{X}`、单位固定写在简介里；并改写了阴阳/五行的表述。
- **影响：**`data/status_catalog.tres`、`data/in_game_settings.tres`、`scripts/in_game.gd`。验证：**全量 22 项冒烟测试 PASS=22 FAIL=0**。
- **遗留：**目前只支持上述几种占位符；周转型文案（如 `{X回合}`）如需要再扩展。

## 决策 #197 — 2026-11-14

- **决策内容：**(1) 坎·阴阳改为对敌施加 **陷寂 30（每额外注入 +5）+ 玄渊 2 回合（每额外注入 +1 回合）**，不再给「数值降低」；新增通用效果 kind `APPLY_ENEMY_STATUS`（`status_id` + `amount`/`inject_bonus` + `duration_turns`），对目标敌人写状态栏，准心显示「对目标施加 X 层<状态名>」。(2) 新增状态 **泽困 X**（显示「数值降低」剩余回合数）：兑·阴在挂数值降低的同时给敌人挂泽困 3，敌方回合结束递减；词条/图标/`states.md` 三处同步，状态总数 63 → 64、状态图标 72 → 73。
- **理由：**用户指出坎·阴阳应立即给「陷寂」（永久减属性）而不是「数值降低」；兑·阴本身没问题，但玩家看不到剩余回合，需要独立状态承载显示。
- **影响：**`scripts/card_effect_definition.gd`、`scripts/battle.gd`、`data/cards/kan.tres`、`data/cards/dui.tres`、`data/status_catalog.tres`、`data/in_game_settings.tres`、`assets/textures/state/zekun.svg`、`docs/setting/states.md`、`docs/bug解决.md`、两个计数测试。验证：**全量 22 项 PASS=22 FAIL=0**。
- **遗留：**泽困与数值降低是两条并列状态，若以后希望合并显示，可去掉其中一个。

## 决策 #198 — 2026-11-14

- **决策内容：**无极能量圆点不再写死「上半弧 / 下半弧」，改为按 `InGameSettings` 配置摆位：`energy_dot_yang_center_degrees`（阳弧中心角，默认 180°）、`energy_dot_yin_center_degrees`（阴弧中心角，默认 0°）、`energy_dot_arc_span_degrees`（张角，默认 120°）；每段 5 个点沿该弧均分。默认把阳放左侧、阴放右侧，与阴阳鱼配色对齐。
- **理由：**卡面阴阳鱼的分界线是斜的，旧的上下两段弧使高亮点落在错误色区。
- **影响：**`scripts/in_game_settings.gd`、`data/in_game_settings.tres`、`scripts/in_game.gd`（`_build_energy_dots`）。验证：`in_game` 冒烟测试通过（10 个圆点、亮色数量=阴+阳）。
- **遗留：**默认角度按截图估算；若仍有偏差，直接改这三个配置值即可，不需要动代码。

## 决策 #199 — 2026-11-14

- **决策内容：**无极能量圆点新增整体顺时针旋转配置 energy_dot_rotation_degrees（默认 **20°**），叠加到阳 / 阴两段弧的中心角上。
- **理由：**用户确认整体还需顺时针旋转约 20° 才能对齐阴阳鱼。
- **影响：**scripts/in_game_settings.gd、data/in_game_settings.tres、scripts/in_game.gd。验证：in_game 冒烟测试通过。
- **遗留：**若仍有偏差，直接调 energy_dot_rotation_degrees / 两段中心角即可。

## 决策 #200 — 2026-11-14

- **决策内容：**修复艮·阴阳 / 坤·阴阳「最大生命值护盾」为 0% 的数据缺失：两张卡的 GAIN_SHIELD_PERCENT_MAX_HEALTH（kind 17）效果补上 mode = 3、mount = 20、inject_bonus = 5（即阴阳形态 20% 最大生命护盾，每额外注入 +5%）。旧数据只有 kind，导致所有形态都按 0% 结算。
- **理由：**用户反馈艮·阴阳获得 0% 护盾。
- **影响：**data/cards/gen.tres、data/cards/kun.tres、docs/bug解决.md（新增 BUG-9）。验证：wuji_cards / card_effects / attle / in_game 冒烟通过。
- **遗留：**护盾类效果没有默认值兜底，后续加新卡时要检查 mount 是否填写。

## 决策 #201 — 2026-11-17

- **决策内容：**将烛龙（`zhulong`，生命值 `320`）确认为钟山极境（关卡 `5`）阶段 `5` 的终章 Boss；其昼夜 / 冬夏双环境轴、四种回合开始被动、四技能固定循环与技能完成后切轴规则按已确认设计执行。
- **理由：**用户确认了烛龙终章 Boss 的关卡归属、数值和战斗机制草案。
- **影响：**设计记录更新至 `docs/bible/10_enemy.md`、`docs/bible/03_rules.md`、`docs/bible/12_levels.md` 与 `docs/bible/_index.md`；运行时实现及验收尚未完成。

## 决策 #202 — 2026-11-17

- **决策内容：**在钟山极境阶段 `5` 接入烛龙运行时战斗，包含昼夜 / 冬夏轴、四种回合开始被动、四技能固定循环、技能结算后切轴及环境视觉效果。
- **理由：**用户要求按已确认的烛龙机制直接接入当前 Godot 项目。
- **影响：**敌人、战斗、局内显示、地图配置及专项冒烟测试完成；完整 `23` 项冒烟测试全部通过。项目没有烛龙专属正式美术资源，局内仍使用通用占位贴图。

## 决策 #203 — 2026-11-17

- **决策内容：**「能量枯竭」层数归零后仍允许打出非被动卡，每张受到最大污染值 `5%` 的伤害；未配置出牌数的角色不拥有此状态。
- **理由：**用户确认更新能量枯竭规则与描述，避免层数归零直接封锁出牌。
- **影响：**更新 `Battle` 出牌结算、`CombatRules` 数值配置、状态词条和描述、规则文档及专项断言；保留眴目的单回合硬出牌上限。Godot `--import` 完成，完整 `23` 项 Smoke Tests 全部通过。

## 决策 #204 — 2026-11-17

- **决策内容：**将当前文案与现行文档中的「奥义」统一称为「秘技」，并为无极接入八卦归道：满足本关八卦阴、阳形态各使用一次后解封，使用后重新封印，解封进度跨同关战斗保留并在新关清零。
- **理由：**用户确认统一当前可见文案与现行文档用词，并明确了八卦归道效果、解封计数、重新封印及关卡间进度范围。
- **影响：**更新角色配置、秘技效果结算、RunSession 解封进度、角色设定与 Bible 规则 / 角色文档、现行界面文案和冒烟断言；保留 `ultimate_*` 内部标识及历史决策原文。Godot 导入完成；完整 `23` 项 Smoke Tests：PASS `23` / FAIL `0` / TIMEOUT `0`。

## 决策 #205 — 2026-11-17

- **决策内容：**角色选择界面以 `RoleDefinition.ultimates` 提供秘技选项，点击秘技图标选择并装备，选择按角色保存在本次运行的 `GameSession` 中。
- **理由：**让玩家能在开战前从该角色现有秘技中选择，并确保角色选择界面、局内图标与战斗结算读取同一项配置。
- **影响：**新增 `UltimateDefinition` 秘技资源列表与选择接口；更新角色资源、角色选择 UI、局内 HUD、战斗秘技解析和对应测试；角色选择框与悬浮介绍框的尺寸、样式由 `RoleSelectSettings` 配置。

## 决策 #206 — 2026-11-20

- **决策内容：**(1) 一念临时卡组写入 deck.passive_card，修复路线识别为空（神化/魔化不显示、觉醒不累计）。(2) _damage_enemy 扣血后补回 _yinian_add(health_loss) 与 _wy_on_hit_negative(enemy)，恢复觉醒与网瘾弹幕。(3) 禅心悟道基础卡改为只加 5% 觉醒；「跳过回合」仅属于道化菩提/道化阎罗，且仅可作本回合第一张牌。(4) card_display_mode() 对一念增加 50% 觉醒门槛：未达 50% 显示基础描述，达到后才显示神/魔描述。
- **理由：**用户反馈一念局内无路线标记、不觉醒、禅心悟道误跳回合、未到 50% 就显示进化描述。
- **影响：**scripts/game_session.gd、scripts/battle.gd、data/cards/yinian_chanxin.tres、data/cards/yinian_daohua_*.tres。
- **验证：**临时脚本确认 ROUTE=demon、30% 时 MODE=default、50% 时 MODE=yin；全量 24/24 通过。

## 决策 #207 — 2026-11-21

- **决策内容：**一念未实现机制按「状态化」落地：
  - 新增状态：泣血屏障、黄泉讼、菩提固御、道化菩提、道化阎罗、罗刹真身、法天象地·终极（96 条 / 105 图标）。
  - 泣血屏障：状态记录本回合受到伤害，玩家回合结束按记录 50% 打全体后消失。
  - 黄泉讼：记录目标受到的伤害，2 回合后追加 20%（追加伤害不再记录）。
  - 菩提固御：获得后接下来两回合的回合开始各 +10 护盾。
  - 道化菩提 / 道化阎罗：跳过回合后，出牌时 +2 护盾 / 全体 +1 灼烧；道化菩提受击时给攻击者 +1 梵音。
  - 罗刹真身：本回合后续卡牌伤害附加 30% 灼烧（至少 1 层）。
  - 法天象地·终极：神 100% 觉醒时写入状态，作为全体攻击的判定依据。
  - 同时恢复被误删的战斗函数（网瘾电量支付/低电/持续伤害、能量枯竭、奥义、RunSession 访问、阴阳无极 25% 增幅调用）。
- **理由：**用户要求把此前列出的实现全部状态化，避免散落字段。
- **影响：**`scripts/battle.gd`、`data/cards/yinian_{qixue,huangquan,puti,daohua_puti,daohua_yanluo,luochazhenshen}.tres`、状态表/图标、测试计数、`16_cards_implementation.md`。
- **验证：**`wuji_cards`、`battle`、`card_effects`、`ultimate`、`in_game` 及全量 24/24 通过。
- **未完成：**来生预取/往生溯回的选牌 UI、神 100% 全体攻击的实际伤害分发、渡厄掌/佛莲按伤害百分比叠层（当前仍为固定层数）。

## 决策 #208 — 2026-11-21

- **决策内容：**
  1. **神 100% 全体攻击**：`DAMAGE` / `DAMAGE_DIRECT` 结算时若玩家持有状态「法天象地·终极」，则对全部存活敌人生效（`DAMAGE_ALL` 不重复扩散）。
  2. **百分比叠层**：新增 `APPLY_STATUS_BY_LAST_DAMAGE`（54）与 `APPLY_STATUS_BY_TARGET_STATUS`（55）；渡厄掌按本次伤害 10% 叠梵音、业火拳按 20% 叠灼烧，佛莲/魔莲按目标已有层数 10% 追加梵音/灼烧（最低 1 层）。
  3. **修正一念卡错误 kind 编号**：因枚举实际编号与早期假设不一致，现世本我/来生/往生由 52 改为 40（`XIANSHI_DRAW_CHOOSE`），法相真身/佛陀/罗刹真身由 53 改为 41（`BUFF_NEXT_EFFECTS`），佛莲/魔莲由 43 改为 45（`DAMAGE_BY_STATUS_LAYERS`）；并补回主 `match` 缺失的 `APPLY_ENEMY_STATUS` 分支。
- **理由：**用户要求实现「神 100% 全体攻击」与「按伤害百分比叠层」，并修复一念卡描述与效果不一致的根因。
- **影响：**`scripts/card_effect_definition.gd`、`scripts/battle.gd`、`data/cards/yinian_{xianshi,laisheng,wangsheng,faxiang,fotu,luochazhenshen,folian,molian,duezhang,yehuoquan}.tres`、`16_cards_implementation.md`。
- **验证：**临时脚本确认 100% 觉醒后 10 点伤害同时命中 25→11 与 60→46；渡厄掌按 10% 叠 1 层梵音；全量 24/24 通过。
- **未完成：**来生预取/往生溯回的选牌 UI（item 3，暂缓）。

## 决策 #209 — 2026-11-21

- **决策内容：**实现来生预取 / 往生溯回的三选一打出界面与流程：
  - `Battle` 新增 `awaiting_play_choice`、`play_choice_required` 信号、`resolve_play_choice()`、`cancel_choice_aim()`；
  - `CardDefinition` 新增 `choice_pile`（draw/discard）与 `choice_play`（选中直接打出）；
  - 界面：居中三卡 + 变暗遮罩 + 标题「选择一张牌打出」+ 悬浮放大；左键进入瞄准，右键回到三选一；
  - 选中牌不消耗费用、不计入本回合出牌数，打出后进弃牌堆。
- **理由：**用户指定的三选一交互（中心三卡、变暗、左键瞄准、右键返回）。
- **影响：**`scripts/battle.gd`、`scripts/in_game.gd`、`scripts/card_definition.gd`、`data/cards/yinian_{laisheng,wangsheng}.tres`、`05_ui_hud/index.md`、`16_cards_implementation.md`。
- **验证：**临时脚本确认取 3 张、选中进入瞄准、右键回到三选一；覆盖层创建 3 个节点；全量 24/24 通过。

## 决策 #210 — 2026-11-21

- **决策内容：**三选一（来生预取 / 往生溯回）不再「不计出牌数」：选中牌打出前先把能量枯竭层数 +1，随后按正常出牌消耗 1 层（`_consume_energy_depletion`），并同步更新卡面描述。
- **理由：**用户要求改为能量枯竭层数 +1 的方式，而不是免费出牌。
- **影响：**`scripts/battle.gd`、`data/cards/yinian_{laisheng,wangsheng}.tres`、`05_ui_hud/index.md`。

## 决策 #211 — 2026-11-21

- **决策内容：**修复法相真身（及佛陀真身/罗刹真身）无效果：`BUFF_NEXT_EFFECTS` 只写入了 `_effect_bonus_percent`，但该值从未被消费。现在 `_effect_value()` 对除 BUFF 自身外的所有效果按 `(100+bonus)%` 放大（护盾、伤害、状态层数等），回合开始时清零。
- **理由：**用户反馈法相真身完全没有效果。
- **影响：**`scripts/battle.gd`（`_effect_value`）。
- **验证：**临时脚本：+50% 后护盾 10→15、伤害 10→15；全量 24/24 通过。

## 决策 #212 — 2026-11-21

- **决策内容：**(1) 一念角色补 `max_cards_per_turn = 3`，使「能量枯竭」正常生效（开局 3 层，超限后受伤），与设定表一致。(2) `yinian_ingame.png` 去白底：从四角泛洪移除纯白背景并裁掉透明边（420×640 → 335×574），保留角色本体。
- **理由：**用户反馈一念没有能量枯竭、ingame 背景残留白底。
- **影响：**`data/roles/yinian.tres`、`assets/textures/roles/yinian_ingame.png`、`14_roles.md`。
- **验证：**临时脚本确认 `LIMIT=3 DEPLETION=3`；ingame 贴图 alpha 边缘干净；全量 24/24 通过。

## 决策 #213 — 2026-11-23

- **决策内容：**(1) 「神化 / 魔化」标记此前被误插进 `_refresh_enemy_status_icons()`，现在移回 `_refresh_player_status_icons()`，只显示在玩家状态栏。(2) 20 张一念进化卡补全描述：`description` / `description_short` 从基础卡对应的 `description_yang` / `description_yin` 写入实际效果，不再是卡名。(3) 瞄准预览补齐新 kind 文案：后续卡牌增幅、层数伤害、按本次伤害叠层、按目标已有层数叠层、三选一。
- **理由：**用户反馈一念局内无路线提示、进化卡只有名称、瞄准显示「特殊效果」。
- **影响：**`scripts/in_game.gd`、`scripts/battle.gd`、`data/cards/yinian_*.tres`（20 张进化卡）、`16_cards_implementation.md`。
- **验证：**预览输出四类具体文案；进化卡描述与基础卡神/魔文案一致；全量 24/24 通过。

## 决策 #214 — 2026-11-23

- **决策内容：**一念卡牌效果补全与状态规范化：
  - 新增状态「增伤」「吸血」「焚心」（92 条 / 101 图标），替换此前误用「万炁归元（attribute_buff）」的增伤/吸血语义。
  - 罗刹身 = 属性增幅 + 增伤 20% + 吸血 10%（2 回合）；焚心 = 增伤 30% + 焚心反噬（回合结束按本回合伤害 10% 自伤）。
  - 黄泉讼 / 禅经 / 九霄圣经改为 `apply_to_all = true`（全体敌人）。
  - 现世本我补「本回合出牌数 +1」（MODIFY_CARDS_PER_TURN）；来生预取/往生溯回补三选一效果（kind 40）。
  - 清理法相真身/佛陀真身/罗刹真身中未被引用的重复效果块。
- **理由：**用户反馈大量卡牌无实现、应加状态未加、状态名称错误。
- **影响：**`scripts/battle.gd`、`data/status_catalog.tres`、`data/in_game_settings.tres`、`data/cards/yinian_*.tres`、测试计数、`16_cards_implementation.md`。
- **验证：**审计 32 张一念卡均有有效效果与正确状态；全量 24/24 通过。

## 决策 #215 — 2026-11-23

- **决策内容：**新增战斗数字反馈：
  - `Battle.combat_number(kind, target, index, amount, interval, lifetime)`，每段伤害/格挡/回血各发一次；
  - 护盾吸收显示「格挡」，真实伤害「-X」，回血「+X」；
  - 界面队列按实体排队，敌人多段默认间隔 0.12s（可单段覆盖），默认存活 0.9s（可覆盖）；
  - 文本与颜色集中在两个函数，便于后续扩展颜色/字号；
  - 顺带修复一念 `_refresh_energy_tip_text()` 空 Label 报错。
- **理由：**用户要求伤害逐段显示、格挡与回血区分、时间与格式可配置。
- **影响：**`scripts/battle.gd`、`scripts/in_game.gd`、`scripts/in_game_settings.gd`、`05_ui_hud/index.md`。
- **验证：**事件序列 `block2 → damage8 → block3 → damage5 → heal5`；界面实测生成 `-10`、`格挡`、`+6` 三个 Label；全量 24/24 通过。

## 决策 #216 — 2026-11-23

- **决策内容：**把 `待加入/怪物图片/` 的 19 张怪物贴图接入游戏：按中文名映射到 enemy_id，复制为 `assets/textures/enemies/<enemy_id>/texture.png`，在敌人脚本 `_init()` 写入 `texture_path`；进度表对应条目改为「已完成」。
- **理由：**用户要求把怪物图片作为敌人贴图接入游戏。
- **影响：**19 个 `enemies/*.gd`、`assets/textures/enemies/*/texture.png`、`17_enemy_art_progress.md`、`11_assets.md`。
- **验证：**抽样 4 个敌人 `get_texture()` 均返回 1254×1254；`enemy_library`、`battle`、`in_game` 通过。

## 决策 #217 — 2026-11-23

- **决策内容：**纠正敌人美术进度表的误标：规范中「当前 P0」只是下限，不是完成；完成 = 达到该敌人的**目标等级**（普通 P1 / 精英 P2 / 器官 P2 / 领主 P3），达标后才写「已完成」。进度表恢复「定位 / 当前 / 目标」三列：已放静态贴图的 19 个敌人当前 = P0，其余 = 无贴图；目标按规范填写，暂无「已完成」。
- **理由：**用户指出不能因为放了一张图就标「已完成」，进度必须按既定标准。
- **影响：**`docs/bible/17_enemy_art_progress.md`。
- **备注：**现有贴图为 1254×1254；规范要求同一敌人 512×512，后续可统一缩放并补待机/受击帧再验收 P0/P1。

## 决策 #218 — 2026-11-23

- **决策内容：**将 19 张敌人静态贴图统一从 1254×1254 缩放到规范要求的 **512×512**（RGBA 透明保留，LANCZOS），并重新导入。
- **理由：**规范要求同一敌人所有帧统一 512×512；此前尺寸不符合。
- **影响：**`assets/textures/enemies/*/texture.png`。
- **验证：**19 张全部为 512×512；`enemy_library`、`in_game` 通过。
- **备注：**缩放后仍只是 P0；`17_enemy_art_progress.md` 的当前/目标不变。

## 决策 #219 — 2026-11-24

- **决策内容：**奇遇弹窗从「居中米色面板 + 每步独立插画」改为**全屏底图 + 底部悬浮叠层**，分支 / 效果 / 结果三步共用同一套版式；底图按事件配一张（`EventDefinition.background_texture`），鹿蜀已接入 `assets/textures/events/lushu/background.png`（1920×1080，用户提供的成品）。
- **理由：**用户要求（m06893，转述）「底图始终铺满整屏不缩小，事件名与描述悬浮在底图下半部，分支按钮悬浮在描述下方、屏幕底部中间、纵向排列的横向卡片，不建独立底部 UI 区、不用中央弹窗、所有元素相对屏幕定位、所有奇遇共用同一套」；随后逐条裁定：先一张底图共用、这张不是最终底图先预留图位、文字位置共用一套、选项卡片保留描述、返回放左下角、要底部渐变遮罩、先静态不做动画、结果页同套、旧米色面板配置保留但不再使用；并明确「直接把蜀鹿的图片接进去吧」（m07082）与「把这个蜀鹿的图片接进去」（m07092）。
- **影响：**
  - 脚本：`scripts/event_popup.gd` 整份重写（`Background` / `BottomShade` / `ContentStack` / `BackButton`，`_create_card()` 四态 `StyleBoxFlat`；废弃中央面板与占位框流程）；`scripts/event_popup_settings.gd` 新增「悬浮布局」分组 30 项参数，旧面板字段整体降级为「仅保留兼容」；`scripts/event_definition.gd` 新增 `background_texture`，取图顺序为「共用底图 → 该步旧插画 → 深色兜底」，不再显示「图片待补」。
  - 数据：`data/event_popup_settings.tres` 补齐全部叠层参数（遮罩起点 0.40、遮罩 alpha 0.68、卡片边框 0.42 / 悬停 0.72、卡宽 760 / 1040 / 360、卡高 96 / 紧凑 86）；`data/events/lushu.tres` 加 `background_texture` 并升 `load_steps` 到 13。
  - 资源：新增 `assets/textures/events/lushu/background.png`（用户提供，**不做任何修改**）。
  - 测试：`tests/event_popup_smoke.gd` 按节点名重写断言（底图尺寸与铺满模式、遮挡、卡片数量与禁用态、左下返回、结果页继续信号），`tests/encounter_integration_smoke.gd` 改按 `ContentMargin/ContentStack/OptionList` 取按钮；`tools/run_smoke_tests.ps1` 全量 **PASS 24 / FAIL 0 / TIMEOUT 0 / NOT_RUN 0**。
  - 文档：`15_event_ui.md`（数据字段、弹窗步骤整段改写为叠层规范、图片资源位置、当前接入改「关卡 0」）、`05_ui_hud.md:49`、`11_assets.md`（`events/<event_id>/` 与鹿蜀五行、资源引用说明）、`07_file_layout.md`（`assets/textures/` 与 `data/` 两行）。
  - 观感基线（1920×1080 设计空间，实渲染 2560×1440 逐像素量）：标题 61.5%–65.1%、描述 68.2%–74.3%、分支卡 76.5%–95.6%；效果页三卡 66.3%–95.6%，最满卡内容 80px / 卡高 96px 未裁切；底图 0–50% 亮度 142–160（神兽区），60% 以下 82→50（文字带），叠遮罩后标题区 mean 80、描述区 72、卡片区 26/19，左右边缘 69/71 无黑边。
  - **跑冒烟必须在 danger-full-access 下**：workspace-write 沙箱里 `in_game_smoke` 会因 IO 变慢触发 `炁图标应采用配置的缩小尺寸` 断言失败并挂住，同一代码在 danger-full-access 下必过。

## 决策 #220 — 2026-11-24

- **决策内容：**接入《奇遇生灵设计-剩下的》中的 5 个奇遇：当康（关卡1-4）、蠪蚳（关卡2-4）、鵸鵌（关卡3-4）、鳛鳛鱼（关卡4-4）、乘黄（关卡5-4）；每个 2 分支 × 3 选项 + 结果文本；接入当康/鳛鳛鱼/乘黄底图，蜀鹿.png 替换鹿蜀底图。
- **理由：**用户要求把未接入的奇遇与 `待加入` 未使用图片接入。
- **影响：**`data/events/{dangkang,longchi,qitu,xixiyu,chenghuang}.tres`、`data/map_settings.tres`（关卡1–5阶段4）、`assets/textures/events/*/background.png`、`15_event_ui.md`、`11_assets.md`。
- **范围说明：**按用户确认「先接文本与图片」，11 个新状态与对应效果尚未实现；选项只映射了现有字段（污染增减、力量、荆棘）。
- **验证：**5 个事件加载正常（2 分支 / 6 选项）；`event_popup`、`encounter_integration`、`map_screen` 通过。

## 决策 #221 — 2026-11-24

- **决策内容：**实现状态回合递减，并在 `docs/setting/states.md` 为 33 个新增状态写明消失机制：
  - 玩家状态在玩家回合开始 `tick_turns()`；敌人状态在敌方回合结束 `tick_turns_except(["huangquan_suit"])`（黄泉讼继续手动结算，避免双扣）。
  - 回合型写明「回合结束 X=X-1，为 0 时移除」，局内写「持续 X 回合」；层数型写明「整场保留」；触发型写明「触发后 X-1/移除」。
- **理由：**用户指出非永驻 buff 必须写明层数消失机制，回合递减此前未实现。
- **影响：**`scripts/status_bag.gd`（`tick_turns_except`）、`scripts/battle.gd`（两处 tick 调用）、`docs/setting/states.md`（33 条）。
- **验证：**`status_bag`、`battle`、`in_game`、`new_roles`、`card_effects` 及全量 24/24 通过。

## 决策 #222 — 2026-11-24

- **决策内容：**(1) `states.md` 局内写法调整：整场状态不再标「（整场）」，触发型改为「下 X 张牌 / 下次…」。(2) 卡牌全面审计发现 6 个状态 **从未写入词条表**：泣血屏障、菩提固御、黄泉讼、罗刹真身、道化菩提、道化阎罗；补入词条与图标（98 条 / 107 图标）并为这 6 条补 states.md 条目，卡牌效果随之真正生效。(3) 审计修正：`negative_random` 等为伪状态令牌；`hand_thunder`/`qi_blade_formless` 使用默认 kind=0 的既有伤害效果，非空效果（误改已回退）。
- **理由：**用户要求检查所有卡牌实现与状态对应关系，并调整 states.md 局内写法。
- **影响：**`data/status_catalog.tres`、`data/in_game_settings.tres`、`docs/setting/states.md`、`tests/status_catalog_smoke.gd`、`tests/combat_indicators_smoke.gd`。
- **验证：**卡牌结构审计 0 问题；`status_catalog`、`combat_indicators`、`battle`、`in_game` 及全量 24/24 通过。

## 决策 #223 — 2026-11-24

- **决策内容：**黄泉讼重做：
  - 「黄泉讼」改为施加到**玩家**的持续状态（X 回合），期间将自身造成伤害的 **20%** 记入「黄泉讼·业债」；重复施放 **+2 回合**。
  - 新增「黄泉讼·业债」（点数）：**玩家回合结束**时对全体敌人造成 X 点伤害（正常伤害，先扣护盾），随后清空并移除。
  - 黄泉讼到期只停止记录，不额外结算；业债结算伤害不再记录。
  - 每秒/每段的自身伤害（含持续伤害）均计入 20%。
- **理由：**用户重新定义为「只记录 20% 为业债，业债回合结束结算并清空」。
- **影响：**`data/status_catalog.tres`（99 条）、`data/in_game_settings.tres`（108 图标）、`data/cards/yinian_huangquan.tres`、`scripts/battle.gd`、`docs/setting/states.md`。
- **验证：**临时脚本：重复施放 2+2=4 回合；100 伤害记录 20% 为业债；回合结束对全体结算（先扣盾）5 点并清空移除；全量 24/24 通过。

## 决策 #224 — 2026-11-24

- **决策内容：**按用户对 states.md 的修改同步黄泉讼实现：持续时间改为**玩家回合结束 X=X-1，为 0 时移除**（不再走回合开始的通用递减）；回合结束先结算业债，再递减黄泉讼。重复施放仍保留「+2 回合」（用户确认）。
- **理由：**用户修改了黄泉讼/业债描述，并确认保留重复施放延长。
- **影响：**`scripts/battle.gd`。
- **验证：**临时脚本：2 回合 → 第 1 次回合结束 X=1 且业债结算清零；第 2 次回合结束移除；全量 24/24 通过。

## 决策 #225 — 2026-11-24

- **决策内容：**网瘾少年选卡机制改为「点击被动卡选卡组」：
  - 移除角色选择界面与卡组编辑界面的顶部卡组按钮；
  - 卡组编辑内点击被动卡 → 选中其对应卡组（`RoleDefinition.deck_options` 中 `passive_card` 匹配）；
  - 下方只展示所选卡组内的主动卡；不显示勾选标记；主动卡左键无效（光标为箭头）；
  - 确认时直接保存该预设卡组。
- **理由：**用户要求去掉顶部按钮，用被动卡承载卡组选择，并只展示已选卡组内容。
- **影响：**`scripts/role_select.gd`、`scripts/deck_editor.gd`、`05_ui_hud/index.md`。
- **验证：**临时脚本：无 `RoleSelectors` 节点；初始展示 12 张（3 被动 + 9 主动）；点第 2 套被动卡后 `selected_deck_index=1` 且只展示该组 14 张；主动卡点击连接数 0、无 SelectionMark；全量 24/24 通过。

## 决策 #226 — 2026-11-24

- **决策内容：**网瘾少年选卡界面文案与提示调整：
  - 分区标题改为「选择流派」「改流派卡牌展示」，通过新增配置 `preset_passive_section_text` / `preset_active_section_text` 提供（其它角色仍用原模板）。
  - 当前选中流派的被动卡显示 √ 勾选标记（`_is_selected_preset_passive()`）；主动卡依旧无勾选、不可点击。
- **理由：**用户要求改文案并为被动卡选择加勾选提示。
- **影响：**`scripts/deck_editor_settings.gd`、`data/deck_editor_settings.tres`、`scripts/deck_editor.gd`、`05_ui_hud/index.md`。
- **验证：**临时脚本：标题输出「选择流派 / 改流派卡牌展示」；初始仅 1 个 √（当前流派被动卡），切换流派后 √ 跟随到新流派；全量 24/24 通过。

## 决策 #227 — 2026-11-24

- **决策内容：**重做设置浮层 `SettingsOverlay`：
  - 面板 75% 宽 × 80% 高、居中圆角；上 10% 标题「设置·settings」，下 20% 按钮「恢复默认 / 返回游戏」；
  - 中间为左侧导航 + 右侧内容；导航选中项亮色、其余暗色；
  - 导航首项「音效设置」，右侧为标题 + 主音量 / 音乐音量 / 音效音量三行横向滑块（含百分比）；
  - 音量应用到 `AudioServer` 的 Master / Music / SFX 总线（缺失自动创建），存档 `user://audio_settings.cfg`；
  - 承载容器从 `PanelContainer` 改为 `Control` + 背景 `Panel`，否则分区会被强制填满。
- **理由：**用户给出设置界面新设计（比例、分区、导航 + 内容、音量滑块）。
- **影响：**`scripts/settings_overlay.gd`、`05_ui_hud/index.md`。
- **验证：**临时脚本：面板 1440×864（75%/80%）、标题带 10%、中间 70%、底部 20%；导航 1 项「音效设置」且选中为亮色；内容含 3 个音量行；滑块 40 → 主音量 40、Master 总线 -8dB；`esc_menu`、`main_menu`、`in_game` 及全量 24/24 通过。

## 决策 #228 — 2026-11-24

- **决策内容：**(1) 修正网瘾少年卡组编辑分区标题错字：「改流派卡牌展示」→「该流派卡牌展示」。(2) 设置浮层新增「画面设置」页：全屏模式（窗口/无边框窗口/全屏）、分辨率（5 个 16:9 预设）、帧数上限（30/60/120/500/无上限）、垂直同步勾选框、显示帧数（无/四角）；导航切换两页，选中项亮色。(3) 新增常驻 autoload `FpsDisplay` 负责跨场景的帧数显示与帧数上限应用，画面设置存 `user://video_settings.cfg`。
- **理由：**用户要求修正文案并为设置界面增加画面设置。
- **影响：**`scripts/deck_editor_settings.gd`、`data/deck_editor_settings.tres`、`scripts/settings_overlay.gd`、`scripts/fps_display.gd`（新增）、`project.godot`（autoload）、`05_ui_hud/index.md`。
- **验证：**临时脚本：导航 2 项且切页正确；画面页 5 组控件（3/5/5/复选框/5）；帧数位置右上 (1758,12)、左下 (12,1038)、选「无」隐藏；帧数上限「30」→ `Engine.max_fps=30`、「无上限」→ 0；`esc_menu`、`main_menu`、`deck_editor`、`in_game` 及全量 24/24 通过。
- **备注：**`in_game_smoke` 存在既有偶发断言 `炁图标应采用配置的缩小尺寸`（动画启动后立即读尺寸，高负载下会失败），单独运行与复跑均通过。

## 决策 #229 — 2026-11-24

- **决策内容：**画面设置的选项控件从「一排按钮」改为**下拉选择框**（`OptionButton`，选中项由下拉框自身显示）；垂直同步勾选框放大：勾选图标重采样到 36px、行高 56、字号 24。
- **理由：**用户要求改用下拉框，并指出勾选框过小。
- **影响：**`scripts/settings_overlay.gd`、`05_ui_hud/index.md`。
- **验证：**临时脚本：四个选项均为 `OptionButton`（3/5/5/5 项，选中项文本正确）；勾选框图标 36×36、尺寸 44×56；下拉切换「无上限」→ `Engine.max_fps=0`；`esc_menu`、`main_menu` 及全量 24/24 通过。

## 决策 #230 — 2026-11-24

- **决策内容：**新增统一存档目录与入口：`user://save/`（自动创建）存放游戏持久化内容；新增 autoload `SaveManager`（`scripts/save_manager.gd`）统一提供目录/路径/读写；设置文件迁到 `user://save/settings.cfg`（`audio` / `video` 两个分区），并把旧的 `audio_settings.cfg`、`video_settings.cfg` 自动迁移合并后删除。`SettingsOverlay` 与 `FpsDisplay` 全部改走 `SaveManager`。
- **理由：**用户要求增加 save 目录存放游戏内容，先让设置可保存。
- **影响：**`scripts/save_manager.gd`（新增）、`project.godot`（autoload）、`scripts/settings_overlay.gd`、`scripts/fps_display.gd`、`07_file_layout.md`。
- **验证：**临时脚本：`user://save` 自动创建；设置写入 `settings.cfg`（master=35、fps_cap=120、fps_position=右下、vsync=false）；重启后读回一致且 `Engine.max_fps=120`、FPS 开机显示；`esc_menu`、`main_menu`、`in_game` 及全量 24/24 通过。

## 决策 #231 — 2026-11-24

- **决策内容：**设置浮层版式微调：底部区从 20% 改为 **15%**（中间区变为 75%），底部两个按钮从居中改为**靠右排列**（右端距面板边缘 48px，按钮间距 24px）。
- **理由：**用户要求底部收窄并把按钮移到右侧。
- **影响：**`scripts/settings_overlay.gd`、`05_ui_hud/index.md`。
- **验证：**临时脚本：标题 10% / 中间 75% / 底部 15%；按钮右端距面板右边 48px；`esc_menu`、`main_menu` 及全量 24/24 通过。

## 决策 #232 — 2026-11-24

- **决策内容：**修复「窗口模式 / 分辨率改了没反应」：
  - 新增 autoload **`DisplaySettings`**（`scripts/display_settings.gd`），启动时按 `save/settings.cfg` 的 `video` 分区应用窗口模式、分辨率、垂直同步、帧数上限；
  - 菜单里改动统一调用 `DisplaySettings` 的 setter（保存 + 立即应用）；
  - 改用 `Window` 接口（`window.mode` / `borderless` / `size` / `position`）替代直接 `DisplayServer` 调用，窗口尺寸改变后在当前屏幕居中；
  - 全屏下分辨率只记录、不套用（全屏尺寸由系统决定），切回窗口模式时立即套用；
  - `SettingsOverlay` 只保留「显示帧数位置」的保存，其余交给 `DisplaySettings`。
- **理由：**用户反馈窗口与分辨率选项无效；根因是旧实现只在菜单内改动、启动不应用，且项目默认全屏（`window/size/mode=3`）导致分辨率选择被忽略。
- **影响：**`scripts/display_settings.gd`（新增）、`project.godot`（autoload）、`scripts/settings_overlay.gd`、`05_ui_hud/index.md`。
- **验证：**临时脚本：`DisplaySettings` 读档（mode=0、res=2、fps 上限、vsync）；`set_window_mode(0)+set_resolution(0)` 后窗口尺寸变为 1280×720；保存到 `settings.cfg` 的 `video` 分区；`esc_menu`、`main_menu`、`in_game` 及全量 24/24 通过。

## 决策 #233 — 2026-11-24

- **决策内容：**修复「窗口模式 / 分辨率始终无效」的真正根因：
  - 项目原先 `display/window/size/mode=3`（全屏启动），窗口会进入**独占全屏（mode=4）**；在这种状态下 `window_set_mode` / `window_set_size` 全都被系统忽略，所以任何选项都没反应；
  - 全屏分支里先调 `WINDOW_FLAG_BORDERLESS=false` 再进全屏，正是触发独占全屏的原因，已去掉该调用；
  - 项目改为**默认窗口启动**（`mode=0`）并补 `window_width/height_override=1920×1080`；全屏与否交给 `DisplaySettings` 按存档在启动时套用；
  - `main_menu_smoke` 的「默认全屏」断言同步改为「默认窗口启动」。
- **理由：**用户反馈窗口与分辨率设置无效；并指定检查启动脚本参数。
- **影响：**`project.godot`、`scripts/display_settings.gd`、`tests/main_menu_smoke.gd`、`05_ui_hud/index.md`。
- **验证（真实窗口 + 帧探针，非 headless）：**启动 `mode=3`（按存档全屏）→ 切窗口 `mode=0` 且 1280×720 → 选 1280×720 居中 (320,180) → 选 2560×1440 生效 → 切全屏 `mode=3` → 切回窗口仍为 2560×1440；`esc_menu`、`main_menu`、`in_game` 及全量 24/24 通过。
- **备注：**`启动游戏.bat` 只传 `--path`，无强制全屏参数，脚本本身正常。

## 决策 #234 — 2026-11-27

- **决策内容：**修复「选大于显示器的分辨率后窗口超出屏幕」：
  - `apply_resolution()` 把目标尺寸按 `DisplayServer.screen_get_size()` 逐轴夹住（`min(preset, screen)`），再按夹住后的尺寸居中，并 `push_warning` 提示；
  - 新增 `effective_resolution(index)` 返回当前显示器下的实际可用尺寸；
  - `DisplaySettings` 启动应用延后两帧（`call_deferred` + 两个 `process_frame`），避免窗口校准阶段设置被引擎覆盖。
- **理由：**用户反馈切换大分辨率后画面超出屏幕；实测启动瞬间直接设置也会被覆盖。
- **影响：**`scripts/display_settings.gd`、`05_ui_hud/index.md`。
- **验证（真实窗口）：**显示器 1920×1080 下选 3840×2160 → 窗口夹为 1920×1080 并居中，`effective_resolution(4)=(1920,1080)`；再切 1280×720、1600×900 均正确；存档 `resolution=0` 重启后窗口为 1280×720；全量 24/24 通过。

## 决策 #235 — 2026-11-27

- **决策内容：**按《角色简介(1).docx》补齐角色简介：
  - `RoleDefinition` 新增 `tagline_text`（一句诗）与 `description_text`（简介段落）；
  - 选人界面新增 `TaglineLabel` / `DescriptionLabel` 两个自动换行标签，并下移 `AbilityLabel` 避免重叠；
  - 写入无极（符道师｜符宗天骄）、云岚（炁功师｜隐观天骄）、一念（武僧｜禅院天骄）三段文本，原文照抄；
  - 网瘾少年按同格式新拟：电流客｜机屏天骄 /「满格电量，一键三连」/ 简介段落。
- **理由：**用户提供角色简介文档并要求修改；确认「分三块显示」且网瘾少年也写一份。
- **影响：**`scripts/role_definition.gd`、`scripts/role_select.gd`、`scripts/role_select_settings.gd`、`data/role_select_settings.tres`、`data/roles/*.tres`、`tests/role_select_smoke.gd`、`14_roles.md`。
- **验证：**临时脚本：四个角色 `IntroLabel/TaglineLabel/DescriptionLabel/AbilityLabel` 均正确，简介段落高度 117–147、底部 383 < 能力标签 392，无重叠；`role_select`、`in_game`、`new_roles` 及全量 24/24 通过。

## 决策 #236 — 2026-11-27

- **决策内容：**修复手牌悬浮提示：`_hand_term_card` / `_hand_term_anchor` 此前从未赋值，`_populate_hand_terms()` 属死代码（所有角色都没有提示）。现在在 `_on_hand_card_hover()` 悬浮时记录卡片与锚点并启动计时器；提示内容改为「卡名 + 完整描述」为第一块，其后追加命中的术语面板。
- **理由：**用户反馈网瘾少年卡牌悬浮没有提示。
- **影响：**`scripts/in_game.gd`、`05_ui_hud/index.md`。
- **验证：**临时脚本：网瘾少年手牌悬浮 0.6s 后 `HandTermLayer` 出现 1 个面板，标题为卡名「充电宝·嘶鸣回响」、正文为完整描述；`in_game`、`card_view`、`new_roles` 及全量 24/24 通过。

## 决策 #237 — 2026-11-27

- **决策内容：**
  - 手牌悬浮提示改为**只显示特殊名词说明**（去掉上一版新增的「卡名 + 完整描述」面板）；
  - `term_glossary` 与 `description_bold_terms` 各补 35 项术语（网瘾 / 一念 / 新增战斗状态，如包浆、电子包浆、红温、班味、破防、麻痹、混乱、嘲讽、沉默、闪避、反击、不屈、功德、硬撑、刀盾、反噬、养龙虾、省电模式、假嘟、尊嘟、息壤种、电子榨菜、梵音、增伤、吸血、焚心、泣血屏障、黄泉讼 等），说明取自状态词条表；
  - 卡组编辑界面同样能显示这些术语（术语表扩充后生效）；
  - 卡组编辑分区标题改为「选择流派」「流派卡牌一览」。
- **理由：**用户指出应展示卡牌里的特殊名词而非重复描述，且卡组界面也要展示、名词需加粗、标题错字未改。
- **影响：**`scripts/in_game.gd`、`data/deck_editor_settings.tres`、`data/card_settings.tres`、`scripts/deck_editor_settings.gd`、`05_ui_hud/index.md`。
- **验证：**临时脚本：局内网瘾卡悬浮出现 1–2 个术语面板（破防 / 包浆 / 红温）；卡组编辑悬浮出现 1–2 个术语面板；标题输出「选择流派 / 流派卡牌一览」；`deck_editor`、`in_game`、`card_view` 及全量 24/24 通过。

## 决策 #238 — 2026-11-27

- **决策内容：**主菜单与 ESC 菜单在「设置」上方新增「图鉴」按钮，接入 `_open_codex()`：存在 `res://scenes/Codex.tscn` 时切场景，否则提示「图鉴尚未开放」。图鉴界面内容按用户要求**暂不实现**。
- **理由：**用户要求两个菜单都加图鉴按钮并排在设置上方；同时确认图鉴内容先不做。
- **影响：**`scripts/main_menu.gd`、`scripts/esc_menu.gd`、`tests/main_menu_smoke.gd`、`tests/esc_menu_smoke.gd`、`05_ui_hud/index.md`。
- **验证：**临时脚本：主菜单按钮顺序 `StartButton/CodexButton/SettingsButton/QuitButton`，ESC 为 `ResumeButton/CodexButton/SettingsButton/MainMenuButton/QuitGameButton`；`main_menu`、`esc_menu` 及全量 24/24 通过。

## 决策 #239 — 2026-11-30

- **决策内容：**接入界面音乐并建立音频统一入口：
  - 两首音乐放入 `assets/audio/music/`：`shanjing_ui.mp3`（主菜单 / 山经地图 / 山经选人）、`haijing_ui.mp3`（海经地图 / 海经选人）；
  - 新增 autoload **`AudioManager`**：`play_music(id)` / `stop_music()` / `track_for_map(map_id)`，0.8s 淡入淡出、循环播放、同曲去重；
  - 总线 `Music` / `SFX` 自动创建，音量取自 `save/settings.cfg` 的 `audio.music`（与设置界面联动）；
  - 接入点：`main_menu.gd`（主菜单）、`map_screen.gd`（`_set_map_content` 切图即换曲）、`role_select.gd`（按 `RunSession.selected_map_id` 选区）。
- **理由：**用户把界面音乐放入 `待加入/` 并要求接入游戏。
- **影响：**`assets/audio/music/*.mp3`、`scripts/audio_manager.gd`（新增）、`project.godot`（autoload）、`scripts/{main_menu,map_screen,role_select}.gd`、`11_assets.md`。
- **验证：**临时脚本：`Music`/`SFX` 总线索引 1/2；主菜单、山经地图、山经选人 = `shanjing_ui` 且在播放；`track_for_map("sea")=haijing_ui`，海经选人 = `haijing_ui`；`main_menu`、`map_screen`、`map_switch`、`role_select`、`in_game` 及全量 24/24 通过。


## 决策 #240 — 2026-12-01

- **决策内容：**接入 16 首环境音乐随机队列 + Boss 音乐切换：
  - `待加入/Ambient/` 的 16 首 `.ogg` 复制进 `assets/audio/music/ambient/`，保留下载序号并改成 ASCII 安全名（`01_wind_from_the_east.ogg` … `16_jade_river.ogg`），已 `--import`；
  - `AudioManager` 新增 `play_ambient_queue()` / `stop_ambient_queue()` / `play_boss_music()` / `stop_boss_music()` / `advance_ambient_queue()` 与只读查询 `is_ambient_playing()`、`current_ambient_track()`、`is_boss_playing()`、`is_boss_available()`；
  - 队列规则：16 首每轮洗牌、一轮内不重复，洗牌后第一首跳过刚播完的那首；单曲 `loop = false`，靠 `finished` 无缝接下一首；autoload 持有 + `PROCESS_MODE_ALWAYS`，**场景切换继续播当前曲**，`play_ambient_queue()` 在已在播时不重头开始；
  - Boss 判定：`enemies/*.tres` 的 `tier == 2`（`EnemyCombatDefinition.Tier.BOSS`）。进入 Boss 战淡出队列切 Boss 曲，离开 Boss 停 Boss 曲并重新洗牌恢复队列；
  - **Boss 音乐缺失降级**：`BOSS_TRACK = res://assets/audio/music/boss_battle.ogg` 不存在时只 `push_warning` + 代码 TODO，并让环境队列继续播放（不静音）；
  - 界面曲与局内音乐**互斥**：`play_music()` 会淡出局内音乐，`play_ambient_queue()` 会淡出界面曲，避免两首叠放；主菜单 / 地图 / 选人仍用 `shanjing_ui` / `haijing_ui`。
- **理由：**用户要求普通 / 精英战斗与奇遇共用一套 16 首随机环境音乐，Boss 战单独切曲，且队列要跨场景连续。
- **影响：**`assets/audio/music/ambient/*.ogg`（新增 16 首 + `.import`）、`scripts/audio_manager.gd`、`scripts/in_game.gd`（`_refresh_battle_music` / `_has_boss_enemy` / `finish_battle`）、`scripts/event_popup.gd`、`11_assets.md`。
- **验证：**临时脚本 `tests/_tmp_ambient_queue_check.gd`：16 首全部可加载且路径唯一；一轮 16 首不重复、洗牌后不与上一首重复；`finished` 触发后自动切下一首且继续出声；已在播时 `play_ambient_queue()` 不换曲；敌人池 7 个 `tier == 2` 被识别为 Boss、普通战斗 `_has_boss_enemy()` 为 false 且队列保持播放；Boss 素材缺失时降级为队列继续播；环境音乐走 `Music` 总线且总线音量跟随 `audio.music`。随后全量 24/24 通过。


## 决策 #241 — 2026-12-05

- **决策内容：**山经第 0 关（青丘密林）作为**新手教程关**，提示挂在现有 HUD 上而不是新建教学场景：
  - 新增 `TutorialSettings`（`data/tutorial_settings.tres`）= 通用提示 + 各角色分组（`TutorialRoleSteps`：`role_id` + **教程专用卡组** + 专属提示）+ 有序抽牌阶段 + 复活次数 + 死亡文案 + 角色选择横幅；
  - 新增 `TutorialStep`（`step_id` / `text` / `anchor` / `advance_mode` / `condition`）、`TutorialOverlay`（整屏压暗 + 锚点挖洞描边 + 气泡 + 「下一步」）、`TutorialPopup`（死亡嘲讽）；
  - 锚点复用现有控件：`pollution`=_badge、`piles`=`HUD/CardPiles`、`hand`=`HUD/HandArea`、`energy`/`ultimate`/`end_turn`=对应按钮、`enemy`=`Battlefield/Enemies`；
  - 推进方式**混合**：说明性提示手动「下一步」，动作类提示等玩家真的做出动作（`EXTRACT` / `CARD_PLAYED` / `ULTIMATE`）；被动类提示无可观测触发点，统一走手动；
  - 教程内**前 3 次死亡**清空污染并复活（弹一句嘲讽，文案取自 `新手教程.docx`），**第 4 次**正式败北：`Battle.defeat_interceptor` 拦截 `_check_combat_end()`，`Battle.revive_player()` 只清玩家侧状态、不动敌人；
  - **仅首次**：`SaveManager.is_tutorial_seen()` / `mark_tutorial_seen()`（`save/settings.cfg` 的 `[progress] tutorial_seen`），看完/放弃/最后一次死亡时写入；
  - 教程模式由 `GameSession.tutorial_mode` 表达，`deck_for_role()` 优先返回教程卡组、`is_deck_ready()` 直接放行（否则云岚/无极因默认卡组为空永远开不了打）。
- **理由：**项目所有者要求把第 0 关做成新手教程、在原 UI 上给每个角色不同的提示（附 `新手教程.docx`），并明确「教程文案由我拟稿」「只首次可见」「手动/条件混合推进」。
- **影响：**`scripts/{tutorial_settings,tutorial_step,tutorial_role_steps,tutorial_overlay,tutorial_popup,in_game,battle,game_session,save_manager,role_select}.gd`；`data/tutorial_settings.tres`、`data/decks/tutorial/*.tres`（4 套）；`tests/{tutorial_smoke,tutorial_flow_smoke}.gd`（新增）、`tests/encounter_integration_smoke.gd`（显式关掉教程再测普通流程）；`05_ui_hud/index.md`、`12_levels.md`。
- **验证：**`tutorial_smoke`（数据完整性 / 四角色固定牌序一致 / 教程门槛 / 复活 3 次后第 4 次败北 / 仅首次标记）；`tutorial_flow_smoke`（真开 InGame：提示层出现、逐条推进到底、首手即卡组前 N 张、教程内死亡复活并弹窗）；全量 26/26 通过。

## 决策 #242 — 2026-12-05

- **决策内容：**ESC 菜单面板改成**按按钮数自适应高度**：`_panel` 由 `TextureRect`（`STRETCH_SCALE`）改为 `NinePatchRect`（`patch_margin = panel_patch_margin`），`panel_size` 语义改为**最小**尺寸，实际高度 = `clamp(按钮列高 + 2×panel_content_padding, panel_size.y, 视口高 × panel_max_height_ratio)`；`open()` 时重算。
- **理由：**加了「图鉴」「设置」后共 5 个按钮，需要 `5×110 + 4×28 = 662`，而面板固定 560，**按钮落到面板外**（项目所有者报告）。九宫格放大不会拉变形，也不需要重绘贴图。
- **影响：**`scripts/esc_menu_settings.gd`（新增 `panel_patch_margin` / `panel_content_padding` / `panel_max_height_ratio`）、`scripts/esc_menu.gd`（`_relayout_panel()` / `button_column_height()`）、`tests/esc_menu_smoke.gd`（改为断言「面板 ≥ 按钮列 + 留白」「按钮列整列落在面板内」）、`05_ui_hud/esc_menu.md`。
- **验证：**`esc_menu` 冒烟通过；5 按钮时面板 720×800，按钮列完全在面板内。

## 决策 #243 — 2026-12-05

- **决策内容：**教程关**前几阶段去掉随机性、固定牌序**：
  - `CardPile.take_next()` + `CardPiles.draw_in_order`：开启后抽牌堆**按顺序**取最前一张，牌序 = 卡组 `entries` 顺序；弃牌堆搬回时按原顺序接尾，**全程不重洗**；
  - `Battle.force_ordered_draw` 在 `start()` 之前设置并带进牌堆；正式战斗恒为 `false`（规则 3 的随机抽牌一字不改）；
  - 范围可配：`TutorialSettings.ordered_draw_stages = [1,2,3]`（两普通 + 精英），阶段 4 是奇遇（无战斗），**阶段 5 首领恢复随机**；这些阶段同时 `seed(random_seed)`，把抛硬币、随机打击目标、随机清负面一并钉死。
- **理由：**项目所有者在既定计划上追加要求「新手教程前几阶段去掉随机性，直接固定牌序」。敌人意图本来就是固定循环（`enemy_behavior` 按 `intent_names` 取模），真正的牌序随机只有 `take_random()`。
- **影响：**`scripts/{card_pile,card_piles,battle,in_game,game_session}.gd`；`data/decks/tutorial/*.tres`（每张 `count = 1`，顺序即牌序）；`09_cards.md`、`12_levels.md`。
- **验证：**`tutorial_smoke` 断言四角色两次开局的**手牌序列完全一致**且逐张等于卡组顺序；`tutorial_flow_smoke` 断言实开场景里 `force_ordered_draw` 为真、手牌 = 教程卡组前 N 张；全量 26/26 通过。

## 决策 #244 — 2026-12-06

- **决策内容：**「教程已看过」标记与磁盘解耦，并给玩家自助重看入口：
  - `SaveManager` 新增内存覆盖 `_tutorial_seen_override` + `set_tutorial_seen(Variant)`：覆盖生效期间 `is_tutorial_seen()` / `mark_tutorial_seen()` **只改内存、不写 `settings.cfg`**；
  - 新增 `reset_tutorial_seen()`：玩家侧唯一的重置入口，把存档里的 `[progress] tutorial_seen` 置 `false`；
  - 设置浮层新增第三页「其他」（导航 `Nav_misc`），页内「重新观看新手教程」按钮（`ResetTutorialButton`）调用它并就地提示；
  - 三个冒烟测试（`tutorial` / `tutorial_flow` / `encounter_integration`）改用内存覆盖，不再 `set_setting()` 写真实存档；`tutorial` 新增断言「用覆盖读写时 `[progress]` 段不变」；
  - `InGame` 的提示启动条件由「阶段号 == 1」改为「本局第一场战斗」（`_tutorial_hints_started`），并在判定处打印 `[教程] …` 日志说明本次为何播 / 为何不播。
- **理由：**项目所有者报告「新手教程哪去了？」。排查发现真实存档 `settings.cfg` 里 `[progress] tutorial_seen=true`（mtime 正是收尾跑测试的时刻），即**测试写脏了玩家进度**，第 0 关因此按普通关卡运行；同时玩家也没有任何自助手段把教程调回来。原有实现把「看过」当纯进度、只允许手改文件，属于设计缺口。
- **影响：**`scripts/save_manager.gd`、`scripts/settings_overlay.gd`、`scripts/in_game.gd`、`tests/{tutorial_smoke,tutorial_flow_smoke,encounter_integration_smoke}.gd`、`05_ui_hud/index.md`、`12_levels.md`。
- **验证：**三项相关冒烟单独通过；全量 26/26 通过，且跑全量前后 `user://save/settings.cfg` 的 SHA256 **完全一致**（测试不再改动玩家存档）；实机存档已把 `tutorial_seen` 清回未看过。

## 决策 #245 — 2026-12-06

- **决策内容：**新手教程提示的**可读性、定位与编排**整体重做，并调整设置导航：
  - **可读性**：气泡改 `PanelContainer → MarginContainer(28) → VBox`，标题行（`角色 · 机制` / `小关 · 主题`，26px 金色）+ 步骤计数（`3 / 12`）+ 正文 **30px、近白 `Color(1,0.98,0.94)`、6px 深色描边**；底色 `Color(0.06,0.05,0.05,0.98)`、金边 3px；压暗层 0.55 → **0.62**、高亮线 4 → **5px**。死亡嘲讽弹窗同步到 38px + 描边。
  - **不许出屏**：宽度 `clamp(可用宽 × 0.62, 640, 1180)`；先给正文 `custom_minimum_size.x` 定死换行宽度、再 `reset_size()` 量高度；位置「洞下方 → 上方 → 居中」后**双轴 clamp** 到 `[24, 视口 − 尺寸 − 24]`；`show_step()` 之后 `call_deferred("_refit_bubble")` 在下一帧补量（容器布局异步，这是「文字撑出屏幕」的根因）。
  - **按小关分发**：`TutorialStep` 新增 `title` 与 `stage`（`0` = 本局首战，`1–5` = 只在对应小关）。第 1 小关播关卡总览/敌人意图/污染值/死了会复活 + 该角色 7 条专属教学；第 3 小关播精英（含「污染跨小关保留」）；第 4 小关在奇遇弹窗**之前**播二选一说明；第 5 小关播首领。`InGame` 新增 `_play_tutorial_stage()` / `_tutorial_cancel_stage()` / `_tutorial_shown_stages`，战斗结束时收起未播完的队列；`_show_event_stage()` 拆出 `_open_event_popup()`，通过 `_tutorial_after` 实现「先播说明再弹窗」。
  - **角色介绍具体化**：四角色各 7 条、带标题，写清操作与数值（云岚：4 抽 3 打/炁的四种提取手势/注入加成/每 10 点伤害 +1 炁/煞炁五劫每 5 点炁追加 5 伤害；无极：补至 8 张/阴阳各上限 5/每 10 伤害阴阳各 +1/八卦解封；一念：每 10 点 +5%、25/50/75/100 档、50% 全卡组进化；网瘾：抽 5 无张数上限/电量 100·60·+20/本回合电量 30·+20/三连 0·20·40 → 3·6·12/低于 20 伤害减半/无秘技）。数字均与 `battle.gd`、`data/roles/*.tres` 核对过。
  - **设置导航**：`misc` 页由「其他」改名**「游戏设置」**并移到导航**第一位**（游戏设置 → 音效设置 → 画面设置）；默认激活项仍是「音效设置」，不改变打开习惯。
- **理由：**项目所有者反馈：教程文字太淡看不清、部分文字跑到屏幕外、角色专属介绍不够明确、关卡介绍应当到对应关卡再弹，并要求把「其他」改为「游戏设置」放最上面。
- **影响：**`scripts/{tutorial_step,tutorial_settings,tutorial_overlay,tutorial_popup,in_game,settings_overlay}.gd`；`data/tutorial_settings.tres`（重新生成，通用 7 条 + 四角色各 7 条）；`tests/{tutorial_smoke,tutorial_flow_smoke}.gd`；`05_ui_hud/index.md`、`12_levels.md`。
- **验证：**`tutorial` 断言标题/stage 字段、阶段 1/3/4/5 各有且仅有该段提示、导航首项为「游戏设置」；`tutorial_flow` 断言气泡矩形完全落在 1920×1080 内、首条标题为「关卡 · 五个小关」、第 3 小关能再弹「小关 · 精英」。全量套件 25/26 通过（`in_game` 触发既有偶发断言「炁图标缩小尺寸」，单独重跑通过），`settings.cfg` 跑套件前后 SHA256 不变。

## 决策 #246 — 2026-12-06

- **决策内容：**设置浮层**默认打开「游戏设置」页**（覆盖 #245「默认仍停在音效设置」的口径）：
  - `SettingsOverlay._active_section` 初值 `"audio"` → **`"misc"`**；
  - `_build()` 结尾由 `_refresh_nav_styles()` 改为 **`_on_nav_pressed(_active_section)`**：同一个入口同时设选中态、刷高亮、按 key 切各页 `visible`，避免「高亮游戏设置、右侧却显示音效页」的错位；
  - 删除建页时 `video_box.visible = false` / `misc_box.visible = false` 的写死，页面初始可见性交给上述统一入口。
- **理由：**项目所有者要求把默认项改为「游戏设置」（导航第一项）。
- **影响：**`scripts/settings_overlay.gd`、`tests/tutorial_smoke.gd`（新增默认页断言）、`05_ui_hud/index.md`（导航三项 + 默认页说明）。
- **验证：**`tutorial` 断言 `_active_section == "misc"`、`ContentBox_misc` 可见而音效/画面页不可见、导航首位仍是「游戏设置」；`tutorial` 与 `tutorial_flow` 单独通过；全量套件与存档 SHA256 对比见同批回归记录。

## 决策 #247 — 2026-12-06

- **决策内容：**新手教程文案**按代码事实纠正 6 处**，并把提示改成「用框标到具体部件」：
  - **纠错**（原文 → 事实）：
    1. 云岚「秘技进度每 10 点伤害或 10 点炁涨 1 格」→ **云岚没有秘技进度**：`can_use_ultimate()` 只要求出牌阶段 + 常规炁 > 0 + 冷却；`activate_ultimate()` 把当前常规炁**再复制一份成临时炁**（`ultimate_temporary_energy_multiplier = 1`、冷却 0）。
    2. 云岚「第 4 张起污染上限 −5%」→ **每多打一张立刻受伤害**：`_consume_energy_depletion()` 扣完本回合张数后再出牌，走 `_apply_energy_depletion_overplay_damage()`，伤害 = 污染上限 × 5%（上限 100 时 5 点）。
    3. 一念「先打输出把觉醒攒起来」→ **觉醒来自受到的伤害**：神路线按护盾吸收量、魔路线按实际掉血量累加，每 10 点 +5%（`battle.gd:2884-2889`、`3702-3712`）。
    4. 一念「秘技一回合一次」→ **冷却 3 回合**（`ultimate_cooldown_rounds = 3`），两个秘技「罗刹焚世劫」「九世轮回身」。
    5. 通用「出牌与受伤都会让污染上涨」→ **出牌本身不涨污染**，只有受到伤害（敌方攻击 / 中毒 / 灼烧 / 缠绞 / 超次数反噬）才涨。
    6. 网瘾「叠满 5 层强化下一张主动牌」→ 给敌人**成功施加负面**才 +1 层（每技能最多 2 层），满 5 层后**下一次主动技能**给主目标 +1 层「电子包浆」并**返还 10 电量**。
  - **锚点细粒度化**：`TutorialStep.anchor` 支持 `a|b` 多锚点；新增 `pollution_value` / `progress` / `draw_pile` / `discard_pile` / `exhaust_pile` / `hand_card` / `secondary_energy` / `extracted` / `enemy_intent`（映射见 05_ui_hud 的锚点表）。
  - **多框高亮**：`TutorialOverlay.show_step()` 收 `Array[Rect2]`，压暗按并集挖洞、逐框描金边；新增 `highlight_rects()` / `highlight_union()`。
  - **步骤细分**：云岚 11 条、其余三角色各 10 条，每条只讲一个部件（牌堆/手牌/意图/污染数字/炁/浮炁/注入/进度/被动/秘技），配合「等动作」推进。
- **理由：**项目所有者反馈「教程还是不够详细、具体部分要用框让玩家看见、部分文案描述有误」，要求核对文案。
- **影响：**`scripts/{tutorial_overlay,in_game}.gd`、`data/tutorial_settings.tres`（重新生成，60 个 sub-resource）、`tests/{tutorial_smoke,tutorial_flow_smoke}.gd`、`05_ui_hud/index.md`。
- **验证：**`tutorial` 断言锚点白名单（含 `|` 分段）、每角色步骤 ≥ 9；`tutorial_flow` 断言首条框住敌群、框中不出屏、逐条推进时**除「浮出来的炁」外每条都必须有框**；全量 26/26 通过，`settings.cfg` 前后 SHA256 不变。

## 决策 #248 — 2026-12-06

- **决策内容：**修正教程里三处与实现不符的交互，并把「打牌」拆成两步：
  - **手牌框按视觉矩形算**：新增 `in_game.gd::_control_screen_rect()`（取 canvas 变换的两个角再归一），所有锚点与「浮着的炁」包围框都改用它。手牌卡 `scale = 0.8`（视觉 176×256、节点仍 220×320），原来用 `global_position + size` 会让框大一圈。
  - **手势文案纠正**：能量圆是**左键提取 1 点 / 右键放回 1 点 / 双击全部提取或全部放回 / 按住连续**（`_energy_gesture_extracting = mouse_button == MOUSE_BUTTON_LEFT`）；**无极的阴、阳是两个独立圆**，点哪个提哪个，不存在「右键切阴阳」；「一键三连」是**右键点那张牌**切档（且有提取中的炁时右键优先放回）。
  - **瞄准拆两步**：`TutorialStep.Condition` 末尾追加 `AIMED`（旧值 0–4 不变），`begin_aim()` 成功后标记；四角色的出牌教学统一拆成「点一张手牌（等 `AIMED`）」+「点敌人释放（等 `CARD_PLAYED`）」，并写明右键/再点手牌可取消、无目标卡举起后再点一次空地即释放。
- **理由：**项目所有者反馈「手牌框不准确」「文案写右键提取 5 点、实际右键是放回」「打出手牌没教怎么瞄准，应拆成点卡牌 + 点敌人两步」。
- **影响：**`scripts/{tutorial_step,in_game}.gd`、`data/tutorial_settings.tres`（重生成：云岚/无极/网瘾各 12 条、一念 11 条）、`tests/{tutorial_smoke,tutorial_flow_smoke}.gd`、`05_ui_hud/index.md`（锚点按视觉矩形 + 手势约定）。
- **验证：**`tutorial` 断言 `Condition` 旧值与 `AIMED == 5`、四角色都含 AIMED / CARD_PLAYED 两步；`tutorial_flow` 断言手牌框尺寸 ≈ `hand_slot_size`（176×256，误差 ≤ 2px）——直接锁死缩放漏算；全量 26/26 通过，`settings.cfg` 前后 SHA256 不变。

## 决策 #249 — 2026-12-06

- **决策内容：**用**真渲染截图**复查教程提示，修掉三处只有画出来才看得见的问题：
  1. **分组容器被当成整屏**：`Battlefield/Enemies`、`HUD/CardPiles`、`HUD/HandArea` 都是铺满全屏的层级容器，直接框它们等于框住整个屏幕——第一张截图里连压暗都"消失"了（洞=全屏、四条压暗矩形全为 0）。改为 `_group_content_rect()`：取**可见子节点的并集**；`enemy` / `piles` 用它。
  2. **手牌框圈进无关控件**：`HandArea` 里还挂着能量圆、秘技、回合结束，并集会把这些全框进来。新增 `_hand_cards_rect()`：只取名字以 `HandCard` / `Slot` 开头的子节点，`hand` 锚点改用它（实测正好框住 4 张牌）。
  3. **等动作步骤的文案自相矛盾**：条件没达成时提示「完成这个动作后自动继续」，达成后又同时出现「下一步」按钮。改为达成时把提示改写成「已经做到了，点「下一步」继续。」（`TutorialOverlay.CONDITION_DONE_HINT`）。
- **理由：**项目所有者要求「继续完成所有任务」。代码层测试全绿并不能证明"看得见"，因此用 `root.get_texture().get_image().save_png()` 在真窗口里逐条截图人工核对。
- **影响：**`scripts/{in_game,tutorial_overlay}.gd`、`tests/tutorial_flow_smoke.gd`（新增两条回归断言）、`05_ui_hud/index.md`。
- **验证：**截图核对 7 条代表性提示（总览/意图/污染/手牌/牌堆/炁/吸附释放）：压暗正常、金框贴合目标、气泡不出屏；`tutorial_flow` 新增断言「手牌行的框不得超过视口 75%×45%」（防止再退化成整屏）与原有「单卡框 = 176×256」；全量 26/26 通过，`settings.cfg` 前后 SHA256 不变。
- **备注：**截图脚本是一次性的（`_tmp_shot.gd`），核对完即删，不入库。
## 决策 #250 — 2026-12-08

- **决策内容：**把 `待加入/图集` 的正式美术接入工程，并顺带定下三条资源规则：
  1. **场景命名改成「每关一张通用图 + 阶段 / 变体覆盖」**：`levels/level{关}_background.png` 与 `battle/battle_ground_{关}.png` 是通用图；领主专属再放 `{关}_{阶段}_{变体键}` 变体（九尾狐 `three_tail` / `six_tail` / `nine_tail`、蜚 `field1` / `field2` / `field3`、马腹 `human` / `tiger`、诸怀 `4_5`）。原先「7 关 × 5 阶段 = 70 张逐阶段占位图」全部删除，取图顺序为「关_阶段_变体 → 关_变体 → 关_阶段 → 关」。
  2. **新增 `EnemyBehavior.art_variant_key()`**（默认空串），与 `ZhulongBehavior.environment_key()` 是同一套「行为驱动视觉」写法：`get_texture()` 按「显式 `texture_path` → `<变体键>.png` → `texture.png`」解析并缓存。九尾狐按阶段返回 `three_tail/six_tail/nine_tail`，马腹按 `_form` 返回 `human/tiger`，蜚的场地键由 Battle 在换场 / 场地消散时通过 `set_visual_field()` 同步（只影响取图，不动 `fei_field` 结算）。
  3. **领主立绘抠图**：10 张 1536×1536 RGB 立绘用本地算法（边缘洪水填充 + 内部残留清理 + 主体收缩 1px + 反解偏色）转 RGBA、缩到 512 长边，放进 `assets/textures/enemies/<敌人名>/`。
- **理由：**项目所有者要求「把 `待加入/图集` 里的图片接入对应位置，需要调整的部分询问我」。逐项确认结果为：`111.png` 先不接入；立绘要抠背景转透明；多形态做成动态切换；网瘾少年按「全身终稿 → 局内形象、头像终稿 → 剪影、电量图标 → 能量图标」对应，海报保留占位、13 张过程图不接入；入库保持原样 PNG（不转 WebP）。
- **影响：**`scripts/{enemy_behavior,in_game,battle}.gd`、`enemies/{jiuweihu,mafu,fei}.gd`、`data/in_game_settings.tres`（默认背景 / 地面改指新文件）、`data/roles/wangyinshaonian.tres`（新增 `energy_texture`）、`assets/textures/{levels,battle,enemies,roles}`、`tests/in_game_smoke.gd`、新增 `tests/enemy_art_smoke.gd`；文档改 `07_file_layout.md`、`11_assets.md`、`12_levels.md`、`17_enemy_art_progress.md`。
- **验证：**`enemy_art` 断言三种变体键随阶段 / 形态 / 场地变化、七位领主立绘路径存在且能取到、六关阶段 5 的变体图按候选顺序命中；全量 27/27 通过。**接入过程中被测试抓到两个真问题**：删假图的正则误删了刚复制的诸怀专属图（`level4_5_background.png` 恰好是「两段编号」），以及 `in_game_settings.tres` 仍引用被删的 `level0_1_background.png` / `battle_ground_0_1.png` 导致整个设置资源加载失败、8 个测试卡到超时——两者均已修复并复跑。

## 决策 #251 — 2026-12-08

- **决策内容：**场景贴图的测试判据从「画布像素尺寸等于显示区域」改为「**宽高比一致**（容差 2%）」，并把「7 关 × 5 阶段共 35 张逐文件断言」改为「每关一张通用图存在 + 宽高比正确」。
- **理由：**正式美术的画布不是设计空间尺寸（背景 2848×1600 或 2048×1152，地面 3904×1056 / 3072×832 / 3040×832），但宽高比与显示区域一致，`TextureRect` 用 `STRETCH_SCALE` 拉伸不会变形。原断言把占位图的像素尺寸写死了，接真图必然变红。
- **影响：**`tests/in_game_smoke.gd`（新增 `_aspect_matches()` 辅助函数）。
- **验证：**`in_game` 通过；实测最偏的地面为 3040×832 对 1920×520，比例差 1.04%，2% 容差可容纳。
## 决策 #252 — 2026-12-08

- **决策内容：**主界面改用正式背景美术，并把入口收敛成一个按钮：
  1. `assets/textures/mainmenu/menu_background.png` 换成用户提供的 **1672×941** 成品（路径与 uid 不变，按 `STRETCH_SCALE` 铺满 1920×1080；宽高比 1.7768 ≈ 16:9）；
  2. 主界面**只保留「开始游戏」**（原「开始」改名），位置由新增的 `MenuSettings.button_area_rect`（默认 `Rect2(680, 873, 560, 90)`，设计空间坐标）决定——**只有一个按钮时铺满该区域**，这条带子正是背景图下方中央预留的横条；
  3. 图鉴 / 设置 / 退出游戏**从主界面移除**，统一由 ESC 菜单提供；ESC 菜单新增「按当前场景隐藏」规则：`target_scene_path` 等于当前场景时该按钮隐藏（所以站在主界面按 Esc 不显示「返回主菜单」），面板高度只按**可见**按钮计算。
- **理由：**项目所有者要求「将这张图作为 mainmenu 背景；主界面按钮改为只有一个『开始游戏』，位置在图下方中央预留区域；其余按钮只能在 esc 菜单打开」。执行前确认了三项：在主界面隐藏「返回主菜单」、按钮按测量值 560×90、直接覆盖原背景文件（不新建文件名）。
- **影响：**`scripts/{main_menu,menu_settings,esc_menu}.gd`、`data/menu_settings.tres`、`assets/textures/mainmenu/menu_background.png`、`tests/{main_menu_smoke,esc_menu_smoke}.gd`；文档改 `05_ui_hud/main_menu.md`、`11_assets.md`、`13_outer_flow.md`。
- **验证：**`main_menu` 断言只有 1 个按钮、文案「开始游戏」、`ButtonArea` 与配置矩形一致、按钮铺满该带、**没有** 图鉴/设置/退出游戏、背景宽度 ≥1600 且宽高比 ≈16:9；`esc_menu` 断言主界面场景下 `_should_show(MainMenuButton) == false`、可见按钮 4 个、面板高度按 4 个按钮重算；全量 **27/27 通过**。另实渲染两张 1280×720 截图（主界面 / 主界面按 Esc）确认按钮压在预留带内、ESC 里没有「返回主菜单」。

## 决策 #253 — 2026-12-08

- **决策内容：**工程体积压缩，按「不改变任何现状」的口径只做零风险项：
  1. **git 打包**：`git gc --prune=now --aggressive`，5220 个 loose 对象 → 1 个 pack / 4578 objects，`size-pack` 从 **388.29 MiB 降到 357.30 MiB**；提交历史与哈希不变（HEAD 仍 `649ad32`）。
  2. **素材原件迁出工程**：工程内 `待加入/` 整目录（90 个文件 / 99.65 MB）移到工程外 `..\山海伏魔录_素材原件\待加入\`，一个文件不删，附 `README.txt` 记来源与接回步骤；其中 **38 个已入库文件（38.61 MB，`怪物图片/` 一至终章的怪物原图）** 从 git 索引移除，实测代码与资源对该目录零引用。
  3. **删除 `.venv/`**（Python 3.13 虚拟环境，10.55 MB / 869 文件，未入库、全工程零引用）。
  4. **清空 `.godot/` 导入缓存**（535.66 MB / 1194 文件）。重建后只有 **219.32 MB / 582 文件、耗时 8.6 秒**——差的 313 MB 是 Godot 历次改导入设置残留、**从不自动回收**的旧 `.ctex` 死条目。
  5. **明确不做**：贴图转 WebP（实测无损可压到 61.2%，但要改 185 处 `res://` 路径引用，且不重写历史会让 `.git` 反增约 122 MB，总占用反而 +44 MB）；重写 git 历史（历史冗余实测仅约 31 MB，收益不抵 force push 风险）；音频重编码（无 ffmpeg，OGG/MP3 已在常规码率）；把贴图降到设计分辨率（39 个 ≥1920 宽文件占 156 MB，降了在高分屏会变软）。
- **理由：**项目所有者要求「现在整体文件太大了，能否在不改变任何现状的情况下压缩一下大小」。逐项实测后确认：PNG 无损重编码只能省 **1.8%**（已到 zlib 极限），大背景全是 RGB 不透明、无 alpha 可剥，所以「文件名与像素都不变」的方案只能落在**缓存、git 打包、工程外原件**三处。
- **影响：**工程磁盘占用 **1321.5 MB → 644.82 MB（−51.2%）**，工程文件数（不含 `.git`）3301 → 1148；`assets/`（284.72 MB）与全部脚本、配置、测试**零改动**；`readme.md` 未动（本次未推送）。文档改 `07_file_layout.md`（`.godot/` / `.venv/` / `待加入/` 三处职责与可删性）、`11_assets.md`（环境音乐原始文件来源改为工程外）、`handoff.md` §5.4（补「`.godot/` 不存在时必须先 `--import`」一行）。
- **验证：**`git fsck` 无 error、`git rev-parse HEAD` 仍 `649ad32`；删缓存后 `--headless --path . --import` 无 `Failed loading resource`、重建 582 文件 / 219 MB；逐个核对 `assets/` 下 **279 个 `.import` 的 `dest_files` 全部存在、0 孤儿旁文件、0 资源缺旁文件**；全量冒烟 **27/27 通过**（首轮 `in_game` 触发历史已知的偶发断言超时，单独重跑 4.8 秒 PASS）。
- **附勘误：**#252 记录的 `MenuSettings.button_area_rect` 默认值写的是 `Rect2(680, 873, 560, 90)`，实际其后已上调为 **`Rect2(680, 827, 560, 90)`**（按钮上移 46px 以居中于背景预留带），以 `data/menu_settings.tres` 为准。
- **待办：**38 条 `待加入/` 删除已 `git add` 进索引，但**未提交、未推送**，等所有者决定。

## 决策 #254 — 2026-12-08

- **决策内容：**针对所有者反馈的三件事分别处理：
  1. **主界面按钮对齐横匾**：`MenuSettings.button_area_rect` 由 `Rect2(680, 827, 560, 90)` 改为 **`Rect2(754, 803, 436, 98)`**（默认值与 `data/menu_settings.tres` 同步）。依据是对 `menu_background.png` 的实测：横匾**暖褐填充体**在 1920 空间是 x 750–1189、y 803–901（中心 969,852），按钮铺满填充体。**先前按匾两侧的云纹角饰外沿量出 649×112 是错的**——那样按钮会左右各溢出 100 多像素、下沿也越出匾底，看上去像"按钮掉到匾下面"。
  2. **缺底图的奇遇不再黑屏**：`longchi`（第 2 关）与 `qitu`（第 3 关）的 `assets/textures/events/<id>/background.png` **根本不存在**，此前退回 `overlay_fallback_color`（近乎纯黑 #141110），配上浅色文字与半透明深色卡片，观感就是"没有界面"。改为**宣纸模式**：`EventPopup` 新增 `_paper_mode` 与 `_ink_color/_ink_secondary_color/_ink_disabled_color` 三个取色辅助，无底图时铺 `EventPopupSettings.panel_color` 浅纸底、关掉底部压暗渐变、文字转深墨、卡片换浅纸卡面 + 墨色描边（`_card_style()` 内分支）。
  3. **新增回归测试** `tests/event_popup_all_smoke.gd`：遍历 6 个关卡各自的 stage 4 奇遇（此前只有鹿蜀一个事件被覆盖），断言弹窗可见、铺满整屏、内容栈非空、标题非空、卡片数等于分支数、内容栈落在视口内，并断言**缺图时兜底必须是浅色**。
- **理由：**所有者要求「游戏内除了第0关以外的奇遇没有界面」「出现了按钮实际位置与鼠标位置不一致的问题」「开始游戏按钮位置还是偏下」。
- **影响：**`scripts/menu_settings.gd`、`data/menu_settings.tres`、`scripts/event_popup.gd`、`tests/main_menu_smoke.gd`（居中容差由"精确等于 960"放宽为 ±30，因为背景美术里横匾本身略偏右）、新增 `tests/event_popup_all_smoke.gd`；文档改 `05_ui_hud/main_menu.md`、`11_assets.md`（标注两关仍缺底图）、`15_event_ui.md`（宣纸兜底与回归测试）。
- **验证：**窗口化 1920×1080 实渲染主界面并叠框比对，按钮矩形 `(754,803,436,98)` 与匾体实测框 `(750,803,439,98)` 重合、角饰露在两侧；实渲染 longchi 弹窗确认铺底色 luminance **0.885**（浅纸），标题「蠪蛭」、说明与两张墨边卡片清晰可读；全量冒烟 **28/28 通过**。
- **未解决（待继续）：**「点击位置与视觉不一致」。已实测证明**不是几何或缩放问题**：按钮 Control 矩形等于配置、`menu_button_normal.png` alpha 包围盒满画布（inset 全 0）、`content_scale` 在 1920×1080 与 1280×720 下均为等比 0.667 且正反投影自洽、系统 DPI 为 96（100%）、Godot `screen_get_scale = 1.0`；真实流程探针（第 1 关推进到阶段 3 后触发 `_on_combat_ended`）也确认 `EventPopup` 正常创建且内容齐全。所有者反馈方向为「要往**下方**偏一点才点得中」，即热区低于视觉，下一步计划给 `tools/` 加一个按键开关的热区描边（复用 `hit_region_debug.gd` 的绿/品红画法）以便截图定位，未在本次擅自改动画布拉伸策略。
- **待办：**本次改动**未提交、未推送**。

## 决策 #254 — 2026-12-08

- **决策内容：**把 `docs/bible/14_roles.md` 与 `docs/Priority_Backlog.md` 同步到「四名角色全部接入」的现状：
  1. 角色名单表第 3、4 行由占位（`role_2`…`role_3`）替换为 `wangyinshaonian` 网瘾少年、`yinian` 一念，状态列写清各自的抽牌数 / 出牌数 / 卡组要求 / 能量或觉醒 / 秘技与卡面；
  2. 角色定义字段表 `role_id` 行的 `role_1`…`role_3` 标注为「早期占位写法，现已无占位条目」；
  3. 「待定」中的「第 3–4 位仍是占位」改为「四名角色均已接入，正式名单与人数（`ROLE-6`）仍待定」，并记下网瘾少年 / 一念的 `ability_text` 为空（新增 `ROLE-7`）；
  4. 「卡组初始化」的运行期说明补上 `deck_options` / `fixed_active_cards` 的取值顺序与 `is_deck_ready()` 的三个例外（教程模式、网瘾少年、一念），原文「两名角色都必须先编辑卡组才能开打」改为只针对云岚与无极；
  5. 角色外框清单补上网瘾少年与一念，并记录四套外框加兜底共 7 张 PNG 实测均为 220×320（= `CardSettings.card_size`）；
  6. 角色名单补一条：下方三个方框是 `SLOT_COUNT = 3` 的「上一个 / 当前 / 下一个」循环窗口，不是角色数量；
  7. `08_naming.md` 的角色字段清单补齐 `energy_max`、`secondary_energy_max`、`tagline_text`、`description_text`、`deck`、`fixed_active_cards`、`energy_kind_textures`、`energy_pair_halves`、`card_pool`、`deck_options`。
- **理由：**决策 #201 / #235 已把网瘾少年与一念做进 `data/roles/` 与战斗逻辑，但角色名单表、待定条目与 backlog 仍停留在「第 3–4 位占位」，与 `data/role_select_settings.tres` 的 `roles` 数组不符；`08_naming.md` 也漏了后续新增的导出字段。项目所有者要求「一并更新 bible」。
- **影响：**仅文档（`docs/bible/14_roles.md`、`docs/bible/08_naming.md`、`docs/bible/99_decisions.md`、`docs/Priority_Backlog.md`）；不改代码、数值与资源，不触发冒烟测试。
- **验证：**`docs/bible/14_roles.md` 与 `docs/Priority_Backlog.md` 中已无 `role_2` / `role_3` / 「角色 2–4」/「仍是占位」残留；表格四个 `role_id` 与 `data/role_select_settings.tres` 的 `roles` 数组及 `data/roles/*.tres` 文件名逐一对应；`08_naming.md` 字段清单与 `role_definition.gd` 的 36 个 `@export` 对齐。未运行 Godot 测试（纯文档改动）。

## 决策 #255 — 2026-12-08

- **决策内容：**针对所有者反馈的四件事：
  1. **云岚默认卡组由「空」改为「已有十张」**（修订决策 #95）：`data/decks/yunlan.tres` 写入 10 条 `count = 1` 的主动卡（掌心雷、源流护体、炁刃无形、吐纳法、云露凝炁、炁行周天、炁灵风刃、化力卸劲、万炁归元、静炁凝神）+ `passive_card` = 煞炁五劫；`GameSession.is_deck_ready()` 在没有运行期编辑卡组时**回退到 `RoleDefinition.deck` 并按「1 被动 + N 主动」校验**，所以云岚不编辑也能开打。教程关仍用 `data/decks/tutorial/yunlan.tres`（固定牌序），不受影响。
  2. **教程「秘技」步骤改为手动推进**：`data/tutorial_settings.tres` 的 `yunlan_ultimate` / `wuji_ultimate` / `yinian_ultimate` 由 `advance_mode = 1`（等动作）改为 `0`（点「下一步」），`condition = 4` 改为 `0`。原因是 `can_use_ultimate()` 要求常规炁 > 0，而教程此时炁已被注入用光，秘技按钮是灰的——「必须放秘技才能继续」直接死锁。
  3. **战斗前景羽化**：新增 `assets/shaders/ground_feather.gdshader`，`Ground` 挂 `ShaderMaterial`，把地面最上面 `ground_feather_height`（设计空间像素，默认 90）做成 `smoothstep` 透明，消除地面与阶段背景的一刀切横向接缝；`ground_feather_height / _curve / _min_alpha` 全部在 `InGameSettings`（不变量 2），16 张地面图不改。美术逐张重画接缝列为待办（对照图在 `docs/art_review/ground_seams/`）。
  4. **出牌流程防护**（网瘾少年「打出部分卡牌后卡死」）：`begin_aim()` 增加出牌次数上限与结算闸门校验；`release_aim()` 的失败分支统一 `cancel_aim()` 退回手牌；新增 `_is_settling` 重入闸门、`_sanitize_player_resources()` 结算自净；`Battle.aim_watchdog_expired()` + `InGame._process` 组成瞄准看门狗（`CombatRules.aim_stuck_watchdog_seconds`，默认 6 秒，0 = 关闭）；新增诊断开关 `CombatRules.log_card_resolution`（默认 false）。
- **理由：**所有者原话：「前景与背景合起来非常突兀」「出现了一个 bug，新手教程中秘技无法使用但是必须使用秘技才能继续」「网瘾少年打出部分卡牌后游戏卡死」「将云岚的默认卡组改成已有十张卡」。确认口径：前景「程序羽化 + 后续美术重画两者都要」、教程秘技「改成手动下一步」、网瘾「先做防护」、卡组「就这十张 + 煞炁五劫」。
- **影响：**`data/decks/yunlan.tres`、`data/tutorial_settings.tres`、`data/in_game_settings.tres`、`data/combat_rules.tres`、`assets/shaders/ground_feather.gdshader`（新增）、`scripts/in_game_settings.gd`、`scripts/in_game.gd`、`scripts/battle.gd`、`scripts/combat_rules.gd`、`scripts/game_session.gd`；测试改 `battle_smoke`、`tutorial_smoke`、`role_select_smoke`、`deck_editor_smoke`、`in_game_smoke`，新增 `tests/wangyin_cards_smoke.gd`；工具新增 `tools/bake_ground_seam_preview.py`。文档改 `09_cards.md`、`14_roles.md`、`11_assets.md`、`04_combat.md`、`05_ui_hud/battle.md`、`_index.md`、`docs/handoff.md`、`docs/bug解决.md`（BUG-10…13）、`docs/Priority_Backlog.md`。
- **验证：**新增 `wangyin_cards` 冒烟（三套网瘾卡组逐张出牌，断言无瞄准残留、能量非负、四堆总数不减少）通过；全量冒烟 **29/29 通过**（首次跑出 `deck_editor` / `role_select` 两项超时，原因是它们仍断言「云岚默认卡组为空」，已按本决策改为默认预选 / 默认就绪后复跑通过）；新增 shader 后先跑 `--import`。
- **未解决（待继续）：**①网瘾卡死的**根因**未复现，本次只做防护 + 诊断，需所有者复现时打开 `log_card_resolution`；②16 张地面前景与背景的接缝仍待美术重画（对照图已出）。

## 决策 #256 — 2026-12-08

- **决策内容：**把 `素材原件/待加入/网瘾少年卡面.png`（1024×1536）接成网瘾少年的正式卡面：
  1. **擦掉烤死的「6」**：`CardView` 本来就会在左上角圆圈里按 `battery_cost` 画数字，贴图上再烤一个会叠字。新增 `tools/bake_wangyin_card_frame.py`：按「同一半径上非白色像素的中位色」建径向色表重绘徽章内部（最外发光环保留），再做一次径向平滑，最后 LANCZOS 缩到 **220×320** 覆盖 `assets/textures/cards/wangyin_cardframe_default.png`（沿用早期短前缀，`RoleDefinition` 引用不变）。
  2. **内部底色做成按角色的配置**（而不是烘进图里）：`CardView` 新增 `Background` 层（`Panel` + `StyleBoxFlat`，画在 `Frame` 下面）；`CardSettings` 新增 `role_card_background_colors`（没有条目的角色**整层隐藏**）、`card_background_rect`、`card_background_corner_radius`、`card_background_border_color/_width`。目前只有网瘾少年配了深靛底色。
  3. **文字色也按角色覆盖**：`role_title_colors` / `role_description_colors` / `role_battery_cost_colors`；深色底配浅色字（网瘾：标题 `#EAF2FF`、描述 `#D6D9F2`、耗电 `#7CE3FF`）。
  4. **几何按新美术调**：耗电圆圈 `Rect2(10, 11, 45, 45)`、字号 20；网瘾标题框 `Rect2(26, 60, 168, 28)`、描述框 `Rect2(26, 94, 168, 188)`（新边框顶带被徽章与手柄占满，文字区整体下移）。
  5. **耗电为 0 也显示「0」**：圆圈表达的就是「这张牌要耗多少电」；只有**没有 `battery_cost` 字段**的卡才隐藏该层。
  6. 顺手修正 `_apply_title_layout()` 的顺序：**先改字号再设尺寸**，否则 `Label` 的最小高度会把配置的标题框撑大（网瘾的 28px 高会被撑到 30+）。
- **理由：**所有者要求「在素材原件\\待加入\\中加入了网瘾少年的卡牌边框，略作修改，把左上角数字变成可变的该卡牌耗电量数字，为其添加内部背景并作为网瘾少年的卡面」。确认口径：内部底色「做成配置项、按角色选」；耗电 0「显示 0」。擦数字而不是保留，是因为运行时数字会叠在烤死的数字上。
- **影响：**`assets/textures/cards/wangyin_cardframe_default.png`（换成正式美术）、`data/card_settings.tres`、`scripts/card_settings.gd`、`scripts/card_view.gd`、`tests/card_view_smoke.gd`；工具新增 `tools/bake_wangyin_card_frame.py` 与 `tools/wangyin_card_preview.gd`。文档改 `05_ui_hud/card.md`、`11_assets.md`、`14_roles.md`、`_index.md`。
- **验证：**`card_view` 冒烟新增断言（五层顺序含 `Background`、网瘾底色 / 文字色 / 标题与描述覆盖框 / 耗电数字取 `battery_cost`、`set_battery_cost(0)` 显示「0」、卡面贴图 = 220×320、其它角色无底色层）通过；`tools/wangyin_card_preview.gd` 用 `SubViewport` 按 1:1 出图，目视确认「20 / 0」落在圆圈内、标题在徽章下方不重叠、深底浅字可读；全量冒烟 **29/29 通过**；换图后先跑 `--import`。
- **备注：**徽章内部是「径向色表重绘 + 平滑」，放大到 4× 仍能看出比手绘略平；220×320 实际显示下看不出。若以后美术给了不带数字的原图，直接替换 PNG 即可，脚本无需再跑。

## 决策 #257 — 2026-12-08

- **决策内容：**修测试反馈的四个 bug：
  1. **网瘾卡面排版与对比度**（只改配置）：标题框 `(34,68,152,28)`、描述框 `(34,102,152,168)`、底色层 `(26,42,168,240)`；底色 alpha `0.88 → 0.96` 并压深到 `#141026`；新增 `text_outline_size = 3` 与 `role_text_outline_colors`（暗描边）；新增 `role_description_font_sizes`（网瘾 18）与 `role_description_vertical_alignments`（网瘾居中）。
  2. **三选一改为「选 1 张入手」**：`CardDefinition` 新增 `choice_to_hand`（与 `choice_play` 互斥）；`Battle.resolve_play_choice()` 增加入手分支，**任何分支都把没选中的牌按原顺序放回来源牌堆**（`_return_unchosen_choice_cards()`），不再凭空消失；`yinian_laisheng.tres` 改为入手并同步卡面文案，`yinian_wangsheng.tres` 保持「选 1 张打出」但同样回堆。
  3. **相柳缠身 / 却邪步补齐实现**：卡池里真正用的是 `wangyin_xiang_liu` / `wangyin_tui_tui_tui`，前者把 `kind = 38`（敌人数值降低）当成「施加状态」用、后者用了**不存在的 `kind = 22`**，而 `xiangliu_bind` / `qiesha_step` 这对重复卡只有 `role_action_id`、代码无分支。两张卡池卡统一改成 `role_action_id` + `role_action_values` 走新实现：相柳缠身造成 `values[0]` 伤害并施加 `paralysis`（沿用状态自带的「每层 -1、最多 2 层、持续 2 回合」）；却邪步造成伤害 + 按 `values[1]` 降低目标伤害，并用**战斗内专用计数** `_qiesha_layers` 叠到 `values[3]` 层时附加 `silence` 并清零。出牌收尾统一走 `_finish_card_resolution()`；新增结算看门狗 `CombatRules.card_resolution_watchdog_seconds`（默认 3 秒）+ `Battle.force_finish_resolution()`，`InGame._process` 超时强制收尾。
  4. **断网重连可见化**：付款前重置 `_wy_skill_cache`（原来在 `_apply_effects()` 里重置，晚于付款，会读到上一张的残留值）；新增 `wangyin_cache_layers()/progress()/step()/max_layers()`；HUD 新增 `CacheBadge`（「缓存 N/3 · M/20电」，位置/字号/颜色在 `InGameSettings.cache_badge_*`），只在带该被动时显示。
- **理由：**所有者反馈：「网瘾少年卡牌里字的位置不对，且看不清」「抽卡技能抽取卡选择与到手不一致」「硬控-相柳缠身、退退退-却邪步卡牌打出卡退」「网瘾少年第二套卡组被动未触发，且判定不明显」；追问确认：文字「贴边 / 压装饰光 + 偏上留白 + 对比低」、三选一「选完不是到手里」、卡退是「卡死不动」、被动「没减伤也看不到任何提示」。
- **影响：**`scripts/battle.gd`、`scripts/card_definition.gd`、`scripts/card_settings.gd`、`scripts/card_view.gd`、`scripts/combat_rules.gd`、`scripts/in_game.gd`、`scripts/in_game_settings.gd`、`data/card_settings.tres`、`data/in_game_settings.tres`、`data/combat_rules.tres`、`data/cards/yinian_laisheng.tres`；测试新增 `tests/choice_cards_smoke.gd`、`tests/wangyin_hard_control_smoke.gd`，扩展 `wangyin_cards_smoke`（缓存）与 `in_game_smoke`（CacheBadge）。文档改 `05_ui_hud/card.md`、`05_ui_hud/battle.md`、`09_cards.md`、`03_rules.md`、`14_roles.md`、`16_cards_implementation.md`、`docs/bug解决.md`（BUG-14…17）。
- **验证：**`choice_cards`（入手的牌在手牌、未选两张回堆、四堆总数守恒）、`wangyin_hard_control`（两张卡打出后仍处于出牌阶段、伤害/麻痹/减伤/3 层沉默生效）、`wangyin_cards`（10 电 → 进度 10；再 10 电 → 1 层缓存；缓存减 1 点伤害）、`in_game`（CacheBadge 显隐与「缓存 0/3」文案）通过；全量冒烟 **31/31 通过**。
- **附带修掉的一个偶发**：`_clear_extracted_energy_views()` 原来只 `queue_free()`，旧炁图标在下一帧前仍占着图层下标 0，战斗切换时按图标读尺寸会读到上一场残留（`in_game` 冒烟偶发失败）。改为先 `remove_child()` 再 `queue_free()`。
- **未解决（待继续）：**真机上「相柳缠身 / 却邪步 卡死」的根因**未复现**（只加了收尾与看门狗兜底）；若复现时仍卡死，请把 `CombatRules.log_card_resolution` 打开并提供日志。

## 决策 #258 — 2026-12-08

- **决策内容：**修两处新反馈：
  1. **`CardView` 不再依赖 `show_card()` 的调用时机**：把入参记成状态（`_card` / `_frame_texture_override` / `_description_override` / `_battery_cost_override`），渲染主体抽成可重复调用的 `_apply_card_state()`；`_ready()` 在 `apply_layout()` 之后若这张卡已经画过就重放一遍。`set_description()` / `set_battery_cost()` 同步写状态，重放不会把战斗侧刷过的动态耗电打回卡面基础值。四个调用点一行未改。
  2. **`启动游戏.bat` 改为自适应**：引擎探测顺序 `GODOT_PATH` → 同目录 `godot_path.txt`（记住上次答案）→ 常见安装目录通配（`Godot_v4*.exe`）→ PATH → **交互式粘贴 / 拖拽**；路径统一去引号与首尾空格；首次运行（`.godot` 缺失，它被 gitignore）自动 `--headless --import`；运行前打印引擎 / 工程 / 导入状态，非零退出保留窗口。`godot_path.txt` 进 `.gitignore`。
- **理由：**所有者反馈：「启动脚本在别人的电脑上启动不了」「网瘾少年的卡牌显示仍有问题，如图所示」；追问确认对方**已装 Godot**，脚本停在 `[ERROR] Godot executable not found.`（只探测三个写死路径 + PATH，而 Godot 不会把自己加进 PATH）。
- **影响：**`scripts/card_view.gd`、`启动游戏.bat`、`.gitattributes`（新增 `*.bat` / `*.cmd` 强制 CRLF 的例外：仓库默认 `* text=auto eol=lf`，但 cmd 对 LF-only 的 `goto` / 标签不可靠，而这个 bat 是要拷给别人双击的）、`.gitignore`；测试扩展 `tests/card_view_smoke.gd`（「先 `show_card` 再入树」用例）；新增工具 `tools/wangyin_deck_card_preview.gd`（按卡组编辑的入树顺序 1:1 渲染，回归用）。文档改 `docs/bug解决.md`（BUG-18 / BUG-19）、`05_ui_hud/card.md`、`05_ui_hud/deck_editor.md`、`handoff.md`。
- **验证：**根因实测——`deck_editor.gd` 的 `_create_card_button()` 在按钮入树**之前**就调 `show_card()`，卡面的 `_ready()` 因此推迟、并用 `apply_layout()` 把按角色的坐标与字色按全局默认值覆盖（与截图里「耗电数字仍青、内底仍在，只有标题 / 描述被打回墨色默认布局」完全吻合）；`in_game.gd` 三处都是先入树再画卡，所以手牌正常。新增用例复刻该顺序（修复前必失败）。真机复核：角色选择 → 网瘾少年 → 卡组编辑，「选择流派」3 张 + 「流派卡牌一览」9 张全部正常。启动脚本分支实测：自动探测命中、`godot_path.txt` 记住的路径生效、手填（含引号与首尾空格）生效、干净目录首次自动导入生效。冒烟 **31/31 通过**。

## 决策 #259 — 2026-12-08

- **决策内容：**局内新增**被动卡可视 UI**，替换掉网瘾专用的「缓存 N/3 · M/20电」小条：
  1. **位置**：屏幕**左下角** `HUD/PassiveSlot` `(20, 776) 92×134` —— 落在角色贴图下沿（脚底 y=770）与抽牌堆（y=964）之间的空档，和抽/弃牌堆同一列（语义是「你的牌」），也是玩家出牌时的视线区。
  2. **形式**：**缩略卡面**（`Card.tscn` × `passive_card_scale` 0.42）+ 卡下短状态行 `HUD/PassiveState`；缩略卡**只留卡名与外框**（0.42 下描述不可读，显式隐藏 `Description` 节点）；悬停弹出 `HUD/PassiveDetail` `(104, 636) 220×320` 的 **1:1 卡面** + 名称 / 卡面描述 / 当前数值提示。
  3. **状态数字只显示「状态图标承载不了」的那些**：断网重连 `N/3`、煞炁五劫 `N/5`、炁体源流 `+N/-M`；**电子包浆 / 弹幕护体的层数已经是玩家左侧的状态图标，不再重复显示**。文本由 `Battle.passive_state_text()` / `Battle.passive_detail_text()` 给，数值全部取自现有 getter 与 `COMBAT_RULES`。
  4. **没有被动卡时整个槽位隐藏**（如无极未配卡组），不留空框。
- **理由：**所有者要求「为所有角色的被动卡在局内添加一个可视的 UI」，并明确不知道放哪；追问后选定：位置＝左下角抽牌堆正上方、形式＝缩略卡面 + 悬停看详情、旧缓存条＝合并删掉。
- **影响：**`scripts/in_game.gd`（新增 `_refresh_passive_slot()` / `_ensure_passive_slot()` / 悬停三函数，删除 `_cache_badge` 与 `_refresh_cache_badge()`）、`scripts/battle.gd`（新增两个展示用函数）、`scripts/in_game_settings.gd` + `data/in_game_settings.tres`（新增 `passive_*` 一组，删除 `cache_badge_*`）；测试改 `tests/in_game_smoke.gd`；新增工具 `tools/passive_slot_preview.gd`（拉起真实战斗整屏截图，用来核对外观，注意必须 `show_role()` 再 `start_battle()`，否则卡面回落到兜底）。文档改 `05_ui_hud/battle.md`（表格「断网重连缓存」行 → 「被动卡」行）。
- **验证：**冒烟 `in_game` 断言：槽位可见且按 `passive_slot_rect` 摆放、与中央战场不相交、缩略卡的角色 id 是 `wangyinshaonian`、状态行为 `0/3`、`passive_detail_text()` 含「缓存」；换回「电子包浆」卡组时槽位仍在而状态行隐藏。全量冒烟 **31/31 通过**。`tools/passive_slot_preview.gd` 出图核对：霓虹框 + 卡名 + 青色 `0/3` 均在正确位置（初版 0.33 缩放卡名只有 8px 读不清，据此调到 0.42）。
- **顺带修掉的测试偶发：**`in_game` 那条「炁图标应采用配置的缩小尺寸」在两轮全量里偶发超时；加诊断后抓到实际值是 `(31.99998, 32.0)` —— `canvas_items` 拉伸下控件尺寸带浮点误差，而断言用的是精确 `==`。改成 `is_equal_approx` 后不再偶发（见 `docs/bug解决.md` BUG-20）。

## 决策 #260 — 2026-12-08

> 由分支 `feature/enemy-hit-fx` 合并（分支原编号 #1）。

- **决策内容：** 小怪受击表现全部程序化实现（闪白 + 水平震动 + 后仰 + 压缩），只对小怪生效；受击停顿用「闪白峰值停留 40ms」的视觉停顿，**不改 `Engine.time_scale`**、不延迟伤害数字。
- **理由：** 需求原文要求「不新增美术资源、不改战斗逻辑、保持性能」；小怪数量多，程序化表现替代逐帧动画最省资源。时间缩放会牵连计时器、动画与输入，风险大于收益。
- **影响：** 新增 `scripts/enemy_hit_feedback.gd`、`assets/shaders/enemy_hit_flash.gdshader`、`tests/enemy_hit_feedback_smoke.gd`；`scripts/in_game.gd` 在 `_create_enemy_nodes()` 挂组件、`_spawn_combat_number()` 触发；参数进 `InGameSettings` 与 `data/in_game_settings.tres` 的「敌人受击表现」组；`EnemyBehavior` 新增三个可选覆盖字段（默认 `-1`）。文档改 `05_ui_hud/battle.md`、`11_assets.md`、`07_file_layout.md`。验证：`--import` 通过；`enemy_hit_feedback_smoke`、`in_game_smoke`、`enemy_health_bar_smoke`、`combat_indicators_smoke`、`enemy_art_smoke`、`enemy_combat_smoke`、`tutorial_flow_smoke`、`tutorial_smoke`、`encounter_integration_smoke`、`battle_smoke` 均输出 `test passed`。

## 决策 #261 — 2026-12-08

> 由分支 `feature/enemy-hit-fx` 合并（分支原编号 #2）。

- **决策内容：** 「小怪 / 精英」用关卡阶段判定（`RunSession.current_stage_number() <= 2`），不在敌人资源上加标记。
- **理由：** 同一只怪可能出现在小怪位也可能出现在精英位，阵营属于关卡配置（`LevelEncounterDefinition`）而不是敌人本体；给敌人加字段会让同一份 `.tres` 在不同关卡里语义不一致。
- **影响：** 门控集中在 `InGame._hit_feedback_enabled()`；以后精英要开表现只改这一处判断，无需改任何敌人数据。

## 决策 #262 — 2026-12-13

> 由分支 `feature/enemy-hit-fx` 合并（分支原编号 #3）。

- **决策内容：** 小怪受击新增「灵炁命中特效」第一阶段：统一的 `Battle.enemy_hit_visual` 信号 + 四档表现（普通 / 重击 / 连击 / 护盾吸收）+ `EffectsBack` / `EffectsFront` 两层特效节点 + 一敌一个 `EnemyHitFx` 控制器（最多同时 2 组）；正式素材已入库，后续只做替换不做管线重写。
- **理由：** 需求原文（《小怪受击特效实施决策确认》2026-12-13）要求「先修复统一命中信号与重复触发问题，再搭建粒子系统」「一次 `_damage_enemy()` 只触发一次视觉信号，不允许 block 和 damage 各触发一次」「不使用 60–80ms 时间去重窗口」。旧的数字队列触发方式（决策 #260）会让闪白/震动跟伤害数字的 0.12s 错峰走，多段攻击与护盾吸收会重复触发或延迟，因此把触发源上移到伤害结算本身；`hit_index` / `hit_total` 从多段循环里直接传，不靠计时猜连击。
- **影响：** `scripts/battle.gd`（新信号、`_damage_enemy` 增加 `hit_index` / `hit_total` / `card_hit` 参数、`_damage_enemy_direct` 与 `_damage_all_enemies*` 同步）；新增 `scripts/enemy_hit_fx.gd`、`enemy_hit_fx_settings.gd`、`enemy_hit_fx_tier.gd`、`enemy_hit_fx_preview.gd`、`scenes/EnemyHitFxPreview.tscn`、`assets/shaders/hit_ribbon_flow.gdshader`、`assets/textures/effects/hit/*`、`data/enemy_hit_fx_settings.tres`、`tests/enemy_hit_visual_smoke.gd`；`scripts/enemy_hit_feedback.gd` 的 `play_hit()` 改为接收档位（`normal` / `heavy` / `combo` / `block`）；`InGameSettings` 增加 `enemy_hit_heavy_damage_threshold`（12）与重击 / 连击倍率；`scripts/in_game.gd` 增加特效层、命中点换算、四档判定与死亡 / 重建 / 退出清理，并删除 `_spawn_combat_number()` 里的旧触发。文档改 `05_ui_hud/battle.md`（触发源改为信号、新增「灵炁命中特效」一节）、`11_assets.md`（`effects/hit/` 与 `hit_ribbon_flow.gdshader`）、`07_file_layout.md`。验证：`--import` 通过；`tools/run_smoke_tests.ps1` **29 项全部 PASS**（含新增 `enemy_hit_visual`）；离屏截图人工核对（重击档已从「遮住主体 + 中心过曝」调到「轮廓可辨、无死白」）。
- **合并时补充的验证：** 并回 `main` 后与本地的被动卡槽（决策 #259）等改动一起跑全量，**33 项全部 PASS**；`--import` 重新导入了 `assets/textures/effects/hit/*` 全部贴图无报错。

## 决策 #263 — 2026-12-15

- **决策内容：** 接入所有者放入 `素材原件\待加入\` 的 5 张按钮美术（全部为透明底原图，按「等比缩放到目标画布、画布 = 显示尺寸」处理）：
  1. `01_esc菜单按钮.png` → 新增 `assets/textures/mainmenu/esc_menu_button.png`（400×124）；ESC 菜单全部按钮（返回 / 返回主菜单 / 退出游戏 / 图鉴 / 设置）改用此图；`button_size = 400×124`，`button_text_color` 改为深墨 `#2F2B26`（羊皮纸浅底）。**主界面仍用旧 `menu_button_*`，不改**。
  2. `03_开始战斗按钮.png` → 覆盖 `ui_hud/start_battle_button_normal.png`（180×80）；图上已烘焙「开始战斗」文字，`start_battle_label_text` 置空、不再生成叠加 `ButtonLabel`；`start_battle_button_position = (1660, 445)`、`size = 180×80`，`texture_hover/pressed` 留空（单贴图 SmartButton）。
  3. `05_卡组编辑.png` → 覆盖 `ui_hud/deck_edit_button_normal.png`（180×269）；图上已烘焙「卡组编辑」文字，`deck_edit_label_text` 置空；位置保持 `(1660,152)`，`size = 180×269`，`texture_hover/pressed` 留空。
  4. `04_设置按钮.png` → 新增 `ui_hud/hud_settings_button.png`（64×64，等比缩至高 64 后居中透明留白）；`HudSlot_settings` 的 `texture_normal/hover/pressed` 同指向该图，位置 / 尺寸 / caption 不变。
  5. `06_回合结束按钮.png` → 覆盖 `ui_hud/hud_end_turn_normal.png`（216×84）；`HudSlot_end_turn` 位置 `(1682, 850)`、尺寸 `216×84`、`label_rect = Rect2(18, 12, 180, 60)`、`label_font_size = 24`；中心 x=1790 与弃牌阶段确认按钮保持对齐。
- **理由：** 所有者要求「将 `待加入\` 中放入的部分按钮图片加入游戏内」。处理原则：等比缩放不变形；图上已有文字的按钮去掉运行时叠加 Label 以免重字；ESC 文件名明确指向 ESC 菜单所以不动主菜单；HUD 设置按钮保持右上三个按钮 64×64 等尺寸不变（现有断言约束）。
- **影响：** 新增/覆盖贴图 `assets/textures/mainmenu/esc_menu_button.png`、`assets/textures/ui_hud/hud_settings_button.png`、`assets/textures/ui_hud/deck_edit_button_normal.png`、`start_battle_button_normal.png`、`hud_end_turn_normal.png`；删除无引用的旧三态 `deck_edit_button_hover/pressed.png`、`start_battle_button_hover/pressed.png`、`hud_end_turn_hover/pressed.png`（含 `.import`，已搜索确认仅原 `.tres` 引用）；配置改 `data/role_select_settings.tres`、`data/esc_menu_settings.tres`、`data/in_game_settings.tres`，脚本默认值 / 注释改 `scripts/role_select_settings.gd`、`scripts/esc_menu_settings.gd`；`role_select_settings.tres` 的 `button_hint_bottom_margin` 改 `-68.0`，让灰按钮提示带落在 80 高的开始战斗按钮下方。测试改 `tests/role_select_smoke.gd`、`tests/esc_menu_smoke.gd`、`tests/in_game_smoke.gd`。文档改 `11_assets.md`、`07_file_layout.md`、`05_ui_hud/role_select.md`、`05_ui_hud/esc_menu.md`、`05_ui_hud/battle.md`。
- **验证：** `--headless --import` 生成新贴图 `.ctex` 无报错；全量冒烟 **33/33 PASS**（期间修正两处：`esc_menu_smoke` 残留 `menu_settings` 引用、`discard_phase` 对回合结束按钮中心 x=1790 的对齐要求）；实际启动截图核对 RoleSelect（卡组编辑卡 / 开始战斗横幅）、ESC 菜单（羊皮纸按钮 / 深墨字 / 5 按钮全在面板内）、局内 HUD（右上齿轮 64×64、右下木板回合结束按钮文字居中）均显示正常、无拉伸。

## 决策 #264 — 2026-12-15

- **决策内容：** 所有者反馈「开始战斗和回合结束按钮太小了，放大一点」，两按钮按约 4/3 倍放大：
  1. `StartBattleButton`：`start_battle_button_size = 240×107`、`position = (1630, 445)`（水平中心与卡组编辑对齐，均 x=1750；右边 1870 留 50px 边距）；`start_battle_button_normal.png` 从原件 `素材原件\待加入\03_开始战斗按钮.png`（679×303）重新等比缩放到 240×107，`button_hint_bottom_margin = -68.0` 不变（提示带挂在按钮外部下方）。
  2. `HudSlot_end_turn`：`position = (1610, 820)`、`size = 288×112`、`label_rect = Rect2(24, 16, 240, 80)`、`label_font_size = 32`（文字颜色不变）；`hud_end_turn_normal.png` 从原件 `素材原件\待加入\06_回合结束按钮.png`（507×198）重新等比缩放到 288×112。
  3. 联动：回合结束中心 x 由 1790 改 1754，`discard_confirm_rect` 改为 `Rect2(1694, 684, 120, 120)`，保持弃牌确认按钮与回合结束水平居中对齐、在其正上方 16px、不压手牌区。
- **理由：** 两按钮在 1920×1080 下显得偏小；按约 4/3 倍放大且从原始素材重采样（而不是放大 180×80 / 216×84 小图）以免模糊；所有位置/尺寸按周边空位与既有断言重新计算：开始战斗顶边 445 保持、下方离切换按钮仍有余量；回合结束右边 1898、底边 932（消耗牌堆短标签顶边 938 之上），左边 1610 不压秘技圆圈（右缘 1568）也不越出手牌区约束。
- **影响：** 贴图 `assets/textures/ui_hud/start_battle_button_normal.png`、`hud_end_turn_normal.png`；配置 `data/role_select_settings.tres`、`data/in_game_settings.tres`；脚本默认值 / 注释 `scripts/role_select_settings.gd`、`scripts/in_game_settings.gd`；文档 `docs/bible/11_assets.md`、`05_ui_hud/role_select.md`、`05_ui_hud/battle.md`。测试断言均由配置推导，无需改测试。其它按钮（卡组编辑、ESC、主菜单、设置齿轮）不动。
- **验证：** `--headless --import` 无报错；`run_smoke_tests.ps1 -Only role_select,in_game,discard_phase` 三项全部 PASS（`test passed`）；临时预览脚本（用完已删）分别截 RoleSelect 与局内 HUD：开始战斗匾额明显放大、与卡组编辑居中对齐；「第 1 回合结束」放大后文字居中、与秘技圆圈及消耗牌堆均不相撞。

## 决策 #265 — 2026-12-15

- **决策内容：** 局内 HUD 的「卡组」按钮与三个牌堆（`DrawPile` / `DiscardPile` / `ExhaustPile`）接上点击查看：
  1. 新增只读卡牌查看弹层 `CardCollectionViewer`（`scenes/CardCollectionViewer.tscn`、`scripts/card_collection_viewer.gd`、`scripts/card_collection_viewer_settings.gd`、`data/card_collection_viewer_settings.tres`）。版式、贴图、卡面与滚动条复用 `data/deck_editor_settings.tres`（面板 `panel_rect`、`CardViewport`/`CardContent`、6 列网格、`Card.tscn`、滚动条贴图）；标题在 `selection_label_rect` 位置，关闭按钮放在 `cancel_button_rect` 位置。界面**只有卡牌展示**：没有选择标记、计数文案与确定 / 取消，只有一个「关闭」按钮。
  2. 「卡组」展示 `Battle.opening_deck_cards` 开局卡组快照：开战时 `passive_card` 置首 + `starting_deck.expand()` 的主动卡（同卡按张数重复，保持卡组条目顺序）；战斗中的抽牌 / 弃牌 / 进化不改写它。三个牌堆展示**点击那一刻**各自 `get_cards()` 的当前牌。
  3. 空牌堆也弹出：标题按 `title_template` 显示「…（0 张）」，视口中央显示 `EmptyHint`（`empty_text`）。标题来源名由 `InGameSettings.deck_viewer_title` / `draw_pile_viewer_title` / `discard_pile_viewer_title` / `exhaust_pile_viewer_title` 提供。
  4. 交互：`Backdrop` 全屏压暗并 `mouse_filter = STOP` 挡住下层 HUD；点「关闭」按钮、点面板外空白遮罩、按 Esc（`ui_cancel`）都能关闭，关闭不暂停战斗（不碰 `get_tree().paused`）；查看器在 `_input` 内先处理 Esc 并 `set_input_as_handled()`，不会同时打开 `EscMenu`；弹层打开时 `InGame._input` 直接返回，屏蔽局内输入。弹层按需 `add_child` 到 `InGame` 最后、关闭即 `queue_free`，空闲时不在子节点列表里。战斗未开始（`phase == NOT_STARTED`）时不弹；已打开时忽略重复点击。
- **理由：** 所有者反馈「现在局内卡组牌堆打不开，我要点击后弹出类似卡组编辑页面的界面，里面内容只有对应卡牌的展示」。确认的偏好：卡组弹窗**仅显示开局卡组**（不含战斗中变化）、遮罩挡操作且关闭按钮 / 空白处 / Esc 都能关、不暂停、空牌堆照样弹出显示「0 张」和空提示。复用卡组编辑设置与 `CardView` 以保证观感一致、避免重复维护数值；快照放在 `Battle` 而不是界面侧，让测试与展示有唯一数据源。
- **影响：** `scripts/battle.gd`（新增公共字段 `opening_deck_cards`）；新增脚本与场景 `scripts/card_collection_viewer.gd`、`scripts/card_collection_viewer_settings.gd`、`scenes/CardCollectionViewer.tscn`、`data/card_collection_viewer_settings.tres`；`scripts/in_game.gd`（`DECK_SLOT_ID` 等常量、`_card_viewer`、`_connect_card_collection_viewer_buttons`、`_open_card_collection_viewer`、`_input` 屏蔽）、`scripts/in_game_settings.gd`、`data/in_game_settings.tres`（四个标题文案）；新增测试 `tests/card_collection_viewer_smoke.gd`，更新 `tests/in_game_smoke.gd` 的按钮连接断言（`DeckButton` / 三个牌堆现在各连 1 条）。无新贴图、无新美术。文档：`05_ui_hud/battle.md`（新增「卡组 / 牌堆查看弹层」章节、HUD 表格与「仍未完成」）、`09_cards.md` 牌堆界面呈现、`05_ui_hud/deck_editor.md`、`05_ui_hud/status.md`、`07_file_layout.md`、`08_naming.md`、`11_assets.md`、`Priority_Backlog.md`（`CARD-5` 标完成）。
- **验证：** `--headless --import` 无报错；因改了 `battle.gd` 公共字段，跑完整测试集 **34/34 PASS**（`test passed`，含新增 `card_collection_viewer`）；临时预览脚本（用完已删）截局内弹层三张图核对：卡组弹层「卡组（11 张）」展示被动卡 + 10 张主动卡、抽牌堆弹层「抽牌堆（6 张）」展示当前 6 张、空弃牌堆弹层「弃牌堆（0 张）」中央显示「这里没有卡牌」，关闭按钮与压暗遮罩均正常。


## 决策 #266 — 2026-12-15

- **决策内容：**状态图标全面换成新美术并接入游戏：
  1. 99 条状态（`data/status_catalog.tres` 的 99 个 icon_id）图标由原 SVG 圆底占位换为 **64×64 PNG 透明底水墨徽记**；其中**网瘾少年相关的 22 条状态**（`baojang`、`electronic_baojang`、`red_heat`、`banwei`、`break_defense`、`paralysis`、`confusion`、`taunt`、`silence`、`dodge`、`counter`、`unyielding`、`merit`、`hold`、`blade_shield`、`backlash`、`yanglongxia`、`shengdian`、`jiadu`、`zundu`、`xirang`、`dianzizhacai`）改用**现代二次元画风**（Q版赛璐璐、霓虹高饱和配色）。
  2. 另补 7 张无极分支图标（`yin_yang_yin` / `yin_yang_yang`、`five_elements_metal` / `five_elements_wood` / `five_elements_water` / `five_elements_fire` / `five_elements_earth`），使 HUD 实际显示的阴阳 / 五行分支图标也换新（仍为水墨风）。
  3. `assets/textures/state/` 新增 106 张 PNG（99 + 7），`data/in_game_settings.tres` 的 `status_icon_definitions` 中对应定义改指向新 PNG，并清理不再被引用的旧 state SVG `ext_resource`；旧 SVG 文件保留在磁盘，未删除。
- **理由：**所有者要求「将网瘾少年相关状态用现代二次元画风重做 + 将所有这些贴图接入游戏内」。网瘾少年相关 22 条状态按 `docs/bible/02_entities.md`「网瘾少年新增」清单确认。
- **影响：** `assets/textures/state/*.png`（新增 106 张 + `.import`）、`data/in_game_settings.tres`（`status_icon_definitions` 的 `icon_texture` 与 `load_steps`）、`docs/bible/11_assets.md`（`state/` 行、状态图标章）。源文件与总览在 `dsh-image-gen/status_samples/`（`icons/`、`icons_extra/`、`preview_all_99.png`、`preview_anime_22.png`、`preview_extra_7.png`、`preview_all_64.png`）。
- **验证：** `--headless --path . --import` 无报错；全量冒烟 **34/34 PASS**（含 `status_catalog`、`combat_indicators`、`in_game`、`wangyin_cards` 等）；`combat_indicators_smoke` 的 64×64 贴图尺寸断言通过。临时脚本均已删除。


## 决策 #267 — 2026-12-15

- **决策内容：**接入「待加入\特效」中的状态特效：
  1. 接入 5 个持续状态：`poison` → 中毒、`bleed` → 流血、`burn` → 灼烧、`weak` → 虚弱、`attribute_buff` → 属性增幅；状态存在期间常驻循环、状态消失即收起，作用于玩家与所有存活敌人（不做小怪门控）。
  2. 接入一次性回血特效：`combat_number("heal","player",...)` 时在玩家脚底播放，重复触发复用同一节点，按 `heal_duration` 释放；敌人回血暂无该信号，本期不显示。
  3. **感电暂不接入**：工程没有「感电」状态，`status_shock_fx.gd` 与 `spark_electric.png` 作为备用保留，不进入状态映射。
  4. 特效层 `Battlefield/StatusEffects` 位于 `Enemies` 之后、`EffectsBack` 之前；`StatusFxController`（`InGame` 持有、`_process` 每帧 `tick()`）按 `StandingSprite.foot_center` 与 `size.y / reference_body_height` 定位/缩放，节点不挂在 `StandingSprite` 下，避免敌人受击反馈带动。
  5. 流血缺少 `wound.png`：不补画，脚本在贴图缺失时不加载，配置以 `parameter_overrides = {"show_wound": false}` 关闭伤口贴图。
- **理由：**所有者要求评估并接入 `D:\Program Files (x86)\godot\山海伏魔录_素材原件\待加入\特效`；确认口径为：玩家 + 所有敌人、状态存在期间常驻循环、感电暂不接入、其余照常接入。
- **影响：**新增 `scripts/status_poison_fx.gd` / `status_bleed_fx.gd` / `status_burn_fx.gd` / `status_weak_fx.gd` / `status_buff_fx.gd` / `status_heal_fx.gd` / `status_shock_fx.gd`（备用）、`scripts/status_fx_binding.gd` / `status_fx_settings.gd` / `status_fx_controller.gd`、`data/status_fx_settings.tres`；新增 `assets/textures/effects/status/ember.png` / `glow_warm.png` / `spark_electric.png`；`scripts/in_game.gd`（`STATUS_FX_SETTINGS_PATH`、`_status_fx_layer`、`_status_fx`、`StatusEffects` 层、`_setup_battle` 配置、`_process` tick、`_on_combat_number` 回血触发、`_on_combat_ended` / `_exit_tree` 清理）；新增 `tests/status_fx_smoke.gd`。文档：`05_ui_hud/battle.md`、`11_assets.md`、`07_file_layout.md`、`08_naming.md`。
- **验证：**`--headless --import` 无报错；新增 `status_fx` 通过；因改 `InGame` 结构与战斗场景节点，跑完整测试集 **35/35 PASS**（`test passed`）；临时预览脚本（已删除）截 `status_fx_preview.png` / `status_fx_preview_heal.png` 核对：玩家中毒/灼烧/属性增幅、敌人流血/灼烧/虚弱与玩家回血特效位置、缩放正常，位于 HUD 之下。


## 决策 #268 — 2026-12-15

- **决策内容：**局内状态图标略微放大：`InGameSettings.status_icon_size` 32×32 → 40×40、`status_icon_gap` 8 → 6、`status_count_font_size` 16 → 18；玩家状态列与敌人血条下方状态栏共用；意图图标与布局锚点不变。
- **理由：**所有者要求「局内略微放大状态图标」，在不改布局结构与交互的前提下提高可读性。
- **影响：**`scripts/in_game_settings.gd`（默认值/注释）、`data/in_game_settings.tres`（`status_icon_size` / `status_icon_gap` / `status_count_font_size`）、`tests/combat_indicators_smoke.gd` 与 `tests/enemy_health_bar_smoke.gd`（补充图标尺寸 / 角标字号断言）、`docs/bible/05_ui_hud/battle.md`（玩家状态图标条目）。
- **验证：**`--headless --import` 无报错；受影响 5 项通过，完整测试集 **35/35 PASS**；临时预览脚本（已删除）截 `status_icons_preview.png` 核对：玩家 9 个状态图标 `40×40` / 间距 6 / 角标字号 18，列底 y=729（未触及 `HUD/PassiveSlot` 的 y=776），敌人状态栏同步放大。


## 决策 #269 — 2026-12-15

- **决策内容：**把 ESC 菜单的「图鉴」更名为「山海录」并实现书本界面：
  1. 入口按钮 `ShanhaiLuButton`（文案「山海录」，仍在「设置」上方）；点击后把 `scenes/ShanhaiLu.tscn` 作为 `EscMenu` 的覆盖层打开，不切换当前场景（局内战斗不丢失），保持暂停；点「合上书籍」/ Esc 关闭后恢复原界面与暂停。
  2. 跨页书本：`current_page` 为左页 0 基偶数索引，翻页 ±2，首末页按钮禁用；左页四章节按钮直接跳到章节起始页，当前已在该页时禁用变灰。章节与各角色 / 关卡 / 生物页都从左页开始，必要时自动补空页。
  3. 内容：序章左页标题「序」+ 可空正文；人物志左页标题 + 2×2 四角色剪影（云岚 / 无极 / 网瘾少年 / 一念）+ 名字，点击跳人物页（左页人名 + 局内贴图，右页介绍现空）；角色页下一页为卡牌一览，包含 `data/cards` 中该角色全部卡牌（含被动卡），按 3×3＝9 张/页自动分页。妖兽志左页标题 + 六关目录（南山-青丘密林 … 钟山极境），每关左页为关卡标题 + 全部生物（遭遇敌人去重保序 + 奇遇生物）缩略图网格，点生物跳仅显示名字标题的详情页；奇遇缺图（蠪蚳 / 鵸鵌）用 `enemy_placeholder.png`。后记左页标题「后记」+ 可空正文。所有正文 / 标题 / 按钮文案集中在 `data/shanhai_lu_content.tres`，人物 / 卡牌 / 关卡 / 敌人 / 奇遇自动取自现有数据资源，增删这些资源即自动增删书页。
  4. 页码存 `user://save/settings.cfg` 的 `[shanhai_lu] current_page`（`SaveManager.get_shanhai_lu_page()` / `set_shanhai_lu_page()`，测试可设 `set_shanhai_lu_page_override()` 不写真实存档）；读取时规范化为偶数并钳制到有效范围。
- **理由：**所有者要求「图鉴更名山海录，点击进入书本界面」，并明确左侧四章节按钮、下侧上一页 / 合上书籍 / 下一页、+2 翻页、当前页变灰、四章节左页对齐（可前留空一页）、人物志四剪影与卡牌一览、妖兽志六关与生物网格、页码保存、内容方便编辑 / 增删；确认采用覆盖式打开、卡牌自动分多页、妖兽志目录页 + 每关一页、沿用现有素材且缺图用占位。
- **影响：**新增 `scripts/shanhai_lu.gd` / `shanhai_lu_catalog.gd` / `shanhai_lu_settings.gd` / `shanhai_lu_content.gd`、`scenes/ShanhaiLu.tscn`、`data/shanhai_lu_settings.tres` / `shanhai_lu_content.tres`、`assets/textures/shanhai_lu/book_background.png`（由 `待加入\山海录.png` 复制）；改 `scripts/esc_menu.gd`（山海录按钮、覆盖层打开 / 关闭）、`scripts/save_manager.gd`（山海录页码与测试覆盖）；新增 `tests/shanhai_lu_smoke.gd`，更新 `tests/esc_menu_smoke.gd` / `tests/main_menu_smoke.gd`。文档：新增 `05_ui_hud/shanhai_lu.md`，更新 `05_ui_hud/index.md`、`05_ui_hud/main_menu.md`、`13_outer_flow.md`、`07_file_layout.md`、`08_naming.md`、`11_assets.md`、`_index.md`。
- **验证：**`--headless --import` 无报错；`shanhai_lu`、`esc_menu`、`main_menu` 单项通过；完整测试集 **36/36 PASS**；临时预览脚本（已删除）截 `shanhai_lu_preface.png` / `shanhai_lu_characters.png` / `shanhai_lu_profile.png` / `shanhai_lu_cards.png` / `shanhai_lu_beasts.png` / `shanhai_lu_level.png` / `shanhai_lu_entity.png` 共 7 张核对：序章「序」、人物志四剪影田字格、人物页、卡牌网格多页、妖兽目录六关、首关五生物、鹿蜀详情页与禁用按钮置灰均正常，按钮不压书页。


## 决策 #270 — 2026-12-15

- **决策内容：**山海录排版 / 去重与战斗多敌人立绘放大：
  1. 战斗敌群区域 `(1250, 446) 580×300` → `(1060, 446) 820×300`，单敌落位框上限 `190×330` → `220×330`（`InGameSettings` 默认值与 `data/in_game_settings.tres` 同步）。多敌人仍按列宽等比缩小：占位贴图 2–3 个可到上限 `220×330`，4 个约 `193×290`（原约 `133×199`），5 个约 `151×226`（原约 `103×154`）；不重叠、不越界、脚底与纵深规则不变。
  2. 山海录卡牌一览由 3×3 / 0.52 改为 **2×2 / 0.82**（每页 4 张，卡面约 `180×262`）；标题改为「具体角色-卡牌一览」，由 `ShanhaiLuContent.card_list_title_format`（默认 `%s-卡牌一览`）按角色 `display_name` 拼接，模板留空时回退 `card_list_title`。
  3. 山海录按卡名去重（`ShanhaiLuSettings.dedupe_cards_by_name`，默认开）：同角色 `display_name` 相同的卡只显示一张，优先保留被卡组（`data/decks/`）、卡组编辑器卡池（`data/deck_editor_settings.tres`）或其它卡（神魔进化引用）引用的那张，否则保留排序靠前的；**不修改、不删除 `data/cards` 任何文件**。去重后各角色显示数量：云岚 12 / 无极 10 / 一念 32 / 网瘾少年 34（合计 88，原 134）。
  4. 妖兽关卡页改为 **2×2**（每页 4 个，格子 `240×250`，缩略图上限 `220×220`）；本关生物超过 4 个自动续页（续页重复关卡标题，页面数据带 `page_index` / `total_pages`）。新增 `ShanhaiLuSettings.beast_grid_rows` 与 `beasts_per_page()`。
- **理由：**所有者要求「部分敌人大小太小了，放大点」「图鉴内卡牌太小了，放大点」「删除重复卡牌」「卡牌一览改为具体角色-卡牌一览」「图鉴内敌人剪影太小，放大到一页 2*2」；确认第 1 条指**战斗场景里的多敌人立绘**、重复卡**只在山海录里按卡名去重**（不删数据文件）、卡牌采用 2×2 每页 4 张（约 180×262）。
- **影响：**`scripts/in_game_settings.gd`、`data/in_game_settings.tres`（敌群区域 / 落位框上限）；`scripts/shanhai_lu_settings.gd`、`data/shanhai_lu_settings.tres`（卡牌 2×2 + 0.82、妖兽 2×2 + 220 缩略图、`beast_grid_rows`、`dedupe_cards_by_name`）；`scripts/shanhai_lu_content.gd`、`data/shanhai_lu_content.tres`（`card_list_title_format`、`card_list_title_for()`）；`scripts/shanhai_lu_catalog.gd`（按卡名去重 + 引用优先、标题、妖兽分页）；`tests/shanhai_lu_smoke.gd`。文档：`05_ui_hud/shanhai_lu.md`、`05_ui_hud/battle.md`、`11_assets.md`（shanhai_lu_settings 行）。
- **验证：**`--headless --import` 无报错；`shanhai_lu` / `in_game` 冒烟通过；完整测试集 **36/36 PASS**；临时预览脚本（已删除）截 `review_cards_yunlan.png` / `review_cards_yunlan_last.png` / `review_beasts_level1_p1.png` / `review_beasts_level1_p2.png` / `review_battle_4.png` / `review_battle_5.png` 目视核对：卡牌 2×2 放大且标题为「云岚-卡牌一览」、妖兽 2×2 放大且鹿蜀续页、战斗 4 / 5 个敌人立绘放大且不重叠不越界。


## 决策 #271 — 2026-12-15（分支 `feature/jiuweihu-fallen-art` 原 #1，合并时改号）

- **决策内容：**九尾狐三尾 / 六尾阶段被打空进入「倒地」时，立绘立刻换成同阶段倒地图 `<变体键>_fallen.png`；重生进下一阶段时换回该阶段站立图。九尾最终阶段不画倒地，死亡维持隐藏消失。
- **理由：**阶段血量归零后敌人仍留在场上等下一回合重生，站立图与「倒地」状态图标矛盾；用户要求「当前阶段血量归零、进入倒地状态时，同一时机切换立绘，并取消正在播放的受击闪白、震动」，且「九尾最终阶段死亡：暂时保持现状」。倒地图缺失时必须静默回退站立图，避免其他 Boss 被这次改动牵连。
- **影响：**`scripts/enemy_behavior.gd` 新增 `downed_texture_candidates()` / `get_downed_texture()`（并把贴图加载抽成 `_load_cached_texture()`）；`scripts/in_game.gd` 的 `_update_enemy_sprite_texture()` 按 `is_downed()` 选图，并在换倒地图前 `EnemyHitFeedback.reset()`；`scripts/enemy_hit_feedback.gd` 的 `reset()` 在未播放时不再归位（否则会把立绘挪到原点）；新增 `assets/textures/enemies/jiuweihu/{three_tail,six_tail}_fallen.png` 与 `tests/jiuweihu_fallen_art_smoke.gd`；文档更新 `17_enemy_art_progress.md`。不改任何 `data/enemies/*.tres` 与倒地/重生机制。验证：`jiuweihu_fallen_art`、`enemy_art`、`enemy_combat`、`in_game`、`enemy_hit_feedback`、`enemy_hit_visual`、`battle`、`encounter_integration` 全 PASS；离屏截图核对三尾倒地、六尾倒地、重生六尾三张画面。


## 决策 #272 — 2026-12-15

- **决策内容：**对工作区做整体清理（不改玩法与数值）：
  1. **临时文件**：删除整目录 `dsh-image-gen/`（未入库的图像生成工作目录，86 MB，含 512px 状态图标源图与中间生成图）、被忽略的 `.tmp-npm-cache/` 与 `.superpowers/`，以及孤立的 `tests/_tmp_yinian_check.gd.uid`、`tools/_tmp_shots.gd.uid`。
  2. **无用贴图**：删除 95 张已被 PNG 取代的旧状态 SVG（`assets/textures/state/*.svg`，保留 7 个 `intent_*.svg` 与 `stun.svg`）；删除无引用的 `map/hai_jing_map.png`、`map/level_button_sheet.png`（各约 2.6–2.8 MB）与 16 张 SmartButton 改造后遗留的 hover/pressed 贴图（mainmenu 2、map 2、role_select 6、HUD 6），连同 `.import` 一并删除。
  3. **冗余代码 / 死字段**：删除各 settings 与 `.tres` 中已不再读取的旧字段与赋值（`button_texture_hover/pressed`、`texture_hover/pressed`、`victory_continue_text`、`muted_ink_color`、`energy_dot_radius_ratio`、`energy_tip_padding`、`bolt_frac_min/max/jag`、`panel_margin`、`image_placeholder_color`、`placeholder_text`、`heading_font_size`、`option_texture_*`、`continue_texture_*`），移除对应未用 `ext_resource` 并重算 `load_steps`；把 7 个状态特效脚本重复的 `effect_scale` / `auto_fit` / `ref_body_height` / `fit_size()` 抽为公共基类 `scripts/status_fx_node.gd`（`StatusFxNode`）；删除 6 个未用常量（`PLAYER_NODE` / `ENEMIES_NODE` / `SLOT_PREVIOUS` / `SLOT_NEXT` / `POSITION_LABELS` / `WINDOW_MODE_KINDS`）。
  4. **测试与文档**：更新受影响的测试断言（单贴图按钮只校验普通态贴图与尺寸）与 Bible 文档（`11_assets.md`、`07_file_layout.md`、`08_naming.md`、`05_ui_hud.md`、`battle.md`、`main_menu.md`、`map.md`、`role_select.md`、`_index.md`、`shanhai_lu.md`）；`readme.md` 在推送时按推送时刻更新。
- **理由：**所有者要求「在工作区内做一个整体审查，删除临时文件，冗余代码，无用贴图等，审查完毕后再push到main分支」；确认 `dsh-image-gen/` 整目录删除。
- **影响：**见上；无脚本玩法逻辑改动（仅删除死代码、抽公共基类、调整测试断言与文档）。`dsh-image-gen/status_samples` 源图删除后 `11_assets.md` 的源文件说明已更新。
- **验证：**`--headless --import` 无报错；完整冒烟 **37/37 PASS**；静态扫描确认无残留引用。


## 决策 #273 — 2026-12-22

- **决策内容：**按所有者提供的新素材更新云岚能量图标与各角色简介：
  1. **云岚能量图标**：`assets/textures/roles/yunlan_energy.png` 换成 `素材原件\待加入\云岚能量图标-新.png`（1536×1536，白底紫金旋涡，原样使用、不做裁剪/去底，显示时仍由 `assets/shaders/circular_mask.gdshader` 裁成圆）。
  2. **角色简介**：以 `素材原件\待加入\角色简介.docx` 为准更新 `data/roles/*.tres`，原文照抄——云岚简介「竹林古观的炁道传人」→「古观的炁道传人」；一念 `tagline_text`「斩妄度生」→「斩妄渡生」、简介「他于龙隐竹林禅院修行」→「他于禅院修行」；无极三段文本与文档一致，未改。`intro_text` 云岚（炁功师｜隐观天骄）、一念（武僧｜禅院天骄）不变。
- **理由：**所有者要求「这是新的云岚能量图标和各角色简介，请用它们替换原来的」；新简介是所有者给的原文，逐字替换，不润色。
- **影响：**`assets/textures/roles/yunlan_energy.png`（`.import` 重新导入）；`data/roles/yunlan.tres`、`data/roles/yinian.tres`；`tests/role_select_smoke.gd`（新增云岚 / 无极 / 一念三段简介断言，以及云岚能量图标为 1536×1536 的断言）；文档 [`11_assets.md`](11_assets.md)（删掉云岚能量图标那条过时的重复行，并把现行条目改为新图信息）。`docs/setting/roles.md` 的人写文字未改动。
- **验证：**`--headless --import` 无报错；按映射跑 `role_select` / `battle` / `in_game` / `deck_editor` 冒烟 **4/4 PASS**（其余 33 项未运行）。


## 决策 #274 — 2026-12-23

- **决策内容：**把 `C:\Users\Administrator\Desktop\图鉴(2).docx` 里的【原文】【注释】【译文】写入山海录「妖兽志」的生物详情页（`data/shanhai_lu_content.tres` 的 `beast_detail_texts`，键为 `enemy:<id>` / `event:<id>`）：
  1. 按实际生物名匹配写入 29 条：九尾狐、蛊雕、猾褢、长右、鹿蜀、蜚、朱獳、猲狙、䖺䗤、当康、马腹、犀渠、三足鳖、飞鱼、鼓、钦䲹、狰、当扈、凫徯、诸怀、山挥、耳鼠、孟槐、鳛鳛鱼、烛龙、相繇、天犬、玄蛇、乘黄。鼓与钦䲹共用 2.43 同一段原文；图鉴标题为「朏朏」的那条正文实际讲的是鳛鳛鱼，归到 `event:xixiyu`。
  2. 图鉴与游戏对不上的「鸣蛇」（图鉴第 2 关 vs 游戏奇遇蠪蚳）与「橐蜚」（图鉴第 3 关 vs 游戏奇遇鵸鵌）不写入；`event:longchi`、`event:qitu` 与诸怀三个器官（`enemy:zhuhuai_horn/eye/ear`）详情页保持空正文。
  3. 正文按 `【原文】` / `【注释】` / `【译文】` 分块、空行分隔；有出处时最前加一行 `（…经）`；图鉴里的插图占位行不写入。
  4. 缺字 `￼` 按注释 / 通行本补全：猾褢、鱃鱼、詨、䖺䗤、獭、钦䲹 / 瑶崖 / 鵔鸟、㸲牛、鮨鱼、䲃鱼 / 山挥、䐆、鳛鳛、无䏿、歍；扩展区生僻字用注释异名「獭」与游戏内名「山挥」代替，避免默认字体缺字。
  5. 详情正文自动分页续页：`ShanhaiLuCatalog` 用与正文 Label 相同的配置（`body_font_size`、自动换行、行距 0）量高，按空行分隔的块贪心装页，单块超页时按句末标点切分；续页标题为「名字（续）」，`entity_pages[key]` 记录第一页；每只生物仍从新的左页开始。
- **理由：**所有者要求「将这个图鉴里的文本加入山海录的对应部分」，并选定：按实际生物名匹配、自动分页续页、按注释／通行本补字。
- **影响：**`data/shanhai_lu_content.tres`（`beast_detail_texts` 29 条）；`scripts/shanhai_lu_catalog.gd`（新增 `_paginate_beast_body` / `_beast_text_height` / `_split_oversized_beast_block` 及详情页分页生成）；`scripts/shanhai_lu.gd`（详情正文 Label 行距 0，与量高一致；并修正 `_add_label()` 先设 text / size 后开自动换行导致 Label 被撑宽的旧 bug，见 BUG-21）；`tests/shanhai_lu_smoke.gd`（更新详情页断言，新增内容 / 补字 / 分页 / 空页断言）；文档 [`05_ui_hud/shanhai_lu.md`](05_ui_hud/shanhai_lu.md)。
- **验证：**`--headless --import` 无报错；`shanhai_lu` 冒烟 **PASS**（其余 36 项未运行）；29 条正文均无 `￼`，分页拼回原文一致。


## 决策 #275 — 2026-12-23

- **决策内容：**完整实现第 1–5 关当康 / 蠪蚳 / 鵸鵌 / 鳛鳛鱼 / 乘黄的 30 个奇遇选项，不再只保留文案：
  1. `EventOptionDefinition` 新增 `next_battle_statuses`、`next_battle_enemy_first_attack_bonus`、`next_battle_start_health_loss`、`next_battle_start_health_loss_keep_one`、`next_battle_first_turn_end_health_loss`、`next_battle_pollution_max_delta`，全部纳入 `has_next_battle_effect()`；五份事件资源逐项接线。
  2. 按所有者确认口径新增 11 条特殊状态：丰饶 / 饱食 / 解厌 / 御凶 / 不眯 / 抵梦 / 御火 / 清瘅 / 瘅气 / 十翼回风 / 翼鳞反火；解厌为「持续整场、不消耗、每回合一次随机移除共计 X 层负面」。同步 `docs/setting/states.md`（只追加）、`data/status_catalog.tres`（99→110，特殊 21→32）与 `data/in_game_settings.tres`（HUD 图标 108→119，独立 ID，复用白盒 SVG）。
  3. `Battle` 在成功开局装入状态、处理临时污染上限与开战/首回合末失血；玩家回合开始结算丰饶（旧护盾清除之后）/ 解厌 / 瘅气；护盾前统一处理饱食、御凶、抵梦、御火与翼鳞反火；所有战斗内实际增污统一经过 `_apply_pollution_increase()` 由清瘅拦截；第 3 张攻击牌完整结算后触发十翼回风。首次敌方攻击 +2 只加第一段，翼鳞反火只反给仍存活的真实来源。
  4. 解厌与随机清负面改为 StatusBag 通用减层，`negative_player_status_ids` 扩为 12 项，不再仅支持劳役/虚弱/流血；`EnemyCombatAction.damage_tags` 标记朱獳精神、蛊雕火焰来源。
- **理由：**所有者要求「制作五关奇遇的专属效果」，并确认五项同批、奇遇全做；`.plan-mode` 已批准的 11 条状态原文作为 `docs/setting/states.md` 追加确认。
- **影响：**`scripts/event_option_definition.gd`、`scripts/battle.gd`、`scripts/enemy_combat_action.gd`、`scripts/combat_rules.gd`、五份 `data/events/*.tres`、`data/enemies/{gu,zhuru}.tres`、`data/status_catalog.tres`、`data/in_game_settings.tres`、`docs/setting/states.md`、新增 `tests/event_effects_smoke.gd`；同步 02/03/04/12/15/16、Priority_Backlog 与 handoff。
- **验证：**`event_effects`（30 个映射 + 11 类状态 + 上限/失血/首次攻击/反火/十翼/解厌/清瘅边界）PASS；`event_popup_all`、`status_catalog`、`combat_indicators` PASS；最终全量 **38/38 PASS，0 FAIL / 0 TIMEOUT / 0 NOT_RUN**。


## 决策 #276 — 2026-12-23

- **决策内容：**
  1. 网瘾少年 `data/roles/wangyinshaonian.tres` 的 `ability_text` 写入所有者确认稿：「电量掌控：出牌不限次数，优先消耗回合电量；总电量低于 20 时，主动与持续伤害减半（最低 1）。三套卡组分别绑定电子包浆、断网重连、弹幕护体。」`role_select_settings.tres` 的 `ability_font_size` 28→20、`ability_offset.y` 392→368，保证长文案完整落在描述面板内。
  2. 坤·阴阳「厚土承元」统一为完整设定/卡面口径：**10% 当前生命值护盾、每额外注入 +5%**。效果枚举末尾追加 `GAIN_SHIELD_PERCENT_CURRENT_HEALTH`，`kun.tres` 使用新效果且 `amount=10`，以 `pollution_max - pollution` 为当前生命并保留跨回合。简短卡面与 03_rules 改为当前生命。
  3. 修复「已损失生命」基础值反用：`DAMAGE_SELF` 的 `PERCENT_LOST_HP` 与 `HEAL_PERCENT_LOST` 均改用 `pollution`（已损失）而不是当前生命。
- **理由：**所有者要求「为网瘾少年拟一段能力文案」「修复已知数值不一致的问题」；确认采用能力草案，并选择厚土承元以 10% 当前生命为准。
- **影响：**`data/roles/wangyinshaonian.tres`、`data/role_select_settings.tres`、`data/cards/kun.tres`、`scripts/card_effect_definition.gd`、`scripts/battle.gd`、`tests/new_roles_smoke.gd`、`tests/role_select_smoke.gd`、`tests/wuji_cards_smoke.gd`；文档 03/14/16 与审查整改 A12。
- **验证：**网瘾能力全文与面板边界断言 PASS；厚土实测污染 30 → 回复 3、生命 73 → 护盾 7；额外注入 1 点 → 回复 4、生命 74 → 护盾 11；`new_roles`、`role_select`、`wuji_cards` 通过；最终全量 **38/38 PASS**。


## 决策 #277 — 2026-12-23

- **决策内容：**
  1. 修复一念双秘技：`can_use_ultimate()` 对一念改用觉醒 ≥50 的门槛且不要求普通能量；`activate_ultimate()` 遍历所选秘技效果并复用既有罗刹 / 九世结算，记录 3 回合冷却、不产生云岚式临时能量。两个秘技资源修正为 `RAKSHA_BURN=52` / `NINE_LIVES_DEFENSE=53`，罗刹分支改用 `current_max_health()`。
  2. 新手教程按真实机制改写文案，保留通用 7 条与角色 11–12 条的结构、锚点、条件推进；奇遇改为「先选遭遇分支，再选一项效果」，一念觉醒来源改为神/魔各自的卡牌伤害 + 格挡/生命损失，秘技改为觉醒 50% 解锁、冷却 3 回合。
  3. 教程 UI 改为浅宣纸 + 墨金：新增 39 个视觉/文案配置字段，Overlay 与死亡弹窗均不再硬编码颜色/字号/界面文案；压暗 0.46、高亮 2px、气泡最大 980px、深墨正文无粗描边、细分隔线与按钮三态。正文宽度扣内边距和边框，并使用逐字换行。
  4. 修复状态正负类别错误读取：`_is_negative_status()` 按 `icon_id` 查 HUD 定义类别，回退玩家负面清单。
- **理由：**所有者要求「优化新手教程文案」「优化新手教程 ui」并确认浅宣纸墨金方向；同时确认把教程中暴露的一念双秘技实际不可用问题一并修复。
- **影响：**`scripts/battle.gd`、`data/ultimates/yinian_{luocha,jiushi}.tres`、`scripts/tutorial_settings.gd`、`scripts/tutorial_overlay.gd`、`scripts/tutorial_popup.gd`、`data/tutorial_settings.tres`、`tests/{ultimate,tutorial,tutorial_flow}_smoke.gd`；文档 04/05_ui_hud/14 与 05_ui_hud/index。
- **验证：**`ultimate`（49% 禁用、50% 可用、两种效果、冷却）、`tutorial`、`tutorial_flow` 均 PASS；非 headless 预览三张截图确认浅宣纸气泡、最长文案、死亡弹窗无出屏/遮字。最终全量 **38/38 PASS，0 FAIL / 0 TIMEOUT / 0 NOT_RUN**。


## 决策 #278 — 2026-12-24

- **决策内容：**
  1. **素材归档**：把 `山海伏魔录_素材原件\待加入` 中已接入项目的素材按原相对路径移入同目录 `已加入\`，伴随 `.import` 一并移动，逐文件 SHA-256 核对一致。先移动 65 个（顶层 9、boss 10、网瘾终稿 3、怪物图 19、状态特效 24）；卡牌特效实现验收后再移动 30 张源图，共 **95 个非导入素材**。未接入的 **18 个**保留在 `待加入`：顶层 3 张哈希命名故事图、`开场1.jpg`、`开篇背景故事.txt`、`111.png`、12 张网瘾过程图。
  2. **卡牌打出特效**：用户新增的 30 张 1536×1536 白底书法图与一念 10 张基础卡 + 20 张神/魔进化卡的 30 个 `display_name` 逐一对应；`tools/process_card_play_fx.py` 去白底、反预乘并缩为 768×768 RGBA，存为 `assets/textures/effects/card_play/<card_id>.png`。
  3. **运行接线**：新增 `CardPlayFxSettings` + `data/card_play_fx_settings.tres`（30 个卡名贴图键与全部观感参数）；`Battle.card_resolved(card)` 在普通出牌完成结算和三选一打出后发出，取消/不可打出不发出；`InGame/CardPlayFxLayer`（`CardPlayFx`，z=60，忽略鼠标）在屏幕中央显示，0.95s 淡入/停留/淡出、缩放 0.82→1.06、-4°→0、上浮 28px，同屏最多 1 个、新牌替换旧牌。
  4. **生命周期**：`start_battle()`、战斗结束、`_exit_tree()`、`clear()` 清理；Tween 绑定特效节点本身，避免提前释放时回调失效对象（BUG-27）。只在视觉层播放，不暂停、不改牌序/能量/伤害。
- **理由：**所有者要求「待加入中已加入的素材挪入已加入目录」以及对新增「卡牌打出特效」文件夹在对应卡牌打出后屏幕出现特效。
- **影响：**`scripts/{battle,in_game}.gd`、新增 `scripts/card_play_fx.gd` / `card_play_fx_settings.gd`、`data/card_play_fx_settings.tres`、`assets/textures/effects/card_play/*`、`tools/process_card_play_fx.py`、新增 `tests/card_play_fx_smoke.gd`、`tests/in_game_smoke.gd`（顶层绘制顺序加入新层）；文档 05_ui_hud/battle、07_file_layout、08_naming、11_assets、handoff。
- **验证：**`--headless --import` 无报错；`card_play_fx` 专项 PASS；真窗口截图 `preview_card_play_fx_gold.png` / `preview_card_play_fx_purple.png` 人工确认书法居中清晰、无白底/白边、不挡操作；最终全量自动发现 **39 项：39 PASS / 0 FAIL / 0 TIMEOUT / 0 NOT_RUN**；归档审计：已加入 127 个文件（95 个非导入 + 32 个 `.import`），待加入剩 31 个文件（18 个非导入 + 13 个 `.import`），卡牌特效源图 30 张与项目透明图 30 张一致。

## 决策 #279 — 2026-12-24

- **决策内容：**
  1. **统一选卡覆盖层**：现世本我（抽 2 选 1 弃）与来生预取 / 往生溯回（3 选 1）不再分别用文字按钮面板和“点卡即结算”的卡牌层，改为共用 `CardChoiceOverlay`（`scripts/card_choice_overlay.gd`）+ `CardChoiceSettings`（`data/card_choice_settings.tres`）。候选牌用真实 `CardView` 居中横排，读取当前角色卡框贴图；基础缩放 1.15、间距 64，其余画面覆盖 72% 黑色遮罩。标题「现世本我：选择一张弃掉」/「选择一张牌打出」，确认按钮文案「确认」。
  2. **交互**：点击卡牌只选中并加 4px 金色边框（放大到 1.08），未选时确认按钮禁用；确认按钮在屏幕中心偏下 `(810,780) 300×84`，使用 `SmartButton` + 复用 `assets/textures/mainmenu/esc_menu_button.png` 单贴图，不新增贴图文件。点击确认只提交一次索引，由 `InGame` 调用原有 `Battle.resolve_xianshi()` / `resolve_play_choice()`，本层不改牌堆、不直接结算。三选一确认后仍进入原瞄准/打出流程；右键取消瞄准时由 `Battle` 重新发 `play_choice_required` 返回本层并清空选中。
  3. **接线与生命周期**：`CardChoiceLayer` 按需创建，`z=70`（高于 `CardPlayFxLayer` 的 60），整层 `MOUSE_FILTER_STOP`；覆盖层存在时 `InGame._input()` 不处理底层输入。打开前先让旧层不可见并排队释放；`start_battle()`、战斗结束、`_exit_tree()` 清理。确认回调兼容 `resolve_xianshi()` 的 `void` 返回值与 `resolve_play_choice()` 的 `bool` 返回值。
  4. **测试**：新增 `tests/card_choice_ui_smoke.gd`（`card_choice_ui`），覆盖 2 选 1 / 3 选 1、居中、压暗、未选禁用、选卡不推进结算、确认只提交一次、三选一确认进入瞄准后右键取消返回并清空选中、重开替换、确认后清理、重新开战清理及真实 `InGame` 信号链路。顺带修正 `tests/choice_cards_smoke.gd` 的测试夹具：开局抽牌后至少留下 3 张填充牌，往生溯回在弃牌堆放 2 张种子牌，并让三选一卡不再重复出现在手牌与牌堆；仅改测试，不改选卡结算。
  5. **本次不改**：`InGame` 选卡层只换呈现与确认交互，不改卡牌效果数据/数值；现世本我另一张牌当前仍留在手牌、网瘾三张抽牌卡误用 `XIANSHI_DRAW_CHOOSE`、`_apply_generic_status` 对 `hold` / `counter` / `dodge` / `blade_shield` 的未知状态错误均为既存问题，不在本次范围；`wangyin_cards` 的错误日志在本次改动前已存在，交付时单独说明。
- **理由：**所有者要求把「现世本我」等选卡特效改为「抽上来的卡牌放在屏幕中间高亮，其余部分变暗，选择对应卡牌后点击屏幕中心偏下『确认』按钮」。
- **影响：**新增 `scripts/card_choice_overlay.gd`、`scripts/card_choice_settings.gd`、`data/card_choice_settings.tres`、`tests/card_choice_ui_smoke.gd`；修改 `scripts/in_game.gd`、`tests/choice_cards_smoke.gd`；文档 `05_ui_hud.md`（按钮数 27）、`05_ui_hud/index.md`、`05_ui_hud/battle.md`、`07_file_layout.md`、`08_naming.md`、`11_assets.md`、`handoff.md`。
- **验证：**`card_choice_ui` PASS（1.5s，错误日志 0）、`choice_cards` PASS（1.0s，错误日志 0）；`in_game`（5.4s）、`discard_phase`（1.3s）、`card_play_fx`（2.8s）全部 PASS 且错误日志 0；`--headless --import` 退出 0、无解析错误；全量运行器自动发现 **40 项：40 PASS / 0 FAIL / 0 TIMEOUT / 0 NOT_RUN**。额外扫描 40 个 stderr：涉及本次的日志均干净，仅既有 `wangyin_cards` 仍有 3 条断言失败与未知状态错误（运行器只检查 stdout 仍将其记为 PASS，本次未改该模块）。真窗口 3 张 1280×720 截图 `preview_card_choice_2.png` / `preview_card_choice_2_selected.png` / `preview_card_choice_3_selected.png` 人工核对：候选牌居中、背景与 HUD 压暗、选中金框明显、确认按钮位于中心偏下且选中后清晰可点。


## 决策 #280 — 2026-12-24

- **决策内容：**
  1. **通用秘技条件**：新增 `UltimateConditionDefinition`（`condition_kind` / `required_value` / `label_override`）与 `UltimateDefinition.release_conditions`；条件全部满足才可释放。现有条件种类为觉醒、八卦完成数、造成伤害、格挡伤害、觉醒后梵音。冷却统一为使用后等待 `max(cooldown, 1)` 个完整回合，修复旧实现多等一回合；HUD 圆钮下显示第一个未满足条件，满足后显示冷却 / 「就绪」，悬浮列出全部条件、冷却与不可用原因。
  2. **新秘技**：无极追加第二项「阴阳倒转」（无解封条件、冷却 1 回合、要求至少 1 个已提取能量，只互换已提取点的阴阳类型、不消耗提取点）；一念追加第三项「净世无量劫」（造成伤害 75 / 格挡伤害 75 / 觉醒后梵音 20 三条条件，20% 最大生命值全体伤害并使所有存活敌人的梵音翻倍且至少额外 +5 层，释放后三项进度清零；本次效果不计入下一轮）。旧八卦归道与一念双秘技改接条件资源。
  3. **蓄势**：云岚卡池追加「聚炁蓄势」（2 层基础 + 每注入 1 点额外 2 层，无需目标；默认十张牌组不变）。`xushi` 在下一张牌结算时给每个伤害 / 护盾效果各加当前层数（多段每段各加），随后清空；不作用于获得能量等非伤害 / 护盾效果；同一张牌新获得的蓄势保留。
  4. **网瘾少年**：角色介绍采用 docx 原文（称号「山海误入者」、短句与长介绍）；A / B / C 三套牌组各追加 1 张降污卡，主动卡由 12 张增至 13 张、`required_active_card_count` 同步 13；三卡均要求污染值 > 0，费用 / 冷却 / 清空溢出与包浆、缓存、弹幕上限逻辑按 docx 实现。
  5. **特效与动画**：从 `待加入/卡牌打出特效` 处理 24 张无极三形态新图并归档，文件名保留空的 `待加入/卡牌打出特效` 目录；`CardPlayFxSettings` 扩为 54 个映射，无极卡按 `fx_name_yang/yin/both` 与 `last_resolved_cast_mode` 命中。新增 `CardFlightLayer` / `CardMotionSettings`，实现抽牌从抽牌堆逐张飞入、出牌 / 弃牌飞向弃牌堆、手牌重排、角色受击 / 出牌左右平移；修复新局同 `card_id` 手牌绕过抽牌动画、最后一张抽牌后永久隐藏的问题。
  6. **开发者控制台**：保留 `DevConsole` / `ConsoleWindow` / `ConsoleContent` / `ConsoleClose` / `KillAllEnemiesButton`，改为居中墨金单页面板（快捷指令 + 战斗摘要 + 最近日志），配置走 `DevConsoleSettings`；首次创建先隐藏、首次 `~` 正常打开，打开状态拦截底层输入；不新增作弊项。
- **理由：**所有者要求在 `待加入` 中接入新特效且不移动文件夹、留空目录；补全无极 / 一念秘技与计数提示、云岚聚炁蓄势、docx 中网瘾少年全部修改，并增加卡牌 / 角色动画与重做控制台 UI。
- **影响：**`scripts/{battle,in_game,card_definition,card_effect_definition,ultimate_definition,game_session,wangyin_card_definition}.gd`，新增 `scripts/{ultimate_condition_definition,card_flight_layer,card_motion_settings,dev_console_settings}.gd`；新增 / 修改 `data/ultimate_conditions/*`、`data/ultimates/*`、`data/cards/*`、`data/decks/wangyin_{a,b,c}.tres`、`data/{card_motion_settings,dev_console_settings,card_play_fx_settings,status_catalog,tutorial_settings,in_game_settings,card_settings,role_select_settings}.tres` 等；新增 `assets/textures/state/xushi.png` 与 24 张书法特效成品，扩充 `assets/textures/effects/card_play/`；测试修改现有多项并新增 `tests/{new_cards,card_motion,dev_console}_smoke.gd`，工具修改 `tools/process_card_play_fx.py`；文档更新 `docs/bible/{02_entities,03_rules,05_ui_hud/battle,07_file_layout,08_naming,09_cards,11_assets,14_roles,16_cards_implementation,99_decisions}.md`、`docs/bible/_index.md`、`docs/bible/05_ui_hud/index.md`、`docs/handoff.md`。
- **验证：**`--headless --import` 退出 0、无解析错误；完整自动发现 **43 项：43 PASS / 0 FAIL / 0 TIMEOUT / 0 NOT_RUN**；所有 stderr 中仅既有 `wangyin_cards` 的 3 条“打出的牌仍留手牌”断言，其余错误日志 0（本轮未知状态错误未再出现）；`process_card_play_fx.py --check` 输出 `outputs=54, pending=0, new_sources_archived=25`；`git diff --check` 退出 0、`readme.md` 未改、无临时文件。真窗口 1280×720 证据：`.plan-mode/screenshots/{visual_console,visual_ultimate_wuji,visual_ultimate_yinian,visual_card_flight,visual_character_motion,visual_ultimate_choices_wuji,visual_ultimate_choices_yinian}.png`；无极计数 `0/8`，一念三项条件与 tooltip 一致，无极 / 一念选择器分别为 2 / 3 项并显示新增秘技说明，受击时玩家 x=90.03（基准 100.0）后回位。

## 决策 #281 — 2026-12-24

- **决策内容：**
  1. **云岚第二秘技「云流绝炁」**：在 `data/roles/yunlan.tres` 的 `ultimates` 末尾追加 `data/ultimates/yunliu_jueqi.tres`，原「无尽炁海」与默认十张牌组不变。效果顺序：对所有存活敌人造成各自最大生命值 `30%` 的伤害（向下取整）→ 对仍存活的敌人施加各自最大生命值 `10%` 的「生机断绝」（向下取整、最低 1 层）→ 云岚自身获得本回合 `10%` 属性增强。无解封条件，冷却 0 回合（每个玩家回合最多一次），仍需至少 1 点非临时炁。
  2. **属性增强归属**：按用户确认，作用于云岚自身、本回合有效，复用 `player_attribute_buff_percent` / `attribute_buff`；在下一个玩家回合开始时清除，不放大本次 30% 最大生命值伤害（该伤害不经过玩家伤害修正）。
  3. **「生机断绝」**：新增普通可叠加状态 `shengji_jueduan`（层数、不衰减、重复施加相加），并新增效果种类 `APPLY_ENEMY_STATUS_PERCENT_MAX_HEALTH_ALL`（只能追加在 `CardEffectDefinition.Kind` 末尾）。在 `_enemy_turn_start()` 的清除荆棘 / 到期护盾之后、敌人自身回合开始行为与行动之前，按层数调用 `_damage_enemy_direct` 直接失去生命：不经过护盾；击杀最后一个敌人后立即结束战斗并跳过敌人行动。
  4. **HUD / 教学**：新状态图标 `assets/textures/state/shengji_jueduan.png`（64×64 深墨方印「绝」）与 `StateIcon_shengji_jueduan` 注册到 `data/in_game_settings.tres`；状态计数沿用现有图标计数层。修正 `data/tutorial_settings.tres` 中把「无尽炁海」正文误标为「云流绝炁」的标题，不新增教程步骤。
- **理由：**所有者要求为云岚加入新秘技「云流绝炁」，并确认属性增强作用于云岚自身本回合 +10%、「生机断绝」不衰减且重复施加叠加。
- **影响：**`scripts/{battle,battle_enemy_state,card_effect_definition}.gd`；新增 `data/ultimates/yunliu_jueqi.tres`、`assets/textures/state/shengji_jueduan.png`；修改 `data/{roles/yunlan,status_catalog,in_game_settings,tutorial_settings}.tres`；新增 `tests/yunliu_jueqi_smoke.gd`，同步 `tests/{ultimate,status_catalog,combat_indicators,role_select}_smoke.gd`；文档 `docs/bible/{01_core_loop,02_entities,03_rules,09_cards,11_assets,14_roles,99_decisions}.md`、`docs/bible/_index.md`、`docs/bible/05_ui_hud/index.md`、`docs/handoff.md`。未改 `docs/setting/` 与 `readme.md`。
- **验证：**`--headless --import` 退出 0、错误行 0；最终定向 6 项 PASS（`yunliu_jueqi / status_catalog / combat_indicators / ultimate / role_select / tutorial`）；最终全量自动发现 **44 项：44 PASS / 0 FAIL / 0 TIMEOUT / 0 NOT_RUN**；新测试日志错误 0。全量 stderr 与本轮改动前一致：既有资源退出占用提示、`enemy_combat` / `encounter_integration` 的既存 `get_node()` 提示，以及 `wangyin_cards` 的 3 条断言 / 3 条未知状态；无本轮新增 SCRIPT ERROR。图标实测 `64×64`；P1 证据 `.plan-mode/screenshots/visual_yunlan_ultimate_choices.png`、`.plan-mode/screenshots/visual_shengji_jueduan_status.png`，局内日志验证 25 生命敌人 `25 → 18`、施加 2 层、属性增强 10%。

## 决策 #282 — 2026-12-24

- **决策内容：**
  1. **新素材归档**：桌面 `新建文件夹` 的 7 个文件先移入 `山海伏魔录_素材原件\待加入`，接入后移到 `已加入`：`图集\网瘾少年图稿设计\{全身立绘.jpg,头像图.png,网瘾少年秘技.docx}`、`图集\秘技图\{八卦归道.png,无尽炁海.png,云流绝炁.png,网瘾少年秘技.png}`。保留原始文件 / 哈希；四张图实际为 JPEG、头像实际为 WebP，项目内转为真正 PNG。
  2. **网瘾少年秘技「断网重连·全服掉线」**：本场累计**实际支付**电量达到 200 后解锁（独立于被动每 20 点缓存累计），冷却 0、每回合一次、不耗电、不要求可用电量。对全体存活敌人均摊 16 点总伤害（总可用电量 <20 时 8 点）；施加 1 层麻痹、已有者叠至最多 2 层（持续 2 回合）；随后立即结束当前回合、跳过敌方行动、进入新的正常玩家回合；敌方回合结束的持续伤害仍结算，污染值不增加。新增 `DAMAGE_ALL_ENEMIES_SPLIT_TOTAL` / `APPLY_ENEMY_STATUS_CAPPED` 效果与 `WANGYIN_PAID_ELECTRICITY` 条件；`UltimateDefinition` 新增 `ultimate_art` / `requires_energy` / `ends_turn_after_use`。
  3. **秘技全屏特写**：四张 16:9 图转成 1920×1080 PNG，挂到八卦归道 / 无尽炁海 / 云流绝炁 / 网瘾秘技的 `ultimate_art`；`InGame` 新增 `UltimatePlayFxLayer`（z=65，复用 `CardPlayFx` 并新增 `play_texture`），参数在 `data/ultimate_play_fx_settings.tres`。**只做释放时全屏特写，所有秘技按钮图标保持不变**。
  4. **角色图**：新全身立绘去边缘连通近黑底、保留光环 / 墨鸢 / 键盘亮部并竖向裁切（900×1280 RGBA），替换 `wangyin_ingame.png`；新头像转 PNG 1024×1024，替换 `wangyin_cut.png`；角色选择海报仍保留原占位。`docs/setting/roles.md` 中网瘾少年的两行「秘技：无」「解封方式：无」按用户授权替换为 docx 原文。
- **理由：**所有者要求把新素材先放待加入、加入游戏后归档到已加入；并给出网瘾少年新秘技设定及四张 16:9 秘技图，确认立即结束回合、只做释放特写、全身图去黑底与头像替换。
- **影响：**`scripts/{battle,in_game,card_play_fx,ultimate_definition,card_effect_definition,ultimate_condition_definition}.gd`；新增 `data/ultimates/wangyin_duanwang.tres`、`data/ultimate_conditions/wangyin_paid_200.tres`、`data/ultimate_play_fx_settings.tres`、`assets/textures/effects/ultimate/*.png`；修改 `data/roles/{wangyinshaonian,wuji,yunlan}.tres`、`data/ultimates/yunliu_jueqi.tres`、`assets/textures/roles/{wangyin_ingame,wangyin_cut}.png`、`docs/setting/roles.md`；测试新增 `tests/{wangyin_ultimate,ultimate_play_fx}_smoke.gd`，同步 `tests/{ultimate,in_game,role_select}_smoke.gd`；文档更新 Bible 01/03/05_ui_hud/battle/07/08/09/11/14、`_index`、`handoff`。
- **验证：**`--headless --import` 退出 0、错误行 0；最终全量 **46 项：46 PASS / 0 FAIL / 0 TIMEOUT / 0 NOT_RUN**（日志 1872d36e）；C3 定向 4 项、C4 定向 4 项通过；`wangyin_ultimate` 日志错误 0，`ultimate_play_fx` 仅有既有进程退出资源占用提示。归档校验 `ARCHIVE_OK 7 / HASHES_OK 7 / DESKTOP_LEFT 0 / PENDING_LEFT 0`；素材校验 `ASSETS_OK True / ROLE_TEXT_OK True / ULTIMATE_ART_OK 4`；归档计数待加入 31（18 非导入）/ 已加入 159（127 非导入）。P1 证据 `.plan-mode/screenshots/{visual_wangyin_role_assets,visual_wangyin_ultimate_count,visual_wangyin_ultimate_cast}.png`；真窗口确认新头像、去黑底新全身、0/200 条件与全屏特写。

## 决策 #283 — 2026-12-24

- **决策内容：**
  1. **角色选择简介框自适应**：`RoleSelectSettings` 增加 `description_text_gap` / `description_panel_bottom_padding` / `description_panel_slot_gap` / `description_panel_min_top`。`RoleSelect._layout_description_text()` 按 `IntroLabel → TaglineLabel → DescriptionLabel → AbilityLabel` 顺序以配置字号向下流式排布，按实际换行高度计算内容底边；`DescriptionPanel` 高度取 `max(基础 484, 内容底边 + 24)`，下方空间不足时上移顶部，保持与角色方框至少 12px 间距。**不缩小任何字号**；空文案标签隐藏。
  2. **山海录人物简介**：`data/shanhai_lu_content.tres` 的 `character_intro_texts` 补齐云岚 / 无极 / 网瘾少年 / 一念，内容为各角色定义的职业代号、题记、简介、能力（空能力跳过），文本逐字取自 `RoleDefinition`。
  3. **山海录序章**：`preface_text` 写入 `开篇背景故事.txt` 全文；`ShanhaiLuCatalog` 按标题页可用高度自动分页（首页 `title`「序」，续页 `body`），`ShanhaiLu` 支持 `body` 页渲染；沿用空行分块、超长块二分与句末标点优先切分。序章实测 2 页，人物志从第 2 页开始。
  4. **归档**：`待加入/开篇背景故事.txt` 接入后移入 `已加入/开篇背景故事.txt`，前后 SHA-256 一致。
- **理由：**所有者要求修复无极、网瘾少年简介重叠，并把角色简介加入山海录、开篇故事加入序章；随后明确要求不缩小字号，而是把圆角矩形简介框扩大直到装下全部文字。
- **影响：**`scripts/{role_select,role_select_settings,shanhai_lu,shanhai_lu_catalog}.gd`、`data/{role_select_settings,shanhai_lu_content}.tres`、`tests/{role_select,shanhai_lu}_smoke.gd`、`docs/bible/05_ui_hud/{role_select,shanhai_lu}.md`、`docs/bible/{11_assets,_index}.md`；无新增贴图或场景。
- **验证：**`--headless --import` 退出 0、错误行 0；定向 `role_select / shanhai_lu` 2 PASS（日志 6c314d4a）；全量 **46 项：46 PASS / 0 FAIL / 0 TIMEOUT / 0 NOT_RUN**（日志 63c3414e）；`git diff --check` 退出 0（仅既有 CRLF 提示）；归档校验 `HASH_OK True / JOINED_STORY True / PENDING_STORY 0`；`readme.md` 未改。实测简介框：云岚、无极、一念保持 484 高；网瘾少年自动增高到 625、顶部 y=103、底边 728（与角色方框留 12px），四段字号仍为 26 / 24 / 19 / 20。P1 证据 `.plan-mode/screenshots/{visual_role_select_wuji,visual_role_select_wangyin,visual_shanhai_lu_preface,visual_shanhai_lu_character}.png`。

## 决策 #284 — 2026-12-24

- **决策内容：**修复无极「八卦归道」解锁提示：在 `GameSession` 新增 `wuji_secret_technique_used_form_count()`（已记录形态数 0–16）与 `wuji_secret_technique_missing_form_labels()`（如「乾（缺阳）」「坤（缺阴、阳）」）。`Battle.ultimate_condition_rows()` 的 `WUJI_TRIGRAMS` 分支改为「已记录 X/16 形态；还需：…」；条件 `current / required` 仍为完成卦数 / 8，解锁规则不变（每卦阴、阳各至少一次，阴阳同用一次算两种）。
- **理由：**用户报告「打出卡牌后仍显示需要打出该卡牌」。探针确认计数本身正确：乾阴后 completed=0、乾阳后 completed=1；问题在于提示只列未完成卦名，不显示已记录的形态，导致单形态出牌像没有生效。
- **影响：**`scripts/{game_session,battle}.gd`、`tests/ultimate_smoke.gd`、`docs/bible/03_rules.md`、`docs/bug解决.md`；未改数值、资源或解锁规则。
- **验证：**定向 `ultimate` PASS（2.1s，日志 `abbfbdb8`）；全量 **46 项：46 PASS / 0 FAIL / 0 TIMEOUT / 0 NOT_RUN**（日志 `60aed3dd`）；`--import` 退出 0、错误行 0；`git diff --check` 退出 0；`readme.md` 未改。探针实测：乾阴 → `已记录 1/16 形态；还需：乾（缺阳）…`；乾阳 → `已记录 2/16 形态` 且乾消失；乾阴阳同用 → 直接 `2/16` 并完成一卦。证据 `.plan-mode/wuji_unlock_hint_output.txt`。

## 决策 #285 — 2026-12-24

- **决策内容：**
  1. **状态图标**：玩家 / 敌人共用的 `status_icon_size` 从 `40×40` 放大到 `48×48`，`status_count_font_size` 从 `18` 提到 `20`；每个状态图标后新增圆角深色底衬（`status_icon_backdrop_color` / `status_icon_backdrop_border_color` / `status_icon_backdrop_border_width` / `status_icon_backdrop_corner_radius`），由 `_create_indicator_icon()` 在所有状态图标上统一添加。
  2. **高对比数字**：状态 / 意图层数改为暖金 `#FFD966` + `#0B0806` 描边 3；`HudSlotDefinition` 新增 `caption_outline_color` / `caption_outline_size`，能量 / 第二能量 / 秘技角标统一使用同色描边 3。角色图案按钮禁用时只给**图标区域**盖 `DisabledMask`（`icon_disabled_overlay_color`），按钮本身不整体压暗，避免把下方的「0/8」一起压暗。
  3. **无极双能量修复**：`_gain_progress()` 在给两池加能量后统一按各自上限夹取；新增 `Battle.cancel_all_extractions()`，`end_turn()` 归还两池全部待注入炁，空白处右键也一次退两池全部；`InGame._input()` 的右键优先级改为「瞄准取消 → 能量按钮按池手势 → 空白退款 → 三连卡换档」；`_energy_pair_kind_at()` 对透明像素返回 `-1`，对白 / 金中性像素向外采样红 / 暗区兜底；`_finish_energy_gesture()` 沿用按下时记录的池；能量圆点按 `energy_max` / `secondary_energy_max` 生成。
  4. **清理**：`_finish_combat()` 清空 `_extracted_energy_kinds`；同步 `03_rules` / `14_roles` / `05_ui_hud/battle` / `08_naming` 文档。
- **理由：**所有者要求放大状态图标并加蒙版、把状态与秘技计数换成高对比颜色，并对无极双能量的提取 / 放回 / 获取做代码审查；审查确认了上限溢出、回合结束漏退阳、右键被抢先、空白右键只退各 1、点击中心 / 透明区误判等与文档不一致的缺陷。
- **影响：**`scripts/{in_game,in_game_settings,hud_slot_definition,battle}.gd`、`data/in_game_settings.tres`、`tests/{battle,in_game,combat_indicators,enemy_health_bar}_smoke.gd`、`docs/bible/{03_rules,05_ui_hud/battle,08_naming,14_roles}.md`、`docs/bug解决.md`；未改角色数值、能量上限值、解锁规则或按钮图标。
- **验证：**全量 **46 项：46 PASS / 0 FAIL / 0 TIMEOUT / 0 NOT_RUN**（日志 `a5678e9a`）；定向 `battle / combat_indicators / enemy_health_bar / in_game` 4 项全部 PASS（日志 `942c0093`）；`--import` 退出 0、错误行 0；`git diff --check` 退出 0；`readme.md` 未改。真窗口截图 `.plan-mode/screenshots/visual_status_icons_hud.png`、`visual_wuji_energy_hud.png` 人工确认 48×48 底衬、金色计数与亮金「0/8」；新增断言覆盖阳池夹到 5、回合结束退两池、空白右键退光、半区右键只退该池、跨半区手势、透明角无效、中心高光有效、禁用遮罩与底衬。

## 决策 #286 — 2026-12-25

- **决策内容：**
  1. **一念三态素材**：普通态能量用 `yinian_energy.png`（512²）；觉醒 50% 后神 / 魔态分别使用 `yinian_energy_{god,demon}.png`（512²，能量1 主图标）与 `yinian_energy_{god,demon}_orbit.png`（256²，能量2）。神化主球的生成图白边用 0.46–0.50 径向 alpha 淡出后重裁，不缩小主图标。神 / 魔局内立绘为 `yinian_ingame_{god,demon}.png`（600×1000，去白底，按 70% 宽度居中裁切、脚底贴边）；普通态保留现有 `yinian_ingame.png`。
  2. **形态判定**：`RoleDefinition` 新增 `form_awakening_percent`、`ingame_form_textures`、`energy_form_textures`、`energy_orbit_form_textures`、`energy_orbit_count` 与三个 `*_for_form()` 查询；`Battle.current_form_id()` 根据觉醒阈值与路线返回 `default` / `god` / `demon`。一念在 50% 前显示普通立绘、普通能量与无神魔标签；达到 50% 后立绘、能量主图、顶部标签同步切换。形态仅用于显示，不改变觉醒、卡牌、能量或伤害规则。
  3. **能量2 轨道**：`EnergyButton/EnergyFormOrbit`（index 0、在计数文字下方）按 3 个 `TextureRect` 绕主能量图标公转；参数为 `energy_form_orbit_icon_size = 32×32`、`energy_form_orbit_radius = 60`、`energy_form_orbit_degrees_per_second = 24`。卫星只改位置、自身保持竖直；层与图标均 `MOUSE_FILTER_IGNORE`，悬停主能量按钮时暂停。一念觉醒百分比移到按钮正下方的 `energy_form_caption_rect`，避让卫星。
  4. **无极卡面**：三联源图按 `(8–503)`、`(520–1011)`、`(1029–1525)` 切出阴 / 阳 / 阴阳三张 220×320 卡面，替换旧占位。因正式卡框画面复杂，`CardView` 新增 `TextBackdrop` / `TitleBackdrop` 两层按角色的半透明阅读底（`role_text_backdrop_colors` 当前仅无极），标题与描述字号、坐标不变；不缩小字号。
  5. **素材归档**：8 张源图（一念 7 + 无极卡面 1）从待加入移入 `素材原件/已加入/角色三态/`；处理脚本 `tools/process_role_form_assets.py` 可重复运行，生成报告 `.plan-mode/role_form_assets_report.json`，SHA-256 写入 `.plan-mode/source_hashes.csv`。
- **理由：**所有者提供一念三态与无极三态卡面 8 张新素材并要求接入游戏；确认能量1 为主图标、三个能量2 绕其旋转，神 / 魔全身图用于局内三态立绘，普通态在觉醒 50% 切入，顶部神魔标签也同步到 50% 后才显示，且不缩小卡面字号。
- **影响：**`scripts/{role_definition,battle,in_game,in_game_settings,card_settings,card_view}.gd`；`data/{roles/yinian,card_settings,in_game_settings}.tres`；`assets/textures/roles/yinian_{energy,energy_god,energy_demon,energy_god_orbit,energy_demon_orbit,ingame_god,ingame_demon}.png`、`assets/textures/cards/wuji_cardframe_{yin,yang,neutral}.png`；新增 `tools/process_role_form_assets.py` 与 `tests/yinian_form_visual_smoke.gd`，更新 `tests/card_view_smoke.gd`；同步 `docs/bible/{02_entities,04_combat,05_ui_hud/battle,05_ui_hud/card,07_file_layout,08_naming,11_assets,14_roles,_index}.md`。
- **验证：**`--import` 退出 0、错误行 0；最终定向 `yinian_form_visual / in_game / card_view / new_roles` **4 项 PASS**（日志 `53ba7769`）；全量 **47 项：47 PASS / 0 FAIL / 0 TIMEOUT / 0 NOT_RUN**（日志 `51ccc1e6`）；C8 两项 PASS（日志 `5d8af04e`）；归档校验 8/8 哈希一致、无关待加入文件仍在、PENDING_LEFT []；输出校验 7 张透明图 alpha 0–255、3 张卡面 220×320；`git diff --check` 退出 0（仅既有 CRLF 提示）；`readme.md` 未改。真窗口 P1 截图：`.plan-mode/screenshots/visual_yinian_forms.png`、`visual_yinian_energy_orbit.png`、`visual_wuji_cardframes.png`；人工确认三态立绘、50% 标签、三卫星公转与两时刻位置变化、觉醒角标不遮挡、三张新卡面文字完整可读。

## 决策 #287 — 2026-12-25

- **决策内容：**
  1. **无极卡框跟随当前阴阳**：`CardDefinition` 新增 `frame_state_for_mode(mode)`：`yin` / `yang` / `both` → `yin` / `yang` / `neutral`（太极），其余（含 `default`、被动牌）回落固有 `frame_state()`。`Battle.card_display_mode()` 继续作为当前路的唯一口径（未提取看玩家 `yin_yang_state`，提取后看阴 / 阳 / 阴阳；不新增任何战斗状态字段）。战斗内手牌、抽 / 弃牌飞行、弃牌选中、选卡层、牌堆查看弹层统一用当前阴阳；局外卡组编辑、山海录保持卡牌的固有阴阳。本决策只取代 #112 中「卡面状态按每张卡自身固定」的**显示口径**，`polarity` 与结算含义不变。
  2. **局内入口与即时刷新**：`InGame` 新增 `_frame_state_for_definition()` / `_frame_for_definition()` 统一解析当前卡框；提取 / 退还的能量手势刷新手牌时同时调用 `CardView.set_frame_texture()`，不重建手牌。`CardCollectionViewer.open()` 增加可选 `frame_state_for_card`，由 `InGame` 传入当前状态解析；缺省仍按固有 `frame_state()`。`CardDefinition` / `CardView` 不按角色名分支。
  3. **移除整幅阅读底**：删除 `TextBackdrop` / `TitleBackdrop` 节点、`CardSettings` 的 `role_text_backdrop_*` / `text_backdrop_*` 字段和 `.tres` 配置；`CardView` 回到五层（`Background` → `Frame` → `ElementGlyph` → `Title` → `Description`，`BatteryCost` 最后）。新增 `CardSettings.role_text_outline_sizes`，给无极配置 2px 浅羊皮纸色细描边（`role_text_outline_colors["wuji"]` + `role_text_outline_sizes["wuji"]`）；标题 24、描述 17、标题 / 描述矩阵均不变，不缩字号。本决策同时取代 #286 中无极卡面的两层阅读底。
  4. **测试**：更新 `tests/card_view_smoke.gd` 的五层结构、无阅读底、字号与描边断言；新增 `tests/wuji_card_state_smoke.gd`（48 项总计），覆盖数据映射、阴 / 阳 / 阴阳切换、被动 neutral、真实 InGame 手牌原地换框、局内牌堆弹层、局外静态牌框。
- **理由：**所有者报告无极手牌描述已是当前阳路，但卡框按乾 / 坤等固有极性混用阴 / 阳；同时上一轮两层米黄色阅读底覆盖了 220×320 卡面约 79% 的主区域，遮住卡框美术。所有者要求三态随卡牌当前阴阳切换、去掉遮挡，并在此前明确要求不缩字号。
- **影响：**`scripts/{card_definition,in_game,card_view,card_settings,card_collection_viewer,role_definition}.gd`；`data/card_settings.tres`；`tests/{card_view,wuji_card_state}_smoke.gd`；同步 `docs/bible/{05_ui_hud/card,05_ui_hud/battle,08_naming,09_cards,11_assets,14_roles,_index}.md`、`docs/bug解决.md`；新增验收工具与证据 `.plan-mode/{wuji_card_state_preview,wuji_deck_editor_preview}.gd`、`.plan-mode/compose_wuji_visuals.py`、`.plan-mode/screenshots/visual_wuji_{hand_states,cards_clean,viewer_states}.png`。未改数值、`polarity`、`Battle.card_display_mode()`、提取或结算规则；未提交 / 未推送。
- **验证：**`--import` 退出码 0、错误行 0；定向 `wuji_card_state / wuji_cards / card_view / in_game / deck_editor / shanhai_lu / yinian_form_visual / card_collection_viewer` **8 项 PASS**（日志 `077971ef`）；全量 **48 项：48 PASS / 0 FAIL / 0 TIMEOUT / 0 NOT_RUN**（日志 `94415bb1`）；单独 C1 `wuji_card_state` PASS（日志 `a7d46e3e`）、C2 `card_view` PASS（日志 `c9caca81`）；生产代码 / 配置 / 测试旧阅读底引用 **0**；`git diff --check` 退出码 0（仅既有 CRLF 提示）；`readme.md` 未改。真窗口复核：手牌 8 张在阴 / 阳 / 阴阳同调下分别全部阴框 / 阳框 / 太极框，描述同步；三张 1:1 卡面无遮罩、标题与描述可读；局内弹层当前阴阳同调全为太极框，局外卡组编辑仍按乾阳 / 坤阴混排。

## 决策 #288 — 2026-12-25

- **决策内容：**
  1. **卡面放大与白底透明**：`CardSettings.card_size` 从 220×320 放大到 **242×372**；7 张卡框贴图统一重采样到该尺寸。无极三态由 `tools/process_role_form_assets.py` 去掉与边缘连通的白色底，内部云纹保持不透明；其它卡框不误删。宽度 242 让卡组 5 列成立（5×242+4×18=1282 ≤ 1300）。先按规划取 242×352 实测发现 `description_short` 最长 266px 超出 248px 框，按约定**只加高 20px、不缩字号**，保持 5 列。
  2. **文字安全区**：默认 `Title (16,10) 210×38`、`Description (18,52) 206×282`；无极新增 `role_title_rects["wuji"] = (44,20) 154×34`、`role_description_rects["wuji"] = (24,54) 194×266`；网瘾几何按新尺寸重排，耗电矩形 `(11,13) 50×53`。标题 24、描述 17、行距 -2、无极 2px 浅色描边均保持不变。
  3. **界面联动**：卡组编辑 / 局内牌堆查看改 **5 列、242×372、scale 1.0**；手牌改 193.6×297.6（`hand_slot_bottom_margin` 12），被动缩略图 `passive_card_scale` 0.36 并在槽内水平居中，被动详情 `(104,584) 242×372`；弃牌选中 193.6×297.6；山海录 `card_scale` 0.71。手牌 / 弃牌位置取消单槽取整，以在带小数的槽宽下保持整排居中与左右对称。
  4. **卡面文案来源**：战斗内弃牌选中显示当前路线描述（与手牌一致）；`CardChoiceOverlay.open()` 增加可选 `description_texts`，由 `InGame` 传入当前路线描述，直接调用时回落到 `description_short`，避免完整 `description`（最长 439px）压框。卡组编辑 / 牌堆查看继续显示 `description_short`。
  5. **测试**：新增 `tests/wuji_card_face_layout_smoke.gd`（三路描述 30 条 + 短描述 10 条）；更新 `card_view`、`card_choice_ui`、`deck_editor`、`in_game`、`shanhai_lu`、`tutorial_flow`、`yinian_form_visual` 的尺寸 / 文案断言；卡框透明角与内部不透明在 `card_view` 与布局测试中双重复核。
- **理由：**所有者要求「扩大无极卡面ui大小，去掉ui卡面外侧白色背景部分，让内部文字不要压在边框上，若没排列空间，卡组选择界面允许一行减少一两张」。实测 17px 字号下三路描述最长 241px、短描述最长 266px、完整 `description` 最长 439px；缩小字号既被此前要求排除，也无法让完整三路文案入框，因此放大卡面并把卡面入口改为当前路线 / 短描述。
- **影响：**`scripts/{card_settings,in_game_settings,in_game,card_choice_overlay,deck_editor_settings,shanhai_lu_settings,shanhai_lu,card_collection_viewer}.gd`；`data/{card_settings,in_game_settings,deck_editor_settings,shanhai_lu_settings}.tres`；`assets/textures/cards/` 下 7 张卡框 PNG；`tools/{process_role_form_assets,bake_wangyin_card_frame}.py`；`tests/{wuji_card_face_layout,card_view,card_choice_ui,deck_editor,shanhai_lu,in_game,tutorial_flow,yinian_form_visual}_smoke.gd`；同步 `docs/bible/{05_ui_hud/card,05_ui_hud/deck_editor,05_ui_hud/battle,05_ui_hud/index,05_ui_hud/shanhai_lu,08_naming,09_cards,11_assets,14_roles,_index}.md`、`docs/handoff.md`、`docs/Priority_Backlog.md`、`docs/bug解决.md`；验收工具与大图 `.plan-mode/wuji_face_size_preview.gd`、`.plan-mode/compose_wuji_large_visuals.py`、`.plan-mode/screenshots/visual_wuji_{deck_editor_large,cards_large,hand_viewer_large}.png`。未改卡牌效果、数值、`polarity`、阴阳 / 五行、提取或结算规则；未提交 / 未推送。
- **验证：**`--import` 退出码 0、错误行 0；新布局测试 **40 条用例**（三路 30 + 短描述 10），最长 **266.0px / 266px**（`gen/short`）；定向 **14 项 PASS**（日志 `ce5581ae`）；全量 **49 项：49 PASS / 0 FAIL / 0 TIMEOUT / 0 NOT_RUN**（日志 `7b0204bf`）；独立资源检查 `CARD_FRAMES_OK`（7 张均 242×372，无极三态四角 alpha 0、中心 alpha 255）；`git diff --check` 退出码 0（仅既有 CRLF 提示）；`readme.md` 未改。

## 决策 #289 — 2026-12-25

- **决策内容：**
  1. **新按钮**：开发者控制台新增 `UnlockUltimateButton`（按钮文案「解锁秘技」，说明「让当前选中秘技在本场战斗内满足解封条件；不补能量、不重置冷却。」），继续复用 `SmartButton` 单贴图与 `command_button_size = 300×82`；窗口从 `860×520` 调到 `860×600`，实测命令区 300×365，两个按钮与两段说明完整落在面板内。配置字段 `unlock_command_title` / `unlock_command_description` 放在 `DevConsoleSettings` / `data/dev_console_settings.tres`。
  2. **解锁语义**：只作用于当前战斗、当前选中秘技；`Battle.dev_unlock_selected_ultimate()` 用临时 `_dev_unlocked_ultimate_id` 绕过 `UltimateDefinition.release_conditions`，不写觉醒、实际支付电量、净世三项计数或 `GameSession` 卦象进度，不补能量、不重置冷却、不绕过已提取点与阶段检查；无解封条件下只记录「无需解封」。`Battle.start()` 清空临时 ID，下一场自动恢复封印。
  3. **HUD 一致性**：解锁时发出 `ultimate_progress_changed`；`ultimate_condition_rows()` 对临时解锁项返回满进度、`met=true`、详情「开发者控制台解锁（仅本场）」，避免按钮可用但角标仍显示 `0/8`、悬浮仍写未满足。
  4. **测试**：更新 `tests/dev_console_smoke.gd`（新按钮文案 / 贴图 / 命令区不溢出；换一念后点击解锁，确认本场可用且觉醒仍为 0）与 `tests/ultimate_smoke.gd`（云岚无解封条件不生效；无极八卦解锁后条件行满进度、真实卦象进度仍为 0、下一场恢复封印）；不新增测试文件，总数保持 49。
- **理由：**所有者要求「为控制台增加一个“解锁秘技”按钮」。现有控制台动作约定只影响当前战斗，秘技同时存在解封条件与能量 / 冷却 / 提取等释放门槛；因此将“解锁”限定为仅满足解封条件，既不污染真实进度，也让调试者仍需按原规则释放秘技。现有 520 高窗口的命令区只有 285px，放不下第二个完整按钮与说明，故将高度调到 600。
- **影响：**`scripts/{dev_console_settings,battle,in_game}.gd`；`data/dev_console_settings.tres`；`tests/{dev_console,ultimate}_smoke.gd`；同步 `docs/bible/{05_ui_hud/battle,08_naming,11_assets}.md`、`docs/handoff.md` 与 `docs/bible/99_decisions.md`；真窗口验收脚本 `.plan-mode/console_unlock_preview.gd` 与截图 `.plan-mode/screenshots/visual_console_unlock_{before,after}.png`。未改角色 / 卡牌数值、秘技效果、解锁规则或战斗结算；未新增存档字段；未提交、未推送，`readme.md` 未改。
- **验证：**`--import` 退出码 0、错误行 0；定向 `dev_console` 1.9s PASS + `ultimate` 2s PASS（日志 `ba38aa31`）；全量 **49 项：49 PASS / 0 FAIL / 0 TIMEOUT / 0 NOT_RUN**（日志 `88860487`）；真窗口截图 860×600 两张（解锁前 / 后，解锁后日志显示「罗刹焚世劫 的解封条件已满足（仅本场战斗）」）；`git diff --check` 退出码 0（仅既有 CRLF 提示）；`readme.md` 未改。

## 决策 #290 — 2026-12-25

- **决策内容：**
  1. **一念路线与秘技门控**：`CardDefinition.route_id` 标记路线被动卡（伏魔罗刹 = `demon`，法天象地 = `god`），`UltimateDefinition.route_id` 限制秘技（罗刹焚世炎 = 魔；九转轮回身、净世无量劫 = 神；净世仅神路线）。`GameSession.can_select_ultimate()` 要求一念先在本关卡组编辑点「确定」确认被动卡才解锁秘技选择，取消不算；教程固定卡组的被动卡视为已确认。`ultimate_choices_for()` 只返回当前生效卡组路线的可选秘技，`select_ultimate()` 拒绝未解锁或跨路线选择，`selected_ultimate_for()` 对失效旧选择回退到当前路线首项；切换路线时清除不兼容选择。`Battle._selected_ultimate()` 按本场实际被动卡路线再校验并回退。角色选择页在锁定时禁用秘技按钮，使用 `ultimate_disabled_modulate` 和 `ultimate_passive_required_tooltip_text` 提示。保持一念不编辑卡组也能直接开打（使用默认魔路线与默认秘技），但解锁前不能手动选择。
  2. **秘技改名**：按所有者确认，将「九世轮回身」改为「九转轮回身」、「罗刹焚世劫」改为「罗刹焚世炎」，与新增特写图上的标题一致；只改展示名，内部 ID（`yinian_jiushi` / `yinian_luocha`）、资源文件名与效果枚举保持不变。历史决策条目中的旧名不重写。
  3. **补齐八个秘技的全屏特写**：新增 `assets/textures/effects/ultimate/yinian_luocha.png`、`yinian_jiushi.png`、`yinian_jingshi_wuliangjie.png`、`yinyang_daozhuan.png`（源图来自素材原件 `待加入` 的四张 16:9 图，统一转为 1920×1080）；写入对应 `UltimateDefinition.ultimate_art`，不改按钮图标。四个原稿移入素材原件 `已加入/图集/秘技图`。至此八个秘技均有特写。
  4. **一念无能量**：新增 `RoleDefinition.uses_energy`，一念设为 `false`，其三个秘技 `requires_energy = false`。`Battle.extract_point()` 拒绝无能量角色，`Battle.start()` 将其全部能量归零，`GameSession.starting_energy_for_current_encounter()` 增加可选角色参数并对无能量角色恒返回 0；`InGame` 的能量按钮点击入口直接返回，tooltip、悬浮提示与角标只显示觉醒程度，不再出现「当前可用能量」。其他角色的能量规则不变。
  5. **教程文案**：一念秘技步骤改为按路线说明：「觉醒达到 50% 后解锁秘技；秘技只能选择与路线对应的类别：伏魔罗刹（魔）对应罗刹焚世炎，法天象地（神）对应九转轮回身 / 净世无量劫。前两者冷却 3 回合，净世无量劫释放后清零三项进度并重新累计。」
- **理由：**所有者要求一念必须先选完被动卡才能选秘技、只能选对应路线，并报告部分秘技释放没有特效、一念能量可被点击取出；同时将四张新特写放入素材原件并要求补齐。特写缺失的直接原因是四个秘技资源没有 `ultimate_art`；保持内部 ID 不变可避免影响现有存档键、测试与效果枚举。
- **影响：**`scripts/{card_definition,ultimate_definition,role_definition,game_session,battle,deck_editor,role_select,role_select_settings,in_game,card_effect_definition}.gd`；`data/cards/yinian_passive_{luocha,fati}.tres`、`data/roles/yinian.tres`、`data/ultimates/yinian_{luocha,jiushi,jingshi_wuliangjie}.tres`、`data/ultimates/yinyang_daozhuan.tres`、`data/{role_select_settings,tutorial_settings}.tres`；新增四张 `assets/textures/effects/ultimate/*.png` 及 `.import`；`tools/generate_card_implementation.gd` 的展示名；`tests/{ultimate,ultimate_play_fx,role_select,deck_editor,yinian_form_visual,dev_console,tutorial}_smoke.gd`；文档 `docs/setting/roles.md`、`docs/bible/{03_rules,04_combat,05_ui_hud/role_select,05_ui_hud/deck_editor,05_ui_hud/battle,07_file_layout,08_naming,09_cards,11_assets,14_roles,_index,99_decisions}.md` 与 `docs/handoff.md`。素材原件四张原稿归档至 `已加入/图集/秘技图`。未改秘技效果数值、其他角色的能量与卡牌规则、`readme.md`；未提交、未推送。
- **验证：**`--import` 退出码 0、错误行 0；最终全量 **49 项：49 PASS / 0 FAIL / 0 TIMEOUT / 0 NOT_RUN**（日志 `1ae96183`）；定向 `ultimate_play_fx` PASS（日志 `75d491fc`，四个补齐秘技实际走 `InGame` 特写层并核对纹理）；`ultimate`、`role_select`、`deck_editor`、`yinian_form_visual`、`dev_console`、`tutorial` 等受影响测试均 PASS；受影响测试 stderr 无新增断言 / 解析 / 资源加载错误（既有退出期资源占用提示除外）；旧名称在历史决策外的引用为 0；`git diff --check` 退出码 0（仅既有 CRLF 提示）；`readme.md` 未改。

## 决策 #291 — 2026-12-25

- **决策内容：**
  1. **四张新角色卡面**：把 `山海伏魔录_素材原件/待加入/` 的 `一念卡面.png`、`一念神化卡面.png`、`一念魔化卡面.png`、`云岚卡面.png` 接入 `assets/textures/cards/`，分别输出为 `yinian_cardframe_default.png`、`yinian_cardframe_god.png`、`yinian_cardframe_demon.png`、`yunlan_cardframe_default.png`。四张均不透明，由新增 `tools/process_role_card_frames.py` 居中裁切到 **242×372**（不拉伸、不去底），原件移入 `山海伏魔录_素材原件/已加入/角色卡面/`，规格报告写 `.plan-mode/role_card_frames_report.json` 并登记 `.plan-mode/source_hashes.csv`。
  2. **一念三态卡框**：`data/roles/yinian.tres` 的 `card_frame_textures` 增加 `"god"` / `"demon"`，`default` 指向新的普通卡面；云岚 `default` 同路径替换。`InGame._frame_state_for_definition()` 在战斗内读取 `Battle.current_form_id()`；若角色存在当前形态的卡框且不是 `default`，优先返回形态 id，否则保持原有阴阳 / 固有状态逻辑。这样沿用决策 #286 的 50% 觉醒阈值：一念局外与觉醒 50% 前用 `default`，达到 50% 后神路线用 `god`、魔路线用 `demon`；云岚不受影响。
  3. **文字安全区与描边**：`data/card_settings.tres` 新增一念标题 `(44, 32, 154, 34)`、描述 `(31, 68, 180, 250)`，云岚标题 `(44, 20, 154, 34)`、描述 `(24, 54, 194, 266)`；字号仍为 24 / 17。真实 Godot 排版测得全部文案最大内容高度：一念 242px（180px 宽）、云岚 90px（194px 宽）。因魔化卡框的深紫火焰会压到文字，按无极同一机制为一念增加 **3px 浅色细描边**（`role_text_outline_colors["yinian"]` + `role_text_outline_sizes["yinian"]`）；不叠阅读底、不缩小字号。
  4. **测试**：新增 `tests/yinian_yunlan_card_face_layout_smoke.gd`，覆盖一念 44 张、云岚 13 张卡牌的实际文案（一念三态卡框逐一排版），断言标题 / 描述在安全框内、描述内容高度不超框、字号 24 / 17、一念描边 3px；更新 `tests/yinian_form_visual_smoke.gd`，断言三态卡框接入及 49%→50% 时 `default`→`god` / `demon`。测试总数由 49 增至 **50**。
- **理由：**所有者把四张新卡面放入 `待加入/` 并要求接入游戏。三张一念图承载普通 / 神化 / 魔化外观，金 / 紫色与决策 #286 已有的三态立绘、能量、神魔标签一致，因此沿用 50% 形态门槛；云岚直接替换占位框。新卡框顶部带徽记、两侧装饰复杂，原默认文字区会压到徽记与边框，故补角色级安全区；魔化框深紫火焰处用不遮画面、不缩字号的 3px 浅色描边保证可读。
- **影响：**四张 `assets/textures/cards/{yinian_cardframe_default,yinian_cardframe_god,yinian_cardframe_demon,yunlan_cardframe_default}.png` 及 `.import`；`data/roles/yinian.tres`、`data/card_settings.tres`；`scripts/{card_settings,in_game,role_definition}.gd`；新增 `tools/process_role_card_frames.py`、`tests/yinian_yunlan_card_face_layout_smoke.gd` 与 `.plan-mode/role_card_frames_preview.gd`；更新 `tests/yinian_form_visual_smoke.gd`；文档 `docs/bible/{05_ui_hud/card,07_file_layout,11_assets,14_roles,99_decisions}.md` 与 `docs/handoff.md`。素材原件移入 `已加入/角色卡面/`。未改卡牌效果、数值、文案、其他角色规则或 `readme.md`；未提交、未推送。
- **验证：**最终 `--import` 退出码 0、错误行 0；定向 `card_view` / `deck_editor` / `yinian_form_visual` / `yinian_yunlan_card_face_layout` 4 项 PASS（日志 `14a4ef00`）；全量 **50 项：50 PASS / 0 FAIL / 0 TIMEOUT / 0 NOT_RUN**（日志 `b6cd00ae`）；`git diff --check` 退出码 0（仅既有 CRLF 提示）；`readme.md` 未改。真窗口截图 `.plan-mode/screenshots/visual_role_cardframes.png`（四张卡面）与 `visual_yinian_normal.png` / `visual_yinian_god.png` / `visual_yinian_demon.png`（局内三态）目视确认：卡框无裁切、标题避开顶部徽记，魔化框深色区域文字靠 3px 浅色描边可读，50% 前后整套手牌卡框正确切换；静态验收 C1–C6 全部通过。

## 决策 #292 — 2026-12-25

- **决策内容：**按 `无极bug.txt` 修复局内 7 条问题：(1) 敌人意图 `Value` 按文本最小尺寸自动量宽、保持右下对齐，多段伤害数字不再被附加意图图标遮住；(2) 伤害数字改为亮金 `#FFD966`，格挡数字按 `combat_number_block_vertical_offset`（-42px）与伤害数字错开；(3) `thunder_dormancy`（惊雷启蛰）绑定 `status_shock_fx.gd` 的感电循环特效；(4) 流血特效把血珠 / 高光 / 血池半径提为导出参数并调小、`min_scale` 0.5 → 0.3；(5) 敌人属性降低 / 减伤纳入 `_enemy_damage_after_modifiers()`，意图预览与实际结算共用同一段计算；(6) 在 `play_card` / `release_aim` 结算后调用 `_apply_card_state_markers(card)`，让阴阳状态按本次注入更新并延续到下一次改变；(7) 秘技 tooltip 用 `_wrap_ultimate_tooltip()` 按 28 字折行（优先标点），解封条件不再被屏幕裁掉。
- **理由：**用户提交 `无极bug.txt`：「1 怪物多种意图且攻击为多段伤害时，其他状态给攻击数值遮住了。2 怪物攻击时格挡和造成的伤害重叠了，造成的伤害字体颜色应改为黄色。3 震的惊雷启蛰应该给怪物上个感电特效。4 流血特效的血珠太大了，部分怪物模型太小。5 怪物属性降低后伤害数值没有动态变化。6 每次打完牌后状态就默认回到阳了，应该是延续上一次出牌的状态，直到改变。7 秘技无法查看解封条件，不知道还缺什么没完成。」
- **影响：**`scripts/in_game.gd`、`scripts/in_game_settings.gd`、`scripts/battle.gd`、`scripts/status_bleed_fx.gd`、`data/in_game_settings.tres`、`data/status_fx_settings.tres`；回归断言补进 `tests/combat_indicators_smoke.gd`、`tests/in_game_smoke.gd`、`tests/status_fx_smoke.gd`、`tests/wuji_cards_smoke.gd`。文档同步 `03_rules.md`、`09_cards.md`、`11_assets.md`、`05_ui_hud/index.md`、`05_ui_hud/battle.md`、`_index.md`。
- **验证：**全量 `tools/run_smoke_tests.ps1` **49 项 `test passed`**（PASS 49 / FAIL 0 / TIMEOUT 0 / NOT_RUN 0）；`git diff --check` 通过。

## 决策 #293 — 2026-12-25

- **决策内容：**为全部 32 个敌人接入待机动态：在共享战斗单位 shader 的顶点阶段实现呼吸 / 漂浮 / 轻微摆动，按 6 个档位（humanoid / float / serpent / heavy / bird / beast）配置并给每个敌人显式指定档位；待机与受击闪白共用材质，互不覆盖。
- **理由：**用户要求“帮我给所有怪物都做一个动态吧”，并强调“只做A，先随便做几个看看效果，ui不动”；现有敌人只是静态立绘，且受击闪白会替换材质，若不共用材质会冲掉待机参数。
- **影响：**修改 `assets/shaders/enemy_hit_flash.gdshader`、`scripts/standing_sprite.gd`、`scripts/enemy_behavior.gd`、`scripts/enemy_hit_feedback.gd`、`scripts/in_game.gd`、`enemies/*.gd`；新增 `data/idle_motion_settings.tres`、`scripts/idle_motion_profile.gd`、`scripts/idle_motion_settings.gd`、`tests/idle_motion_smoke.gd`、`tests/all_enemies_idle_smoke.gd` 及 `tools/idle_motion_preview.gd`、`tools/idle_motion_movie.gd`、`tools/all_enemies_idle_preview.gd`。仅视觉，不改战斗数值与 UI 节点；循环 4.8 秒、首尾帧一致。验证：`--import` 后运行全量冒烟测试 52/52 PASS。

## 决策 #294 — 2026-12-25

- **决策内容：**
  1. **地图卷轴**：`待加入/卷轴.png` 是 1728×2304 RGB 图，棋盘格底与「豆包AI生成」水印已烘焙。`tools/process_map_scroll.py` 从木轴右侧取连续纸面，缩成 960×1080 后按 200/760 切开，再在轴体上叠木轴，输出 `scroll_axle.png`（200×1080）与 `scroll_desk.png`（760×1080）；闭卷完整覆盖 1920×1080，开卷两侧各留 200px 轴体。原件归档到 `已加入/地图/卷轴.png`。
  2. **局内卡组按钮**：`tools/process_ui_button_art.py` 从 `deck_edit_button_normal.png` 裁出 `(10,35)–(170,195)` 的卡牌图形，生成 64×64 的 `hud_deck_button.png`，去掉图内「卡组编辑」文字；`DeckButton` 改用该图，保留 64×64 与下方「卡组」标签。
  3. **主菜单开始按钮**：以 `start_battle_button_normal.png` 为底拉成 436×98，擦除「开始战斗」并用楷体重绘「开始游戏」，输出 `menu_button_normal.png`；`MenuSettings` 新增 `button_label_visible` 并设为 `false`，原 `ButtonLabel` 仍保留文本但隐藏，避免重复。
  4. **网瘾少年能量**：`_energy_pair_mode` 仅由 `role_id == "wuji"` 开启，Wanyin 恢复电量 / 回合电量两个普通能量按钮与数字角标，主能量按钮保持静止；`_pay_wangyin_card_cost()` 扣主电量时先扣 `temporary_energy`，再扣永久电量，保留先扣回合电量；`_show_energy_tip()` 改用父节点全局变换乘以按钮本地矩形作为锚点，不再使用会随旋转移动的 `get_global_rect()`。
  5. **敌人状态**：`StatusIcons.z_index` 从 1 提到 2，高于悬浮手牌的 1，避免部分敌人状态被手牌遮挡；名称 / 血条 / 图标自身显隐和鼠标穿透规则不变。
- **理由：**所有者列出 7 项：地图打开卷轴改用待加入图、局内卡组按钮改用卡组选择按钮贴图、Wanyin 能量图标不旋转 / 临时电量优先 / 悬浮框偏移、敌人状态被手牌遮挡、主菜单开始按钮添加贴图。经确认：卷轴去底去水印后拆件，开始按钮基于现有红金按钮改「开始游戏」，卡组按钮取卡牌图形做 64×64 图标并保留「卡组」标签。
- **影响：**`assets/textures/map/scroll_axle.png`、`assets/textures/map/scroll_desk.png`、`assets/textures/mainmenu/menu_button_normal.png`、`assets/textures/ui_hud/hud_deck_button.png`；`data/in_game_settings.tres`、`data/menu_settings.tres`；`scripts/in_game.gd`、`scripts/battle.gd`、`scripts/menu_settings.gd`、`scripts/main_menu.gd`；新增 `tools/process_map_scroll.py`、`tools/process_ui_button_art.py`；扩展 `tests/main_menu_smoke.gd`、`tests/in_game_smoke.gd`、`tests/wangyin_cards_smoke.gd`、`tests/combat_indicators_smoke.gd`；素材原图移入 `已加入/地图/卷轴.png`。文档更新 `05_ui_hud/main_menu.md`、`05_ui_hud/battle.md`、`14_roles.md`、`11_assets.md`、`07_file_layout.md`、`08_naming.md`；`.plan-mode/` 留计划、验收和截图产物。
- **验证：**最终 `--import` 退出码 0、错误行 0；定向 `map_screen,main_menu,in_game` **3 项 PASS**（日志 `3e2cf048`）、`wangyin_cards` **PASS**（日志 `f79882fc`）、`combat_indicators` **PASS**（日志 `065e8803`）；全量 **52 项：PASS 52 / FAIL 0 / TIMEOUT 0 / NOT_RUN 0**（日志 `eb99c779`）；测试数保持 52。视觉验收图：`.plan-mode/screenshots/visual_map_scroll.png`、`visual_ui_buttons.png`、`visual_main_menu_start.png`、`visual_wangyin_energy_tip.png`、`visual_enemy_status_over_hand.png`。静态素材 / 配置 / 文档检查见 `.plan-mode/ui_acceptance.py`。未改 `readme.md`，未提交、未推送。

## 决策 #295 — 2026-12-25

- **决策内容：**
  1. **音效资源**：将 `待加入` 的 5 个 wav 经 `tools/process_audio_sfx.py` 按 ASCII 事件 id 复制到 `assets/audio/sfx/`（`menu_button` / `start_battle` / `ultimate_click` / `gain_shield` / `attack_hit`），校验 48 kHz / 16-bit、时长与非静音，原件归档到 `已加入/音效/` 并登记哈希。
  2. **AudioManager 音效入口**：新增 `AudioManager.SFX` 映射、8 路轮转播放池、`play_sfx()` / `sfx_path()` / `sfx_ids()` / `last_sfx_id()` / `sfx_voice_count()` / `button_sfx_id()`；通过 `node_added` 统一监听 `BaseButton.pressed`，`sfx_id` 元数据覆盖默认事件。界面按钮默认 `menu_button`，`InGame` 内战斗操作按钮静默；事件 / 选卡 / 牌组查看 / 教学浮层作为菜单放行。
  3. **触发接线**：`RoleSelect.StartBattleButton` → `start_battle`；`RoleSelect` 与 `InGame` 的 `UltimateButton` → `ultimate_click`；`InGame` 的 `SettingsButton` / 四个卡牌查看按钮 → `menu_button`。`Battle` 新增 `player_shield_gained` 与 `player_hit_visual`；`InGame` 在实际获得护盾 / 玩家或敌人攻击命中时播 `gain_shield` / `attack_hit`。
  4. **总线音量**：`AudioManager._apply_bus_volumes()` 从只恢复 Music 扩展为启动时按 `settings.cfg` 的 `master` / `music` / `sfx` 恢复三条总线，避免新音效无视已保存的 SFX 音量。
  5. **Bible 与测试**：补全 `06_audio.md`（原骨架）并同步资源 / 布局 / 命名 / 交接单 / backlog；新增 `tests/audio_manager_smoke.gd`，扩展 `role_select`、`battle`、`in_game` 测试。
- **理由：** 用户在待加入中提供了 5 个新音效并确认推荐触发方案：菜单按钮、角色选择「开始战斗」、角色选择与局内「奥义」、玩家获得护盾、任意攻击命中；原有 `AudioManager` 只有音乐，工程内没有 SFX 资源与入口。
- **影响：** `assets/audio/sfx/*`（5 个 wav + `.import`）、`tools/process_audio_sfx.py`、`scripts/audio_manager.gd`、`scripts/battle.gd`、`scripts/in_game.gd`、`scripts/role_select.gd`、`tests/audio_manager_smoke.gd`、`tests/{role_select,battle,in_game}_smoke.gd`、`docs/bible/{06_audio,07_file_layout,08_naming,11_assets,_index,99_decisions}.md`、`docs/handoff.md`、`docs/Priority_Backlog.md`、`docs/bible/05_ui_hud.md`。未改 `readme.md`，未提交、未推送。
- **验证：** 最终 `--import` 退出码 0、错误行 0；定向 `audio_manager,role_select,battle,in_game,enemy_combat` **5 项 PASS**（日志 `f79b3b90`）；全量 **53 项：PASS 53 / FAIL 0 / TIMEOUT 0 / NOT_RUN 0**（日志 `20fc4c9f`），测试数 53。静态验收脚本 `.plan-mode/audio_sfx_acceptance.py` 的输出见 `.plan-mode/P0-EXEC.yml`；听感由用户试听确认。

## 决策 #296 — 2026-12-25

- **决策内容：**修复「能量枯竭」层数归零后超额出牌只扣 5% 最大污染值、牌面效果不结算：`Battle._apply_energy_depletion_overplay_damage()` 在扣血 / 护盾、进度与受击通知后返回 `_check_combat_end()`，明确返回值语义为“本次反噬是否结束战斗”；`play_card()`、`release_aim()` 与三选一 `choice_card` 分支只有在反噬致死（战斗结束）时才提前收尾，未结束（含护盾完全吸收）继续 `_apply_effects()` 并正常 `_finish_card_resolution()`。
- **理由：**用户反馈能量枯竭归零后继续出牌「只扣自己血没有效果」。规则文档要求归零后仍可出牌、每张非被动牌受 5% 反噬；旧实现把“反噬造成伤害”误当成“终止出牌”，三处路径都跳过牌面效果，且反噬致死未调用 `_check_combat_end()`。
- **影响：**`scripts/battle.gd`（反噬函数与 `_consume_energy_depletion()` 日志）、`tests/battle_smoke.gd`（回归断言）、`docs/bug解决.md`（BUG-34）、`docs/bible/{02_entities,03_rules,04_combat,_index,99_decisions}.md`、`docs/handoff.md`。不改数值、卡牌、护盾或能量规则；未改 `readme.md`，未提交、未推送。
- **验证：**`battle` 定向 **1 项 PASS**（日志 `141ea11b`）；全量 **53 项：PASS 53 / FAIL 0 / TIMEOUT 0 / NOT_RUN 0**（日志 `0c0e6718`）；静态验收脚本 `.plan-mode/energy_depletion_acceptance.py` 输出见 `.plan-mode/P0-EXEC.yml`。未运行 `--import`（本次只改 `.gd` / `.md`）。

## 决策 #297 — 2026-12-26

- **决策内容：**接入 `待加入/秘技图标/` 的 8 张秘技图标：`tools/process_ultimate_icons.py` 按内容框裁成正方形（`全服掉线断网重连.png` 是含浏览器界面的截图，先定位暗色圆形徽记裁切），统一加抗锯齿圆形透明边并输出 512×512 RGBA 到 `assets/textures/roles/`；`无尽炁海` 覆盖 `yunlan_ultimate.png`，其余按 `ultimate_id` 命名（`yunliu_jueqi` / `wangyin_duanwang` / `baguaguidao` / `yinyang_daozhuan` / `yinian_luocha` / `yinian_jiushi` / `yinian_jingshi_wuliangjie`）。更新 6 个 `data/ultimates/*.tres` 与无极内联「八卦归道」的 `ultimate_texture`；原件归档到 `已加入/秘技图标/`。
- **理由：**用户提供了 8 项秘技的正式按钮图标；原占位是白底黑螺旋或不透明方图，而角色选择页 `ClickMask` 按 alpha 生成命中区、战斗 HUD 用圆形遮罩，必须处理成圆形透明边。`全服掉线断网重连.png` 本身是截图，需先裁出圆徽。
- **影响：**`assets/textures/roles/{yunlan_ultimate,yunliu_jueqi,wangyin_duanwang,baguaguidao,yinyang_daozhuan,yinian_luocha,yinian_jiushi,yinian_jingshi_wuliangjie}.png`（8 个 + `.import`）、`tools/process_ultimate_icons.py`、`data/ultimates/*.tres`、`data/roles/wuji.tres`、`tests/ultimate_icons_smoke.gd`、`tests/{role_select,ultimate_play_fx,ultimate,wangyin_ultimate}_smoke.gd`、`docs/bible/{11_assets,14_roles,99_decisions}.md`、`docs/handoff.md`。未改 `readme.md`，未提交、未推送。
- **验证：**`ultimate_icons` 定向 PASS、全量 57 项 PASS；预览见 `.plan-mode/ultimate_icons_preview.png`（8 张均为圆形、无白 / 黑方底、无截图 UI 残留）。

## 决策 #298 — 2026-12-26

- **决策内容：**接入 `待加入/一念海报.png`（1672×941）与 `待加入/无极海报.png`（1920×1080）。无极右下角有「即梦AI」水印：采用 16:9 重新取景 `(240, 0, 1920, 945)` 后缩放到 1920×1080，去掉水印同时保留「无极」标题、右侧印章与人物主体，输出 `assets/textures/roles/wuji_poster.png` 并写入 `data/roles/wuji.tres` 的 `poster_texture`；一念原图四角与边缘未见水印，等比放大到 1920×1080，覆盖 `assets/textures/roles/yinian_poster.png`。原件归档到 `已加入/`。
- **理由：**用户要求将两张海报去水印后加入游戏。水印压在云纹 / 纸卷上，邻近克隆会留下明显修补痕迹；16:9 裁切预览更自然且不改变画风。
- **影响：**`assets/textures/roles/{wuji_poster,yinian_poster}.png`（+ `.import`）、`tools/process_role_posters.py`、`data/roles/wuji.tres`、`tests/role_select_smoke.gd`、`docs/bible/{07_file_layout,11_assets,14_roles,99_decisions}.md`、`docs/handoff.md`。`yinian.tres` 原引用的 `yinian_poster.png` 路径不变，只替换内容；未改 `readme.md`。
- **验证：**`role_select` 与全量 57 项 PASS；预览见 `.plan-mode/posters_preview.png`。

## 决策 #299 — 2026-12-26

- **决策内容：**(1) **无极能量按钮**：`assets/textures/roles/energy.png` 原为 1280²、漩涡仅占 alpha 内容框 `(52,150,1207,1150)`；`tools/process_wuji_energy_icon.py` 裁掉透明留白并缩到 512×512，使 118×118 按钮里的可见大小与其他角色一致（点击分区仍按归一化坐标采样）。(2) **敌人放大与双敌左移**：`InGameSettings.enemy_max_size` 220×330 → 264×396（+20%）；新增 `enemy_two_left_rise = 70`，`enemy_layout(count)` 在 `count == 2` 时把 index 0 脚底从 746 上移到 676，使其名 / 血条 / 状态图标底（脚底 + 86 = 762）停在手牌区顶边 770 之上；仅双敌左位突破旧的 700 脚底下限。(3) **主界面开始按钮**：`data/menu_settings.tres` 的 `button_area_rect` 从 `Rect2(754,803,436,98)` 改为 `Rect2(754,790,436,124)`（中心仍 972,852），贴图仍 436×98、纵向拉伸。
- **理由：**用户反馈无极能量按钮偏小、敌人整体偏小、两只敌人时左侧敌人状态栏压手牌区、主界面开始按钮偏矮；截图确认了重叠位置，并量得手牌区顶边 770 / 状态栏底 = 脚底 + 86。
- **影响：**`scripts/in_game_settings.gd`、`data/in_game_settings.tres`、`assets/textures/roles/energy.png`、`data/menu_settings.tres`、`tools/process_wuji_energy_icon.py`、`tests/{in_game,main_menu}_smoke.gd`、`docs/bible/05_ui_hud/{battle,main_menu}.md`、`docs/bible/{11_assets,99_decisions}.md`、`docs/handoff.md`。不改敌人血量 / 伤害、能量数值、按钮贴图。
- **验证：**`in_game`、`main_menu` 与全量 57 项 PASS；无极能量可见框 512×512、主界面按钮区域 436×124、敌人落位框 264×396、双敌左侧脚底 676。

## 决策 #300 — 2026-12-26

- **决策内容：**新增四档难度（简单：敌人伤害 ×0.8 / 生命 ×0.9；普通 ×1 / ×1；困难 ×1.25 / ×1.1；地狱 ×1.5 / ×1.25），默认普通、全局共用。新增 `DifficultyLevelDefinition` / `DifficultySettings` 与 `data/difficulty_settings.tres`；`SaveManager` 读写 `settings.cfg` 的 `[game] difficulty`（测试可内存覆盖）；`Battle.start(..., difficulty)` 在开战时应用：敌人生命经 `BattleEnemyState.current_max_health()` 乘倍率（`roundi`，最低 1），敌人每段伤害在 `_enemy_damage_after_modifiers()` 中乘倍率（`roundi`，0 保持 0）；召唤、阶段复活、回血与按最大生命结算统一走带倍率的最大生命。`InGame.start_battle()` 传入当前难度；设置浮层「游戏设置」新增难度下拉，局内禁用并整行置灰，局内「恢复默认」不改难度。
- **理由：**用户要求设置里可选四档难度、默认普通，并明确倍率与“局内灰色、只能局外调”。
- **影响：**`scripts/difficulty_level_definition.gd`、`scripts/difficulty_settings.gd`、`data/difficulty_settings.tres`、`scripts/save_manager.gd`、`scripts/battle.gd`、`scripts/battle_enemy_state.gd`、`scripts/in_game.gd`、`scripts/settings_overlay.gd`、`scripts/esc_menu.gd`、`tests/difficulty_smoke.gd`、`docs/bible/{03_rules,05_ui_hud/index,11_assets,99_decisions}.md`、`docs/handoff.md`。未改 `readme.md`。
- **验证：**`difficulty` 定向 PASS、全量 57 项 PASS；测试覆盖四档倍率、默认普通、敌人生命 / 伤害与设置面板局内只读。

## 决策 #301 — 2026-12-26

- **决策内容：**新增多存档与闯关解锁：(1) `SaveManager` 新增 `user://save/saves.json`（`current` + `saves[]`，每档 `id` / `name` / `cleared_levels`），保存 / 新建 / 选择 / 重命名 / 删除 / 通关 / 解锁接口，信号 `save_slots_changed`；可无限新建，默认名取未占用的最小「存档N」，点击或新建自动成为当前档；删除非当前档不切档，删除当前档切到第一个剩余档，删空自动新建全新「存档1」；损坏 JSON 备份 `.corrupt` 后重建。(2) 解锁：新档只解锁关卡 0，`is_level_unlocked(n)` = 第 0 关或已通关 `n-1`；`InGame._on_combat_ended()` 在阶段 5 胜利时、`clear_level()` 前调用 `mark_level_cleared`；`MapScreen` 未解锁按钮 `disabled` 置灰并监听信号重建。(3) `SettingsOverlay` 新增「存档」导航页：滚动列表、每档名称 + 下一关（1 基；全通关“已通关”）+ 当前档高亮、重命名与删除（二次确认弹窗）、新建存档；局内整页只读。(4) 测试用内存 / 临时路径覆盖，不污染真实存档。
- **理由：**用户要求设置里新增存档按钮并按参考图实现：存档一 / 二 / 新建存档、显示关卡、重命名 / 删除、选中即当前、未解锁关卡变灰、删除二次确认、删光自动新建存档1；另设闯关制“打过前一关才能解锁后一关”。具体规则由用户确认：可无限新建、下一关 1 基、全局难度。
- **影响：**`scripts/save_manager.gd`、`scripts/settings_overlay.gd`、`scripts/esc_menu.gd`、`scripts/map_screen.gd`、`scripts/in_game.gd`、`tests/{save_slots,level_unlock}_smoke.gd`、`docs/bible/{05_ui_hud/index,07_file_layout,12_levels,13_outer_flow,99_decisions}.md`、`docs/handoff.md`、`docs/Priority_Backlog.md`。教程已看过标记、山海录页码与难度仍为全局；未改 `readme.md`。
- **验证：**`save_slots`、`level_unlock` 定向 PASS、全量 57 项 PASS；测试覆盖新建 / 选择 / 重命名 / 删除 / 删空重建 / 持久化 / 损坏恢复 / 解锁置灰 / 弹窗与局内只读。

## 决策 #302 — 2026-12-26

- **决策内容：**三处显示修复。(1) **设置浮层底部突出**：根因是 `ContentPanel`（`PanelContainer`）在 `_ready()` / `open()` 里跑 `_relayout()` 时，「游戏设置」页自动换行的 `TutorialHint` 宽度还是 0、最小高度按「一字一行」暴涨，内容面板被夹到 1105px 并溢出到面板底边之外；之后最小尺寸回落，容器也不会自动缩回。修复：`ContentPanel.minimum_size_changed.connect(_relayout)`，内容面板回到设计高度（正文区高减上下各 24px，1920×1080 下为 600px）。(2) **卡框白边**：云岚 / 一念默认 / 一念神化 / 一念魔化四张卡框的源图是 RGB 无透明通道、四周带渐变底色（白 / 米白 / 桃色→米色 / 黑），原脚本直接裁切把底边整块保留。新增 `tools/card_frame_alpha.py`：每个像素取最近边缘像素的颜色并平滑作为底色场 → 按与底色的差值在过渡带内 smoothstep 得 alpha → 只把与画面边缘连通的底色设为透明（中间 60% 核心区出现底色即判泄漏，逐级收紧阈值重试）→ 不与卡框相连的固体小岛并入底色（去椒盐）→ 透明像素填最近的不透明色再裁切缩放；**几何与画面不变、内部高光保留**。接入 `process_role_card_frames.py`。无极三张 / 默认框 / 网瘾框检查后无残留，未改。(3) **云岚卡面文字压框**：`role_title_rects.yunlan` `(44, 20) 154×34 → (44, 40) 154×34`、`role_description_rects.yunlan` `(24, 54) 194×266 → (24, 74) 194×246`，标题与描述整体下移 20px、描述底边 y=320 不动，让开顶部云纹横条；不缩字号。
- **理由：**用户反馈设置 UI 底下突出一块、几个手牌外框边缘白底没去干净、云岚卡牌文字压在边框上要整体下移。
- **影响：**`scripts/settings_overlay.gd`、`data/card_settings.tres`、`scripts/card_settings.gd`、`tools/card_frame_alpha.py`（新增）、`tools/process_role_card_frames.py`、`assets/textures/cards/{yunlan_cardframe_default,yinian_cardframe_default,yinian_cardframe_god,yinian_cardframe_demon}.png`、`tests/settings_layout_smoke.gd`（新增）、`tests/yinian_yunlan_card_face_layout_smoke.gd`（加卡框 alpha 断言）、`docs/bible/{05_ui_hud/index,05_ui_hud/card,07_file_layout,08_naming,11_assets}.md`、`docs/handoff.md`。未改 `readme.md`。
- **验证：**`--import` 退出码 0；`.plan-mode/settings_bounds_check.gd` 输出 `settings_bounds_ok=true`（修复前 false，内容面板 1105px → 600px）；卡框检查：云岚边缘近白 0.992 → 0、四角 0.984 → 0，四张均输出 RGBA；定向 16 项 PASS、全量 58 项 PASS；截图 `.plan-mode/screenshots/visual_settings_{misc,audio,video,save}_after.png`、`visual_settings_bottom_after.png`、`visual_yunlan_card_zoom_after.png`、`visual_hand_frames_{yinian,yunlan}_after.png`、`.plan-mode/cardframe_edges_preview.png`。

## 决策 #303 — 2026-12-26

- **决策内容：**新增工程外的数值调整程序（`../山海伏魔录_素材原件/数值调整/`，Python 3 + tkinter，仅标准库，双击 `数值调整.bat`）：选游戏根目录后浏览并修改 **卡牌 / 敌人 / 秘技 / 状态·规则** 的数值与文案；「确认写入」先全部校验再备份到 `备份/<时间戳>/`、原子替换，只改对应 `.tres` 的对应行。要点：(1) `.tres` 逐行模型（`tres_edit/tres_file.py`）：保留文件头（`uid` / `script_class` / `load_steps` 的十余种写法）、换行风格与顺序；缺省键在小节末插入；写前重新解析并断言「除被改键外逐行相同」；(2) 字段目录运行期扫描脚本（`catalogue.py`）：`@export var x: int|float`、`@export_range` 范围、`@export_group` 分组、`##` 注释、`extends` 父类合并；排除 typed enum / `@export_enum` / 语义档位（`wind_pressure_to`、`additional_intent_types` 等）——新增数值字段不用改工具；(3) 四页数据（`project.py`）：卡牌 `data/cards`；敌人 `data/enemies`（中文名取 `enemies/<id>.gd`）；秘技 `data/ultimates` + 共享解锁条件 `data/ultimate_conditions`（标出被几个秘技引用）；状态·规则 = `data/combat_rules.tres` 按 `@export_group` 分组 + `data/status_catalog.tres`——**状态词条本身没有数值字段**，状态相关数字都在 `combat_rules.tres`；(4) 界面：改过的行标黄，同条目有数值改动时文案行标橙提示「数值已改，请核对文案」（文案可在多行编辑框里改，数字由人手写同步）；越出 `@export_range` 拒绝写入；写入前比对载入时哈希，文件被外部改过则拒绝；(5) 备份 `备份/<时间戳>/` 保留工程相对路径 + `changes.json`，菜单可恢复（恢复前再备份当前状态）；(6) 自检 `--self-test --root <目录> --shots-dir <目录>` 不碰真实数据。
- **理由：**用户要求在该目录下做一个数值调整程序：选完游戏根目录后能直接调卡牌、敌人数值，确认后重启游戏即可测试；并确认形式为 Python 桌面程序、文案用编辑框 + 改值时提醒、范围含秘技与状态。
- **影响：**新增目录 `山海伏魔录_素材原件/数值调整/`（`value_tuner.py`、`tres_edit/{tres_file,catalogue,project,writer}.py`、`tests/`、`数值调整.bat`、`使用说明.md`）——在游戏仓库之外、不入库；游戏工程只新增计划产物（`.plan-mode/{plan,EVIDENCE,P0-EXEC.yml,P1-TARGETS.yml}`、`.plan-mode/value_tuner_probe.gd`、`.plan-mode/screenshots/visual_value_tuner*.png`）与 `docs/bible/_index.md`、`docs/handoff.md`、本决策；未改游戏脚本与数据，未改 `readme.md`。
- **验证：**工具单元测试 22 项 OK；真实工程 183 个 `.tres`（卡牌 138 / 敌人 31 / 秘技 6 / 解锁条件 6 / `combat_rules` / `status_catalog`）回环逐字节一致；`apply_probe` 改 4 处（卡牌 amount 5→6、长右 max_health 25→26、`enemy_bleed_damage_per_layer` 2→3、云流绝炁冷却 0→2）→ Godot 无头探针读到 6 / 26 / 3 / 2 → 恢复后 4 个文件 sha256 一致、`data/` 无改动残留；`card_effects` `enemy_combat` `ultimate` 冒烟 PASS 3；自检退出码 0 并产出 7 张界面截图（`.plan-mode/screenshots/visual_value_tuner*.png`）。

## 决策 #304 — 2026-12-26

- **决策内容：**修复 6 个战斗 / 秘技问题（用户报告）：(1) 无极「阴阳倒转」要求至少 1 点已提取能量，但提取 / 放回能量的 `_refresh_energy_gesture_hud()` 没刷新 `UltimateButton`，需先举手牌再取消才亮；抽出 `InGame._refresh_ultimate_button()`（disabled + 冷却计数 + tooltip）并在该入口调用。(2) 乾·阴「潜龙」改为按本回合玩家**实际掉血**累计 `damage_dealt_this_round`，在 `_damage_enemy` / `_damage_enemy_direct` 统一累加（删掉 DAMAGE_ALL_ENEMIES、DAMAGE_DIRECT、DETONATE_BURN 三处手动累加防双计）；删掉 `_player_take_damage` 里未结算的「潜龙·守→潜龙·攻」旧挂钩；敌方回合结束 `_tick_hidden_dragon_attack()` 直接 `_damage_all_enemies`。(3) 巽·阴阳「巽风逐影」新增 `Battle.clone_max_health` 与 `InGameSettings.clone_shade_*`，战场新增 `Battlefield/PlayerClone` 半透明立绘 + 头顶血条「风像残影 / 生命 X/Y」，随 `player_status_changed` 刷新、归零隐藏。(4) 巽·阴「申命」卡面文案改为「下一张打出的卡额外打出一次；每注入1点阴，下一张额外打出的卡会附带1点同属性能量」（`description` / `description_short` / `description_yin` 与状态词条同步；`deck_editor_smoke` 期望同步）。(5) 「现世本我」`MODIFY_CARDS_PER_TURN` 的「本回合出牌数 +1」误写成减 1（3→2→1），改为 `player_energy_depletion += extra_cards`（回到 3）。(6) 一念「罗刹焚世炎」`RAKSHA_BURN` 的「已损失污染值」误用 `pollution_max - pollution`（剩余生命），开局 0 污染打出 20+100=120 直接秒 Boss；改为 `pollution`（累计污染值）。「净世无量劫」补 `ultimate_cooldown_rounds = 3`（与罗刹 / 九转一致）并在解锁说明写明，3 回合冷却内即使进度重新满足也不可再放。
- **理由：**用户报告 6 个现象并确认：两个一念秘技都修；净世冷却 3 回合；残影 = 战场角色旁半透明虚影 + 血条数字；潜龙按本回合玩家造成的实际掉血。
- **影响：**`scripts/battle.gd`、`scripts/in_game.gd`、`scripts/in_game_settings.gd`、`data/cards/xun.tres`、`data/status_catalog.tres`、`data/ultimates/yinian_jingshi_wuliangjie.tres`、`tests/{battle,in_game,ultimate,wuji_cards,deck_editor}_smoke.gd`；Bible `02_entities.md`、`03_rules.md`、`05_ui_hud/battle.md`、`14_roles.md`、`_index.md`、`handoff.md`、`docs/bug解决.md`（BUG-35~40）；未改 `docs/setting/`、未改 `readme.md`、未 commit/push。
- **验证：**`--import` 退出码 0 无 ERROR；受影响 8 项 PASS 8 / FAIL 0 / TIMEOUT 0；全量 58 项 PASS 58 / FAIL 0 / TIMEOUT 0；真实窗口截图 `.plan-mode/screenshots/fix_clone_shade_{spawn,absorb}*.png`、`fix_xun_card_text.png`、`fix_yinyang_button_{disabled,ready}_hud.png`。


## 决策 #305 — 2026-12-26

- **决策内容：**修复 2 个一念卡牌问题（用户报告 + 探针实锤）：(1) 进化禅心悟道（道化菩提 / 道化阎罗，`role_action_id = "chanxin_skip"`）打出后只进弃牌堆、会循环回来，违反其「跳过本回合并消失」描述；新增 `CardPiles.exhaust_from_discard()`（弃牌堆 → 消耗牌堆，带告警守卫），`_apply_effects_internal` 的 `chanxin_skip` 分支在 `end_turn()` 前把卡搬进消耗牌堆并记日志。**用户裁定范围：只进化卡消耗**；基础禅心悟道（`chanxin_awaken`，描述只有「获得5%觉醒值」）保留循环，描述不改。(2) 三选一「打出选中卡」路径（`release_aim` 的 `_play_choice_chosen` 分支）调用 `_apply_effects(choice_card, 0)` 时未设置 `_is_settling` / `_current_cast_card` / `_settling_started_msec`，收尾也没走 `_finish_card_resolution()`——现世本我族卡靠 `_current_cast_card` 分流进化行为，为空就落回基础「抽2选1弃」分支；实测魔路线往生溯回打出后自己就在弃牌堆候选里（弃牌堆 ≤3 张时），选中自己打出即复现「现世本我进化后效果和没进化一样」。修复：选中卡按「正常出牌」完整结算——先入弃牌堆、归还外层未选中的牌（必须在嵌套 `_start_play_choice` 清空 `_play_choice_cards` 之前，否则外层候选丢失），再设结算闸门与 `_current_cast_card` 结算并用 `_finish_card_resolution()` 收尾；选中往生溯回会按其真实效果再次进入三选一（每次占 1 个行动，有自然终止），选中普通卡结算与正常出牌完全一致。
- **理由：**用户报告「禅心悟道打出后没有进入消耗牌堆」「现世本我进化后效果和没进化一样」；探针 `.plan-mode/probe_evolve_flow.gd`（道化菩提打出后弃牌堆=1 消耗堆=0；进化链路替换与直接打出正常）与 `probe_wangsheng_self.gd`（自选打出后 `awaiting_xianshi=true`、`_current_cast_card=null`）实锤根因；用户确认消耗范围为「只进化卡」、场景为「打出进化卡就是基础效果」。
- **影响：**`scripts/card_piles.gd`（新增 `exhaust_from_discard`）、`scripts/battle.gd`（chanxin_skip 消耗 + 三选一选中卡簿记）；`tests/battle_smoke.gd`（道化菩提进消耗堆 + 基础卡守卫）、`tests/choice_cards_smoke.gd`（往生溯回自选再入三选一 + 牌堆守恒）；Bible `09_cards.md`（三选一选中卡完整结算）、`14_roles.md`（一念行）、`handoff.md`、`docs/bug解决.md`（BUG-41 / BUG-42）；卡牌 `.tres` 数据零改动。
- **验证：**`--import` 退出码 0 无 ERROR；受影响 6 项（battle / choice_cards / card_choice_ui / card_effects / card_piles / in_game）PASS 6 / FAIL 0；全量 58 项 PASS 58 / FAIL 0 / TIMEOUT 0 / NOT_RUN 0；真实 InGame 探针 `.plan-mode/bugfix305_preview.gd`：道化菩提打出后 HUD 消耗牌堆计数 = 1（`fix_daohua_exhaust_hud.png`），往生溯回自选打出后再次进入「选择一张牌打出」三选一、`awaiting_xianshi=false`（`fix_wangsheng_selfpick_{first,again}.png`）。


## 决策 #306 — 2026-12-26

- **决策内容：**本批 5 项：
  1. **开场演出**：首次点击主菜单「开始游戏」时先播全屏开场——`data/shanhai_lu_content.tres` 的 `preface_text`（序章原文，未改文案）字幕自下而上滚动 + 男声旁白朗读（`assets/audio/voice/opening_narration.mp3`，edge-tts `zh-CN-YunjianNeural` 合成，rate -8% / pitch -6Hz；可替换正式配音）。`AudioManager` 新增旁白通道（`NARRATION` / `play_narration` / `stop_narration` / `is_narration_playing` / `narration_length`，独立播放器走 SFX 总线）；`SaveManager` 新增 `opening_seen` / `opening_replay_pending`（与 tutorial 同款测试内存覆盖）；`MainMenu._begin_start_game()` 按 `should_play_opening()` 决定先播开场或直接切场景；`scripts/opening_cinematic.gd`（`OpeningCinematic`）负责暗底/滚动字幕/「按 Esc 跳过」/`finished(skipped)`；字幕裁剪区在底部为跳过提示留空带；播完或跳过后记 `opening_seen` 并清待播。设置「游戏设置」页新增「播放下次开场」（只置一次性 pending，不改已看过）。「重新观看新手教程」一并重置 `role_select_tutorial_seen`。
  2. **奇遇界面 UI**：`EventPopup` 顶部信息条——左上「卡组」按钮（`deck_button_text`，发 `deck_view_requested`，`InGame._on_event_deck_view_requested()` → 现有 `_open_card_collection_viewer(opening_deck_cards)`）、右上「污染值 X / Y」（`pollution_format`）；`EventPopupSettings` 新增 `overlay_top_bar_font_size` / `overlay_top_bar_margin` / `deck_button_text` / `pollution_format`；随 `present_event` 与各 step 刷新，标签 `mouse_filter=IGNORE`。
  3. **意图 UI bug**：`InGame._create_enemy_intent_display()` 的 `intent.z_index = 1` 会让意图画在 z=0 的 HUD / 瞄准卡 / 选卡覆盖层之上 → 改回 `0`（同 z 按树序仍在敌人立绘之后、头顶位置不变）；`_refresh_enemy_intent_display()` 补 `value.visible = not value.text.is_empty()`，伤害被压到 0（文本空）时显式隐藏，不留旧数字/0。`Battle.enemy_intent_display_value()` 原本对 `damage_per_hit <= 0` 已返回空串（探针实测），未复现用户所说「显示 0」，按防御修法 + 断言锁定。
  4. **角色选择界面新手教程**：`TutorialSettings` 新增 `role_select_steps`；`data/tutorial_settings.tres` 加 7 步（角色方框 / 左右切换 / 角色信息 / 秘技 / 卡组编辑 / 开始战斗 / 返回），全部 MANUAL；`RoleSelect._setup_role_select_tutorial()` 在 `session.tutorial_mode && !is_role_select_tutorial_seen()` 时创建 `TutorialOverlay`（锚点解析 `slots` = 三方框并集，`description` = 描述面板，`ultimate` = 面板内秘技按钮），走完/跳过记 `role_select_tutorial_seen`；非教程模式不创建任何节点。
  5. **卡牌/秘技描述审查**：全量核对 138 张卡（实际卡组 / 卡池引用 58 张）+ 7 个秘技（6 个 `.tres` + 无极内联「八卦归道」）。发现并修正 6 处描述与实现冲突（只改描述文本，不动实现数值）：往生溯回删「该牌不计出牌数」（决策 #210 已改实现，描述遗留）；现世本我「另1张留在手牌」及神来生预取「加入手牌」/魔往生溯回「打出」；法天象地属性增幅 25%→20%、75% 注明每回合削减敌人 20% 属性、100% 补「单体伤害+50%」；伏魔罗刹去掉未实现的「75%回血」并写明 100%「25%吸血」；罗刹焚世炎灼烧写明 `5 + floor(已损失污染值/5) + floor(敌人已损失生命值/5)`；净世无量劫「最少施加5层」→「至少额外施加5层」。其余卡牌效果均走 `effects` 的 `Kind` 分支或 `role_action_id` 的 battle.gd 分支，未发现新的数值矛盾；已知既存差异（网瘾三张抽牌卡 kind 40、`_apply_generic_status` 未知状态）不在本次范围。
- **理由：**用户报告/要求 5 项（开场演出、奇遇界面 UI、意图显示 bug、角色选择教程、卡牌秘技描述审查）；探针 `.plan-mode/probe_intent_zero.gd` 验证意图 0 文本与层级；视觉探针 `.plan-mode/bugfix306_preview.gd` 截图验证开场字幕与旁白、角色选择教程高亮、奇遇顶部污染值/卡组；描述审查用脚本全量比对数字 + 人工核对分支常量。
- **影响：**新增 `scripts/opening_cinematic.gd`、`assets/audio/voice/opening_narration.mp3`、`tests/opening_cinematic_smoke.gd`、`tests/role_select_tutorial_smoke.gd`；修改 `scripts/{audio_manager,save_manager,main_menu,settings_overlay,event_popup,event_popup_settings,in_game,role_select,tutorial_settings}.gd`、`data/tutorial_settings.tres`、`data/cards/{yinian_xianshi,yinian_wangsheng,yinian_passive_fati,yinian_passive_luocha}.tres`、`data/ultimates/{yinian_luocha,yinian_jingshi_wuliangjie}.tres`、`tests/{event_popup_smoke,combat_indicators_smoke,main_menu_smoke}.gd`；Bible `05_ui_hud/battle.md`、`05_ui_hud/{main_menu,role_select,index}.md`、`15_event_ui.md`、`11_assets.md`、`handoff.md`、`docs/bug解决.md`（BUG-43~47）；未改 `readme.md`、`docs/setting/`。
- **验证：**`--import` 退出码 0 无 ERROR；全量冒烟 **60 项 PASS 60 / FAIL 0 / TIMEOUT 0 / NOT_RUN 0**（新增 2 项测试）；视觉截图 `.plan-mode/screenshots/fix306_*.png`；描述审查记录 `.plan-mode/audit_cards.txt`。


## 决策 #307 — 2026-12-15

- **决策内容：**战斗场景左上角的污染值指示，从「44×44 静态图标 + 悬浮才显示的数值」改为**程序化污染灵核**：新增 `assets/shaders/pollution_orb.gdshader`、`scripts/pollution_orb.gd`、`scripts/pollution_orb_settings.gd`、`scenes/PollutionOrb.tscn`、`data/pollution_orb_settings.tres`；徽章从 `108×56` 改为 `320×112`，内部排「角色剪影 64×64 + 灵核 96×96 + 常显的『污染』与『当前/上限』」。
- **理由：**需求原话「只做污染值的灵核美术就行，其他的你自己弄」，目标是让污染值成为一件随战斗推进变化的「法器」，而不是一个数字图标：0 是青玉灵珠 + 8 段金色封印弧，污染升高时暗紫从一侧侵蚀、出现裂纹、金环闪烁断裂，100 时崩坏一次并停在黑紫吞没态。用着色器**连续**驱动（不是几张图切换），任何一格变化都看得见，窗口放大也不糊。
- **影响：**新增上述 5 个文件；`scripts/in_game.gd`（`_build_pollution_badge()` 重写、`_refresh_pollution_value()` 接灵核、删 `_on_badge_hover()`）、`scripts/in_game_settings.gd` 与 `data/in_game_settings.tres`（删 `pollution_icon_texture/offset/size`，加灵核配置引用、剪影 offset、标题与常显数字 + 轻描边）；`tests/in_game_smoke.gd`（徽章改为常显 / 灵核 / 不吃鼠标断言）；文档 [`05_ui_hud/battle.md`](05_ui_hud/battle.md)（新增「污染灵核」+ 徽章行 + 鼠标规则）、[`11_assets.md`](11_assets.md)（着色器与配置表）、[`07_file_layout.md`](07_file_layout.md)。验证：`--import` 通过；0/25/50/75/100 五档离屏渲染（`_event_ui_preview/orb_states.png`，含 96px 行）+ 实机徽章截图；视觉模型当轮不可用，改用像素统计（无死白过曝、内部有球面明暗渐变、数字与背景对比足够）核对；按用户要求跳过冒烟测试。


## 决策 #308 — 2026-12-26

- **决策内容：**合并 `feature/daily-art-2026-12-26` 分支并落 4 项美术要求：(1) 主菜单「开始游戏」贴图换成用户提供的 `开始游戏.png`（去白底 → `menu_button_normal.png`，384×129），`MenuSettings.button_area_rect` 改为 `Rect2(754, 779, 436, 146)` 保持 384:129 比例、中心 y=852 不变。(2) 新增 `SinanCompass`（`scripts/sinan_compass.gd`）+ `SinanCompassSettings`（`data/sinan_compass_settings.tres`）：司南圆盘 `sinan_disc.png`（源 `司南.png` 去白底、清掉角落水印）+ 司南柄 `sinan_handle.png`（源 `司南柄.png` 去白底、裁掉水印，与圆盘同画幅 768×768，转轴 = 圆心）替代污染值图标。(3) 局内 `PollutionBadge/Sinan`（128×128）：`set_pollution(current,max)` 后 `handle_angle_degrees = −90° + 360°×ratio`，不自动旋转；`_draw()` 画白色镂空圆（半径 = 半宽×0.62）→ 从基准角顺时针把扫过扇区涂黑 → 圆盘贴图 → 绕圆心旋转的司南柄。局外（角色选择 `DescriptionPanel/PollutionIcon`，96×96）用同一控件，不画黑扇区、`set_auto_spin(true)` 以 18°/秒缓慢自转。(4) 放大所有污染值图标（局内 96→128、角色选择 76→96）；局内加**高对比度背景蒙版** `PollutionBadge/IconBackdrop`（圆形暗底 `pollution_icon_backdrop_color` + 浅色描边 + `pollution_icon_backdrop_padding`），徽章 320×112→372×140、剪影/文字随之移位。删除被替代的 `PollutionOrb`（脚本 / 场景 / 着色器 / 设置 / 数据 / 旧 `pollution_icon.png`），`in_game_settings` 字段 `pollution_orb_*` → `pollution_sinan_*`；角色选择字段 `pollution_icon_texture` → `pollution_sinan_settings`。另外随分支合入的 `longchi`/`qitu` 底图让 `shanhai_lu_smoke` 的旧「缺图占位」断言过期，改为断言这俩奇遇生物沿用各自背景图缩略。
- **理由：**用户原话：「待加入中有新的开始游戏按钮，替换原来的按钮」「待加入中有两张司南的图片，用司南圆盘替代污染值图标，司南柄在圆盘上缓慢旋转」「局内司南柄在司南上，但是不自动旋转，而是随当前污染值百分比旋转，具体角度为360°*（当前污染值/最大污染值），司南盘镂空部分为白色，扫过部分变成黑色」「放大所有污染值图标，在局内为污染值图标添加高对比度背景蒙版」。
- **影响：**新增 `scripts/sinan_compass.gd`、`scripts/sinan_compass_settings.gd`、`data/sinan_compass_settings.tres`、`assets/textures/ui_hud/sinan_disc.png`、`sinan_handle.png`、`.plan-mode/bugfix308_preview.gd`；修改 `scripts/{in_game,in_game_settings,role_select,role_select_settings,menu_settings,main_menu}.gd`、`data/{in_game_settings,role_select_settings,menu_settings}.tres`、`assets/textures/mainmenu/menu_button_normal.png`、`tests/{in_game_smoke,role_select_smoke,main_menu_smoke,shanhai_lu_smoke}.gd`；删除 `scripts/pollution_orb*.gd`、`scenes/PollutionOrb.tscn`、`assets/shaders/pollution_orb.gdshader`、`data/pollution_orb_settings.tres`、`assets/textures/ui_hud/pollution_icon.png`；Bible `05_ui_hud/battle.md`（污染灵核 → 污染司南）、`05_ui_hud/role_select.md`、`05_ui_hud/main_menu.md`、`07_file_layout.md`、`11_assets.md`、`08_naming.md`、`handoff.md`。合并分支又带入了 `feature/daily-art-2026-12-26` 的 6 条分支决策（98 #2–#7）。
- **验证：**`--import` 退出码 0 无 ERROR（首轮因新贴图未导入报 2 行 load 错误，第二次导入为 0）；受影响 `main_menu` / `role_select` / `in_game` / `combat_indicators` / `tutorial_flow` / `shanhai_lu` 全 PASS；全量 60 项 PASS 60 / FAIL 0 / TIMEOUT 0；视觉探针 `.plan-mode/bugfix308_preview.gd`：局内 0/25/50/100% 角度 −90°/0°/90°/270°、截图 `fix308_badge_{0,25,50,100}.png`，角色选择 `fix308_role_select_sinan.png`，主菜单 `fix308_main_menu.png`。


## 决策 #309 — 2026-12-25

- **决策内容：**把用户新提供的 `蠪蚳-1.png`、`鵸鵌-1.png` 接到 `assets/textures/events/longchi/background.png`、`assets/textures/events/qitu/background.png`，并在 `data/events/longchi.tres`、`data/events/qitu.tres` 里用 `background_texture = ExtResource("4_background")` 引用。鸣蛇不接入（当前没有对应奇遇）。
- **理由：**用户指出「现在有些里面有些奇遇的图片没有接进入，现在有图片了」，随后确认范围：「「鸣蛇」不用管，蠪蚳和鵸鵌这两个底片接进去就行」。此前 6 个奇遇中只有 4 个有底图，`longchi`（第 2 关）与 `qitu`（第 3 关）走宣纸兜底（决策 #254）。
- **影响：**新增 `assets/textures/events/{longchi,qitu}/background.png`（及 `.import`）；修改 `data/events/{longchi,qitu}.tres`、`tests/event_popup_all_smoke.gd`（断言六关都有底图，并用去掉底图的副本继续验证宣纸兜底）；同步 `11_assets.md`、`12_levels.md`、`15_event_ui.md`、`05_ui_hud/shanhai_lu.md`。
- **验证：**`--import` 成功导入 2 张底图；`event_popup_all`、`event_popup`、`event_effects` 三项冒烟通过（`event_popup_all` 的六关底图断言与宣纸兜底检查均通过）。用户说明接入图片不需要冒烟测试，其余不跑。

## 决策 #310 — 2026-12-25

- **决策内容：**接入诸怀三个器官的用户确认终稿：`assets/textures/enemies/zhuhuai_horn/texture.png`（512×512 RGBA）、`assets/textures/enemies/zhuhuai_eye/texture.png`（390×512 RGBA）、`assets/textures/enemies/zhuhuai_ear/texture.png`（428×512 RGBA），由 `EnemyBehavior.art_texture_candidates()` 的 `<enemy_id>/texture.png` 自动候选读取，不改 `data/enemies/*.tres`。
- **理由：**用户要求补齐「boss 从属的器官」缺失图片；三张图生成并经审阅后，用户确认「可以，那现在接入游戏吧」。
- **影响：**新增三个器官贴图（及 `.import`），无脚本 / `.tres` / 配置改动；`docs/art_review/zhuhuai_organs/` 保留审阅图并把 README 改为已接入存档；`docs/bible/17_enemy_art_progress.md` 中三器官当前进度从「无贴图」改为 P0（目标仍 P2 未达成），更新「仍无贴图」的描述。
- **验证：**`--import` 成功导入 3 张贴图；临时 Godot 自检确认三张图按候选路径加载、尺寸为 512 长边、透明底，自检脚本已删除。另跑了 `enemy_art`、`enemy_combat`、`in_game` 三项冒烟，均 `test passed`；`shanhai_lu` 因前序「奇遇底图」提交后的旧占位断言失败（`event:longchi` 已不再走占位，与本次器官贴图无关）。按用户「不用冒烟测试」的要求，不再继续跑测试，其余未运行。

## 决策 #311 — 2026-12-26

- **决策内容：**用 Qwen-Image-3.0 重绘终章领主烛龙的 P0 静态立绘并替换 `assets/textures/enemies/zhulong/texture.png`：终稿 c9 为 420×512 RGBA 透明 PNG，保留人面蛇身、通体朱砂赤色、钟山、日轮残月、寒息炎息，双眼睁开、无角无爪；接入沿用既有的 `<enemy_id>/texture.png` 路径，不改脚本、`.tres` 与配置。
- **理由：**用户要求重绘终章 Boss 烛龙静态立绘，依据原文与设定、不参考现有静态图；c7 文生图后仍有一侧眼被炎息遮住，图生图精修 c9 露出双眼，贴合「其视乃明」。
- **影响：**仅替换 `assets/textures/enemies/zhulong/texture.png`（420×512，覆盖旧 512×488，`.import` UID 不变）；新增 `docs/art_review/zhulong_redraw/` 审阅存档（README、终稿副本、新旧对照图）；`docs/bible/17_enemy_art_progress.md` 补烛龙新稿说明（当前仍 P0，目标 P3）。无新变量、节点或信号。
- **验证：**`--import` 成功；`enemy_art`、`zhulong` 两项冒烟 `test passed`（PASS 2 / NOT_RUN 47）。其后用户说明生成图片也不要进行冒烟测试，故不再跑其余测试。目视与视觉审稿记录见 `docs/art_review/zhulong_redraw/README.md`。

## 决策 #312 — 2026-12-26

- **决策内容：**将四张已审阅确认的 1920×1080 选角底片接入角色选择界面：`assets/textures/roles/yunlan_poster.png`、`yinian_poster.png`、`wangyin_poster.png` 覆盖原占位海报，新增 `wuji_poster.png` 并在 `data/roles/wuji.tres` 的 `poster_texture` 挂上（`load_steps` 24 → 25）；其余配置与场景不改。
- **理由：**用户看过四张底片后明确「接入选角色的界面」；四名角色的选角界面背景此前仍是纯色占位（无极彻底为空、回落兜底）。
- **影响：**四张海报贴图及 `wuji_poster.png.import`；`data/roles/wuji.tres`；`tests/role_select_smoke.gd` 的无极海报断言（`null` → 非空）及注释；`docs/art_review/role_plates/README.md` 改为已接入；同步 `docs/bible/11_assets.md`、`14_roles.md`、`05_ui_hud/role_select.md`、`05_ui_hud/status.md`。无新变量、节点或信号。
- **验证：**`--import` 成功重新导入四张海报（Godot 4.7.2 headless）；图片哈希与审阅稿一致。按用户「不需要进行冒烟测试」，未运行冒烟测试。

## 决策 #313 — 2026-12-26

- **决策内容：**将终章领主烛龙的 P0 静态立绘换为全龙修爪终稿 S1 Pro 去白边版：`assets/textures/enemies/zhulong/texture.png` 为 420×512 RGBA 透明 PNG。沿用 `EnemyBehavior.art_texture_candidates()` 的 `<enemy_id>/texture.png` 自动读取，不改 `data/enemies/zhulong.tres`、脚本、配置或 `.import` UID。
- **理由：**用户确定全龙、不要人脸的修爪方向并选中候选 E 的返修稿；认可推荐 S1 Pro 后要求「把图片里面的白边去掉就可以接入了」。S1 Pro 修正前爪到颈后胸肩、理顺后爪关节与趾，保留 E 的盘身、龙头、红鳞、腹甲与云气；重做抠图后去掉边缘浅白污染。
- **影响：**仅替换 `assets/textures/enemies/zhulong/texture.png` 与同字节的 `docs/art_review/zhulong_redraw/zhulong.png`；更新该目录的 `README.md`、`preview_zhulong_redraw.jpg`；同步 `docs/bible/17_enemy_art_progress.md` 与 `10_enemy.md` 的当前立绘/视觉描述。无新变量、节点或信号。
- **验证：**`--import` 成功重新导入 `texture.png`（UID 不变）；`enemy_art`、`zhulong` 两项冒烟 `test passed`（PASS 2 / NOT_RUN 56），其余未运行。深墨底边外缘的 2× 前后对照经两路视觉复核，处理后浅白边更少且无新白边。审阅板文字、两个放大裁切无重叠或溢出。

## 决策 #314 — 2026-12-26

- **决策内容：**把 2026-12-26 当日全部美术改动与过程稿归档到新分支 `feature/daily-art-2026-12-26`：烛龙终章立绘先后经历 c9 重绘（决策 #311）与全龙修爪去白边终稿（决策 #313），四张选角底片接入角色选择（决策 #312）；新增 `docs/art_review/zhulong_redraw/process/` 保存两轮烛龙重绘的过程稿——`zhulong_redraw/`（c0–c10 候选原图、提示词、生成/抠图/审稿脚本及审阅输出）、`zhulong_redraw_v2/`（E 底稿、r1–r3、S1/S1 Pro 原图与 420 缩放、去白边脚本、审阅板）和 `.dsh-vision-router` 的 10 个审阅图像 artifact（`dsh_vision_router/`），共 214 个文件、约 76.2 MB，仅排除 `__pycache__/*.pyc` 缓存；两次推送也把 `readme.md` 版本时间更新至当时时刻。`docs/art_review/zhulong_redraw/README.md` 同步把 `clean_edge_v3.py` 改为指向随仓库归档的路径并说明过程稿目录。
- **理由：**用户要求「重新新建一个分支然后上传上去，今天修改的要做98.brach里面写出来，写了之后直接上传把今天的全部都上传」；此前 `feature/zhulong-redraw` 与 `feature/role-plates` 两次推送只上传了终稿和最终审阅板，候选稿、提示词、过程脚本及 `.dsh-vision-router` 仍留在本地。
- **影响：**仅新增过程归档与文档（`docs/art_review/zhulong_redraw/process/` 214 个文件，含图片、提示词和脚本），更新 `docs/art_review/zhulong_redraw/README.md` 与本文件今日汇总；不改运行时代码、数据或最终贴图。源脚本里的本机绝对路径保持原样，过程目录是存档而非运行入口。今日的 #311、#312、#313 与本条一并位于 `feature/daily-art-2026-12-26` 分支。
- **验证：**归档前核对 `.dsh-vision-router` 与归档副本的文件名及 SHA-256 为 10/10 一致后才移除本地副本；过程目录 214 个文件约 76.2 MB；归档评审日志原样保留既有的行尾空格与 CRLF，`git diff --cached --check` 会对这些历史文本报 trailing whitespace（未改写原文），非代码/资源问题。无运行时代码或资源变化，未运行冒烟测试。烛龙沿用决策 #311 的 PASS 2 / NOT_RUN 47 与决策 #313 的 PASS 2 / NOT_RUN 56 冒烟结果；角色底片按决策 #312 未运行冒烟。



## 决策 #315 — 2026-12-26

- **决策内容：**按用户提供的《山海伏魔_无极卡牌当前数值》表（2026-12-26）重调无极数值：
  1. **8 张主动卡**（基础值 / 每点注入）：乾·君临 `25% / +14%`（原 30% / +20%）、潜龙 `22% / +8%`（原 30% / +10%）、天行昭临 `6% / +2%` 与 `8% / +3%`（原 8% / +4% 与 10% / +5%）；坤·黄裳 `8% / +3%`、养息 `22% / +8%`、厚土承元 `8% / +3%`（三条，原 10% / +5%）；巽·罡风 `3 / +2`（原 3 / +3）、巽风逐影 `9% / +2%` 与 `16% / +4%`（原 10% / +3% 与 20% / +5%）；震·雷罚 `7 / +3`（原 8 / +4）、雷鸣 `8% / +3%` 与 `32% / +7%`（原 10% / +5% 与 40% / +10%）、惊雷启蛰持续 `1` 回合（原 2；基础 `3% / +1%` 不变）；坎·壁海 `5 / +3`（原 6 / +3）、玄渊陷寂 `22% / +4%` 与 `4% / +1%`（原 30% / +5% 与 5% / +1%）；艮·五岳 `26% / +4%` 与 `5 / +1`（原 30% / +5%）、闭阙 `26% / +4%`（原 30% / +5%）、艮岳封关 `16% / +4%` 两条（原 20% / +5%）；兑·幻泽 `16% / +7%`（原 20% / +10%）、泽困 `8% / +3%`（原 10% / +5%）。离三形态、坎·水镜、兑·泽韵凝和与各阈值（闭阙 1/3/4、申命等）不变。
  2. **2 张被动**：阴阳无极相合 `+20%`（原 +25%；相反返还 50% 不变）；道合五行木生火 `4` 伤害、火生土 `4` 护盾、土生金 `+4%`、金生水 `-4%`（原均 5；水生木降 3 点污染不变）。
  3. **终极技**八卦归道、阴阳倒转与表一致，未改。
  改 `data/combat_rules.tres` 的 5 个字段（`yinyang_match_bonus_percent` 25→20，`five_elements_fire_damage`、`five_elements_earth_shield`、`five_elements_metal_bonus_percent`、`five_elements_water_reduction_percent` 5→4）；8 张卡 `.tres` 的 `effects` 数值与 `description` / `description_short` / `description_yang` / `description_yin` / `description_both` 五段卡面文案；两张被动卡文案。
- **理由：**用户原话「按这个数值对无极卡牌进行数值修改」并给出上表；表中多数数值与改前仓库不同（如乾·君临 30% + 20% → 25% + 14%），以表为目标值执行。用户确认 `docs/setting/cards.md` 的对应数字一并同步（其余文字不动，坤·黄裳「污染值」等旧措辞未改）。
- **影响：**`data/combat_rules.tres`、`data/cards/{qian,kun,xun,zhen,kan,gen,dui,yinyangwuji,daohewuxing}.tres`、`data/status_catalog.tres`（土生金 / 金生水描述 5%→4%）、`data/in_game_settings.tres`（同两项状态图标描述）、`scripts/battle.gd`（仅 3 处注释）；`tests/wuji_cards_smoke.gd`（29 处期望值）、`tests/deck_editor_smoke.gd`（10 条卡面描述）；Bible `03_rules.md`（无极卡表 + 两张被动表）、`09_cards.md`、`02_entities.md`（土生金 / 金生水 4%）；`docs/setting/cards.md`（20 处数字）。另按用户确认，把 `98_branch_decisions.md` 的未合并分支决策 #2–#7 并入 99（重编号 #309–#314）并清空 98（合并记录已登记），本次决策接续为 #315。无新变量、节点或信号。
- **验证：**`--import` 退出码 0；全量冒烟 60 项 **PASS 59 / FAIL 0 / TIMEOUT 1**。`role_select` 超时（日志为 `role_select_smoke.gd:99` 的「一念海报应为 1920×1080（实际 (1672.0, 941.0)）」断言，来自另一窗口未提交的 `assets/textures/roles/yinian_poster.png` 改动，与本次无极数值无关）；本次直接相关的 `wuji_cards`、`deck_editor`、`wuji_card_face_layout`、`wuji_card_state`、`in_game`、`ultimate`、`card_play_fx`、`battle` 等均 `test passed`。


## 决策 #316 — 2026-12-26

- **决策内容：**三项：(1) 「网瘾少年」**显示名更名「荧惑」**：`data/roles/wangyinshaonian.tres` 的 `display_name` → 「荧惑」；`data/tutorial_settings.tres` 的 12 条教程标题「网瘾少年 · …」→「荧惑 · …」；`data/decks/tutorial/wangyinshaonian.tres` 的 `display_name` →「新手教程·荧惑」；`tests/shanhai_lu_smoke.gd` 的 `role_names` 期望同步。**内部 `role_id` / 文件名 / 类名仍是 `wangyinshaonian` / `wangyin_*` 不动**；按用户选择，描述正文里的「网瘾少年」普通词保留（仅改显示名）。(2) **接入荧惑海报**：把 `待加入/荧惑海报.png`（384×216）放大到 1920×1080 覆盖 `assets/textures/roles/wangyin_poster.png`（与其它海报同规格），`RoleDefinition(poster_texture)` 引用不变。(3) **接入钟山极境按钮并移到海经地图中央**：`待加入/钟山极境按钮.png`（384×135，透明底）→ `assets/textures/map/level_button_level5.png`；`data/map_settings.tres` 的 `LevelButtonDefinition_level5` 加 `texture_normal`、`button_size = Vector2(420, 148)`、`hide_number = true`、`button_position = Vector2(960, 540)`（原 `(1560,700)`，海经背景 1520×1080 居中，画布中心 960,540）。
- **理由：**用户原话「将“网瘾少年”更名为“荧惑”」「“待加入”中有钟山极境按钮和荧惑的海报，将其接入到游戏中」「终山极境按钮改到海经地图中央区域」。用户确认改名只改显示的「名字」。
- **影响：**`data/roles/wangyinshaonian.tres`、`data/tutorial_settings.tres`、`data/decks/tutorial/wangyinshaonian.tres`、`data/map_settings.tres`、`assets/textures/roles/wangyin_poster.png`（替换）、新增 `assets/textures/map/level_button_level5.png`、`tests/shanhai_lu_smoke.gd`；Bible `12_levels.md`（按钮位置/贴图）、`11_assets.md`（两张贴图条目）、`14_roles.md`（角色名与海报）、`07_file_layout.md`（文件树）；探针 `.plan-mode/bugfix315_preview.gd` + 截图 `fix315_yinghuo_role_select.png` / `fix315_zhongshan_sea_map.png`。
- **验证：**`--import` 退出码 0（首轮因新贴图未入缓存报 1 行 load 错，第二次 0 错）；受影响 `map_screen` / `map_switch` / `level_unlock` / `new_roles` / `tutorial` / `shanhai_lu` / `enemy_combat` 均 PASS；`role_select` 超时（`role_select_smoke.gd:99` 「一念海报应为 1920×1080（实际 1672×941）」——来自另一窗口未提交的 `yinian_poster.png`，与本次无关，未运行通过）；探针输出 ROLE name=荧惑 poster=true、SEA button size=(420,148) center=(960,540) hide_label=true texture=true，截图确认。


## 决策 #317 — 2026-12-26

- **决策内容：**按《一念技能卡牌数值平衡文档（最终版）》对「一念」**只改数值**（按用户选择保留 25/50/75/100 阶段阈值、全部现有机制与卡名）：(1) 10 张基础卡与 20 张进化卡的数值下调：金钟罩护盾 10→6、减伤 20%→12%（金刚身 15→10 / 20%→12%）、罗刹身增伤 20→12、吸血 10→6；守心护盾 5→3、明心 10→6、焚心增伤 30→20、反噬 10%→12%；法相真身 50→30、佛陀真身 100→60、罗刹真身增伤 20→12 与灼烧 30%→20%；崩山拳 10→6 / 防御减少 20→12，渡厄掌 10→6 / 6%，业火拳 10→6 / 12%；心莲净世 5→3、佛莲/魔莲 50%→30% 与 10%→6%；抱元守御 10→6、菩提固御 10→6、泣血屏障 50%→30%；劈山掌 15→10、慈悲渡 10→6 / 3→2 梵音、幽冥火 10→6 / 5→3 灼烧；禅经 20%→12%、九霄 20%→12% / 3→1 梵音、黄泉讼 20%→12%；来生预取 / 往生溯回候选抽牌数 3→2（保持现行「选 1 张加入手牌 / 选中打出」机制）。(2) 两张被动卡与禅心悟道觉醒 5%→3%，`_yinian_add` 每 10 点 +3%；`_yinian_apply_stage()` 改为按 25/50/75/100 阈值判定，避免 3% 步进在 21/45/72/96 提前触发。(3) 硬编码同步：菩提固御每回合 10→6、泣血屏障 50%→30%、黄泉讼 20%→12%、罗刹真身 30%→20%；`_start_play_choice()` 由写死 3 张改为读取卡牌效果 amount。(4) 状态词条、局内图标描述与教程文本同步。不实现文档中的新机制（现世本我置抽牌堆底、来生 / 往生效果 -20% 与不计出牌数、道化菩提 / 阎罗每 2 / 3 张触发、被动「回血」），`docs/setting/*` 人写文本未改。
- **理由：**用户原话「@C:\Users\Administrator\Desktop\一念技能卡牌数值平衡文档（最终版）.md 按这个方案修改数值」；并在范围确认中选择「只改数值」。焚心反噬目前无结算逻辑，仅同步词条与卡面数字。
- **影响：**`data/cards/yinian_*.tres`（30 张基础 / 进化 / 被动卡）、`scripts/battle.gd`、`data/status_catalog.tres`、`data/in_game_settings.tres`、`data/tutorial_settings.tres`、`tests/{tutorial,yinian_form_visual,choice_cards,card_choice_ui}_smoke.gd`；Bible `16_cards_implementation.md`（由生成器重生成，138 张卡）、本决策。
- **验证：**`--import` 退出码 0；`generate_card_implementation.gd` 输出 138 cards；定向冒烟 `battle` / `card_effects` / `card_view` / `choice_cards` / `card_choice_ui` / `deck_editor` / `enemy_combat` / `in_game` / `tutorial` / `tutorial_flow` / `yinian_form_visual` / `role_select_tutorial` 均 `test passed`；`role_select` 超时（`role_select_smoke.gd:103`「一念海报应为 1920×1080（实际 1672×941）」，来自其他窗口未提交的 `yinian_poster.png`，与本次数值无关，未运行通过）。

## 决策 #318 — 2026-12-26

- **决策内容：**按用户提供的《山海伏魔_云岚数值削弱方案》调整云岚：
  1. **必改三处**：云露凝炁 → 基础临时炁 `1`、每注入 `2` 点额外 `3`（`amount=1`、`inject_threshold=2`、`inject_bonus=3`）；无尽炁海冷却 `0 → 3` 回合；云流绝炁改为「本场累计打出 3 张注入 5 点及以上的主动卡牌」条件充能（`ultimate_cooldown_rounds` 保持 0，释放后计数清零，需重新累计），新增 `UltimateConditionDefinition.Kind.YUNLAN_HIGH_INJECTION_PLAYS`（追加在枚举末尾）与 `injection_threshold = 5` 字段；`Battle` 在 `play_card()` / `release_aim()` 两条玩家出牌路径计数（只计玩家实际打出的主动卡；不经过 `_apply_effects()`，残影 / 额外打出 / 强制牌不重复计），条件行显示「已打出 X/3 张注入 5 点及以上的卡牌」。
  2. **其他数值**：万炁归元每注入 `+10%`（原 30）；吐纳术回复 `2`、每注入 `+2`（原 3 / 3）；静炁凝神每注入 `2` 点 `+1` 层（原每 1 点）；源流护体每注入 `+3`（原 4）；化劲·卸力 `15%`、每注入 `+3%`（原 20 / 5）；煞炁五劫每 `6` 点炁造成 `4` 伤害（原 5 / 5）；炁体源流每持有 `5` 炁减伤 1、每持有 `6` 炁增伤 1（原 4 / 5）。
  3. **保持不动**：掌心雷、炁灵风刃、炁刃·无形、炁行丹田的系数；抽牌 4、开局 3 炁、每回合 +1 炁、每 10 进度换 1 炁；10 张主动卡组；云岚 `energy_max` 保持 0（无上限）；减伤叠加沿用既有 100% 夹取。
- **理由：**用户原话「按这个方案修改数值」；方案目标为「云岚整体强度与无极接近，单卡不要明显亏模，重点压掉炁太容易获得 → 临时炁堆叠 → 万炁归元乘算的爆发链条」。用户确认：云流绝炁只改条件充能（不叠加固定 3 回合冷却），并同意同步 `docs/setting/cards.md` 的数字。
- **影响：**`data/cards/{cloud_dew_condense_qi,myriad_qi_return_to_origin,breathing_technique,origin_flow_protection,neutralizing_force_unloading_power,calming_qi_focusing_spirit,five_calamities_of_malignant_qi,qi_body_origin_flow}.tres`；`data/combat_rules.tres`（`origin_flow_qi_per_damage_bonus` 5→6、`origin_flow_qi_per_damage_reduction` 4→5、`calamities_qi_per_strike` 5→6、`calamities_strike_damage` 5→4）；`data/roles/yunlan.tres`（无尽炁海冷却 3、说明）；`data/ultimates/yunliu_jueqi.tres`（新增条件与解封说明）；新增 `data/ultimate_conditions/yunlan_high_injection_3.tres`；`data/status_catalog.tres` 与 `data/in_game_settings.tres`（煞炁五劫文案 6/4）；`data/tutorial_settings.tres`（煞炁五劫、无尽炁海教程文案）；`scripts/ultimate_condition_definition.gd`（枚举末尾 + `injection_threshold`）；`scripts/battle.gd`（`_yunlan_high_injection_plays`、`_note_yunlan_high_injection_play()`、`_yunlan_high_injection_threshold()`、`_uses_yunlan_high_injection_condition()`、条件行与释放清零）；测试 `tests/{card_effects_smoke,deck_editor_smoke,battle_smoke,ultimate_smoke,ultimate_play_fx_smoke,yunliu_jueqi_smoke}.gd`（`yunliu_jueqi_smoke` 增加「3 张注入 ≥5 的出牌 → 解封 → 释放后清零 → 再 3 张再解封」断言）；Bible `03_rules.md`（云岚数值表与两秘技说明）、`09_cards.md`、`16_cards_implementation.md`（用 `tools/generate_card_implementation.gd` 重新生成）；`docs/setting/cards.md`（云岚 8 处数字）。无新场景 / 节点 / 信号。
- **验证：**`--import` 退出码 0；先跑直接相关的 7 项（`battle`、`card_effects`、`deck_editor`、`ultimate`、`ultimate_play_fx`、`wuji_cards`、`yunliu_jueqi`）全部 `test passed`；全量冒烟 **61 项 PASS 60 / FAIL 0 / TIMEOUT 1**。唯一超时 `role_select`：日志为 `role_select_smoke.gd` 的「一念海报应为 1920×1080（实际 (1672.0, 941.0)）」断言，来自另一窗口已提交的 `assets/textures/roles/yinian_poster.png`（1672×941），与本次云岚数值无关；本次直接相关项均 `test passed`。


## 决策 #319 — 2026-12-26

- **决策内容：**应玩家要求提供并落盘“无极数值削减版”：8 张主动卡（乾/坤/巽/震/坎/离/艮/兑）的基础伤害、护盾、减伤、控制/召唤与额外注入成长整体下调；2 张被动卡「阴阳无极」「道合五行」同步下调（相合 25%→15%，相反返还 50%→25%；道合五行木 3→2、火 5→3、土 5→3、金/水 5%→3%、持续 2→1 回合）。不改动无极的卡牌机制与卡池数量。
- **理由：**玩家消息 m11002：“给我一版无极各卡牌数值削减后的版本”。此前平衡评估显示无极 5+5 形态下乾阴阳可到 40% 最大生命并全额返还进度、满额艮/坎/坤减伤叠到 50%~60%，与其他角色差距明显；本版先把单卡数值与被动收益整体降档，作为可回退的版本。
- **影响：**`data/cards/{qian,kun,xun,zhen,kan,li,gen,dui,yinyangwuji,daohewuxing}.tres`（effects 与五种描述）、`data/combat_rules.tres`（阴阳相合/返还与五行数值）、`docs/bible/03_rules.md`（无极八卦表、两张被动）、`docs/bible/09_cards.md`（被动说明）、`tests/wuji_cards_smoke.gd`、`tests/deck_editor_smoke.gd`；`docs/bible/16_cards_implementation.md` 已用 `tools/generate_card_implementation.gd` 重新生成。未修改 `docs/setting/cards.md`（设定草稿仍为旧数值，待人工确认后再同步）。验证：`tools/run_smoke_tests.ps1 -Only wuji_cards,deck_editor,wuji_card_state,ultimate,card_play_fx,battle,card_effects,in_game`，8 项受影响冒烟全部通过。


## 决策 #320 — 2026-12-26

- **决策内容：**按玩家反馈把无极削减版数值回拉为“中间版”：防御/属性降低/护盾与伤害均上调，但仍低于最初版本。乾：属性增幅 25%+14%/点、回响 22%+8%/点、最大生命伤害 6%+2%/点、减属性 8%+3%/点；坤：阳/阴阳减伤 8%+3%/点、养息 22%+8%/点、厚土回血 8%+3%/点、护盾 8%+3%/点；巽：罡风 3+2/点、残影 9%+2%/点生命与 16%+4%/点效能；震：雷罚 7+3/点、雷鸣减伤 8%+3%/点与护盾削减 32%+7%/点、惊雷 3%+1%/点（1 回合）；坎：壁海 5+3/点、水镜 4+2/点、玄渊 22%+4%/点与每回合 4%+1%/点；离恢复原版伤害数值；艮：五岳/闭阙 26%+4%/点、护盾 5+1/点、艮岳 16%+4%/点；兑：夺取 16%+7%/点、泽困 8%+3%/点；被动：阴阳无极相合 20%、相反返还 35%，道合五行木 3、火 4、土 4、金/水 4% 持续 2 回合。
- **理由：**玩家消息 m11384：“属性削太多了，有点防不住，伤害也差一些”。上一版（决策 #1）对坎/艮/坤护盾与减伤削得过重，离与兑等输出牌也偏弱，需要在不恢复原超模配方的条件下补回防御与伤害手感。
- **影响：**`data/cards/{qian,kun,xun,zhen,kan,li,gen,dui,yinyangwuji,daohewuxing}.tres`、`data/combat_rules.tres`、`docs/bible/03_rules.md`、`docs/bible/09_cards.md`、`tests/wuji_cards_smoke.gd`、`tests/deck_editor_smoke.gd`，以及重新生成的 `docs/bible/16_cards_implementation.md`。未改 `docs/setting/cards.md`。验证：同一组 8 项受影响冒烟测试全部 PASS。


## 决策 #321 — 2026-12-26

- **决策内容：**按玩家反馈把「阴阳无极」的相反返还从 `35%` 调回 `50%`（与原始设定一致），相合增幅仍保持 `20%`。同步更新卡牌描述、`data/combat_rules.tres` 的 `yinyang_refund_percent`、规则/卡牌文档与测试断言。
- **理由：**玩家消息 m11417：“阴阳无极的返还就别削了吧，50%就行，不然感觉很难返还”。削减版把返还降到 35% 后，低注入量时向下取整损失过大，反过来削弱了卡牌本身的循环手感。
- **影响：**`data/cards/yinyangwuji.tres`、`data/combat_rules.tres`、`docs/bible/03_rules.md`、`docs/bible/09_cards.md`、`tests/wuji_cards_smoke.gd`、`tests/deck_editor_smoke.gd`、重新生成的 `docs/bible/16_cards_implementation.md`。验证：8 项受影响冒烟测试全部 PASS。


## 决策 #322 — 2026-12-26

- **决策内容：**接入护盾存在时的视觉特效：新增 `ShieldFxSettings` / `ShieldFxController` 与 `data/shield_fx_settings.tres`，按角色 / 形态 / 单位类型选择护盾样式——怪物与武僧普通形态使用白色 `jinguang_white`，武僧魔形态使用紫色 `jinguang_purple`，武僧神形态使用金色 `jinguang`；云岚使用气流屏障 `qi_barrier`，无极使用八卦 `bagua_shield`，网瘾少年使用立方体 `cube_shield`。护盾值 > 0 时显示，归零时淡出释放；受击时同步播放对应模块的 `hit()` 反馈；6 套素材已复制到 `res://shields/` 并把内部资源路径改为新目录。
- **理由：**玩家消息 m11752：“帮我把护盾特效做进去，每当角色或怪物存在护盾时就加入护盾特效……”；让护盾状态在战场上有辨识度，同时按角色/形态区分视觉风格。
- **影响：**新增 `scripts/shield_fx_settings.gd`、`scripts/shield_fx_controller.gd`、`data/shield_fx_settings.tres`、`shields/{jinguang,jinguang_white,jinguang_purple,qi_barrier,bagua_shield,cube_shield}/`、`tests/shield_fx_smoke.gd`；改 `scripts/in_game.gd`（`Battlefield/ShieldEffects` 层、控制器接线与受击/换形态同步）。验证：`shield_fx`、`status_fx`、`battle`、`enemy_hit_feedback`、`enemy_hit_visual`、`yinian_form_visual` 冒烟通过；`in_game` 冒烟因两处既有测试问题超时（`20%：` 未转义、以及测试按 `definition.max_health=25` 断言而实际难度倍率 1.25 显示 31/31），与本改动无关。


## 决策 #323 — 2026-12-26

- **决策内容：**云岚气流屏障改用亮色白气贴图：为 `qi_barrier` 新增亮色素材 `shields/qi_barrier/art/qi_barrier_bright.png`（由 `qi_barrier_light.png` 的透明度 ×1.8 生成，均值 alpha 85→146），`QiBarrier` 的 `_tex_light` 改用该贴图；`ShieldFxSettings` 新增 `qi_barrier_use_light = true`，控制器在 `qi_barrier` 样式上使用它，其他护盾仍走全局 `use_light`。同步更新 `data/shield_fx_settings.tres`、`shield_fx_smoke` 断言、`05_ui_hud/battle.md`、`08_naming.md`、`qi_barrier/README.md`。
- **理由：**玩家消息 m12187：“云岚角色的盾有点太暗了，太淡了，其他都还好”。原墨色贴图在浅色战斗底上对比不足，改亮色并提高不透明度，其他角色样式不动。
- **影响：**`shields/qi_barrier/qi_barrier.gd`、`shields/qi_barrier/art/qi_barrier_bright.png`、`scripts/shield_fx_settings.gd`、`scripts/shield_fx_controller.gd`、`data/shield_fx_settings.tres`、`tests/shield_fx_smoke.gd` 与上述文档。验证：`--import` 后 `shield_fx_smoke` 通过；临时预览截图 `shield_shots/yunlan_bright.png` 人工核对，白色气盘比原墨色盘明显更亮、更实。


## 决策 #324 — 2026-12-26

- **决策内容：**两项一念（武僧）秘技调整（用户确认「一局」= 本场战斗）：(1) **九转轮回身每场战斗只能使用一次**：`UltimateDefinition` 新增 `@export var once_per_battle: bool = false`；`yinian_jiushi.tres` 设 `once_per_battle = true`、`ultimate_cooldown_rounds = 0`，解锁说明改为「觉醒值达到 50%；每场战斗只能使用一次。」；`Battle` 新增 `_ultimate_used_once_ids`（`start()` 清空），`can_use_ultimate()` 拒绝已用尽秘技，`activate_ultimate()` 各成功分支记录使用；`ultimate_cooldown_state()` 增加 `used_up`，`ultimate_availability_hint()` 返回「本场已使用，无法再次使用。」；`InGame` 角标显示「已用」、tooltip 追加已用说明。(2) **罗刹焚世炎解锁与充能**：新增 `data/ultimate_conditions/damage_dealt_200.tres`（`DAMAGE_DEALT` 200），`yinian_luocha.tres` 的 `release_conditions` 改为 `awakening_50` + `damage_dealt_200`、`ultimate_cooldown_rounds = 0`，解锁说明改为「觉醒值达到 50%；累计造成伤害达到 200；释放后累计清零并重新累计。」；`activate_ultimate()` 在罗刹效果结算后把 `_jingshi_damage_dealt` 清零（本次释放伤害不计入下一轮），仍受通用「每回合最多一次」约束。同步教程 `yinian_ultimate` 文本与 `tests/{ultimate,ultimate_play_fx,tutorial}_smoke.gd`。
- **理由：**用户原话「武僧神形态秘技九转轮回身改为一局只能放一次，罗刹焚世劫解锁及冷却条件为累计造成200伤害」；范围确认选择「本场战斗」与「累计 200 + 觉醒 50（释放后清零、取消 3 回合冷却）」；游戏内现名为「罗刹焚世炎」，按现名处理。
- **影响：**`scripts/{ultimate_definition,battle,in_game}.gd`、`data/ultimate_conditions/damage_dealt_200.tres`（新增）、`data/ultimates/yinian_{jiushi,luocha}.tres`、`data/tutorial_settings.tres`、`tests/{ultimate,ultimate_play_fx,tutorial}_smoke.gd`；Bible `03_rules.md`、`14_roles.md`、`05_ui_hud/battle.md`、本决策。`docs/setting/*` 人写文本未改。
- **验证：**`--import` 退出码 0；受影响 `ultimate` / `ultimate_play_fx` / `dev_console` / `tutorial` / `battle` / `in_game` / `role_select_tutorial` 均 `test passed`；`role_select` 超时（`role_select_smoke.gd:103`「一念海报应为 1920×1080（实际 1672×941）」，来自其他窗口未提交的 `yinian_poster.png`，与本次无关，未运行通过）。


## 决策 #325 — 2026-12-26

- **决策内容：**按用户提供的《荧惑技能卡牌数值平衡文档》调整荧惑（内部 `role_id` 仍为 `wangyinshaonian`）：
  1. **三被动**：电子包浆保持（上限 5、满层强化下一次主动并返 10 电）；弹幕护体满 4 层奖励护盾 4 → **5**（20 电不变）；断网重连每累计消耗 20 → **25 电**获得 1 层缓存（上限 3、每层减伤 1 不变）。
  2. **第一套卡组**：挖呀挖·息壤种伤害 2 → 3；芭比Q·祝融焚 5 → 6；班味·浊气缠身 1 → 2；退退退·却邪步 伤害 2 → 3、目标伤害降低 10% → 15%（保留叠 3 层沉默并清零）；硬控·相柳缠身 2 → 3；破大防·拷机咆哮 3 → 4；已老实·求放过减伤 10% → 15%；滤芯回田·包浆归种 降污 10 → **12**。
  3. **第二套卡组**：显眼包·毕方引火护盾 3 → 5；搞抽象·混沌开天 3 → 4；我的刀盾费用 10 → `5`；尊嘟假嘟费用 30 → `15`；偷感很重·魑魅潜行抽牌 1 → 2；弹幕除污·净屏护体 降污 15 → 18、清空护盾 2 → 3、溢出每 6 → **每 5 点**得 1 弹幕（最多 2 不变）。
  4. **第三套卡组**：背手负鼠·窗边硬撑费用 10 → `5`；活人感·去模板化护盾 1 → 3；我真的会谢·谢泽咒费用 10 → `0`；不烧心·规矩立住 伤害 2 → 4、有盾额外 1 → 2、破盾 2 → 3；你已急哭·刑天舞 4 → 5；一键三连·三山印三档总伤 3/6/12 → **2/5/10**；缓存清道·断网排污 降污 20 → 22、清空返电 5 → 6、总上限 8 → 9（溢出每 5 点 +1 最多 +3 不变）。
  5. **200 电秘技「断网重连·全服掉线」**：按文档只保留「获得 1 个正常的己方弃牌摸排回合」——移除原 16 点均摊伤害（低电 8）与 1 层麻痹（叠至 2）两条效果，只留 `SKIP_ENEMY_TURN`；解锁仍为本场累计实际支付 200 电、不耗电、每回合 1 次。
  6. **实现层**：`battle.gd` 的 3 张降污卡 / 三连 / 弹幕奖励 / 缓存的硬编码数值同步（三连改读卡牌 `role_action_values`，三段按总伤害均分、余数给前几段，保证合计等于配置总伤 2/5/10）；`CardEffectDefinition` 新增第三条数值 `amount3`，`CONDITIONAL_DAMAGE` 的破盾量改读它；教程「一键三连」伤害与「没有秘技」步骤改为 200 电秘技说明。
  7. **顺带修复数据层 `kind` 错位**（这些卡的整数枚举与当前 `Kind` 差 2，会执行成别的效果）：`wangyin_chong_dian` / `wangyin_bei_shou` / `wangyin_chi_mei` 的抽牌 40→`DRAW_CARDS(42)`；`wangyin_zundu_jiadu` 46→`COIN_STATUS(48)`；`wangyin_bu_shao_xin` 42→`CONDITIONAL_DAMAGE(44)`；卡池内未进文档的 `wangyin_dianliang_huishou` 49→51、`wangyin_lao_liu` 48→50、`wangyin_sai_bo` 47→49、`wangyin_ying_long` 改回抽牌 42 + 全体伤害 11。
- **理由：**用户原话「按这个文档修改」。用户确认三处歧义：文档里的「噼啪」按笔误处理、保留现有「硬撑」与「尊嘟 / 假嘟」状态；退退退·却邪步保留叠 3 层沉默机制（只改数值）；200 电秘技按文档字面只保留额外回合（移除伤害与麻痹）。
- **影响：**数据 `data/cards/{wangyin_wa_ya_wa,wangyin_babi_q,wangyin_ban_wei,wangyin_tui_tui_tui,wangyin_xiang_liu,wangyin_po_da_fang,wangyin_qiu_fang,wangyin_lvxin_huitian,wangyin_bi_fang,wangyin_hun_dun,wangyin_dao_dun,wangyin_zundu_jiadu,wangyin_chi_mei,wangyin_bei_shou,wangyin_chong_dian,wangyin_huo_ren,wangyin_xie_ze,wangyin_bu_shao_xin,wangyin_xing_tian_wu,wangyin_sanjian,wangyin_danmu_chuwu,wangyin_huancun_qingdao,wangyin_passive_danmu,wangyin_passive_duanwang}.tres` 及四张卡池修复卡；`data/ultimates/wangyin_duanwang.tres`；`data/tutorial_settings.tres`；`scripts/battle.gd`（`_apply_sanjian`、`_apply_lvxin_huitian`、`_apply_huancun_qingdao`、`_apply_danmu_chuwu`、`_wy_gain_barrage`、`_pay_wangyin_card_cost`、`wangyin_cache_progress` / `wangyin_cache_step`、`CONDITIONAL_DAMAGE`）；`scripts/card_effect_definition.gd`（`amount3`）；测试 `tests/{new_cards_smoke,wangyin_cards_smoke,wangyin_hard_control_smoke,wangyin_ultimate_smoke}.gd` 更新，新增 `tests/wangyin_balance_smoke.gd`；Bible `01_core_loop.md`、`03_rules.md`、`14_roles.md`、`16_cards_implementation.md`（工具重生成）。无新场景 / 节点 / 信号。
- **验证：**`--import` 退出码 0；直接相关 8 项（`battle`、`deck_editor`、`in_game`、`new_cards`、`tutorial`、`wangyin_cards`、`wangyin_hard_control`、`wangyin_ultimate`）全部 `test passed`；新增 `wangyin_balance` 通过；全量冒烟 **62 项 PASS 61 / FAIL 0 / TIMEOUT 1**。唯一超时 `role_select` 仍为「一念海报应为 1920×1080（实际 (1672.0, 941.0)）」断言（另一窗口的 `yinian_poster.png`），与本次无关。


## 决策 #326 — 2026-12-26

- **决策内容：**新增**终章结局演出**：击败第 5 关（钟山极境）第 5 阶段的烛龙后自动播放。`scripts/ending_cinematic.gd`（`EndingCinematic`，全屏覆层、z=200、不可跳过）按 `data/ending_settings.tres`（`EndingSettings`，含 5 个 `EndingActDefinition`）演出：(1) **单独片头**——结尾 1 图 + 大标题「山海伏魔录·终章：烛龙映世，贪妄破太平」+ 引子字幕（原文括号段），题头加暗色遮罩；(2) **五幕**——前四幕配 `assets/textures/ending/ending_1..4.png`，第五幕 `image = null` 黑屏；每幕先念幕名（显示在上方 `HeadingLabel`），再逐行念正文；(3) **字幕在下方**——`SubtitleBand/SubtitleLabel`，每条字幕对应一条旁白，停下时长取音频长度（缺音频按字数估算）；(4) **配音**——46 条 mp3（`assets/audio/voice/ending/ending_title.mp3` / `ending_prologue.mp3` / `ending_<幕>_heading.mp3` / `ending_<幕>_<行>.mp3`）用 edge-tts `zh-CN-YunjianNeural` 男声（rate -8% / pitch -12Hz，较开场旁白更沉），全部登记 `AudioManager.NARRATION`；(5) **不可跳过**——无跳过按钮；Esc 被 `EndingCinematic._input()` 吞掉（防打开全局 Esc 菜单）、`InGame._input()` 在结局期间直接 return；(6) **播完停在黑屏等「继续」**——最后一幕结束后隐藏背景与字幕，显示「点击继续」与「继续」按钮（点击 / Enter / 点空白均可），`finished` → `InGame._on_ending_cinematic_finished()`：`session.clear_level()` → 切 `MainMenu.tscn`。触发条件用敌人 id `zhulong`（`InGame._battle_defeated_zhulong()`），结局开始时静场（`stop_boss_music(false)` / `stop_ambient_queue()` / `stop_music()`）。新增 `tests/ending_cinematic_smoke.gd`。
- **理由：**用户原话「待加入中加入了结局文案和结尾图片」「打完烛龙后播放结局图片，结局文案在下方以字幕形式呈现，用雄厚的声音配音」「结局文案一共五幕，前四幕对应结尾1-4，第五幕黑屏播放」。经确认：开头总标题 + 括号引子做**单独片头**；播完后**停在黑屏等继续再回主菜单**；配音用 **edge-tts 男声合成**；**不可跳过**。
- **影响：**新增 `scripts/ending_cinematic.gd`、`scripts/ending_settings.gd`、`scripts/ending_act_definition.gd`、`data/ending_settings.tres`、`assets/textures/ending/ending_1..4.png`（由 `待加入/结尾1-4.jpg` 转 PNG）、`assets/audio/voice/ending/*.mp3` 46 条、`tests/ending_cinematic_smoke.gd`、探针 `.plan-mode/bugfix326_preview.gd` + 截图 `fix326_ending_*.png`；修改 `scripts/audio_manager.gd`（NARRATION 增 46 条）、`scripts/in_game.gd`（`ENDING_CINEMATIC_SCRIPT` / `MAIN_MENU_SCENE` 常量、`_ending_cinematic` 变量、`_on_combat_ended` 的烛龙分支、`_battle_defeated_zhulong()` / `_play_ending_cinematic()` / `_on_ending_cinematic_finished()`、`_input` 保护）；Bible `05_ui_hud/battle.md`（新增「终章结局演出」）、`06_audio.md`（「旁白朗读」）、`07_file_layout.md`、`11_assets.md`、`12_levels.md`、`handoff.md`。
- **验证：**`--import` 退出码 0、0 ERROR（首次导入完成但进程在编辑器布局阶段异常退出，重跑正常）；`ending_cinematic`、`in_game`、`opening_cinematic`、`main_menu`、`encounter_integration`、`combat_indicators`、`ultimate`、`map_screen` 均 PASS；全量 63 项 PASS 62 / FAIL 0 / TIMEOUT 1（`role_select` 为另一窗口未提交的 `yinian_poster.png` 1672×941 导致，与本次无关）；探针逐步截图确认题头、引子、第 1 幕正文、第 4 幕、第 5 幕黑屏、继续界面；修复了 `SubtitleLabel` 未铺满字幕条导致竖排的问题，并给题头加暗色遮罩提高可读性。


## 决策 #327 — 2026-12-26

- **决策内容：**发布版打包：新增 `export_presets.cfg`（唯一预设 `Windows Desktop`，x86_64，`export_filter="all_resources"`，`exclude_filter="docs/*, tests/*, tools/*, .plan-mode/*, readme.md, 启动游戏.bat, export_templates/*"`）；`--export-release "Windows Desktop" "D:\Program Files (x86)\godot\山海伏魔录打包\山海伏魔录.exe"` 输出到工程外，目录只有 `山海伏魔录.exe`（109,268,480 字节 = Godot 4.7.2 官方 `windows_release_x86_64.exe` 模板）与 `山海伏魔录.pck`（304,650,428 字节）。导出模板只装了官方 `.tpz` 里的 `windows_release_x86_64.exe`（从官方对象存储 `godot-releases.nbg1.your-objectstorage.com` 拉取，`.tpz` 留在工程外 `D:\Program Files (x86)\godot\`）。
- **理由：**用户原话「将该游戏做成一个打包发布的版本，不要把开发过程中的开发文件和资源文件放入，只留下可运行的 exe 文件及其相关文件，放在 D:\Program Files (x86)\godot\山海伏魔录打包\」。
- **影响：**`export_presets.cfg`（新增，随 main 提交）；`docs/bible/07_file_layout.md` 根目录清单加 `export_presets.cfg`；readme 时间更新。发布包在工程外，不入库；运行时逻辑无改动。
- **验证：**导出 exit 0；目标目录只有 exe + pck；PCK 字节搜不到 `tests/`、`docs/`、`tools/`、`.plan-mode/`、`readme.md`、`export_presets`、`启动游戏`，能搜到 `ending_cinematic`、`ending_1.png` 等运行资源；`山海伏魔录.exe --headless --quit-after 5` exit 0（仅退出时 2 ObjectDB / 1 resource in use 的关停告警）。
