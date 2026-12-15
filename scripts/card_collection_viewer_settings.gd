extends Resource
class_name CardCollectionViewerSettings

## 局内「卡组 / 牌堆」查看弹层（`CardCollectionViewer`）的配置。
##
## 版式、贴图、卡面与滚动条**复用卡组编辑页面**：通过 `deck_editor_settings`
## 引用 `data/deck_editor_settings.tres`，保证弹层和卡组编辑页长一个样。
## 这里只放查看弹层自己的遮罩与文案，数值不写死在脚本里（不变量 2）。

## 复用卡组编辑界面的版式与外观配置（面板、卡牌网格、滚动条、卡面场景、字体 / 颜色）。
@export var deck_editor_settings: DeckEditorSettings

@export_group("遮罩")
## 面板外整屏压暗色；点遮罩空白处关闭弹层。
@export var backdrop_color: Color = Color(0, 0, 0, 0.55)

@export_group("文案")
## 标题模板：`%s` = 来源名（卡组 / 抽牌堆 / 弃牌堆 / 消耗牌堆），`%d` = 张数。
@export var title_template: String = "%s（%d 张）"
## 没有卡牌时的空提示。
@export var empty_text: String = "这里没有卡牌"
## 关闭按钮文字。
@export var close_button_text: String = "关闭"