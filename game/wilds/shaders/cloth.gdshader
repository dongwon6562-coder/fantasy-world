shader_type spatial;
render_mode ambient_light_disabled, cull_disabled;
// 관문의 긴 깃발. 푸른 바탕에 금빛 밀 이삭과 왕관. UV.y는 매단 데서 먼 정도다.
#include "res://alley/shaders/common.gdshaderinc"

uniform sampler2D weave : source_color, filter_linear_mipmap_anisotropic, repeat_enable;

void vertex() {
	float t = TIME * 1.9 + MODEL_MATRIX[3].x;
	float loose = UV.y * UV.y;
	VERTEX.x += (sin(t - UV.y * 6.0 + UV.x * 2.0) * 0.16 - 0.10) * loose;
	NORMAL = normalize(NORMAL + vec3(0.0, 0.0, cos(t - UV.y * 6.0) * 0.35 * loose));
}

float ear(vec2 p) {          // 이삭 한 줄기
	float d = smoothstep(0.014, 0.004, abs(p.x)) * step(-0.42, p.y) * step(p.y, 0.16);
	for (int i = 0; i < 7; i++) {
		vec2 q = vec2(abs(p.x) - 0.045, p.y - 0.02 * 0.0 + 0.10 - float(i) * 0.058);
		q = mat2(vec2(0.82, 0.57), vec2(-0.57, 0.82)) * q;
		d = max(d, smoothstep(1.0, 0.75, length(q / vec2(0.024, 0.046))));
	}
	return d;
}

void fragment() {
	float grain = texture(weave, vec2(UV.x * 1.3, UV.y * 5.4) * 1.4).g;
	vec2 p = vec2(UV.x - 0.5, (0.36 - UV.y) * 4.15);
	float gold = max(ear(p * 0.80), max(ear(mat2(vec2(0.90, 0.43), vec2(-0.43, 0.90)) * (p + vec2(0.02, 0.10))), ear(mat2(vec2(0.90, -0.43), vec2(0.43, 0.90)) * (p + vec2(-0.02, 0.10)))));
	vec2 c = vec2(p.x, p.y - 0.62);
	gold = max(gold, step(abs(c.x), 0.20) * step(-0.10, c.y) * step(c.y, 0.0 + 0.11 * abs(sin(c.x * 15.7 + 1.57))));
	gold = max(gold, step(0.455, abs(UV.x - 0.5)) + step(0.985, UV.y) + smoothstep(0.012, 0.004, abs(abs(UV.x - 0.5) - 0.42)));
	if (UV.y > 0.90 + 0.10 * abs(UV.x - 0.5) * 2.0) {          // 제비 꼬리
		discard;
	}
	vec3 a = mix(vec3(0.030, 0.060, 0.170), vec3(0.62, 0.40, 0.10), clamp(gold, 0.0, 1.0)) * (0.45 + 0.9 * grain) * COLOR.b;
	a = mix(a, a * vec3(0.8, 0.75, 0.62), smoothstep(0.5, 1.0, UV.y) * 0.5);
	vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	ALBEDO = a;
	ROUGHNESS = 0.85;
	SPECULAR = 0.15;
	BACKLIGHT = a * 0.4;
	EMISSION = a * sky_color(normalize(wn + vec3(0.0, 0.5, 0.0))) * 0.9;
}
