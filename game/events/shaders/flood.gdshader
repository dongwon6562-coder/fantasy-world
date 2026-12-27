shader_type spatial;
render_mode ambient_light_disabled, depth_draw_never, shadows_disabled, cull_disabled;
// 넘친 개울물. 흙이 섞여 누렇고 불투명하다. UV2.x는 그 자리 땅의 높이. 물 높이는 모형을 올리고 내려 바꾼다.
#include "res://forest/shaders/forest.gdshaderinc"
#include "res://weather/shaders/ripples.gdshaderinc"

uniform float inside = 0.0;            // 집 안에 고인 물이면 1
uniform vec4 home;                     // 물이 들지 않은 집: 가운데 x, z, 반의 크기
uniform float home_yaw;
uniform float dry = 1.0;               // 그 집에 물이 들지 않았다

varying vec3 world_pos;
varying float ground;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	ground = UV2.x;
}

float swell(vec2 p, float t) {
	return value_noise(p * 0.9 + vec2(t * 0.55, 0.0)) + 0.45 * value_noise(p * vec2(2.3, 3.1) + vec2(t * 1.1, 4.0)) + 0.24 * value_noise(p * vec2(5.0, 8.5) + vec2(t * 1.9, 9.0)) + 0.07 * value_noise(p * vec2(13.0, 21.0) + vec2(t * 3.4, 2.0));
}

void fragment() {
	vec2 h = world_pos.xz - home.xy;
	float c = cos(home_yaw), s = sin(home_yaw);
	h = abs(vec2(c * h.x - s * h.y, s * h.x + c * h.y));
	bool within = h.x < home.z && h.y < home.w;
	if (inside < 0.5 && within) {
		discard;
	}
	float t = TIME;
	float depth = inside > 0.5 ? 0.12 : world_pos.y - ground;
	vec2 p = world_pos.xz;
	vec2 e = vec2(0.10, 0.0);
	float calm = mix(1.0, 0.25, inside);
	float mid = swell(p, t);
	vec2 w = (vec2(swell(p + e.xy, t), swell(p + e.yx, t)) - mid) / e.x * 0.125 * calm;
	if (rain > 0.05 && inside < 0.5) {
		w += ripples(p) * rain * 0.6;
	}
	vec3 wn = normalize(vec3(-w.x, 1.0, -w.y));
	vec3 wv = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
	float f = 0.05 + 0.95 * pow(1.0 - clamp(dot(wv, wn), 0.0, 1.0), 3.0);
	vec3 r = reflect(-wv, wn);
	r.y = abs(r.y);
	float walls = smoothstep(0.46, 0.16, r.y + 0.14 * (value_noise(p * 0.5 + r.xz * 4.0) - 0.5));       // 집과 나무의 어두운 그림자
	vec3 mirror = mix(sky_color(r), sky_color(vec3(0.0, 1.0, 0.0)) * vec3(0.20, 0.18, 0.15), walls * 0.9);
	vec3 above = sky_color(vec3(0.0, 1.0, 0.0)) * mix(1.0, 0.16, inside);
	mirror *= mix(1.0, 0.16, inside) * vec3(0.96, 0.88, 0.78);
	vec3 mud = above * mix(vec3(0.215, 0.140, 0.068), vec3(0.140, 0.095, 0.050), value_noise(p * 0.35 + vec2(t * 0.12, 0.0)));
	// 물살에 떠밀려 가는 거품 줄과 물가의 거품
	vec2 q = p * vec2(2.2, 6.5) + w * 2.0 + vec2(t * 1.1, 0.0);
	float drift = smoothstep(0.52, 0.80, value_noise(p * vec2(0.22, 0.6) + vec2(t * 0.12, 3.0)));       // 거품은 물살이 모이는 곳에만 떠 있다
	float strands = 1.0 - abs(value_noise(q) * 2.0 - 1.0);
	strands *= 1.0 - abs(value_noise(q * vec2(2.1, 2.7) + 7.0) * 2.0 - 1.0);
	float shore = smoothstep(0.09, 0.01, depth);
	float foam = smoothstep(0.80 - 0.25 * shore, 1.0 - 0.15 * shore, strands) * (0.34 * drift + 0.22 * shore) * (1.0 - inside);
	float body = 1.0 - exp(-max(depth, 0.0) * 15.0);
	float cover = clamp(max(body, f) + foam * 0.5, 0.0, 1.0);
	vec3 seen = mix(mud, mirror, f);
	ALBEDO = vec3(0.0);
	SPECULAR = 0.0;
	ROUGHNESS = 1.0;
	EMISSION = mix(seen, above * vec3(0.52, 0.46, 0.37), foam);
	ALPHA = cover * smoothstep(0.0, 0.035, depth);
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
}
