shader_type canvas_item;

// 地面（前景）顶部的羽化遮罩。
//
// 战斗里「阶段背景」与「地面」是两张独立贴图：背景铺满整屏，地面从 `ground_rect` 的
// 上边开始覆盖到底部。两张图各自成画，接缝处就是一刀切的横向硬边，
// 看起来前景和背景「贴」在一起非常突兀。
//
// 这个 shader 只改**地面顶部一小段的 alpha**：越靠上越透明，让背景自然透出来，
// 形成一个柔和的过渡带。**贴图本身不改**，所以 35 张阶段地面共用这一份材质，
// 换关 / 换阶段都自动生效（见 05_ui_hud/battle.md 与 11_assets.md）。
//
// 参数全部由 `InGameSettings` 传入，脚本里不写死数值（不变量 2）。

// 羽化高度：占地面贴图高度的比例（0 = 关闭羽化）。由配置里的像素高度换算而来。
uniform float feather_height : hint_range(0.0, 0.6) = 0.18;
// 羽化曲线：1 = 线性；越大过渡越贴着顶部，越小越早开始变淡。
uniform float feather_curve : hint_range(0.2, 4.0) = 1.0;
// 最顶边保留的 alpha：0 = 完全透出背景。
uniform float feather_min_alpha : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	// 避免除零：高度为 0 时整条地面都落在 1.0 之后，等于不羽化。
	float span = max(feather_height, 0.0001);
	float t = clamp(UV.y / span, 0.0, 1.0);
	float edge = pow(smoothstep(0.0, 1.0, t), feather_curve);
	tex.a *= mix(feather_min_alpha, 1.0, edge);
	COLOR = tex;
}