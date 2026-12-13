shader_type canvas_item;

// 灵炁流带：在贴图自身透明度上做轻微的流动扰动与叠亮，制造「炁在流」的错觉。
// 不使用 UV 平铺（避免边缘循环接缝），只在 UV 中部做小幅正弦位移。

uniform vec4 tint : source_color = vec4(0.80, 1.00, 0.94, 1.00);
uniform float flow_speed : hint_range(0.0, 4.0) = 1.2;
uniform float distort : hint_range(0.0, 0.05) = 0.012;
uniform float brightness : hint_range(0.5, 2.0) = 0.9;
uniform float phase = 0.0;

void fragment() {
	vec2 uv = UV;
	float wave = sin((uv.x * 6.0 + uv.y * 4.0) * 3.14159 + TIME * flow_speed * 3.0 + phase);
	uv.y += wave * distort;
	vec4 base = texture(TEXTURE, clamp(uv, vec2(0.0), vec2(1.0)));
	vec4 trail = texture(TEXTURE, clamp(uv + vec2(0.02 * flow_speed, 0.0), vec2(0.0), vec2(1.0)));
	vec3 rgb = (base.rgb + trail.rgb * 0.35) * brightness;
	float alpha = clamp(base.a + trail.a * 0.2, 0.0, 1.0);
	// COLOR 进入 fragment 时已含节点的 modulate，乘以它才能让淡出/染色生效。
	COLOR = vec4(rgb * tint.rgb, alpha * tint.a) * COLOR;
}
