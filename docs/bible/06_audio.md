# 音频

本模块描述音乐与音效：资源、事件清单、总线、统一入口与调用约定。
硬要求见 [`_index.md`](_index.md) 不变量 4：**音效与音乐统一走 `AudioManager`**，禁止在游戏脚本里直接操作 `AudioStreamPlayer`。

## 总线与音量

- Godot 默认只有 `Master`；`AudioManager._ensure_buses()` 自动补建 `Music`、`SFX` 两条总线。
- `AudioManager.VOLUME_BUSES` 把设置存档的键映射到总线：`master → Master`、`music → Music`、`sfx → SFX`。
- 设置面板「音效设置」的滑块直接写 `AudioServer` 总线并存入 `user://save/settings.cfg` 的 `audio` 分区（键 `master` / `music` / `sfx`，0–100）。
- `AudioManager._apply_bus_volumes()` 在启动（以及播放界面曲）时按存档恢复三条总线的音量与静音；因此新接入的音效会立刻遵循已保存的「音效音量」，不需要先打开设置面板。
- 音乐 / 环境 / Boss / 音效播放器都设 `PROCESS_MODE_ALWAYS`：ESC 菜单暂停游戏时，菜单点击音仍能播放。

## 音乐

- 界面音乐（循环）：`assets/audio/music/shanjing_ui.mp3`（主菜单、山经地图、山经选人）与 `haijing_ui.mp3`（海经地图、海经选人）；`AudioManager.play_music()` 带 0.8 秒淡入淡出，同一首正在播放时忽略重复请求。
- 环境音乐队列：`assets/audio/music/ambient/` 的 16 首 `.ogg` 随机循环，普通 / 精英战斗与奇遇共用；`play_ambient_queue()` 在已播时不重头开始，`advance_ambient_queue()` 切下一首。
- Boss 曲：预留 `AudioManager.BOSS_TRACK = res://assets/audio/music/boss_battle.ogg`；素材缺失时只告警并保持环境队列，不静音。
- 界面曲与局内音乐互斥：切到界面曲时环境 / Boss 队列淡出，进入局内时界面曲淡出。
- 逐个音乐文件与队列规则见 [`11_assets.md`](11_assets.md) 的音频章节。

## 音效资源与事件

音效在 `assets/audio/sfx/`，文件名即事件 id（ASCII `snake_case`）；当前 5 个，均为 **48 kHz / 16-bit PCM WAV**。源文件与原件归档在工程外 `..\山海伏魔录_素材原件\已加入\音效\`，由 `tools/process_audio_sfx.py` 复制、校验非静音并登记 `.plan-mode/source_hashes.csv`。

| 事件 id | 文件 | 时长 | 触发点 |
|---|---|---|---|
| `menu_button` | `assets/audio/sfx/menu_button.wav` | 0.40s | 界面普通按钮的点击（默认规则见下） |
| `start_battle` | `assets/audio/sfx/start_battle.wav` | 0.48s | 角色选择界面「开始战斗」按下 |
| `ultimate_click` | `assets/audio/sfx/ultimate_click.wav` | 1.55s | 角色选择的「奥义」按钮、局内 HUD 的「奥义」按钮按下 |
| `gain_shield` | `assets/audio/sfx/gain_shield.wav` | 2.05s | 玩家实际获得护盾（增加量 > 0） |
| `attack_hit` | `assets/audio/sfx/attack_hit.wav` | 0.92s | 玩家攻击命中敌人、敌人攻击命中玩家（每段一次） |

`AudioManager.SFX` 是唯一的事件 id → 路径映射；新增音效先登记该表，再按触发点调用。`AudioManager` 最多 8 路并行播放（`SFX_VOICE_COUNT = 8`，轮转使用），多段攻击或多个点击不会互相打断。

## AudioManager 音效接口

- `play_sfx(sfx_id) -> bool`：播放一次；未知 id 或资源缺失只告警并返回 `false`。加载后的 `AudioStream` 会缓存。
- `sfx_path(sfx_id)` / `sfx_ids()`：测试与工具读取事件映射。
- `last_sfx_id()`：最近一次成功播放的事件 id（供冒烟测试与诊断）。
- `sfx_voice_count()`：播放池大小。
- `button_sfx_id(button) -> String`：解析某个 `BaseButton` 该播的事件 id。

## 按钮点击统一监听

`AudioManager` 在 `_ready()` 里通过 `get_tree().node_added` 给每个新加入的 `BaseButton` 挂一条 `pressed` 监听，业务脚本不需要逐个接音效。解析规则（`button_sfx_id()`）按优先级：

1. 按钮的 `sfx_id` 元数据存在时以其值为准；空串表示显式静音。
2. 没有元数据且在 `InGame` 之外 → `menu_button`。所以主菜单、ESC 菜单、设置、地图、角色选择、卡组编辑、山海录等界面的普通按钮都有菜单音。
3. 在 `InGame` 内 → 默认静默（能量、回合结束、敌人血条等战斗操作不播菜单音）。以下两类例外：
   - `EventPopup`、`CardChoiceOverlay`、`CardCollectionViewer`、`TutorialPopup`、`TutorialOverlay` 内的按钮算菜单，播 `menu_button`。
   - 显式带 `sfx_id` 的按钮：`UltimateButton` 用 `ultimate_click`；打开 ESC 菜单的 `SettingsButton`、打开牌组 / 牌堆查看的 `DeckButton` / `DrawPile` / `DiscardPile` / `ExhaustPile` 用 `menu_button`。
4. 角色选择的 `StartBattleButton` 带 `sfx_id = start_battle`，`UltimateButton` 带 `sfx_id = ultimate_click`；局内 `UltimateButton` 同样带 `ultimate_click`。秘技选择框内的图标没有专门元数据，走默认 `menu_button`。

`InGame` 因此声明为全局类（`class_name InGame`），供 `AudioManager` 沿父链判断“是否在局内”。新增界面若希望默认静默 / 特殊音效，使用 `button.set_meta("sfx_id", "...")`，不要另写一套播放逻辑。

## 战斗音效信号

`Battle` 是 `RefCounted`，不能访问场景树；音效由信号交给 `InGame`，界面再调用 `AudioManager.play_sfx()`：

- `enemy_hit_visual(index, amount, absorbed, health_loss, hit_index, hit_total)`（既有）→ `InGame._on_enemy_hit_visual()` 播 `attack_hit`；在受击演出门控之前播放，因此小怪关关闭演出时仍有命中声。
- `player_hit_visual(index, amount, absorbed, health_loss, hit_index, hit_total)`（新增）→ `InGame._on_player_hit_visual()` 播 `attack_hit`。由 `_apply_enemy_action()` 的每个伤害段在命中后发出；护盾完全吸收也算命中，每段一次；持续伤害（流血、中毒、缠绞等）不发；残影把该段完全吸收时不发。段序号按 1 开始，与 `enemy_hit_visual` 一致。
- `player_shield_gained(amount)`（新增）→ `InGame._on_player_shield_gained()` 播 `gain_shield`。只在 `_gain_player_shield()` 的实际增加量 > 0 时发出；卡牌「蓄势」在基础护盾之后追加的奖励不再重复发声（一次获得护盾播一次）。
- 局内新增音效统一经 `InGame._play_sfx()` 调 `AudioManager`，业务脚本不得直接创建或操作 `AudioStreamPlayer`。

## 旁白朗读

- `AudioManager.NARRATION`（id → 路径）是唯一映射；接口：`play_narration(id)`、`stop_narration()`、`is_narration_playing()`、`current_narration_id()`、`last_narration_id()`、`narration_length(id)`、`narration_path(id)`、`narration_ids()`。
- 旁白走独立的 `NarrationPlayer`（SFX 总线，`PROCESS_MODE_ALWAYS`），不参与音效 8 路播放池轮转；播放新旁白会先停掉上一条。
- 开场演出：`opening` → `assets/audio/voice/opening_narration.mp3`（决策 #306）。
- 终章结局演出：`ending_title` / `ending_prologue` / `ending_<幕>_heading` / `ending_<幕>_<行>` → `assets/audio/voice/ending/*.mp3`，共 46 条（决策 #326，edge-tts `zh-CN-YunjianNeural` 男声，rate -8% / pitch -12Hz）。
- 结局演出开始前会 `stop_boss_music(false)` / `stop_ambient_queue()` / `stop_music()` 静场，避免音乐压过旁白。

## 验证

- `tests/audio_manager_smoke.gd`：5 个事件映射 / 文件、SFX 总线、8 路播放池、`play_sfx`、`last_sfx_id`、三条总线按存档恢复、按钮默认 / 元数据 / 显式静音规则。
- 关联：`tests/role_select_smoke.gd`（开始战斗 / 奥义 / 菜单按钮事件）、`tests/battle_smoke.gd`（护盾与敌人命中信号）、`tests/in_game_smoke.gd`（局内 HUD 按钮分类与新信号接线）。
- 听感（音色、响度、与事件的匹配度）由用户在编辑器中试听确认；自动化测试只验证资源可加载、非静音、可播放和接线正确。
- `tests/ending_cinematic_smoke.gd`：结局 46 条旁白 id 全部登记且能加载出时长。
