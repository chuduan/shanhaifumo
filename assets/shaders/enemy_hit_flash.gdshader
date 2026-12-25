// 战斗单位 shader：**受击闪白** + **待机动态**（呼吸 / 漂浮 / 轻微摆动）。
//
// 用法：Material 挂到角色/敌人节点（`StandingSprite`）上。
// - 受击闪白：脚本用 `flash_strength`（0~1）驱动，平时为 0，命中瞬间推到 1 再衰减，
//   见 scripts/enemy_hit_feedback.gd；
// - 待机动态：脚本按档位设置 `idle_*` 一组 uniform，见 scripts/idle_motion_settings.gd；
//   位移与呼吸都在**顶点阶段**完成，只变形图片本身，不改节点 position/scale，
//   所以血条 / 名称 / 状态图标 / 意图框这些子节点不会跟着动。
shader_type canvas_item;

uniform vec4 flash_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float flash_strength : hint_range(0.0, 1.0) = 0.0;

// ---------------- 待机动态（由 StandingSprite 设置） ----------------
// 所有分量都是 sin(TAU * 整数倍 * 循环进度)：一个 loop_period 后完全回到起点，
// 所以动画可以无缝循环播放；不同单位只是相位不同，周期相同。
uniform float idle_enabled = 0.0;
uniform vec2 idle_sprite_size = vec2(0.0, 0.0);
uniform float idle_phase = 0.0;
uniform float idle_loop_period = 4.8;
uniform float idle_bob_cycles = 1.0;
uniform float idle_breath_cycles = 2.0;
uniform float idle_sway_cycles = 1.0;
uniform float idle_bob_amplitude = 0.0;
uniform float idle_breath_amount = 0.0;
uniform float idle_sway_amount = 0.0;

void vertex() {
	if (idle_enabled > 0.5 && idle_sprite_size.y > 0.5) {
		float progress = (TIME + idle_phase) / max(idle_loop_period, 0.001);
		// 1) 呼吸：以底边（idle_sprite_size.y）为轴纵向伸缩。
		float from_bottom = idle_sprite_size.y - VERTEX.y;
		float breath = sin(TAU * progress * max(idle_breath_cycles, 1.0));
		VERTEX.y = idle_sprite_size.y - from_bottom * (1.0 + idle_breath_amount * breath);
		// 2) 漂浮：整体向上位移（0~amplitude 之间来回）。
		float bob = 0.5 + 0.5 * sin(TAU * progress * max(idle_bob_cycles, 1.0));
		VERTEX.y -= idle_bob_amplitude * bob;
		// 3) 摆动：以底边为轴，越靠上横向偏得越多（像轻微扭动）。
		float sway = sin(TAU * progress * max(idle_sway_cycles, 1.0) + 0.9);
		float top_factor = clamp(from_bottom / idle_sprite_size.y, 0.0, 1.0);
		VERTEX.x += idle_sway_amount * sway * top_factor;
	}
}

void fragment() {
	// COLOR 进来时已经是「贴图 × 节点 modulate」的颜色，alpha 也乘过了；
	// 这里只改 rgb，alpha 原样传回去。
	vec3 flashed = mix(COLOR.rgb, flash_color.rgb, clamp(flash_strength, 0.0, 1.0));
	COLOR = vec4(flashed, COLOR.a);
}
