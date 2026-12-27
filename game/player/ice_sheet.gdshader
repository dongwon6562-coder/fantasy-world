shader_type spatial;
render_mode ambient_light_disabled, blend_mix, depth_draw_never;
// 물 위의 얼음판: 속에 갈라진 금과 기포, 가장자리의 흰 서리
#include "res://forest/shaders/forest.gdshaderinc"

uniform float grown = 1.0;
uniform float melt = 0.0;
uniform float around = 1.0;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec2 scatter(vec2 i) {
	vec3 q = fract(vec3(i.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.xx + q.yz) * q.zy);
}

// 쪼개진 조각 사이의 곧은 금까지의 거리(x)와, 가장 가까운 점까지의 거리(y)
vec2 shatter(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	vec2 best = vec2(0.0);
	float near = 9.0;
	for (int k = 0; k < 9; k++) {
		vec2 g = vec2(float(k % 3) - 1.0, float(k / 3) - 1.0);
		vec2 r = g + scatter(i + g) - f;
		float d = dot(r, r);
		if (d < near) {
			near = d;
			best = r;
		}
	}
	float edge = 9.0;
	for (int k = 0; k < 9; k++) {
		vec2 g = vec2(float(k % 3) - 1.0, float(k / 3) - 1.0);
		vec2 r = g + scatter(i + g) - f;
		vec2 away = r - best;
		if (dot(away, away) > 0.0001) {
			edge = min(edge, dot(0.5 * (best + r), normalize(away)));
		}
	}
	return vec2(edge, sqrt(near));
}

void fragment() {
	vec2 p = world.xz;
	vec3 way = normalize((INV_VIEW_MATRIX * vec4(-VIEW, 0.0)).xyz);
	vec2 deep = p + way.xz / max(-way.y, 0.25) * 0.05;       // 속의 금은 겉보다 깊이 보인다
	float r = UV.x;
	float rough = value_noise(p * 7.0) * 0.6 + value_noise(p * 23.0) * 0.4;
	float shore = value_noise(p * 2.3 + 5.0) * 0.55 + rough * 0.45;       // 가장자리는 물결을 따라 들쭉날쭉하다
	float front = grown * 1.24 - shore * 0.42;
	float here = smoothstep(front, front - 0.07, r) * (1.0 - smoothstep(0.25, 0.75, melt * 1.2 - rough * 0.35 + r * 0.25 * melt));
	vec2 bent = (vec2(value_noise(p * 3.0), value_noise(p * 3.0 + 17.0)) - 0.5) * 0.35;
	vec2 big = shatter(p * 0.95 + bent * 0.5);
	vec2 fine = shatter(deep * 2.6 + bent + 7.0);
	float some = smoothstep(0.42, 0.70, value_noise(p * 0.9 + 30.0));            // 잔금은 군데군데에만 간다
	float lines = smoothstep(0.012, 0.0, big.x) * 0.75 + smoothstep(0.09, 0.0, big.x) * 0.16 + smoothstep(0.016, 0.0, fine.x) * 0.42 * some;
	vec2 dots = shatter(deep * 13.0);
	float bubble = smoothstep(0.16, 0.06, dots.y) * step(0.62, value_noise(deep * 2.1 + 50.0)) * 0.38;
	float rime = smoothstep(0.62, 1.0, r + rough * 0.22) * 0.75 + smoothstep(0.55, 0.95, value_noise(p * 2.2) * 0.7 + rough * 0.3) * 0.34;
	float white = clamp(lines + bubble + rime, 0.0, 1.0);
	vec3 stuff = mix(vec3(0.075, 0.150, 0.172), vec3(0.66, 0.74, 0.78), white);
	vec3 up = normalize(vec3((value_noise(p * 5.0) - 0.5) * 0.10, 1.0, (value_noise(p * 5.0 + 40.0) - 0.5) * 0.10));
	vec3 eye = -way;
	float f = (0.04 + 0.96 * pow(1.0 - clamp(dot(eye, up), 0.0, 1.0), 5.0)) * (1.0 - 0.7 * white);
	vec3 r_ = reflect(way, up);
	r_.y = abs(r_.y);
	ALBEDO = stuff * 0.45;
	EMISSION = stuff * under_canopy(up, 0.85) + sky_color(r_) * f * 0.6;
	NORMAL = normalize((VIEW_MATRIX * vec4(up, 0.0)).xyz);
	ROUGHNESS = mix(0.10, 0.55, white);
	SPECULAR = 0.5;
	ALPHA = here * mix(0.55, 0.93, white);
}
