# 金光护体（薄边能量罩）

一枚罩住角色的**薄而淡**的金色能量罩：外圈一道细金边（当前默认只保留这圈薄边，罩内金色气流纹路与浮起光点默认关闭，需要时把 `flow_alpha` 调回 0.6~0.7、`motes_enabled` 设 true）。受击时薄边闪一下、外面扩一圈细涟漪。

- 纯 2D 贴图 + 内建 `GPUParticles2D`，**不依赖 shader、autoload、任何插件**
- 7 个节点、3 张图，稳态约 3 个 draw call
- 在 Godot **4.7.2** 上验证；4.2+ 应该都能用

```
jinguang/
├── jinguang.tscn
├── jinguang.gd          # class_name JinGuang
├── README.md
└── art/
    ├── aura.png         # 罩体：薄边 + 极淡壳 + 高光（1024²）
    ├── aura_light.png   # 深色背景用的亮金版
    ├── flow.png         # 金色气流纹路（球面投影的那几道带）
    ├── spark.png        # 浮起光点
    └── ripple.png       # 受击细涟漪
```

**3D 感是怎么来的**（想自己改贴图时有用）：
贴图不是"画一个圆"，而是逐像素把点还原成球面法线 `N=(nx,ny,nz), nz=√(1-E²)`，然后
① 用 `N·L` 做明暗（左上亮、右下暗）；
② 边缘用极窄的 fresnel 环（越薄的边越像"光在球面上掠过"）；
③ 再叠一圈**略微偏移、更淡的背面边**（双层边是 2D 里最便宜的体积提示）；
④ 气流带按球面纬度/经度坐标画，所以它在球的边缘会自动被压扁、向两侧弯。

---

## 1. 接入（3 步）

1. 把整个 `jinguang/` 文件夹拖进项目（例如 `res://jinguang/`）。
2. 打开角色场景，把 `jinguang.tscn` 实例化到**角色节点下面**（子节点）。
3. `position` 摆到身体中心，调 `width_px` 让它正好包住角色：

```gdscript
@onready var jin: JinGuang = $JinGuang

func 开护体() -> void: jin.activate()
func 受击() -> void: jin.hit(1.0)      # 0.6 轻 / 1.0 普通 / 1.6 重
func 关护体() -> void: jin.deactivate()
```

---

## 2. 接口

| 方法 | 说明 |
|---|---|
| `activate(duration := 0.32)` | 开：淡入 + 轻微鼓起 + 光点 + 一圈细涟漪 |
| `deactivate(duration := 0.26)` | 关：淡出并复位（与开启前逐像素一致，无残留） |
| `hit(strength := 1.0)` | 受击：薄边闪 + 气流加速 + 弹性回弹 + 涟漪 |
| `set_quality(0 / 1 / 2)` | 0 全开；1 去掉反向那层气流；2 只留薄边 |
| `is_active() -> bool` | 是否开着 |
| `set_dark(true)` | 深色背景换更亮的金版贴图 |

---

## 3. 调参

| 导出变量 | 默认 | 作用 |
|---|---|---|
| `width_px` | 420 | 罩的宽度（屏幕像素）；高度 = `width_px × height_ratio` |
| `height_ratio` | 1.55 | 竖向拉长倍数；正圆护罩设 1.0 |
| `active_alpha` | 0.90 | 整体浓度。**要"淡淡"就往下调到 0.6~0.8** |
| `breathe` / `breathe_speed` | 0.016 / 1.2 | 呼吸幅度与频率 |
| `flow_speed` | 16.0 | 金色气流流动速度（度/秒），负值反向 |
| `flow_alpha` | 0.0 | 气流纹路浓度，默认 0（只要外圈）；要气浪调到 0.6~0.7 |
| `rim_alpha` | 0.40 | 薄边强度；调大边就变亮（但厚度不变） |
| `use_light` | false | 深色背景改 true |
| `motes_enabled` | false | 罩面浮起的小光点（默认关） |

---

## 4. 三个坑

1. **别开太猛的泛光**。薄边的颜色已经接近纯白，泛光再叠会糊成白斑。项目里若有 glow，建议 `glow_intensity ≤ 1.2`、`hdr_threshold ≥ 0.95`。
2. **HDR 要开**（`rendering/viewport/hdr_2d=true`）：边缘金色亮度超过 1.0，靠 HDR 才不被削平。
3. **光点在代码里建**（`_build_motes()`），挂在护体根节点下、`local_coords = true`，角色移动会跟着走。若把护体挂到会改 `scale` 的容器下，光点会被拉伸——把 `motes_enabled` 设 false 即可。

---

## 5. 观感调整小抄

| 想要 | 改什么 |
|---|---|
| 更淡、更"若有若无" | `active_alpha` 0.6，`flow_alpha` 0.4 |
| 气流更明显 | `flow_alpha` 1.0，`flow_speed` 26 |
| 边更亮（但不厚） | `rim_alpha` 0.7 |
| 更像正球 | `height_ratio` 1.0，`width_px` 460 |
| 去掉气流浪，只要泡壳 | `flow_alpha` 0 |