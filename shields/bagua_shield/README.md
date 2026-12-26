# 八卦护盾 Bagua Shield

一圈刻着**八卦**（乾 兑 离 震 巽 坎 艮 坤）的金色符阵，立在角色身前缓慢旋转。
侧视：盘面被压成一个椭圆（不是正圆），像一面立在角色侧前方的圆盘。

- 纯 2D：4 个 Sprite2D（金晕 / 外层符阵 / 主体符阵 / 受击涟漪），**不需要 shader、不需要粒子、不需要 autoload**
- 黄墨色不发光：套泛光会变回"能量罩"，见下面第 1 条坑
- 只在 Godot 4.7.2 上验证过（4.2+ 的 Sprite2D / Tween 接口没变化）

## 目录

    bagua_shield/
    ├─ bagua_shield.tscn      根节点 BaguaShield（挂脚本）
    ├─ bagua_shield.gd        对外接口 + 旋转驱动
    ├─ art/
    │  ├─ bagua.png           金黄，浅底用
    │  ├─ bagua_light.png     亮金，深底用
    │  ├─ bagua_halo.png      金晕（主体模糊一圈）
    │  └─ ripple.png          受击涟漪
    └─ README.md

## 接入（3 步）

1. 把整个 `bagua_shield/` 拖进项目，比如放到 `res://bagua_shield/`。
2. 打开 `bagua_shield.tscn`，把它**拖成角色节点的子节点**，
   位置摆到角色**右侧前方**（例：`Vector2(150, -180)`，跟着角色走就行）。
3. 代码里：

       @onready var shield := $BaguaShield      # 或者 preload 实例化
       shield.activate()                        # 开盾
       shield.hit(1.0)                          # 被攻击
       shield.deactivate()                      # 收盾

## 接口

| 方法 | 说明 |
|---|---|
| `activate(duration := 0.30)` | 淡入 + 从小转大 + 起势涟漪 |
| `deactivate(duration := 0.26)` | 淡出后隐藏，可重复调用 |
| `hit(strength := 1.0)` | 转速被"撞快"一下、回弹、涟漪外扩。strength 1~3 可加重 |
| `set_quality(0/1/2)` | 0 全开；1 去掉外层符阵；2 再去掉金晕 |
| `is_active() -> bool` | 当前是否开着 |

## 可调参数（选中 BaguaShield 节点在检查器里改）

| 参数 | 默认 | 作用 |
|---|---|---|
| `spin_speed` | 32 | 主体旋转速度（度/秒，正=顺时针） |
| `far_spin_speed` | -11 | 外层符阵转速（反向慢转，做出两层符阵的层次） |
| `ellipse_ratio` | 0.20 | **侧视压扁**：1.0=正圆，0.20=侧看盘面；改成 0.3 更"侧" |
| `diameter` | 0.62 | 整块符阵大小（相对 1024 贴图；1.0≈1024px） |
| `active_alpha` | 1.0 | 开盾后的整体不透明度 |
| `wobble` | 0.008 | 呼吸幅度，0 = 不呼吸 |
| `breath_speed` | 1.6 | 呼吸速度 |

## 深色场景

默认贴图是"金黄墨"，适合浅色/宣纸底。深色背景换成亮金那一套：

    $BaguaShield/Plane/Ring.texture     = preload("res://bagua_shield/art/bagua_light.png")
    $BaguaShield/Plane/RingFar.texture  = preload("res://bagua_shield/art/bagua_light.png")
    $BaguaShield/Plane/Halo.visible     = false      # 深底上的金晕容易糊

## 三个坑

1. **别套泛光**：这是墨色，Glow 一开就会变成发光的能量罩，国风味道全没了。要开就 `glow_intensity ≤ 0.3` 且 `hdr_threshold ≥ 1.0`。
2. **旋转的是 `Plane/Ring`，不是根节点**：根节点一转，`ellipse_ratio` 的压扁方向也跟着转，椭圆就会歪。压扁做在 `Plane` 上，里面的 Ring 自己转。
3. **`class_name BaguaShield` 别重复**：如果你项目里已经有同名类，删掉脚本第一行的 `class_name` 即可（不影响功能）。

## 性能

4 个 Sprite2D、无粒子、无 shader、无每帧贴图上传：稳态 4 个 draw call，和静止贴图同量级。