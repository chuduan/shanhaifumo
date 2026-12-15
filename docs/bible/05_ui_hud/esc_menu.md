# ESC 菜单约定

- **任何场景**下按 Esc 都能开关，所以它是一个 **Autoload**（`project.godot` 的 `[autoload]` 里注册 `EscMenu="*res://scenes/EscMenu.tscn"`），盖在所有界面之上（`CanvasLayer.layer = 100`）。**新增界面不需要为它做任何事**。
- 按键用的是引擎内置动作 **`ui_cancel`**（默认就是 Esc）。要改键只改输入映射，脚本不用动。
- **打开时暂停游戏**（`get_tree().paused = true`），「返回」= 继续游戏（取消暂停）。正因为要暂停，本节点的 `process_mode` 固定为 `PROCESS_MODE_ALWAYS`——否则一暂停它自己也收不到输入、按钮也点不动。
- **只取消自己按下的那次暂停**：菜单只在"暂停是它造成的"时才恢复，免得以后局内自己的暂停状态被菜单顺手清掉。
- 元素与节点名：

| 元素 | 节点 | 说明 |
|---|---|---|
| 压暗层 | `Dim` | 铺满整屏的 `ColorRect`，颜色（含透明度）来自 `dim_color`；`MOUSE_FILTER_STOP`，**挡住下面的界面、不让点击穿透** |
| 菜单面板 | `Panel` | **`NinePatchRect`**（决策 #242）：`panel_size` 是**最小**尺寸，按钮列更高时按内容向下长高，最高不超过屏幕高度的 `panel_max_height_ratio`；九宫格边距 `panel_patch_margin` 保证放大时边框不变形，**不需要重绘贴图** |
| 按钮列 | `Panel/Center/ButtonList` | 面板内居中的 `VBoxContainer`，间距 = `button_separation` |
| 菜单按钮 | 各 `button_id`（`ResumeButton` / `MainMenuButton` / `QuitGameButton`） | 与主界面同一套 `MenuButtonDefinition`；**贴图改用 ESC 菜单专用 `esc_menu_button.png`**（羊皮纸匾额，400×124，单贴图 SmartButton；主界面仍用 `menu_button_*`，不再共用）；文字由 `ButtonLabel` 叠加，羊皮纸底是浅色所以文字色为深墨 `#2F2B26` |

- 按钮行为由 `MenuAction` 决定：`CLOSE_MENU`（关闭菜单、继续游戏）、`CHANGE_SCENE`（切到 `target_scene_path`，用于「返回主菜单」）、`QUIT`（退出应用）。**增删按钮只需改配置的 `buttons` 数组**，不用改脚本。
- 脚本还固定插入两个按钮：`ShanhaiLuButton`（「山海录」）与 `SettingsButton`（「设置」），都排在第一个配置按钮之后；「山海录」以覆盖层打开 `scenes/ShanhaiLu.tscn`（不切场景、保留暂停），合上书籍后菜单关闭并恢复暂停（决策 #269，详见 [`shanhai_lu.md`](shanhai_lu.md)）。
- **切场景前先收起菜单并取消暂停**：本节点是 Autoload，切场景不会把它带走——不先关掉的话，它会连同暂停状态一起留在新场景上。
- **枚举成员一律追加在末尾**：`MenuAction` 的值以**整数**存进 `.tres`，插在中间会静默改变既有按钮的行为（见 [`../08_naming.md`](../08_naming.md)）。
