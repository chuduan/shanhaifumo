# 音频

本模块描述**音乐与音效**：音频事件清单、总线约定与命名，以及调用约定。
硬要求见 [`_index.md`](_index.md) 不变量 4：音效调用统一走 AudioManager，禁止在游戏脚本里直接操作 AudioStreamPlayer。

## 待定

- 内容尚未编写（本次只建骨架，见 [`99_decisions.md`](99_decisions.md) 决策 #29）。
- 当前工程没有任何音频资源，`assets/audio/` 目录也尚不存在（见 [`07_file_layout.md`](07_file_layout.md)）。
- AudioManager 的事件命名与总线划分未定。
