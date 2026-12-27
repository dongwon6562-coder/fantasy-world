shader_type spatial;
render_mode ambient_light_disabled, depth_draw_never, shadows_disabled;
// 나무에 새긴 소용돌이. 평소에는 오래되어 메워진 칼자국이고, 빛 마법이 닿으면 결을 따라 빛이 돈다.
#include "res://alley/shaders/common.gdshaderinc"

uniform float glow = 0.0;       // 깨어난 정도
uniform float near = 0.0;       // 빛이 다가온 정도

// 소용돌이와 잎 셋까지의 거리
float carving(vec2 p) {
	float r = length(p);
	float a = atan(p.y, p.x);
	float turn = fract(a / TAU + r * 4.4) - 0.5;
	float spiral = abs(turn) / 4.4;
	spiral = max(spiral, max(r - 0.56, 0.05 - r));
	float leaf = 9.0;
	for (int i = 0; i < 3; i++) {
		float b = 0.9 + float(i) * 0.67;
		vec2 c = p - vec2(cos(b), sin(b)) * 0.74;
		c = vec2(c.x * cos(b) + c.y * sin(b), -c.x * sin(b) + c.y * cos(b));
		leaf = min(leaf, abs(length(vec2(c.x, abs(c.y) + 0.10)) - 0.17) + max(abs(c.x) - 0.16, 0.0));
	}
	return min(spiral, leaf);
}

void fragment() {
	vec2 p = (UV * 2.0 - 1.0) * vec2(1.0, 1.0) * 1.05;
	p += (vec2(value_noise(UV * 9.0), value_noise(UV * 9.0 + 5.0)) - 0.5) * 0.05;
	float d = carving(p);
	float line = smoothstep(0.040, 0.014, d);
	float halo = exp(-d * 13.0) * smoothstep(1.05, 0.6, length(p));
	float run = 0.65 + 0.35 * sin(length(p) * 14.0 - TIME * 2.2);
	vec3 tone = vec3(0.46, 0.95, 0.72);
	float bright = max(glow * 0.85, near * 0.55) * mix(0.55, 1.0, night);
	ALBEDO = vec3(0.012, 0.009, 0.006);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = tone * (line * run * 2.4 + halo * 0.38) * bright;
	ALPHA = clamp(line * 0.82 + halo * bright * 0.55, 0.0, 1.0);
}
