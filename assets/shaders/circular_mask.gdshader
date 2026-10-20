shader_type canvas_item;

// 把方形贴图裁成圆形：四角透明，边缘羽化，避免锯齿。
// 用于战斗 HUD 的能量 / 奥义圆圈——它们的图案是白底方图（见 11_assets.md），
// 直接贴上去会盖出一个白方块，与「小圆圈」的界面约定冲突（05_ui_hud.md）。
// 贴图本身不改，所以换任何角色的图案都自动生效。
//
// 只对**贴图**做遮罩，不影响子节点（圆圈下方的数值 / 短标签照常绘制）。

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	// UV 中心距换算到 0..~1：方形画布的四边中点落在 1.0，四角落在约 1.414
	float radius = length(UV - vec2(0.5)) * 2.0;
	float edge = 1.0 - smoothstep(0.96, 1.0, radius);
	tex.a *= edge;
	COLOR = tex;
}
