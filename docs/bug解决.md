# Bug 解决记录

> 规则：每条 bug 一个「解决状态」；猜测原因一次只写一条，并标检测状态（未检测 / 已证实 / 非该原因）。
> 新猜测追加在该 bug 下，不覆盖旧结论。

## BUG-1 状态简介显示 `{X}`，没有替换成数值

- **现象**：状态描述里直接显示 `{X}`，没有变成当前数值。
- **解决状态**：已解决
- **猜测原因（1）**：悬浮取的是**状态图标定义**里的文案，而字段驱动状态走的那条路径没有调用统一格式化。
  - 检测：**已证实**（`_show_status_tip` 里直接用了原始文案）
  - 处理：两条悬浮路径统一走 `_format_status_description()`。

## BUG-2 阴阳获得/显示异常（13 阴 + 1 阳，超上限）

- **现象**：获得大量进度后显示 13 点阴、1 点阳，超过 5 点上限。
- **解决状态**：已解决
- **猜测原因（1）**：能量上限夹取只在部分路径调用，进度兑换路径绕过了夹取。
  - 检测：**已证实**（`_gain_progress` 兑换后没有夹取）
  - 处理：兑换后调用 `_clamp_energy_to_max()`，超出上限直接丢弃。

## BUG-3 敌人意图遮挡意图简介

- **现象**：悬浮意图时，意图图标盖住了简介面板。
- **解决状态**：已解决
- **猜测原因（1）**：简介面板与意图图标同层且 z_index 更低。
  - 检测：**已证实**（意图 `z_index = 1`，提示默认 0）
  - 处理：状态/意图提示统一 `z_index = 20`。

## BUG-4 水镜、潜龙状态完全没有效果

- **现象**：带有「水镜」「潜龙」状态时，受伤没有触发对应效果。
- **解决状态**：已解决
- **猜测原因（1）**：触发条件与伤害路径不匹配（损失护盾量、受伤累积没接上）。
  - 检测：**已证实**（受伤钩子在 `amount <= 0` 时提前返回，护盾全吸收时不触发水镜；潜龙·守的累积整段缺失）
  - 处理：钩子改为 `amount <= 0 and shield_lost <= 0` 才返回；水镜按损失护盾反伤；潜龙·守重新累积潜龙·攻。

## BUG-5 幻泽夺取的力量是永久力量；数值降低回合结束不消失

- **现象**：兑·阳「幻泽」夺取来的力量不会消失；兑·阴「泽困」的数值降低在回合结束后仍然存在。
- **解决状态**：已解决
- **猜测原因（1）**：夺取写进了永久「力量」而不是「临时力量」。
  - 检测：**已证实**（`player_strength += stolen`）
  - 处理：改为 `player_temporary_strength`（词条「临时力量」），玩家回合结束消除阶段清空。
- **猜测原因（2）**：「数值降低」的回合数没有在敌方回合结束时递减，或递减后没有清零。
  - 检测：**非该原因**（递减本身正常，问题是玩家看不见回合数）
  - 处理：新增「泽困」状态随「数值降低」一起挂到敌人身上，显示剩余回合数（敌方回合结束递减），数值降低本身不变。

## BUG-6 提取的阳放不回去（没有阳可提取了）

- **现象**：实际已没有阳，但手上保留 2 点已提取的阳；右键放不回去，日志持续输出「没有阳可提取了」。
- **解决状态**：已解决
- **猜测原因（1）**：右键被「鼠标在能量按钮上」的分支提前拦截，退款逻辑根本没执行。
  - 检测：**已证实**（`_input` 右键先 `if _pointer_on_energy_button(): return`）
  - 处理：有已提取能量时，右键优先退款。

## BUG-7 玄渊陷寂只给属性降低，没有陷寂效果

- **现象**：打出坎·阴阳后，敌人只获得属性降低，没有「玄渊」后续的陷寂累积。
- **解决状态**：已解决
- **猜测原因（1）**：卡牌数据仍只挂了旧的「属性降低」效果，缺少给敌人挂「玄渊」状态的 `APPLY_STATUS`。
  - 检测：**非该原因**（`wuji_cards` 测试证实打完坎·阴阳后 `xuanyuan == 2`）
- **猜测原因（2）**：「玄渊」已挂上，但敌方回合结束的陷寂累积/显示没有生效。
  - 检测：**非该原因**（累积逻辑本身在）
- **猜测原因（3）**：坎·阴阳把「立刻失去 30% 属性」写成了「数值降低」（临时减属性），而设计要求是「陷寂」——永久失去属性。
  - 检测：**已证实**
  - 处理：坎·阴阳改为直接对敌施加 **陷寂 30（每额外注入 +5）** 与 **玄渊 2 回合（每额外注入 +1 回合）**，不再给「数值降低」；新增通用效果 `APPLY_ENEMY_STATUS`（对目标敌人施加状态），准心显示「对目标施加 X 层<状态名>」。

## BUG-8 黄裳给予 0 层 buff

- **现象**：坤·阳「黄裳」打出后，状态显示 0 层。
- **解决状态**：已解决
- **猜测原因（1）**：坤·阳的「黄裳」效果 `amount` 为 0。
  - 检测：**已证实**（`kun.tres` 该效果缺 `amount`，默认 0）
  - 处理：补 `amount = 1`。

## BUG-9 艮·阴阳获得 0% 最大生命值护盾

- **现象**：打出艮·阴阳后，获得的「最大生命值护盾」是 0%。
- **解决状态**：已解决
- **猜测原因（1）**：`gen.tres` 的最大生命护盾效果（`kind = 17`）缺少 `mode` 与 `amount`，默认按 0% 且对所有形态生效。
  - 检测：**已证实**（该效果块只有 `kind = 17`；坤的同名效果也一样缺参数）
  - 处理：艮、坤两处都补 `mode = 3`、`amount = 20`、`inject_bonus = 5`。

## BUG-10 新手教程里秘技按钮是灰的，却不放秘技就不能继续

- **现象**：教程最后一条「秘技」提示要求玩家真的放出秘技才往下走，但此时常规炁已被前面的注入用掉，秘技按钮是灰的，教程卡住无法继续。
- **解决状态**：已解决
- **猜测原因（1）**：教程步骤用「条件推进」等待 `Condition.ULTIMATE`，而 `Battle.can_use_ultimate()` 要求**常规炁 > 0** 且处于 `PLAYER_PLAY`、没有举牌；教程把秘技排在注入 / 出牌之后，条件普遍不成立。
  - 检测：**已证实**（`data/tutorial_settings.tres` 的 `yunlan_ultimate` / `wuji_ultimate` / `yinian_ultimate` 都是 `advance_mode = 1`、`condition = 4`；`battle.gd` 的 `can_use_ultimate()` 在 `_current_non_temporary_energy() <= 0` 时返回 false）
  - 处理：三条秘技提示统一改为手动推进（`advance_mode = 0`、`condition = 0`），文案与高亮锚点原样保留；秘技本身仍可正常点。无极还要「解封」、一念有冷却，条件式同样易卡，故一并改。

## BUG-11 网瘾少年打出部分卡牌后游戏卡死

- **现象**：网瘾少年打到某几张牌后界面不再响应，回合也结束不了。
- **解决状态**：已加防护（**根因未复现**，见下方待办）
- **猜测原因（1）**：`begin_aim()` 只校验电量 / 冷却，**不校验本回合出牌次数上限**；而 `release_aim()` 在「次数上限 / 电量不足 / 冷却中 / 牌已不在手牌」四个失败分支直接 `return false`，**不清 `_aimed_card`**。卡被举到中场后每次点击都被瞄准层吞掉，视觉上就是卡死。（此前已排查：牌堆、状态机与全部 `while` 循环都有出口，`in_game.gd` 没有 `await` 死等。）
  - 检测：**代码路径已证实**存在该状态；玩家实际触发的那一次未复现
  - 处理：①`begin_aim()` 先判 `can_play_more_cards()` 与结算闸门；②失败分支一律 `cancel_aim()` 把卡退回手牌；③新增 `_is_settling` 重入闸门；④结算后 `_sanitize_player_resources()` 把能量 / 枯竭层数 / 污染夹到非负；⑤瞄准看门狗 `CombatRules.aim_stuck_watchdog_seconds`（默认 6 秒）自动取消。
- **待办**：复现时把 `data/combat_rules.tres` 的 `log_card_resolution` 改成 `true`，抓出牌诊断日志（卡 id、能量前后、阶段）后再定位根因。

## BUG-12 战斗场景前景（地面）与背景接缝非常突兀

- **现象**：战斗里地面贴图上边与阶段背景硬拼，第 560 行出现一刀切的横向色带，前景像贴在背景上。
- **解决状态**：程序侧已解决；**美术重画待办**
- **猜测原因（1）**：`Ground` 是独立 `TextureRect`，两张贴图各自成画、顶边 alpha 全不透明，没有任何过渡。
  - 检测：**已证实**（对比 `level0_background.png` 与 `battle_ground_0.png` 的拼合）
  - 处理：新增 `assets/shaders/ground_feather.gdshader`，`Ground` 挂材质把最上面 `ground_feather_height`（默认 90px）做成平滑透明；参数在 `InGameSettings`，16 张地面图都不改。
- **待办**：`docs/art_review/ground_seams/` 已出 16 组「现状 / 羽化后」对照图，美术按图把接缝重画到羽化后也看不出横向断层（见 `docs/Priority_Backlog.md`）。

## BUG-13 云岚默认卡组没有卡，不手动组卡就开不了打

- **现象**：选云岚后「开始战斗」是灰的，必须先打开卡组编辑把 10 张主动卡和被动卡选一遍。
- **解决状态**：已解决
- **猜测原因（1）**：决策 #95 把默认卡组设为空，`is_deck_ready()` 只认运行期编辑过的卡组。
  - 检测：**已证实**（`data/decks/yunlan.tres` 的 `entries` 为空；`game_session.gd` 的 `is_deck_ready()` 在编辑记录为空时直接 false）
  - 处理：默认卡组写入已有 10 张主动卡 + 被动「煞炁五劫」；`is_deck_ready()` 在无编辑记录时回退到 `RoleDefinition.deck` 并按「1 被动 + N 主动」校验（决策 #255）。

## BUG-14 网瘾少年卡牌文字位置不对、看不清

- **现象**：新卡面上的卡名与描述贴在内框装饰光上，文字整体偏上、底部空一大块，缩成手牌后对比度太低看不清。
- **解决状态**：已解决
- **猜测原因（1）**：文字区沿用了占位卡面的坐标（`26,60/26,94`），而新边框的内框更靠内、顶部还有徽章与手柄；底色层 alpha 0.88，让内框的紫蓝光透上来，浅色字压在上面。
  - 检测：**已证实**（1:1 渲染图可见文字贴边、底部留白；底色层为半透明）
  - 处理：标题框内缩到 `(34,68,152,28)`、描述框 `(34,102,152,168)`；底色 alpha 0.88→0.96 并压深；新增 `text_outline_size = 3` + `role_text_outline_colors` 给文字加暗描边；描述字号按角色 17→18 并垂直居中（`role_description_font_sizes` / `role_description_vertical_alignments`）。

## BUG-15 抽卡三选一：选的牌没到手、另外两张消失

- **现象**：打出「来生预取」类三选一后，选中的牌没有进手牌，另外两张也不见了，卡组越打越少。
- **解决状态**：已解决
- **猜测原因（1）**：`_start_play_choice()` 先把 3 张从牌堆 `take_at(0)` 取出；选中后只处理这一张（`choice_play` 走「直接打出」），`_play_choice_cards.clear()` 把另外两张直接丢掉，既没回原牌堆也没进弃牌堆。
  - 检测：**已证实**（代码路径 + 新增 `choice_cards` 冒烟在修复前会少牌）
  - 处理：新增 `CardDefinition.choice_to_hand`（与 `choice_play` 互斥）；`resolve_play_choice()` 增加「加入手牌」分支；**任何分支都把未选中的牌按原顺序放回来源牌堆**（`_return_unchosen_choice_cards()`）；`yinian_laisheng.tres` 改为入手机制并同步卡面文案，`yinian_wangsheng.tres` 保持「选 1 张打出」但同样回堆。

## BUG-16 相柳缠身 / 却邪步打出后卡死

- **现象**：打出「硬控·相柳缠身」「退退退·却邪步」后界面不再响应，只能强退。
- **解决状态**：已解决（卡死按防护处理；根因未在 headless 复现）
- **猜测原因（1）**：卡池里真正用的是 `wangyin_xiang_liu` / `wangyin_tui_tui_tui` 这两张；前者把 `kind = 38`（枚举里是「敌人数值降低」，不是「施加状态」）填了 `status_id = "paralysis"`，后者 `kind = 22` **在 `CardEffectDefinition.Kind` 里根本不存在**。另外 `xiangliu_bind` / `qiesha_step` 这一对重复卡只有 `role_action_id`、代码里没有任何分支。
  - 检测：**已证实**（卡池 `deck_editor_settings.tres` 引用的是 `wangyin_xiang_liu` / `wangyin_tui_tui_tui`；枚举表里 21 之后直接是 23；真机卡死未复现）
  - 处理：①两张卡池卡去掉错误的效果数组，统一改成 `role_action_id` + `role_action_values` 走新实现（伤害 + 麻痹 / 伤害降低 + 3 层沉默）；②出牌收尾统一走 `_finish_card_resolution()`，所有提前返回分支都清结算闸门；③新增结算看门狗 `CombatRules.card_resolution_watchdog_seconds`（默认 3 秒），`InGame._process` 超时强制收尾并刷新 HUD；④新增 `wangyin_hard_control` 冒烟（直接使用卡池里的这两张），断言打出后仍处于出牌阶段。

## BUG-17 第二套卡组被动「断网重连」不触发、也看不到

- **现象**：用第二套卡组打了多张牌，没感觉到减伤，界面上也看不到缓存层数。
- **解决状态**：已解决
- **猜测原因（1）**：界面完全没有缓存显示，减伤只在日志里；同时 `_wy_skill_cache` 在**付款时**读到的是上一张牌结算后的残留值。
  - 检测：**部分证实**（无 HUD 确实存在；`_wy_skill_cache` 的重置发生在 `_apply_effects()`，晚于 `_pay_wangyin_card_cost()`）
  - 处理：付款前重置 `_wy_skill_cache`；`Battle` 暴露 `wangyin_cache_layers()/progress()/step()/max_layers()`；HUD 新增 `CacheBadge`（位置/字号/颜色在 `InGameSettings.cache_badge_*`），只在带该被动时显示，文案「缓存 N/3 · M/20电」；`wangyin_cards` 冒烟补「10 电→进度 10、再 10 电→1 层、缓存减 1 点伤害」。

## BUG-18 卡组编辑里网瘾卡面被打回默认布局（卡名压顶、描述墨色看不清）

- **现象**：卡组编辑的「选择流派」与「流派卡牌一览」里，网瘾少年的每张卡卡名都压在画框顶边上、描述横铺满整张卡且是暗墨色几乎看不清；同一张卡在手牌里却完全正常。耗电数字仍是青色、内部底色也还在。
- **解决状态**：已解决
- **猜测原因（1）**：`CardView._ready()` 里的 `apply_layout()` 用全局默认值重设了标题框 / 描述框 / 字号 / 字色，把按角色覆盖的那一套覆盖掉。
  - 检测：**已证实**（`deck_editor.gd` 的 `_create_card_button()` 在 `button` 挂进 `_content` **之前**就调 `card_view.show_card()`，所以卡面的 `_ready()` 被推迟到之后执行并覆盖；`in_game.gd` 三处都是先入树再画卡所以不受影响；新增 `tools/wangyin_deck_card_preview.gd` 复刻该入树顺序可 1:1 复现，真机进卡组编辑同样复现）
  - 处理：`CardView` 把 `show_card()` 的入参记成状态（`_card` / `_frame_texture_override` / `_description_override` / `_battery_cost_override`），渲染主体抽成可重复调用的 `_apply_card_state()`；`_ready()` 在 `apply_layout()` 之后若有已画过的卡就重放一遍；`set_description()` / `set_battery_cost()` 同步写入状态，重放不会把战斗侧的动态耗电打回卡面基础值。四个调用点一行未改。`card_view` 冒烟新增「先 `show_card` 再 `add_child`」用例（修复前必失败）。

## BUG-19 换了电脑后「启动游戏.bat」提示找不到引擎

- **现象**：别人装了 Godot，双击 `启动游戏.bat` 仍打印 `[ERROR] Godot executable not found.` 并提示去设 `GODOT_PATH`。
- **解决状态**：已解决
- **猜测原因（1）**：脚本只探测三样——环境变量 `GODOT_PATH`、三个写死的安装路径、PATH 里的 `godot`；Godot 安装时不会把自己加进 PATH，所以对方的安装位置一律落空。
  - 检测：**已证实**（脚本原第 14–22 行只有这三条探测；本机验证：移除 `godot_path.txt` 且禁用自动扫描后必然落到该分支）
  - 处理：探测顺序改为 `GODOT_PATH` → 同目录 `godot_path.txt`（记住上次答案）→ 常见安装目录通配 → PATH → **交互式提示**（支持粘贴 / 拖拽 exe，粘贴目录也行），命中后写入 `godot_path.txt`（已进 `.gitignore`）；路径统一去引号与首尾空格；首次运行（`.godot` 导入缓存缺失，它是 gitignore 的）自动跑 `--headless --import`，失败会打印警告；运行前打印引擎 / 工程 / 导入状态，非零退出保留窗口。另外把 `.bat` 固定成 CRLF（`.gitattributes` 加 `*.bat text eol=crlf`）——仓库默认是 LF，而 cmd 对 LF-only 的 `goto` / 标签不可靠，否则「本机能跑、别人不能跑」会复现成另一种形式。

## BUG-20 冒烟 `in_game` 偶发超时（炁图标尺寸断言）

- **现象**：全量冒烟里 `in_game` 时不时 TIMEOUT（单跑却通过），跑到断言「炁图标应采用配置的缩小尺寸」就挂住不退出。
- **解决状态**：已解决
- **猜测原因（1）**：断言用精确比较比浮点尺寸。
  - 检测：**已证实**（加诊断后打印出实际 `size=(31.99998, 32.0)`；`canvas_items` 拉伸下控件尺寸会带浮点误差，`Vector2 ==` 自然判不等）
  - 处理：改成 `is_equal_approx`；诊断打印只在真的不近似相等时才输出（顺带把实际值写进断言消息，下次一眼能看出差多少）。

## BUG-21 山海录正文 Label 不按书页宽度换行、行尾被裁掉

- **现象**：首次给山海录生物详情写入图鉴正文后，预览发现每行只显示到左页右缘，行尾内容消失（长句被横向裁掉）；分页也按错误高度把过多文字塞进一页（一页实际需要 680px，可用只有 524px）。
- **解决状态**：已解决
- **猜测原因（1）**：`ShanhaiLu._add_label()` 先设 `label.text` / `label.size`、后开 `autowrap_mode`。
  - 检测：**已证实**——诊断打印 `body.size=(2469, 524)`、`autowrap=3`；未开自动换行前 Label 的最小宽度等于整段文本宽（2469px），`size.x` 被撑大，之后开启自动换行宽度也不会回落到书页宽度。
  - 处理：`_add_label()` 改为先开自动换行、设字号 / 颜色，再设 `text` 与 `size`；分页量高改用 `ThemeDB.fallback_font.get_multiline_string_size()` 换算 `ceil(高度 / 行高) × 行高`（离树 `Label.get_minimum_size()` 不会换行，`get_line_count()` 恒为 1，实测 20 行需 680px 而被低估），详情正文 `line_spacing = 0`。预览确认鹿蜀 / 耳鼠 / 鼓（3 页）等正文完整，无裁切。

## BUG-22 五关奇遇的专属效果只写在描述里、实际不结算

- **现象**：当康 / 蠪蚳 / 鵸鵌 / 鳛鳛鱼 / 乘黄的 30 个选项中，11 类专属状态、开战失血、首回合末失血、每回合增污与临时污染上限都没有数据字段和运行时挂点；多数选项确认后连 `pending_battle_option` 都不会留下。
- **解决状态**：已解决
- **处理**：`EventOptionDefinition` 增加统一字段并纳入 `has_next_battle_effect()`；`Battle` 新增开局状态装载、开战失血、标签减伤/反火、统一增污（清瘅）与回合钩子；`EnemyCombatAction.damage_tags` 支撑火焰/精神来源；五事件资源逐项接线，新增 11 条状态与 HUD 定义。`event_effects` 冒烟覆盖 30 个映射与全部边界，全量 38/38 PASS。

## BUG-23 厚土承元三处数值不一致，且“已损失生命”基数算反

- **现象**：坤·阴阳完整卡面与设定写「10% 当前生命」，简短卡面与 03_rules 写「10% 最大生命」，实际实现是 20% 最大生命；厚土实际走通用 `DAMAGE_SELF` 的 `PERCENT_LOST_HP`，回复基数用 `pollution_max - pollution`（当前生命）而不是 `pollution`（已损失生命），玩家污染 30 时 10% 回复变成 7 而不是 3。
- **解决状态**：已解决
- **处理**：按项目所有者确认统一到 10% 当前生命；`CardEffectDefinition.Kind` 末尾追加 `GAIN_SHIELD_PERCENT_CURRENT_HEALTH`（真实编号 56），`kun.tres` 切到该效果、`amount=10`；护盾以 `pollution_max - pollution` 向下取整并跨回合保留。修正 `PERCENT_LOST_HP` 与 `HEAL_PERCENT_LOST` 两处“已损失生命”基数，更新简短卡面与规则表，重生成卡牌实现清单。实测污染 30：回复 3、当前生命 73、护盾 7；额外注入 1 点时回复 4、当前生命 74、护盾 11。

## BUG-24 一念双秘技实际不可用，且资源效果编号漂移

- **现象**：`can_use_ultimate()` 一律要求普通能量 > 0，而一念没有普通能量，秘技按钮永远禁用；即使绕过门槛，`activate_ultimate()` 除八卦归道外只复制临时能量，不执行一念两个秘技的 `ultimate_effects`。资源 `yinian_luocha.tres` / `yinian_jiushi.tres` 的效果 kind 仍是旧编号（50 / 51），实际落到别的分支。
- **解决状态**：已解决
- **处理**：一念改为 `_yinian_awaken >= 50` 解锁、无普通能量门槛；释放时遍历所选秘技效果并复用既有 `RAKSHA_BURN=52` / `NINE_LIVES_DEFENSE=53`，记录冷却回合且不产生临时能量。罗刹分支补用 `enemy.current_max_health()`，修正不存在的 `enemy.max_health`。`ultimate` 增加 49%/50%、两种秘技、冷却与按钮断言，全量 38/38 PASS。

## BUG-25 教程气泡因漏扣边框超出配置上限 2px

- **现象**：浅宣纸气泡配置最大宽 980px，实测 `S.x=982`，测试挂起；原因是正文 `custom_minimum_size.x` 只减左右内边距，没有减 PanelContainer 左右边框各 1px。
- **解决状态**：已解决
- **处理**：正文可用宽同时扣除 `panel_border_width * 2`；正文与条件提示改用 `AUTOWRAP_ARBITRARY` 逐字换行。1920 设计空间/1280 实际窗口截图确认三条预览（首条、最长机制文、死亡弹窗）不溢出、不遮字；`tutorial_flow` 通过，全量 38/38 PASS。

## BUG-26 状态正负类别从错误对象读取 `category`

- **现象**：`battle.gd` 三处对 `StatusDefinition` 读取 `category`，该字段实际只存在于 `CombatIndicatorDefinition`，触发 `Invalid access to property or key 'category'`。
- **解决状态**：已解决
- **处理**：新增 `_is_negative_status()`，按状态 `icon_id` 查 `InGameSettings.status_icon_definitions` 的真实类别，找不到时回退 `CombatRules.negative_player_status_ids`；替换三处错误访问，`ultimate` / `wangyin` 相关路径恢复。

## BUG-27 卡牌打出特效被提前清空后 Tween 回调失效对象

- **现象**：真窗口预览中手动 `CardPlayFx.clear()` 替换/清理书法特效后，旧特效已释放，但挂在控制器上的 Tween 继续执行结束回调，报 `Error calling method from CallbackTweener: _on_effect_finished: Cannot convert argument 1`。
- **解决状态**：已解决
- **处理**：淡入淡出与位移/旋转两条 Tween 改由 `effect.create_tween()` 创建并绑定到特效节点本身；节点提前释放时 Tween 自动终止，不再回调失效对象。重跑真窗口清理仅剩临时预览脚本退出时未释放场景的资源提示（游戏内无报错），`card_play_fx` PASS。

## BUG-28 无极八卦归道解锁提示不显示已用形态

- **现象**：打出某卦的一个形态后，秘技悬浮提示仍只列该卦名（如「还需打出乾卦」），看起来像没有计数。
- **解决状态**：已解决
- **猜测原因（1）**：`GameSession` 计数正确（乾阴后 completed=0，乾阳后 completed=1），但 `Battle.ultimate_condition_rows()` 的 WUJI_TRIGRAMS 分支只用 `wuji_secret_technique_missing_names()` 拼未完成卦名，不区分缺失阴 / 阳。
  - 检测：**已证实**（探针输出：乾阴后 `completed=0` 且 missing 含乾；乾阳后 `completed=1` 且 missing 不含乾）
  - 处理：新增 `wuji_secret_technique_used_form_count()` 与 `wuji_secret_technique_missing_form_labels()`，提示改为「已记录 X/16 形态；还需：乾（缺阳）…」；解锁规则不变。
- **验证**：`ultimate` PASS（日志 `abbfbdb8`）；全量 46 PASS / 0 FAIL（日志 `60aed3dd`）；探针输出 `.plan-mode/wuji_unlock_hint_output.txt`。

## BUG-29 无极双能量上限、退回与点击手感问题

- **现象**：阴 / 阳兑换可让阳池超过 5；回合结束只退阴、不退阳；在有提取能量时右键能量圆圈被批量退款抢先；空白右键只各退 1 点而非全部；点击阴阳鱼中心白 / 金高光或透明角会默认提阴；按下与松开跨半区会吞掉点击。
- **解决状态**：已解决
- **猜测原因（1）**：`Battle._gain_progress()` 只在加阳前夹了阴池；`end_turn()` 的无参 `cancel_extraction()` 只退 kind 0；`InGame._input()` 在 extracted>0 时无条件抢走右键；`_cancel_aim()` 留有「两池各退 1」特判；`_energy_pair_kind_at()` 把透明 / 非红像素一律当阴；`_finish_energy_gesture()` 用松手位置重算池。
  - 检测：**已证实**（代码路径与新增回归断言逐一复现）。
  - 处理：兑换后统一 `_clamp_energy_to_max()`；新增 `Battle.cancel_all_extractions()` 并在 `end_turn()`、空白右键复用；`_input()` 右键优先级改为「瞄准取消 → 指针在能量按钮上交给按钮 → 空白退款 → 三连卡换档」；删除各退 1 特判；点击分区透明返回 -1、白 / 金中性像素环形采样红 / 暗区；手势松手沿用按下时的池；能量圆点按角色上限生成；`_finish_combat()` 清空池映射。
- **附带**：状态图标放大到 48×48、层数 20 并加圆角深色底衬；状态 / 能量 / 秘技数字改为暖金 `#FFD966` + 深色描边；秘技不可用时用 `DisabledMask` 只压图标，计数保持高对比。
- **验证**：全量 **46 PASS / 0 FAIL / 0 TIMEOUT / 0 NOT_RUN**（日志 `a5678e9a`）；`in_game` 新增 4 类 Wuji 交互断言全部通过；真窗口截图 `.plan-mode/screenshots/{visual_status_icons_hud,visual_wuji_energy_hud}.png`。

## BUG-30 无极卡面三态不随当前阴阳切换，黄色阅读底遮住卡框

- **现象**：无极手牌的描述已按当前阳 / 阴 / 阴阳刷新，同一排卡的卡框却仍按乾、坤等固有极性混用蓝 / 橙；同时每张卡的标题与描述区被大块米黄色阅读底盖住，卡框美术只剩外圈可见。
- **解决状态**：已解决
- **猜测原因（1）**：`InGame._frame_for_definition()` 只读 `CardDefinition.frame_state()`（固有 `polarity`），而描述读 `Battle.card_display_mode()`（当前路）；上一轮为复杂卡框新增的 `TextBackdrop` / `TitleBackdrop` 为近不透明米黄色，描述底 `(8,36,204,274)` 覆盖卡面约 79.4%。
  - 检测：**已证实**（读码确认取图两套口径；用户附图显示描述全为阳路而卡框混色；阅读底配置与面积实测）。
  - 处理：新增 `CardDefinition.frame_state_for_mode()`，`InGame` 统一按当前阴阳解析手牌 / 飞行 / 弃牌选中 / 选卡层 / 局内牌堆弹层；提取 / 退还时用 `CardView.set_frame_texture()` 原地换框；局外仍用固有 `frame_state()`；删除两层阅读底节点、配置与死字段，改为按角色的 2px 浅羊皮纸色细描边，标题 24 / 描述 17 与文字区不变。详见决策 #287。
- **验证**：定向 8 项 PASS（日志 `077971ef`）；全量 **48 PASS / 0 FAIL / 0 TIMEOUT / 0 NOT_RUN**（日志 `94415bb1`）；`--import` 退出码 0、错误行 0；旧阅读底扫描 0 命中；`readme.md` 未改。截图 `.plan-mode/screenshots/visual_wuji_hand_states.png`（阴 / 阳 / 阴阳三排手牌）、`visual_wuji_cards_clean.png`（无阅读底三态 1:1 卡面）、`visual_wuji_viewer_states.png`（局内弹层跟随当前阴阳 / 局外组牌静态对照）。

## BUG-31 无极卡面偏小、外侧白边、文字压框与卡面文案溢出

- **现象**：无极卡面在卡组 6 列里只有 176×256，卡框贴图外沿带一圈不透明白底；标题贴着顶框、描述贴着左右框，长描述压到底部菱形纹饰；卡组 / 牌堆短描述与选卡层文案还会在底部被裁掉。
- **解决状态**：已解决
- **原因**：
  - 卡面基准是 220×320，卡组按 6 列 ×0.8 显示；无极三张正式卡框的白色底是贴图内实际像素，不是透明边。
  - 默认标题区 `(4,0,212,34)`、描述区 `(12,40,196,268)` 没有按卡框内缘收口；无极没有独立的 `role_title_rects` / `role_description_rects`。
  - 实测 17px 字号下三路描述最长 241px、`description_short` 最长 266px（`gen`），而当时无极描述框只有 248px 高；选卡覆盖层与弃牌选中还直接画完整 `description`（最长 439px）。
- **处理**：
  - 基准放大到 `242×372`，7 张卡框贴图统一重采样；无极三态由 `tools/process_role_form_assets.py` 去掉与边缘连通的白色底（内部云纹保持不透明），其它卡框不误删内部。
  - 新增无极文字安全区 `Title (44,20) 154×34`、`Description (24,54) 194×266`；默认与网瘾几何按新尺寸重排；标题 24 / 描述 17 不缩小。
  - 卡组编辑 / 局内牌堆查看改为 **5 列、242×372、scale 1.0**（宽 1282 ≤ 1300）；手牌改为 193.6×297.6（底边距 12）、被动缩略图比例 0.36 且水平居中、被动详情 `(104,584) 242×372`、弃牌选中 193.6×297.6、山海录 scale 0.71。
  - 弃牌选中改为当前路线描述；选卡覆盖层由 `InGame` 传入当前路线描述，直接调用时回落到 `description_short`，不再把完整三路文案塞进卡面。
  - 新增 `tests/wuji_card_face_layout_smoke.gd` 覆盖所有无极卡牌的三路线与短描述。
- **验证**：`--import` 退出码 0、错误行 0；定向 14 项 PASS（日志 `ce5581ae`）；全量 **49 PASS / 0 FAIL / 0 TIMEOUT / 0 NOT_RUN**（日志 `7b0204bf`）；新布局测试 **40 条用例**（三路 30 + 短描述 10），最长 **266.0px / 266px**（`gen/short`）；7 张卡框均 242×372，无极三态四角 alpha 0、中心 alpha 255；`readme.md` 未改。截图 `.plan-mode/screenshots/visual_wuji_deck_editor_large.png`、`visual_wuji_cards_large.png`、`visual_wuji_hand_viewer_large.png`。详见决策 #288。

## BUG-32 无极 bug 单：意图数字遮挡、格挡数字重叠、感电 / 流血特效、伤害预览、阴阳状态与秘技解封提示

- **现象**：① 怪物有附加意图且攻击为多段时，攻击数值被 AdditionalIntent 图标遮住；② 同一次承伤的「格挡」与伤害数字重叠，伤害数字用的是红色；③ 震·阴阳的惊雷启蛰没有给怪物上感电特效；④ 流血特效血珠相对小体型怪物过大；⑤ 敌人属性降低 / 减伤后意图伤害数字不刷新；⑥ 出牌后阴阳状态总是回到阳；⑦ 秘技悬浮提示看不到解封条件。
- **解决状态**：已解决
- **猜测原因（1）**：`Value` 标签写多段文本后没有按 `get_minimum_size()` 量宽，右移后落到了右侧 `ExtraIntentN` 下方；格挡数字与伤害数字使用同一公式 `local_center - Vector2(w/2, 40)`；`thunder_dormancy` 没有绑定 `status_shock_fx.gd`；`status_bleed_fx.gd` 的 4.0 / 1.1 / 4.5 半径写死在 `_draw()` 且 `min_scale = 0.5`；`_enemy_damage_after_modifiers()` 没算属性降低 / 减伤，这两项只加在 `_apply_enemy_action()` 里，预览链看不到；`_apply_card_state_markers()` 定义了却从没被调用；`_ultimate_dynamic_tooltip()` 输出超过一行的长句，而系统 tooltip 的 Label 不自动换行，文本被屏幕边缘裁掉。
  - 检测：**已证实**（逐条读码；真窗口探测到的秘技 tooltip 宽 1312px 超出屏幕）
  - 处理：`_refresh_enemy_intent_display()` 在设置文本后按最小尺寸量宽并把 `Value` 右下角贴主图标右下角；伤害 / 格挡 / 回血颜色与 `combat_number_block_vertical_offset = -42` 进 `InGameSettings` 与 `data/in_game_settings.tres`，格挡固定上移；`data/status_fx_settings.tres` 新增 `thunder_dormancy` → `status_shock_fx.gd` 绑定；流血 `drop_radius` / `drop_highlight_radius` / `pool_radius` 提为导出并以 `parameter_overrides` 取 2.4 / 0.7 / 2.8，`min_scale` 0.5 → 0.3；把属性降低 / 减伤移入 `_enemy_damage_after_modifiers()` 使预览与结算共用；在 `play_card()`、`release_aim()` 的目标路和三选一路调用 `_apply_card_state_markers(card)`；`_wrap_ultimate_tooltip()` 按 28 字折行（优先标点），静态与动态 tooltip 都走它。
- **回归断言**：`tests/combat_indicators_smoke.gd`、`tests/in_game_smoke.gd`、`tests/status_fx_smoke.gd`、`tests/wuji_cards_smoke.gd` 均补了对应断言。
- **验证**：全量 `tools/run_smoke_tests.ps1` **49 PASS / 0 FAIL / 0 TIMEOUT / 0 NOT_RUN**；`git diff --check` 通过；`readme.md` 未改。详见分支决策 98 #1。

## BUG-33 网瘾少年能量图标旋转 / 临时电量优先级 / 悬浮框偏移，敌人状态被手牌遮挡

- **现象**：① 网瘾少年局内电量图标持续旋转；② 消耗电量时临时电量与永久电量优先级错误；③ 能量图标悬浮提示框相对图标偏移；④ 部分敌人的状态图标被手牌遮挡。
- **解决状态**：已解决
- **猜测原因（1）**：`_apply_energy_spin_layout()` 用副能量名和能量贴图判定旋转，误把 Wanyin 当成无极；`_pay_wangyin_card_cost()` 只扣 `energy`，未同步 `temporary_energy`；`_show_energy_tip()` 用旋转后的 `get_global_rect()` 定位；敌人 `StatusIcons.z_index = 1`，与悬浮手牌的 `z_index = 1` 同层。
  - 检测：**已证实**（逐条读码；实机截图与回归断言一致）
  - 处理：整鱼旋转 / 圆点模式只保留给 `wuji`，Wanyin 恢复普通双能量数字显示；主电量支付先减临时电量再减永久电量（保留回合电量优先）；提示框改用父节点变换与按钮本地矩形计算不受旋转影响的锚点；`StatusIcons.z_index` 提到 2。
- **回归断言**：`tests/in_game_smoke.gd` 增加 Wanyin 静止 / 双按钮 / 提示框断言与卡组图标断言；`tests/wangyin_cards_smoke.gd` 增加临时电量优先扣减断言；`tests/combat_indicators_smoke.gd` 增加状态图标层级断言。
- **验证**：`--import` 退出码 0、错误行 0；`wangyin_cards` PASS（日志 `f79882fc`）、`combat_indicators` PASS（日志 `065e8803`）、`in_game` PASS（日志 `3e2cf048`）；全量 **52 PASS / 0 FAIL / 0 TIMEOUT / 0 NOT_RUN**（日志 `eb99c779`）；视觉截图 `.plan-mode/screenshots/visual_wangyin_energy_tip.png`、`visual_enemy_status_over_hand.png`。

## BUG-34 能量枯竭归零后超额出牌只扣污染、牌面效果不结算

- **现象**：能量枯竭层数归零后继续打出非被动牌，只受到最大污染值 5% 的反噬（扣护盾 / 污染），牌面效果没有结算。
- **解决状态**：已解决
- **猜测原因（1）**：`_apply_energy_depletion_overplay_damage()` 只要成功扣血就返回 `true`，而 `play_card()`、`release_aim()` 与三选一分支都把它当成“出牌终止”的早退条件，导致 `_apply_effects()` 被跳过；同时函数内没有调用 `_check_combat_end()`，反噬致死也不会结束战斗。
  - 检测：**已证实**（逐条读码；`play_card()` 与 `release_aim()` 均在 `_apply_effects()` 前按反噬返回值提前 `return true`，反噬函数末尾固定返回 `true` 且无胜负检查）
  - 处理：反噬函数在 `_notify_player_damaged()` 后返回 `_check_combat_end()`，语义改为“本次反噬是否结束战斗”；未结束（含护盾完全吸收）时继续 `_apply_effects()`，反噬致死时才走早退收尾并中止牌面效果。
- **回归断言**：`tests/battle_smoke.gd` 增加超额出牌仍造成 4 点伤害、污染 +5、护盾完全吸收仍生效、反噬致死判负且敌人生命不再变化四类断言。
- **验证**：`battle` 定向 **1 项 PASS**（日志 `141ea11b`）；全量 **53 项 PASS / 0 FAIL / 0 TIMEOUT / 0 NOT_RUN**（日志 `0c0e6718`）；静态验收 `.plan-mode/energy_depletion_acceptance.py` 见 `.plan-mode/P0-EXEC.yml`。详见决策 #296。

## BUG-35 阴阳倒转按钮在提取能量后仍是灰的，要举手牌再取消才亮

- **现象**：选「阴阳倒转」后直接提取 1 点能量，秘技按钮仍禁用；必须拿起一张手牌再取消，按钮才亮。
- **解决状态**：已解决
- **猜测原因（1）**：`Battle.can_use_ultimate()` 对阴阳倒转要求 `_extracted_points > 0`；提取 / 放回走 `InGame._refresh_energy_gesture_hud()`，只刷新了提取视图 / 状态图标 / 手牌描述，没有刷新 `UltimateButton.disabled`；举手牌再取消会走完整 `_refresh_battle_hud()`。
  - 检测：**已证实**（读码 + `in_game_smoke` 复现：提取后 `disabled` 仍为 true）
  - 处理：抽出 `InGame._refresh_ultimate_button()`（disabled + 冷却计数 + tooltip），在 `_refresh_energy_gesture_hud()` 末尾调用；`_refresh_battle_hud()` 复用同一入口。
- **回归断言**：`tests/in_game_smoke.gd` 起真实无极战斗：未提取时禁用；单击阴半区提取 1 点后按钮直接可用。
- **验证**：`in_game` 定向 PASS；截图 `.plan-mode/screenshots/fix_yinyang_button_{disabled,ready}_hud.png`。详见决策 #304。

## BUG-36 乾·阴「潜龙」没有效果，应在敌方回合结束后按伤害结算

- **现象**：打出乾·阴后，敌方回合结束没有按本回合伤害回响；旧的「潜龙·守」受伤转潜龙·攻也看不到结算。
- **解决状态**：已解决
- **猜测原因（1）**：`damage_dealt_this_round` 只在群体伤害 / 直伤 / 引爆三处手动累加，普通单体 `DAMAGE` 等掉血路径没计入。
  - 检测：**已证实**（`grep damage_dealt_this_round` 仅 3 处累加）
  - 处理：累计移到 `_damage_enemy()` / `_damage_enemy_direct()` 的实际掉血 `health_loss` / `lost`，删掉三处手动累加防重复；`_tick_hidden_dragon_attack()` 仍在敌方回合结束直接对全体结算 X%。
- **猜测原因（2）**：旧「潜龙·守」在 `_player_take_damage()` 给敌人加 `hidden_dragon_attack`，但全仓没有该状态的伤害结算代码。
  - 检测：**已证实**（grep 只有赋值与回合 tick）
  - 处理：删掉该旧挂钩；潜龙·守状态仍作为百分比标记，由敌方回合结束的统一回响结算。
- **回归断言**：`tests/wuji_cards_smoke.gd`：震·阳 12 点实际掉血后用 1 点阴打乾·阴 → 潜龙 40%，跳过敌方行动后敌方掉 `floor(12×40%)=4` 点。
- **验证**：`wuji_cards` 定向 PASS。详见决策 #304。

## BUG-37 巽·阴阳「巽风逐影」看不见残影、也不知道残影血量

- **现象**：打出巽·阴阳后只有日志写着召唤残影，战场上没有虚影，也看不到残影还剩多少血。
- **解决状态**：已解决
- **猜测原因（1）**：`Battle` 只有 `clone_health` / `clone_efficiency_percent` 两个数值，`InGame` 没有建立任何残影显示节点。
  - 检测：**已证实**（`grep clone` 在 `in_game.gd` 无业务命中）
  - 处理：`Battle` 新增 `clone_max_health`（召唤时设为初始生命）；`InGameSettings` 新增 `clone_shade_*` 配置；`Battlefield/PlayerClone` = 半透明立绘 + 头顶血条（「风像残影」/「生命 X/Y」），`clone_health <= 0` 隐藏；随 `player_status_changed` 刷新（召唤与替玩家受伤都会 emit）。
- **回归断言**：`tests/in_game_smoke.gd`：初始隐藏；巽·阴阳后可见且血条为「生命 10/10」；扣 3 点后为「生命 7/10」；归零隐藏。
- **验证**：`in_game` 定向 PASS；截图 `.plan-mode/screenshots/fix_clone_shade_{spawn,absorb}*.png`。详见决策 #304。

## BUG-38 阴·申命描述改为「下一张打出的卡额外打出一次…附带1点同属性能量」

- **现象**：卡面写「下一张卡额外打出一次…附带1点阴」，要求改为强调「打出的卡」与「同属性能量」。
- **解决状态**：已完成（文案需求变更）
- **处理**：`data/cards/xun.tres` 的 `description` / `description_short` / `description_yin` 与 `data/status_catalog.tres`「申命」词条同步；`tests/deck_editor_smoke.gd` 的期望全文同步。机制仍为「额外一次附带等同于注入点数的同属性能量」。
- **验证**：`deck_editor` 定向 PASS；截图 `.plan-mode/screenshots/fix_xun_card_text.png` 中短描述 / 阴路 / 阴阳路三种卡面都完整不溢出。详见决策 #304。

## BUG-39 现世本我把能量枯竭从 3 变成 1

- **现象**：一念开局 3 层能量枯竭，打出「现世本我」后变成 1。
- **解决状态**：已解决
- **猜测原因（1）**：`MODIFY_CARDS_PER_TURN` 把「本回合出牌数 +1」写成 `player_energy_depletion = maxi(player_energy_depletion - extra_cards, 0)`；打出先扣 1（3→2），效果又减 1（2→1）。
  - 检测：**已证实**
  - 处理：改为 `player_energy_depletion += extra_cards`（消耗 1 + 效果 +1 → 回到 3）。
- **回归断言**：`tests/battle_smoke.gd`：一念打出「现世本我」后能量枯竭回到 3。
- **验证**：`battle` 定向 PASS。详见决策 #304。

## BUG-40 一念使用秘技后没有进入 CD，且 Boss 被直接秒杀

- **现象**：一念使用秘技后冷却没有生效；另一项秘技一开战就把 Boss 秒杀。
- **解决状态**：已解决
- **猜测原因（1）**：净世无量劫数据缺 `ultimate_cooldown_rounds`（默认 0 → 有效值 1），下回合即恢复。
  - 检测：**已证实**（读 tres + `_ultimate_rounds_remaining()` 取 `maxi(..., 1)`）
  - 处理：补 `ultimate_cooldown_rounds = 3`，解锁说明写明「冷却 3 回合」。
- **猜测原因（2）**：罗刹焚世炎 `RAKSHA_BURN` 的「已损失污染值」写成 `pollution_max - pollution`（剩余生命），开局污染 0 时给出 20 + 100 = 120 点直伤。
  - 检测：**已证实**
  - 处理：改为 `maxi(pollution, 0)`（当前累计污染值），灼烧按同一值计算。
- **回归断言**：`tests/ultimate_smoke.gd`：污染 0 时只造成基础 20 点伤害、5 层灼烧；污染 30 时 20+30=50 伤害、11 层灼烧；净世冷却 3 回合内即使进度重新满足也不可再放，满 3 回合后恢复。
- **验证**：`ultimate` 定向 PASS。详见决策 #304。

## BUG-41 禅心悟道打出后没有进入消耗牌堆
- **现象**：打出进化禅心悟道（道化菩提 / 道化阎罗）后，卡回到弃牌堆继续循环，与描述「跳过本回合并消失」不符。
- **猜测原因（1）**：`CardPiles.exhaust_card()` 全工程无调用方——消耗牌堆机制从未接线，打出的牌一律进弃牌堆。
  - 检测：**已证实**（探针实测：道化菩提打出后 弃牌堆=1 / 消耗堆=0）。
  - 处理：新增 `CardPiles.exhaust_from_discard(card)`；`chanxin_skip` 分支在 `end_turn()` 前把卡从弃牌堆搬进消耗牌堆并记日志「消失，进入消耗牌堆」。
- **范围裁定（用户确认）**：只进化卡消耗；基础禅心悟道描述无消失条款，保留循环提供觉醒，描述不改。
- **回归断言**：`tests/battle_smoke.gd`：道化菩提打出后 `exhaust_pile` 恰 1 张且弃牌堆不含；基础禅心悟道打出后仍在弃牌堆、消耗堆为 0。
- **验证**：`battle` 定向 PASS；HUD 消耗牌堆计数 = 1（`.plan-mode/screenshots/fix_daohua_exhaust_hud.png`）。详见决策 #305。

## BUG-42 现世本我进化后效果和没进化一样
- **现象**：打出进化后的现世本我（来生预取 / 往生溯回），效果仍是基础「抽2张选1张弃掉」。
- **猜测原因（1）**：三选一「打出选中卡」路径不设置 `_current_cast_card` / `_is_settling`，收尾不走 `_finish_card_resolution()`；现世本我族卡靠 `_current_cast_card` 分流进化行为，为空就落回基础分支。
  - 检测：**已证实**（探针：往生溯回打出后自己就在弃牌堆候选里，选中自己打出 → `awaiting_xianshi=true`、日志「现世本我：请选择 1 张弃掉」；用户确认场景）。
  - 处理：选中卡按「正常出牌」完整结算——先入弃牌堆、归还外层未选中的牌（防嵌套 `_play_choice_cards` 清空丢牌），再设结算闸门与 `_current_cast_card`，用 `_finish_card_resolution()` 收尾。
  - 效果：选中往生溯回 → 按其真实效果再次进入三选一（每次占 1 行动）；选中普通卡与正常出牌结算一致。
- **回归断言**：`tests/choice_cards_smoke.gd`：往生溯回自选打出后 `awaiting_play_choice=true` 且 `awaiting_xianshi=false`；第二轮打出后退出等待、四牌堆总数守恒。
- **验证**：`choice_cards` / `card_choice_ui` / `battle` / `card_effects` / `card_piles` / `in_game` 定向全 PASS；全量 58 项 PASS。自选后再入三选一截图 `.plan-mode/screenshots/fix_wangsheng_selfpick_{first,again}.png`。详见决策 #305。

## BUG-43 敌人意图伤害归零后显示数字 / 意图图层压住界面
- **现象**：敌人攻击意图被属性降低等压到 0 后，意图上仍显示「0」（用户报告）；意图图标层级过高，会盖住 HUD / 瞄准卡 / 选卡覆盖层。
- **猜测原因（1）**：数值标签刷新时未显式隐藏空文本（`_refresh_enemy_intent_display` 只写 `value.text`）；`intent.z_index = 1` 高于 z=0 的 HUD / 瞄准层 / 覆盖层。
  - 检测：**已证实**（探针：长右「悲鸣」8 → 属性降低 100% 后 `Battle.enemy_intent_display_value()` 返回空串，但标签控件未显式隐藏；意图 `z_index=1`，各覆盖层 z=0）。用户提到的「显示 0」在探针里未能复现，按防御修法处理。
  - 处理：`value.visible = not value.text.is_empty()`；`intent.z_index = 0`（同 z 时按树序仍在敌人立绘之后、头顶位置不变）。
- **回归断言**：`tests/combat_indicators_smoke.gd`：意图 `z_index == 0`；100% 属性降低后 `Value.text == ""` 且 `visible == false`；恢复伤害后重新可见；多段 0 同样不显示。
- **验证**：`combat_indicators` PASS。详见决策 #306。

## BUG-44 角色选择界面缺少新手教程
- **现象**：首次进入角色选择界面时，各按钮没有说明，新玩家不知道每个按钮的作用。
- **处理**：`TutorialSettings.role_select_steps` + `data/tutorial_settings.tres` 7 步（角色方框 / 左右切换 / 角色信息 / 秘技 / 卡组编辑 / 开始战斗 / 返回）；`RoleSelect` 在教程模式首次进入创建 `TutorialOverlay` 逐步高亮并说明；走完或跳过记 `role_select_tutorial_seen`（SaveManager，含测试内存覆盖）；「重新观看新手教程」一并重置；非教程模式不创建。
- **回归断言**：`tests/role_select_tutorial_smoke.gd`：步骤覆盖全部按钮锚点且有非空矩形；推进到结尾后关闭并记已看过；已看过/非教程模式不弹。
- **验证**：`role_select_tutorial`、`role_select` PASS；截图 `.plan-mode/screenshots/fix306_role_tutorial_{1,5}.png`。详见决策 #306。

## BUG-45 首次点击「开始游戏」没有开场演出
- **现象**：第一次点「开始游戏」直接进地图，没有开篇背景故事字幕与朗读；用户要求 Esc 跳过、后续不再出现、设置里可让下一次点击播放。
- **处理**：新增 `scripts/opening_cinematic.gd`（`OpeningCinematic`：全屏暗底 + `preface_text` 字幕滚动 + 「按 Esc 跳过」，底部为提示留空带）；`assets/audio/voice/opening_narration.mp3`（edge-tts `zh-CN-YunjianNeural` 男声合成，425 字，约 97 秒）；`AudioManager` 旁白通道；`SaveManager` `opening_seen` / `opening_replay_pending`（含测试内存覆盖）；`MainMenu._begin_start_game()`；设置页「播放下次开场」。
- **回归断言**：`tests/opening_cinematic_smoke.gd`：首次点击播开场、字幕载入序章原文、旁白开始播放、Esc 跳过记已看过并停止旁白、后续点击不播、设置重播只播一次。
- **验证**：`opening_cinematic`、`main_menu` PASS；截图 `.plan-mode/screenshots/fix306_opening_story*.png`。详见决策 #306。

## BUG-46 奇遇界面看不到卡组与当前污染值
- **现象**：奇遇弹窗里没有卡组查看入口，也看不到当前污染值。
- **处理**：`EventPopup` 顶部信息条——左上「卡组」按钮发 `deck_view_requested`（`InGame._on_event_deck_view_requested()` 打开 `CardCollectionViewer` 显示本场开局卡组）、右上「污染值 X / Y」（`pollution_format`）；`EventPopupSettings` 新增 `overlay_top_bar_font_size` / `overlay_top_bar_margin` / `deck_button_text` / `pollution_format`；标签不接鼠标。
- **回归断言**：`tests/event_popup_smoke.gd`：`PollutionLabel.text == "污染值 85 / 100"`、点击 `DeckButton` 发 `deck_view_requested`。
- **验证**：`event_popup`、`event_popup_all`、`in_game` PASS；截图 `.plan-mode/screenshots/fix306_event_ui.png`。详见决策 #306。

## BUG-47 卡牌 / 秘技描述与实现不一致（全量审查）
- **现象**：审查 138 张卡 + 7 个秘技，发现 6 处描述与实现冲突。
- **处理（只改描述，不改实现数值）**：
  1. `yinian_wangsheng`：删「，该牌不计出牌数」（决策 #210 已改实现，描述遗留）。
  2. `yinian_xianshi`：基础「另1张留在手牌」；神「来生预取：…选1张加入手牌」；魔「往生溯回：…选1张打出」。
  3. `yinian_passive_fati`：属性增幅 25%→20%；75% 注明每回合削减敌人 20% 属性；100% 补「单体伤害+50%」。
  4. `yinian_passive_luocha`：去掉未实现的「75%回血」；100% 写明「25%吸血」。
  5. `yinian_luocha`：灼烧写明 `5 + floor(已损失污染值/5) + floor(敌人已损失生命值/5)`。
  6. `yinian_jingshi_wuliangjie`：「最少施加5层」→「至少额外施加5层」。
- **审查范围与结论**：138 张卡（实际卡组/卡池引用 58 张）+ 7 个秘技（6 个文件 + 无极内联「八卦归道」）；卡牌效果均走 `effects` 的 `Kind` 分支或 `role_action_id` 的 battle.gd 分支；除上述 6 条外未发现新的数值冲突。已知既存差异（网瘾三张抽牌卡 kind 40、`_apply_generic_status` 未知状态）不在本次范围。审查底稿 `.plan-mode/audit_cards.txt`。
- **验证**：`card_effects`、`deck_editor`、`ultimate`、`yinian_yunlan_card_face_layout`、`choice_cards`、`card_choice_ui`、`battle`、`new_roles`、`new_cards` 全 PASS。详见决策 #306。
