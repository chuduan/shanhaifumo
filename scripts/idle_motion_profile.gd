extends Resource
class_name IdleMotionProfile

## 单个「待机动态」档位的参数（纯显示，不影响战斗数值）。
## 所有位移/缩放都在 shader 顶点阶段完成：以**底边**为轴呼吸，整体上浮/下沉。
##
## **循环**：漂浮与摆动每 `loop_period` 秒走完一个完整周期，呼吸走 `breath_cycles`
## 个周期；所有分量都以 `loop_period` 为最小公倍数，所以 `loop_period` 秒后画面
## 与开头完全一致，可以无缝循环播放（预览录像也只截一个完整循环）。


## 一个完整循环的时长（秒）。所有档位共用同一循环时长，同屏多只怪也能一起循环。
@export var loop_period: float = 4.8
## 一个循环内的漂浮次数（1 = 上下一次；必须为正整数）。
@export var bob_cycles: int = 1
## 一个循环内的呼吸次数（整数）。
@export var breath_cycles: int = 2
## 一个循环内的摆动次数（1 = 左右各一次）。
@export var sway_cycles: int = 1

## 整体上下漂浮的像素幅度（0 = 不漂浮）。
@export var bob_amplitude: float = 0.0
## 以底边为轴的呼吸伸缩比例（占图片高度的比例，0.02 = 2%）。
@export var breath_amount: float = 0.0
## 顶部相对底部的左右摆动像素幅度（0 = 不摆动）。
@export var sway_amount: float = 0.0
