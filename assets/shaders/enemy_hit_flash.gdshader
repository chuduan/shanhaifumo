// 小怪受击闪白：把贴图颜色整体插值到 flash_color，**保留原图 alpha**，
// 因此图片的透明区域仍然透明（不会出现白方块）。
//
// 用法：Material 挂到敌人节点（`Enemy%d`）上，脚本用
// `material.set_shader_parameter("flash_strength", 0.0~1.0)` 驱动，
// 平时为 0，命中瞬间推到 1 再衰减回 0。见 scripts/enemy_hit_feedback.gd。
shader_type canvas_item;

uniform vec4 flash_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float flash_strength : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	// COLOR 进来时已经是「贴图 × 节点 modulate」的颜色，alpha 也乘过了；
	// 这里只改 rgb，alpha 原样传回去。
	vec3 flashed = mix(COLOR.rgb, flash_color.rgb, clamp(flash_strength, 0.0, 1.0));
	COLOR = vec4(flashed, COLOR.a);
}