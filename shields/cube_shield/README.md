# 镂空方盾（立方体群护盾）

一面由**约 30 个镂空小立方体**错落堆成的侧视椭圆护盾：每个方块是纯线框立方体，带半透明面和薄辉光，只做很小的左右摇摆；开盾时方块从四周聚拢成形，受击时整堆被撞散一下再弹回，外面泛一圈细涟漪。

- 纯 2D 自绘（`_draw()`）+ tween，**不依赖任何贴图、shader、autoload、插件**
- 单个节点，稳态 1 个 draw call 级别（逐块绘制约 100–200 次小绘制）
- 角度沿用「气流屏障」「金黄符阵」的侧视椭圆，但**略放宽**：`width : height = 0.36 : 1`
- 在 Godot **4.7.2** 上验证；4.2+ 应该都能用

```
cube_shield/
├── cube_shield.tscn
├── cube_shield.gd      # class_name CubeShield
└── README.md
```

---

## 1. 接入（3 步）

1. 把整个 `cube_shield/` 文件夹拖进项目（例如 `res://cube_shield/`）。
2. 打开角色场景，把 `cube_shield.tscn` 实例化到**角色节点下面**（子节点或同级都行）。
3. `position` 摆到身体一侧，调 `size_px` 让它正好挡住角色：

```gdscript
@onready var shield: CubeShield = $CubeShield

func 开盾() -> void: shield.activate()
func 受击() -> void: shield.hit(1.0)      # 0.6 轻 / 1.0 普通 / 1.6 重
func 收盾() -> void: shield.deactivate()
```

---

## 2. 接口

| 方法 | 说明 |
|---|---|
| `activate(duration := 0.34)` | 开：方块聚拢成形 + 淡入 + 轻微鼓起 |
| `deactivate(duration := 0.26)` | 关：方块散开淡出，结束后自动隐藏 |
| `hit(strength := 1.0)` | 受击：方块沿径向被撞开、边线闪亮、弹性回弹 + 涟漪 |
| `set_quality(0 / 1 / 2)` | 0 全开（带面+辉光）；1 去掉面填充、保留辉光线框；2 只留线框（最省） |
| `is_active() -> bool` | 是否开着 |
| `set_dark(true)` | 深色背景换亮青线框贴色（默认宣纸底用墨青） |

---

## 3. 调参

| 导出变量 | 默认 | 作用 |
|---|---|---|
| `size_px` | 560 | 盾的高度（像素）；宽度 = `size_px × ellipse_ratio`（默认约 202px） |
| `ellipse_ratio` | 0.36 | 侧视椭圆宽高比；0.20 回到旧窄盾，0.5~0.7 更"正对镜头" |
| `cube_size` | 46 | 单个立方体边长 |
| `spacing` | 1.30 | 方块间距（相对 `cube_size`，越小越密、越多；1.30 块间留缝不互相压线） |
| `active_alpha` | 1.0 | 整体浓度 |
| `spin_speed` | 14 | 每个方块左右摇摆的幅度（度）；设 0 = 完全静止 |
| `wobble` / `breath_speed` | 0.012 / 1.6 | 整体呼吸幅度与频率 |
| `use_light` | false | 深色背景改 true |

---

## 4. 两个坑

1. **别把 `size_px` 设得太大**。方块数量随面积增长，`size_px` 从 560 到 900 方块数会翻倍；手机端建议 `size_px ≤ 480`。
2. **每个方块是按整齐网格摆的**（不是随机撒点），所以看起来整整齐齐成一面；如果想更散，改 `_rebuild()` 里的 `spacing` 与 `jitter` 即可，但别改得太小否则方块会互相盖住变糊。

---

## 5. 观感调整小抄

| 想要 | 改什么 |
|---|---|
| 更薄更侧 | `ellipse_ratio` 0.16 |
| 更宽更像盾牌正脸 | `ellipse_ratio` 0.45，`size_px` 520 |
| 方块更多更碎 | `cube_size` 34，`spacing` 1.10 |
| 方块更大更少 | `cube_size` 54，`spacing` 1.30 |
| 更亮/更炫 | `active_alpha` 1.0，`set_dark(true)` |
| 只要线不要面 | `set_quality(1)` |
