class_name ShanhaiLuContent
extends Resource
## 山海录的**可编辑文字内容**（决策 #269）。
##
## 书页里的条目本身从现有数据资源自动生成：
## - 人物：`data/role_select_settings.tres` 的 `roles`（名字 / 剪影 / 局内贴图取自 RoleDefinition）；
## - 卡牌：`data/cards/*.tres` 中 `role_id` 等于该角色的卡牌；
## - 关卡 / 妖兽 / 奇遇：`data/map_settings.tres` 的 `maps → level_buttons → encounters / events`。
## 这份资源只集中存放标题、按钮文案与介绍正文；增删角色 / 卡牌 / 敌人 / 关卡时改对应数据资源即可。

@export_group("侧栏与翻页按钮")
@export var preface_button_text: String = "序章"
@export var characters_button_text: String = "人物志"
@export var beasts_button_text: String = "妖兽志"
@export var epilogue_button_text: String = "后记"
@export var previous_page_text: String = "上一页"
@export var close_book_text: String = "合上书籍"
@export var next_page_text: String = "下一页"

@export_group("序章与后记")
@export var preface_title: String = "序"
@export_multiline var preface_text: String = ""
@export var epilogue_title: String = "后记"
@export_multiline var epilogue_text: String = ""

@export_group("人物志")
@export var characters_title: String = "人物志"
## 卡牌一览页标题模板：`%s` 换成角色名（如「云岚-卡牌一览」）；留空时回退 card_list_title。
@export var card_list_title_format: String = "%s-卡牌一览"
## 卡牌一览兜底标题（模板留空或角色名为空时使用）。
@export var card_list_title: String = "卡牌一览"
## 人物页右页的介绍文本：`role_id -> String`；缺省为空。
@export var character_intro_texts: Dictionary = {}

@export_group("妖兽志")
@export var beasts_title: String = "妖兽志"
## 生物详情页的正文：`enemy:<enemy_id>` / `event:<event_id> -> String`；缺省为空。
@export var beast_detail_texts: Dictionary = {}


## 卡牌一览页的标题：按模板拼上角色名，例如「云岚-卡牌一览」。
func card_list_title_for(role_name: String) -> String:
	if card_list_title_format.is_empty() or role_name.strip_edges().is_empty():
		return card_list_title
	return card_list_title_format % role_name


## 取某个角色的介绍文本；没有配置时返回空字符串。
func character_intro(role_id: String) -> String:
	return String(character_intro_texts.get(role_id, ""))


## 取某个生物的详情正文；key 形如 `enemy:changyou` / `event:lushu`。
func beast_detail(key: String) -> String:
	return String(beast_detail_texts.get(key, ""))