# 气流屏障 · QiBarrier

一个**侧视椭圆的气流屏障**：盘面是切向气流笔触，三层同图不同转速互相剪切，看起来像气在盘面上绕圈流动。纯 Sprite 实现，**不依赖 shader、autoload、粒子系统**，任何 Godot 4.x 项目拖进去就能用。

在 Godot 4.7.2 上验证过。

---

## 1. 三步接入

1. 把整个 `qi_barrier/` 文件夹拖进你的项目（例如放到 `res://qi_barrier/`，目录结构必须保持：`art/` 和两个文件同级）。
2. 把 `qi_barrier.tscn` 拖成**角色节点的子节点**，摆到角色右侧身前，例如：

   ```gdscript
   var barrier = preload("res://qi_barrier/qi_barrier.tscn").instantiate()
   barrier.position = Vector2(150, -180)   # 相对角色的位置
   add_child(barrier)
   ```
3. 用的时候：

   ```gdscript
   barrier.activate()      # 开（0.30s 淡入 + 轻微回弹）
   barrier.hit(1.0)        # 受击（转速被打乱、外扩涟漪、弹一下）
   barrier.deactivate()    # 关（0.26s 淡出）
   ```

`_ready()` 里默认是**隐藏**的，必须调 `activate()` 才出现。

---

## 2. 对外接口

| 方法 | 说明 |
|---|---|
| `activate(duration := 0.30)` | 淡入。可重复调用（会重开） |
| `deactivate(duration := 0.26)` | 淡出并复位到初始状态，可反复开关 |
| `hit(strength := 1.0)` | 受击：转速被踢快再回落、外扩涟漪、整体弹一下 |
| `set_quality(tier)` | 0=完整；1=关掉内层快转；2=只留主层 |
| `is_active() -> bool` | 当前是否开着 |
| `set_dark(on)` | 切换贴图：`false` 深墨（浅色底用），`true` 白气（深色底用） |

---

## 3. 参数（检查器里改，改完立刻生效）

| 导出变量 | 默认 | 作用 |
|---|---|---|
| `ellipse_ratio` | `0.20` | **侧视压扁比**：0.20 很侧（像斜立的圆盘）；0.46 斜立；1.0 就是正圆 |
| `diameter` | `0.66` | 整体大小 |
| `spin_speed` | `26.0` | 主体转速（度/秒，正=顺时针） |
| `shear_speed` | `-17.0` | 外层反向转速（剪出层次） |
| `fast_speed` | `44.0` | 内层快转速 |
| `active_alpha` | `1.0` | 整体不透明度 |
| `wobble` | `0.010` | 呼吸幅度 |
| `breath_speed` | `1.8` | 呼吸速度 |
| `use_light` | `false` | true = 启动即用白气贴图 |

**改完这几个值要调一下 `_apply_shape()`**（`ellipse_ratio` / `diameter` 只在初始化时写进节点缩放）——在检查器里改运行期数值不会自动重排，脚本里改完手动调一次即可。

### 想要更"侧"

把 `ellipse_ratio` 调小：0.15 会薄成一道弧形轮廓，0.20 是当前这版，0.30 偏"斜立的圆盘"。

### 想要更"气"

- 提高 `fast_speed`（比如 70）→ 内层跑得更快，层次更明显
- 把 `spin_speed` 和 `shear_speed` 设成**同向但差很多**（如 30 / 75）→ 变成整体的"扫风"而不是对剪
- 想加粒子（风里飘的碎屑）可以自己在下面挂 `GPUParticles2D`，记得勾 `local_coords`，否则角色一动粒子会掉在原地

---

## 4. 深色底 / 浅色底

这是**墨色**特效，两套贴图：

- 浅色（宣纸、米黄、白）→ `qi_barrier.png`（淡墨青灰，比背景暗）
- 深色（夜色、暗紫）或需要更醒目时 → `qi_barrier_bright.png`（由白气贴图透明度 ×1.8 生成，比背景亮且更实；原 `qi_barrier_light.png` 保留）

脚本用 `set_dark(true/false)` 切换，或者启动前把 `use_light` 设成 true。

---

## 5. 两个坑

1. **别开泛光（glow）**。墨色笔触一进 bloom 就会发白、变成"能量罩"，国风味立刻没了。深色底那种白气也建议只把 glow 阈值调到很高时用。
2. **压扁是施加在内层 `Plane` 上的**，所以别去旋转根节点——一转，压扁方向就跟着歪了。要整体倾斜就旋转父节点。

---

## 6. 结构

```
QiBarrier (Node2D, 脚本)
└─ Plane (Node2D)          ← 承载压扁（scale = diameter×ellipse_ratio, diameter）
   ├─ Ring (Sprite2D)      ← 主层，spin_speed
   ├─ RingShear (Sprite2D) ← 外层 1.14×，反向 sheli
   ├─ RingFast (Sprite2D)  ← 内层 0.855×，快转
   └─ Ripple (Sprite2D)    ← 受击涟漪，平时 alpha=0
```

4 张 Sprite 只用 3 张纹理（三层共用一张），3~4 个 draw call。

## 7. 文件

| 文件 | 说明 |
|---|---|
| `qi_barrier.tscn` / `qi_barrier.gd` | 场景与脚本（`class_name QiBarrier`） |
| `art/qi_barrier.png` | 浅底用墨色盘面 1024² |
| `art/qi_barrier_light.png` | 深底用白气盘面（原始版） |
| `art/qi_barrier_bright.png` | 提亮后的白气盘面，脚本 `set_dark(true)` 当前使用 |
| `art/ripple.png` | 受击涟漪 |