# 资源文件目录

本模块是**资源文件清单**：逐项记录工程里每一个资源文件（贴图与配置资源）的用途、画布、颜色来源、被谁引用。
目录**放哪里**的规定见 [`07_file_layout.md`](07_file_layout.md)；界面**怎么用**见 [`05_ui_hud.md`](05_ui_hud.md)。
本文件不复写数值，只回答「有这个资源吗、它是干什么的、动它要动谁」。

## 贴图（`assets/textures/`）

全部为 PNG，由 `data/` 下的配置资源以 `Texture2D` 字段引用，**不在代码里生成**。

贴图**按用途分子目录**，一个界面/系统一个目录。下表「文件」列的路径均相对 `assets/textures/`。

| 子目录 | 放什么 | 当前内容 |
|---|---|---|
| `mainmenu/` | 主界面贴图，以及**与 ESC 菜单共用**的按钮贴图 | `menu_background.png`、`menu_button_normal.png`、`menu_button_hover.png`、`menu_button_pressed.png`、`esc_menu_panel.png`（ESC 菜单面板） |
| `map/` | 地图界面贴图（各张地图的背景、卷轴的**轴体与桌面**、阴阳鱼） | `mountain_map_background.png`、`sea_map_background.png`、`scroll_axle.png`、`scroll_desk.png`、`level_button_normal.png`、`level_button_hover.png`、`level_button_pressed.png`、`dark_fish_normal.png`、`dark_fish_hover.png`、`dark_fish_pressed.png`、`light_fish_normal.png`、`light_fish_hover.png`、`light_fish_pressed.png` |
| `ui_hud/` | **通用 UI 贴图**：按钮、面板底、方框外框，以及**战斗场景 HUD** 的占位按钮 / 圆圈 / 牌堆图标 / **准星** | `back_button_normal/hover/pressed.png`、`prev_button_normal/hover/pressed.png`、`next_button_normal/hover/pressed.png`、`deck_edit_button_normal/hover/pressed.png`、`start_battle_button_normal/hover/pressed.png`、`description_panel.png`、`role_slot_frame.png`、`pollution_icon.png`；战斗 HUD：`hud_square_button_normal/hover/pressed.png`、`hud_circle_normal/hover/pressed.png`、`hud_pile_normal/hover/pressed.png`、`hud_end_turn_normal/hover/pressed.png`、`hand_slot_placeholder.png`、`crosshair_placeholder.png`、`crosshair_snap_placeholder.png` |
| `battle/` | **战斗场景专用贴图**（不含 HUD，HUD 在 `ui_hud/`）：**每个关卡阶段一张地面**，与阶段背景一一对应 | `battle_ground_0_1…battle_ground_6_5.png`，共 7 关 × 5 阶段 = 35 张，全部是同一张（含站立线）；阶段背景仍用 `levels/` |
| `cards/` | **卡牌贴图**，**按角色分子目录**：该角色的**外框**（`card_frame.png`）与**卡插画**（`<card_id>.png`）都放在 `cards/<role_id>/` 下；`cards/` 根目录留给"全体共用"的贴图（现在没有） | `yunlan/card_frame.png`（云岚的外框，**同时兼作共用外框**）、`yunlan/illustration_placeholder.png`（插画占位样例）、`yunlan/hand_thunder.png`（掌心雷的插画） |
| `enemies/` | 敌人贴图，**命名与敌人名一致**最省事 | `enemy_placeholder.png`（**占位剪影**，敌人美术尚未制作，战斗场景临时用它）。敌人**本体**见 [`10_enemy.md`](10_enemy.md)；`texture_path` 留空不影响敌人使用 |
| `levels/` | 关卡内场景贴图：**每个关卡 5 张阶段背景** | `level0_1…level6_5_background.png`，共 7 关 × 5 阶段 = 35 张，全部是同一张纯色底（见下方逐项表与 [`12_levels.md`](12_levels.md)） |
| `roles/` | **角色贴图**：剪影、海报、奥义图案、**能量图标**、局内形象，以及角色还没有美术时的占位；命名以 `role_id` 为前缀 | 云岚：`yunlan_poster.png`（海报）、`yunlan_cut.png`（剪影）、`yunlan_ultimate.png`（奥义图案，角色选择界面 + 战斗场景奥义圆圈）、`yunlan_energy.png`（**能量图标**，战斗场景能量圆圈）、`yunlan_ingame.png`（局内形象）；占位：`ultimate_button.png`（奥义按钮圆形底衬）、`role_poster_placeholder.png`（海报兜底） |

| 文件 | 用途 | 画布 | 颜色来源 | 引用者 / 节点 |
|---|---|---|---|---|
| `mainmenu/menu_background.png` | 主界面背景 | 1920×1080 | 纯色 `#E9E1D2`（宣纸米白，画在图片内） | `MenuSettings.background_texture` → `MainMenu/Background` |
| `mainmenu/menu_button_normal.png` | 按钮普通态 | 400×110 | 纯色 `#2F2B26`（画在图片内） | `MenuSettings.button_texture_normal` → 主界面每个按钮的 `texture_normal`；**ESC 菜单沿用同一张**（`EscMenuSettings.button_texture_normal`） |
| `mainmenu/menu_button_hover.png` | 按钮悬停态 | 400×110 | 纯色 `#423C34`（画在图片内） | `MenuSettings.button_texture_hover` → 同上 |
| `mainmenu/menu_button_pressed.png` | 按钮按下态 | 400×110 | 纯色 `#1C1916`（画在图片内） | `MenuSettings.button_texture_pressed` → 同上 |
| `mainmenu/esc_menu_panel.png` | **ESC 菜单的面板底**（一张贴图，不占满屏幕） | 720×560 | 纯色 `#E9E1D2`（宣纸米白，画在图片内） | `EscMenuSettings.panel_texture` → `EscMenu/Panel` |
| `map/mountain_map_background.png` | 「山经」地图背景 | 1920×1080 | 纯色 `#E9E1D2`（画在图片内） | `MapSettings.background_texture` → `MapScreen/Background` |
| `map/sea_map_background.png` | 「海经」地图背景 | 1920×1080 | 纯色 `#E9E1D2`（画在图片内，与山经背景逐字节相同） | **尚未接入**：多地图结构还没实现，暂无引用者 |
| `map/level_button_normal.png` | 关卡按钮普通态 | 160×160 | 纯色 `#2F2B26`（圆形，画在图片内） | `MapSettings.button_texture_normal` → 每个关卡按钮的 `texture_normal` |
| `map/level_button_hover.png` | 关卡按钮悬停态 | 160×160 | 纯色 `#423C34`（圆形，画在图片内） | `MapSettings.button_texture_hover` → 每个关卡按钮的 `texture_hover` |
| `map/level_button_pressed.png` | 关卡按钮按下态 | 160×160 | 纯色 `#1C1916`（圆形，画在图片内） | `MapSettings.button_texture_pressed` → 每个关卡按钮的 `texture_pressed` |
| `map/scroll_axle.png` | 卷轴的**轴体**（亮色轴杆，含内侧 4px 描边）；左右两条卷轴共用，左侧水平镜像 | 200×1080 | 轴体 `#EFE4B0`、内侧描边 `#000000`（画在图片内） | `MapSettings.scroll_axle_texture` → `MapScreen/RightScroll/Axle`（左为 `LeftScroll/Axle`，`flip_h`） |
| `map/scroll_desk.png` | 卷轴的**桌面**（深色纸面）；左右两条卷轴共用，左侧水平镜像 | 760×1080 | 桌面 `#6E6851`（画在图片内） | `MapSettings.scroll_desk_texture` → `MapScreen/RightScroll/Desk`（左为 `LeftScroll/Desk`，`flip_h`） |
| `ui_hud/back_button_normal/hover/pressed.png` | 角色选择界面：返回按钮三态（左箭头） | 120×80 | 纯色 `#2F2B26` / `#423C34` / `#1C1916`（画在图片内） | `RoleSelectSettings.back_texture_*` → `RoleSelect/BackButton` |
| `ui_hud/prev_button_normal/hover/pressed.png` | 角色选择界面：上一个角色三态（左箭头） | 180×170 | 同上 | `RoleSelectSettings.prev_texture_*` → `RoleSelect/PrevButton` |
| `ui_hud/next_button_normal/hover/pressed.png` | 角色选择界面：下一个角色三态（右箭头） | 180×170 | 同上 | `RoleSelectSettings.next_texture_*` → `RoleSelect/NextButton` |
| `ui_hud/deck_edit_button_normal/hover/pressed.png` | 角色选择界面：卡组编辑三态（圆角矩形） | 180×250 | 同上 | `RoleSelectSettings.deck_edit_texture_*` → `RoleSelect/DeckEditButton` |
| `ui_hud/start_battle_button_normal/hover/pressed.png` | 角色选择界面：开始战斗三态（圆角矩形，与卡组编辑同形同尺寸） | 180×250 | 同上 | `RoleSelectSettings.start_battle_texture_*` → `RoleSelect/StartBattleButton` |
| `ui_hud/description_panel.png` | 角色选择界面：角色描述面板底 | 611×484 | 宣纸 `#E9E1D2` 填充 + 墨色描边，单态 | `RoleSelectSettings.description_panel_texture` → `RoleSelect/DescriptionPanel` |
| `ui_hud/role_slot_frame.png` | 角色选择界面：下方方框外框（**正方形**，与 `slot_size` 一致） | 300×300 | 仅墨色描边、内部透明，单态 | `RoleSelectSettings.role_slot_frame_texture` → `RoleSlots/Slot*/Frame` |
| `ui_hud/pollution_icon.png` | 角色选择界面：**污染值图标**（模板上的小圆） | 76×76 | 仅墨色描边的**圆环**（外径 = 画布边长），单态 | `RoleSelectSettings.pollution_icon_texture` → `DescriptionPanel/PollutionIcon` |
| `roles/ultimate_button.png` | 奥义按钮占位（圆），各角色可换自己的图案 | 112×112 | 纯色 `#2F2B26`，单态；**交互靠 `modulate` 明暗变化，不用三态** | `RoleSelectSettings.ultimate_backdrop_texture` → `DescriptionPanel/UltimateButton` |
| `roles/yunlan_poster.png` | 云岚：整屏海报（选中云岚时的背景） | 1920×1080 | 纯色 `#E9E1D2`（**内容与 `role_poster_placeholder.png` 逐字节相同**，正式美术待替换） | `RoleDefinition.poster_texture`（`role_id = "yunlan"`）→ `RoleSelect/Background` |
| `roles/yunlan_cut.png` | 云岚：剪影（白底 + 墨色「岚」字，用在下方方框里） | 300×300 | 白 `#FFFFFF` 底 + 黑 `#000000` 字，**完全不透明** | `RoleDefinition.silhouette_texture` → `RoleSlots/Slot*/Silhouette` |
| `roles/yunlan_ultimate.png` | 云岚：奥义图案（螺旋） | 100×100 | 白底 + 黑螺旋，**完全不透明** | `RoleDefinition.ultimate_texture` → `DescriptionPanel/UltimateButton` 的 `texture_normal`（掩码按按钮尺寸重新取样，见 [`05_ui_hud.md`](05_ui_hud.md)） |
| `roles/yunlan_energy.png` | 云岚：另一个螺旋图案，猜测是「能量灌注」的能力图标 | 100×100 | 同上 | **尚无引用者**：界面里还没有能力图标这个元素（见 [`14_roles.md`](14_roles.md) 待定） |
| `roles/yunlan_ingame.png` | 云岚：**局内形象**（竖排「云岚」），显示在局内界面屏幕左侧 | 100×191 | 白底 + 黑字，**完全不透明** | `RoleDefinition.ingame_texture` → 局内 `InGame/Character`（`InGameSettings.character_texture` 是暂定值，见 [`05_ui_hud.md`](05_ui_hud.md)） |
| `roles/role_poster_placeholder.png` | 角色海报占位（兜底背景） | 1920×1080 | 纯色 `#E9E1D2` | `RoleSelectSettings.poster_fallback_texture` → `RoleSelect/Background`（角色没有海报时用） |
| `cards/yunlan/card_frame.png` | **云岚的卡牌外框**（按角色统一；**目前同时兼作全体共用外框**）。一张贴图里画了三样：**宣纸底 + 外框线 + 插画框线**（线宽 4px） | 220×320 | 宣纸 `#E9E1D2` 底 + 墨 `#2F2B26` 描边（画在图片内） | `RoleDefinition.card_frame_texture`（云岚）与 `CardSettings.default_frame_texture` → 卡面 `Card/Frame` |
| `cards/yunlan/illustration_placeholder.png` | **插画占位 / 样例**：卡还没有插画时填在插画框里；也是"复制样例插画"的来源 | 196×119 | 纯色 `#C8BFB0`（淡墨，画在图片内） | `CardSettings.illustration_placeholder_texture` → 卡面 `Card/Illustration` |
| `cards/yunlan/hand_thunder.png` | **掌心雷的插画**（暂时是上一行那张样例的**逐字节复制**） | 196×119 | 同上 | `CardDefinition.illustration_texture`（`data/cards/hand_thunder.tres`）→ 卡面 `Card/Illustration` |
| `roles/yunlan_energy.png` | **云岚的能量图标**（螺旋）：战斗场景手牌区左下角的圆圈里显示它 | 100×100 | 白底 + 黑螺旋，**完全不透明**（显示时由 `assets/shaders/circular_mask.gdshader` 裁成圆） | `RoleDefinition.energy_texture` → `InGame/HUD/HandArea/EnergyButton` |
| `battle/battle_ground{关卡号}_{阶段号}.png` | **战斗地面带**：远端边界线 + **站立线**（世界坐标 y=770，人物脚底就压在这条线上），一直铺到屏幕底部。**每个关卡阶段一张**，与阶段背景一一对应 | 1920×520 | 淡墨 `#C8BFB0`；站立线以下压深为 `#B3AA9B`（近处地面）；两条线为墨 `#2F2B26`（3px） | `InGameSettings.ground_texture` → `InGame/Ground`；**当前固定用 `battle_ground_0_1`**，关卡与阶段接上传递后改为按当前关卡/阶段取图 |
| `enemies/enemy_placeholder.png` | **敌人占位剪影**（头 + 身，半透明墨色）。敌人美术尚未制作 | 240×360 | 墨 `#2F2B26`、alpha 210（画在图片内） | `InGameSettings.enemy_texture` → `Battlefield/Enemies/Enemy*`；按比例缩进落位框（**立绘类贴图，画布 ≠ 显示尺寸**，与下方「画布尺寸」约定里的例外一致） |
| `ui_hud/hud_square_button_normal/hover/pressed.png` | 战斗 HUD 右上角方形按钮三态（卡组 / 设置共用） | 64×64 | 墨色圆角矩形：`#2F2B26` / `#423C34` / `#1C1916` | `hud_slots` 的 `DeckButton`、`SettingsButton` |
| `ui_hud/hud_circle_normal/hover/pressed.png` | 战斗 HUD 小圆圈**占位**三态（圆环，内部透明）。**只在角色没有图案时回落到它**——正常显示的是角色图案 | 84×84 | 墨色圆环、线宽 6，三态同上 | `hud_slots` 的 `EnergyButton`、`UltimateButton`（回落用） |
| `ui_hud/hud_pile_normal/hover/pressed.png` | 牌堆小图标三态（抽牌 / 弃牌 / 消耗共用），卡背样式 | 72×100 | 墨色圆角矩形 + 宣纸色内框，三态同上 | `hud_slots` 的 `DrawPile`、`DiscardPile`、`ExhaustPile` |
| `ui_hud/hud_end_turn_normal/hover/pressed.png` | 回合结束按钮三态 | 200×72 | 墨色圆角矩形三态 | `hud_slots` 的 `EndTurnButton` |
| `ui_hud/hand_slot_placeholder.png` | **手牌占位卡槽**（只在战斗未启动时出现；战斗中的手牌是真实卡面 `Card.tscn`） | 176×256 | 宣纸 `#E9E1D2` 底 + 墨 `#2F2B26` 描边 3px | `InGameSettings.hand_slot_texture` → `HUD/HandArea/Slot*` |
| `ui_hud/crosshair_placeholder.png` | **准星占位图**（瞄准时**没吸到目标**，跟随鼠标） | 64×64 | 墨 `#2F2B26` 圆环 + 十字，中心留空 | `InGameSettings.crosshair_texture` → `AimLayer/Crosshair` |
| `ui_hud/crosshair_snap_placeholder.png` | **准星占位图**（瞄准时**已吸附到目标**） | 64×64 | 宣纸色 `#E9E1D2` 圆环 + 墨色十字（与上一张刻意可区分） | `InGameSettings.crosshair_snap_texture` → `AimLayer/Crosshair` |
| `levels/level{关卡号}_{阶段号}_background.png` | 关卡内**阶段背景**：每个关卡 5 个阶段各一张（1–2 普通敌人、3 精英敌人、4 奇遇、5 领主敌人，见 [`12_levels.md`](12_levels.md)） | 1920×1080 | 纯色 `#E9E1D2`（宣纸米白，画在图片内） | `InGameSettings.background_texture` → `InGame/Background`；**当前固定用 `level0_1`**，关卡与阶段接上传递后改为按当前关卡/阶段取图 |
| `map/dark_fish_normal.png`、`map/dark_fish_hover.png`、`map/dark_fish_pressed.png` | 阴鱼三态（黑色逗点形，内含白色鱼眼） | 277×397（三张同画布） | 纯色画在图片内：身体普通/悬停/按下 = `#000000` / `#423C34` / `#6F6759`，鱼眼恒为 `#FFFFFF` | `MapSettings.dark_fish_texture_normal` / `_hover` / `_pressed` → `MapScreen/FishGroup/DarkFish` 的 `texture_normal` / `texture_hover` / `texture_pressed` |
| `map/light_fish_normal.png`、`map/light_fish_hover.png`、`map/light_fish_pressed.png` | 阳鱼三态（白色逗点形，内含黑色鱼眼） | 242×392（三张同画布） | 纯色画在图片内：身体普通/悬停/按下 = `#FFFFFF` / `#CFC7B4` / `#A79E8B`，鱼眼恒为 `#000000` | `MapSettings.light_fish_texture_normal` / `_hover` / `_pressed` → `MapScreen/FishGroup/LightFish` 的 `texture_normal` / `texture_hover` / `texture_pressed` |

每个 PNG 旁有 Godot 生成的 `.png.import` 旁文件；两者都要保留，导入产物本身在 `.godot/` 内、不手工编辑。

## 贴图约定

- **颜色一律烘焙进 PNG，没有颜色配置字段——改色要改图**。悬停/按下用**三态贴图**而不是运行时 `modulate` 换色（决策 #3）：`modulate` 只做乘法，纯黑的阴鱼乘任何值仍是纯黑，做不出悬停变化。
- **占位说明**：当前所有贴图（**含阴阳鱼**）都是**临时纯色块**，用于在白盒阶段验证界面结构与状态反馈。换成正式水墨素材时只需替换 PNG 并保持画布尺寸与状态数量，**不需要改代码或配置**。
- **两张鱼贴图是「纯色占位 + 三态」**：阴鱼、阳鱼各有 `_normal` / `_hover` / `_pressed` 三张，每张只有两种颜色——身体一端（阴鱼纯黑 `#000000`、阳鱼纯白 `#FFFFFF`，悬停/按下换成相邻墨色）与鱼眼一端（恒为对比色：阴鱼白点、阳鱼黑点）。**三态只改颜色、不改形状**：alpha 通道三张逐字节相同，`tests/map_screen_smoke.gd` 对此有断言。
- **形状来自源图切割**：由一张 `阴阳鱼.png` 切成两半得到——按 alpha 轮廓的两个连通域（阴鱼、阳鱼）分开，各自裁到自身包围盒，切割时丢弃了 164 个孤立噪点（共 395 px）；源文件 `阴阳鱼.png` 不在工程内。**拍平成纯色的做法**：取实心区亮度分布的两个端点（身体端、鱼眼端），按亮度在两端之间做线性映射，于是身体与鱼眼各自落在**一个纯色**上、中间约 120px 的过渡像素获得抗锯齿；**alpha 完全不动**，所以形状、补缝与拼合尺寸都不受影响。
- **尺寸按「拼成 400px 直径的完整阴阳鱼」标定**：源图拼合轮廓为 1036×818，取**拼合轮廓的高度**为圆的正向直径，等比系数 = 400 ÷ 818 = **0.488998**，两张图用同一系数等比缩放。缩放后阴鱼 277×399、阳鱼 236×386，**拼合整体 507×400**，竖向直径恰为 400 px。缩放采用**预乘 alpha** 重采样，避免透明区的黑色渗入浅色鱼的边缘。
- **两张图画布尺寸不同、相对位置不在画布里**：各自贴合自身轮廓（贴边裁切、四周无透明边距），因此拼合时需要按偏移摆放。**偏移以拼合整体包围盒的左上角为原点**：阴鱼是 **(0,0)**、阳鱼是 **(154,0)**（对应配置字段 `dark_fish_offset_in_symbol` 与 `light_fish_offset_in_symbol`），拼合整体为 **396×397**。
- **贴图已按「补缝」重做，使两半能拼成一枚完整圆**：源图 `阴阳鱼.png` 的两半**面积差 16%**（阴鱼 64343 : 阳鱼 53992）、形状**不全等**，且横向拉开，所以纯平移无法拼合——最好的一档（阳鱼偏移 159）仍留下一条**沿 S 缝的月牙缝**（圆内未覆盖 6593px）。因此改为程序补缝：以两半**最小外接圆**为理想太极圆，把「圆内未被覆盖」的 6545px 按**就近原则**分给两条鱼（阴鱼 3819px、阳鱼 2726px），补入像素的颜色取自**各自鱼体内部**（先腐蚀掉边缘的灰色渐变，避免复制出灰带），alpha 统一乘以圆的覆盖率（既给新增像素定边，也清掉原本伸出圆外的半透明软边）。补后 **圆内未覆盖像素 = 0**、最大半径 = 外接圆半径（正圆）。
- **当前版本的 alpha 经过一次手工清理**：鱼体（含补缝新增的部分）被拍成**完全不透明**，只有边缘抗锯齿保留渐变。所以鱼体不再带 98% 的半透明（那会显得发虚）。**改 alpha 必须三态一起改**，否则状态切换会改变形状——`tests/map_screen_smoke.gd` 的「三态 alpha 逐字节一致」断言会拦住漏改；改完 PNG 还要让 Godot **重新导入**（跑一次 `godot --headless --editor --quit`），否则运行时仍在用 `.godot/imported/` 里的旧图。
- **命中掩码不单独存文件**：阴阳鱼、关卡按钮与奥义按钮的 `texture_click_mask` 都在运行时由**贴图的 alpha** 生成（`ClickMask.from_texture`，阈值 0.5 取在抗锯齿边缘中点），所以不需要额外的 `*_mask.png`；换素材后掩码自动跟着新形状走。前提是多态贴图的三态 alpha 一致（见上一条）。需要掩码的是**可见图形远小于画布**或**控件互相重叠**的情况——鱼身只占矩形约六成、关卡按钮与奥义是内切圆（占正方形约 78.5%）；而图标按钮的透明边距**有意**保留为点击余量，不加掩码（见 [`05_ui_hud.md`](05_ui_hud.md) 角色选择界面的「命中区的区别对待」）。
- **判据**：两条鱼面积之和换算成等面积圆、直径 805.7px，与源图拼合高度 818px 几乎相等，说明它们本就是同一枚太极的两半。
- **卷轴拆成「轴体 + 桌面」两块贴图**：`scroll_axle.png`（200×1080，含内侧 4px 描边）与 `scroll_desk.png`（760×1080）横向拼成一条 960×1080 的卷轴。左右两条卷轴**共用这两张图**，左侧整条水平镜像（两块都 `flip_h`，位置对调）。闭卷时两条卷轴的轴体在屏幕中心相接，合成正中 400px 宽的浅色竖带。
- **卷轴尺寸全部由贴图推出来**（`MapSettings.get_axle_size()` / `get_desk_size()` / `get_scroll_size()` / `get_scroll_slide_distance()`）：卷轴宽度 = 轴体 + 桌面，开卷滑动距离 = 桌面宽度，轴体因此正好停在屏幕边缘。换素材只需按原尺寸换 PNG，不必改配置；若改了轴体宽度，滑动距离随贴图自动跟着变。
- **拆开是为了单独改**：轴体与桌面各是一张 PNG、各是一个节点（`Axle` / `Desk`），替换其中一张不会影响另一张；两者装在同一个卷轴 `Control` 里，开合时一起移动。
- **同一控件的多态贴图必须共用同一画布尺寸**：`menu_button_normal/hover/pressed.png` 同为 400×110，这样三态切换时按钮尺寸不会跳动。将来换正式素材时，三态也要保持同尺寸。
- **圆形贴图用「正方形画布 + 圆形图形」**：`level_button_normal/hover/pressed.png` 同为 160×160，圆形之外的画布**四角是透明的**，这样按钮在矩形点击区域内仍呈现为圆形。换素材时不要填掉四角透明度，否则圆会变成方块。
- **画布尺寸与显示尺寸一致**：`menu_button_*.png` 画布 400×110 与 `MenuSettings.button_size` 相同，`level_button_*.png` 画布 160×160 与 `MapSettings.button_size` 相同；按钮按配置尺寸缩放时不会产生拉伸变形。改显示尺寸时同步检查画布比例。
- **背景画布按设计分辨率**：`menu_background.png`、`mountain_map_background.png`、`sea_map_background.png` 均为 1920×1080，与 `project.godot` 的视口尺寸一致；背景按全屏拉伸填满视口。画布恒等于设计尺寸 1920×1080（见 [`05_ui_hud.md`](05_ui_hud.md) 的「设计空间与拉伸策略」），所以背景画布正好铺满，不会在边缘露出底图。

## 着色器（`assets/shaders/`）

| 文件 | 用途 | 参数 | 引用者 |
|---|---|---|---|
| `circular_mask.gdshader` | 把**方形贴图裁成圆形**（四角透明、边缘羽化）。战斗场景的能量 / 奥义圆圈用它，因为角色图案是白底方图（见 [`05_ui_hud.md`](05_ui_hud.md) 的「战斗场景约定」） | 无对外参数；羽化范围写死在着色器里 | `InGame._icon_mask()` → `HUD/HandArea/EnergyButton`、`UltimateButton` 的 `material`（只在显示图案时套上） |

**为什么用着色器而不是改图**：图案是角色自带的、每个角色都会不同（正式美术来了还是白底方图的可能性很高），
裁一次图就要对每个角色重做一遍；着色器在运行时裁，**换任何角色的图案都自动生效，且不改动素材**。

## 配置资源（`data/`）

| 文件 | 类型 | 管什么 | 界面说明 |
|---|---|---|---|
| `menu_settings.tres` | `MenuSettings` | 主界面背景贴图、按钮三态贴图、按钮尺寸/字号/文字色/间距，以及按钮列表（`MenuButtonDefinition` 的 `button_id`、`text`、`action`、`target_scene_path`） | [`05_ui_hud.md`](05_ui_hud.md) |
| `map_settings.tres` | `MapSettings` | 卷轴的**轴体 / 桌面两张贴图**与开合时长（尺寸由贴图推得）、阴阳鱼**三态贴图（6 张）**与拼合布局/开卷间距/旋转时长、关卡按钮三态贴图与尺寸/字号/颜色，以及**地图列表**（`MapDefinition`：`map_id`、`background_texture`、`entry_fish`，以及它自己的 `level_buttons`） | [`05_ui_hud.md`](05_ui_hud.md) |
| `role_select_settings.tres` | `RoleSelectSettings` | 角色选择界面的全部贴图（四类三态按钮、描述面板底、方框外框、数字小圆、奥义底衬与海报兜底）、**奥义按钮的明暗参数**、全部布局坐标与尺寸、描述面板文字的字号/颜色/偏移，以及**角色列表**（`RoleDefinition`：`role_id` 与四段文案、海报/剪影/奥义图案） | [`05_ui_hud.md`](05_ui_hud.md)、[`14_roles.md`](14_roles.md) |
| `card_settings.tres` | `CardSettings` | **卡面**尺寸（220×320）、共用外框贴图与插画占位贴图、名称/插画/描述三区的坐标与尺寸、名称与描述的字号与颜色、描述的水平对齐 | [`05_ui_hud.md`](05_ui_hud.md)（「卡面约定」）、[`09_cards.md`](09_cards.md) |
| `cards/hand_thunder.tres` | `CardDefinition` | **首张卡牌「掌心雷」**：`card_id`、卡名、卡面描述（伤害写在文字里）、插画贴图 | [`09_cards.md`](09_cards.md)（「已有卡牌」） |
| `in_game_settings.tres` | `InGameSettings` | **战斗场景**的全部布局：背景与地面贴图、玩家脚底中心与落位框、敌群区域 / 间距 / 纵深参数 / 默认数量、手牌区与占位卡槽、污染值面板、**HUD 元素数组**（`HudSlotDefinition`：三态贴图、位置尺寸、文字、禁用观感），以及不可用状态的变暗程度 | [`05_ui_hud.md`](05_ui_hud.md)（「战斗场景约定」） |
| `roles/yunlan.tres` | `RoleDefinition` | 云岚的**完整定义**（文案、数值、六张贴图、卡组引用）。**独立成文件**，这样 `role_select_settings.tres` 与 `in_game_settings.tres`（`character_role`）引用的是同一份 | [`14_roles.md`](14_roles.md) |
| `decks/yunlan.tres` | `DeckDefinition` | 云岚的**卡组**：掌心雷 × 10（`DeckEntryDefinition` = 卡 + 张数） | [`09_cards.md`](09_cards.md) |
| `cards/hand_thunder.tres` | `CardDefinition` | **掌心雷**：卡名、卡面文字、插画、**效果**（`DAMAGE 6` + `inject_bonus 4`） | [`09_cards.md`](09_cards.md) |

配置资源由场景或节点的 Inspector 属性引用（如 `MainMenu.menu_settings`），不通过硬编码路径加载。

## 尚未存在的资源目录

- `audio/`：音乐与音效源资源，按 [`07_file_layout.md`](07_file_layout.md) 预留；当前工程没有音频文件。
- 字体：当前使用 Godot 默认主题字体，`assets/` 下暂无字体文件。

## 新增或替换素材的步骤

1. 图片放进 `assets/textures/` 下与用途对应的子目录（见上表），文件名用 `snake_case`（见 [`08_naming.md`](08_naming.md)）。
2. 在对应的 `data/` 配置资源里挂到相应的 `Texture2D` 字段；若没有合适字段，先加导出字段再挂，不要在脚本里写死路径。
3. 同组多态贴图保持**同一画布尺寸**；按钮贴图的画布比例应与 `MenuSettings.button_size` 一致，否则会拉伸变形。
4. 换图属于资源改动，不需要同步本文件以外的模块；但若同时改了 `MenuSettings` 的字段，要更新上表。
5. 运行工程确认主界面背景与按钮三态显示正常（悬停、按下各试一次）。
