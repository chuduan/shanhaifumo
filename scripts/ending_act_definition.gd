class_name EndingActDefinition
extends Resource

## 结局的一幕（决策 #326）：幕名、该幕背景图（`null` 表示黑屏）、该幕的字幕行。
## 字幕行按原文的换行拆开；每一行对应一条旁白（id 由 `EndingCinematic` 按幕号 / 行号推导）。

## 幕名（原文【】里的文字，不带括号）。
@export var heading: String = ""
## 该幕背景图；`null` 表示黑屏（第五幕）。
@export var image: Texture2D
## 该幕正文，每条一行字幕。
@export var lines: PackedStringArray = PackedStringArray()
