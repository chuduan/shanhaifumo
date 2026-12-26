shader_type canvas_item;

// 污染值灵核（两仪封印灵珠）：一颗青玉灵珠被暗紫污染逐渐侵蚀。
//
// 全程序化：不用任何贴图，靠 fbm 噪声在 96px 显示尺寸下也能保持连续变化，
// 因此污染值可以**连续**控制（不是切换几张图），窗口放大时也不会糊。
// 层次：外光晕 → 玉壳内阴影 → 灵炁流丝 → 中心核心 → 污染场 → 裂纹 → 封印金环。
//
// 参数由 `scripts/pollution_orb.gd` 从 `data/pollution_orb_settings.tres` 灌入。

uniform float corruption : hint_range(0.0, 1.0) = 0.0;
uniform float seal_strength : hint_range(0.0, 1.0) = 1.0;
uniform float crack_strength : hint_range(0.0, 1.0) = 0.0;
uniform float collapse : hint_range(0.0, 1.0) = 0.0;
uniform float flow_speed : hint_range(0.0, 3.0) = 1.0;
uniform float halo_strength : hint_range(0.0, 2.0) = 0.55;
uniform float orb_radius : hint_range(0.3, 0.95) = 0.78;
uniform float seal_segments = 8.0;

uniform vec4 jade_deep : source_color = vec4(0.05, 0.24, 0.24, 1.0);
uniform vec4 jade_mid : source_color = vec4(0.13, 0.52, 0.46, 1.0);
uniform vec4 jade_light : source_color = vec4(0.45, 0.86, 0.74, 1.0);
uniform vec4 jade_hi : source_color = vec4(0.82, 1.0, 0.94, 1.0);
uniform vec4 core_color : source_color = vec4(1.0, 0.97, 0.86, 1.0);
uniform vec4 cor_dark : source_color = vec4(0.10, 0.03, 0.14, 1.0);
uniform vec4 cor_mid : source_color = vec4(0.34, 0.06, 0.30, 1.0);
uniform vec4 cor_hot : source_color = vec4(0.78, 0.13, 0.36, 1.0);
uniform vec4 seal_color : source_color = vec4(0.93, 0.74, 0.38, 1.0);

float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * vnoise(p);
		p = p * 2.03 + vec2(1.7, 9.2);
		a *= 0.5;
	}
	return v;
}

// 把 -1..1 的球内坐标压进圆内，避免边缘处噪声被拉伸
vec2 sphere_warp(vec2 q) {
	float r2 = clamp(dot(q, q), 0.0, 1.0);
	return q * (1.0 + r2 * 0.18);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float d = length(p);
	float R = orb_radius;
	float t = TIME * flow_speed;
	vec2 q = p / R;
	float rn = d / R;

	// 球体实心区 / 外圈光晕（光晕靠 alpha 露出，不依赖 Bloom）
	float inside = 1.0 - smoothstep(R * 0.985, R, d);
	// 光晕只在球外：球内为 0，否则整颗珠子会被自己的光晕冲成死白。
	float halo = exp(-max(d - R, 0.0) * 7.5) * halo_strength
		* smoothstep(R * 0.86, R, d);

	// —— 内部灵炁：两层反向旋转的噪声，一层慢、一层快，形成「两仪」
	float rot = t * 0.18;
	mat2 rm = mat2(vec2(cos(rot), -sin(rot)), vec2(sin(rot), cos(rot)));
	vec2 sq = sphere_warp(q);
	vec2 rq = rm * sq;
	float flow_a = fbm(rq * 2.2 + vec2(0.0, t * 0.10));
	float flow_b = fbm(rq * 4.6 - vec2(t * 0.22, 0.0));
	float wisp = pow(clamp(flow_b * 1.15, 0.0, 1.0), 2.0);

	float core = exp(-dot(q, q) * 2.4);
	float depth = clamp(1.0 - rn, 0.0, 1.0);

	// —— 污染场：带方向的 fbm 阈值，从右上往左下「咬」进来
	vec2 cq = sphere_warp(q) * 1.85 + vec2(-t * 0.12, t * 0.08);
	float bias = dot(q, normalize(vec2(0.85, 0.55))) * 0.32;
	float field = fbm(cq) + bias;
	float thr = mix(1.55, 0.42, corruption);
	float cm = smoothstep(thr - 0.10, thr + 0.10, field);
	float cedge = smoothstep(thr - 0.16, thr, field) - smoothstep(thr, thr + 0.05, field);

	// —— 颜色合成
	vec3 jade = mix(jade_deep.rgb, jade_mid.rgb, clamp(flow_a * 1.2 + depth * 0.45, 0.0, 1.0));
	jade = mix(jade, jade_light.rgb, wisp * 0.62);
	jade = mix(jade, jade_hi.rgb, core * 0.24);
	// 被污染吃掉的那一块，玉色本身也要暗下去（不能让青绿还亮着压裂纹）
	jade *= mix(1.0, 0.58, cm);

	vec3 cor = mix(cor_dark.rgb, cor_mid.rgb, clamp(field * 0.85, 0.0, 1.0));
	cor = mix(cor, cor_hot.rgb, cedge * 0.45 + wisp * 0.08);

	vec3 col = mix(jade, cor, cm * 0.95);
	col += cor_hot.rgb * cedge * (0.08 + 0.18 * corruption);
	col = mix(col, core_color.rgb, core * 0.34 * (1.0 - corruption * 0.9));

	// 球面漫反射：让整颗珠子在任意污染度下都保持「圆」的体积感（边缘压暗、左上受光）
	vec2 n2 = clamp(q, vec2(-1.0), vec2(1.0));
	float nz = sqrt(max(0.0, 1.0 - dot(n2, n2)));
	vec3 nrm = normalize(vec3(n2, nz + 0.0001));
	float diffuse = clamp(dot(nrm, normalize(vec3(-0.45, -0.6, 0.66))), 0.0, 1.0);
	col *= 0.58 + diffuse * 0.66;

	// 玉壳内阴影 + 边缘透光（污染高时边缘转向暗紫，避免整颗被光晕泡成粉色）
	float shell = smoothstep(0.58, 1.0, rn) * inside;
	col = mix(col, mix(jade_deep.rgb, cor_dark.rgb, corruption), shell * 0.52);
	float rim = smoothstep(0.86, 1.0, rn) * inside;
	col += mix(jade_hi.rgb, cor_mid.rgb, corruption) * rim * 0.42;

	// 左上主高光 + 右下弱反光（体现球体立体）
	vec2 hp = q - vec2(-0.38, -0.42);
	col += vec3(1.0, 1.0, 0.98) * exp(-dot(hp, hp) * 9.0) * inside * 0.3 * (1.0 - corruption * 0.45);
	vec2 hp2 = q - vec2(0.24, 0.54);
	col += mix(jade_light.rgb, cor_hot.rgb, corruption) * exp(-dot(hp2, hp2) * 16.0) * inside * 0.18;

	// 裂纹：随污染出现的细亮线
	if (crack_strength > 0.002) {
		float ridge = 1.0 - abs(fbm(sq * 5.4 + vec2(0.0, t * 0.04)) * 2.0 - 1.0);
		float crack = smoothstep(0.90, 0.995, ridge) * crack_strength * step(rn, 1.0);
		col = mix(col, cor_hot.rgb * 1.35, crack * 0.85);
		col += cor_hot.rgb * crack * 0.35;
	}

	// 封印金环：断成若干弧段，污染越高越暗、抖得越厉害
	float ring = 1.0 - smoothstep(0.025, 0.06, abs(rn - 1.06));
	float ang = atan(p.y, p.x);
	float seg = smoothstep(0.34, 0.46, fract(ang * seal_segments / 6.28318 + 0.06));
	float flick = 1.0;
	if (corruption > 0.5) {
		flick = 0.5 + 0.5 * sin(t * (9.0 + 12.0 * corruption) + ang * 4.0);
	}
	float seal = ring * seg * seal_strength * flick;
	col += seal_color.rgb * seal * 1.05;

	// 崩坏：冲击波环 + 白闪（只由 100 点那一下驱动）
	if (collapse > 0.001) {
		float ring_r = R * (1.0 + collapse * 0.55);
		float shock = (1.0 - smoothstep(0.0, 0.09, abs(d - ring_r))) * (1.0 - collapse);
		col += vec3(1.0, 0.62, 0.72) * shock * 1.1;
		col = mix(col, vec3(1.0, 0.93, 0.96), collapse * 0.5);
	}

	// 光晕色随污染由青转紫（用暗紫，不把外圈照成粉色）
	col += mix(jade_light.rgb, cor_mid.rgb, corruption) * halo * 0.9;

	float alpha = clamp(inside + halo + seal * 0.85, 0.0, 1.0);
	COLOR = vec4(col, alpha);
}
