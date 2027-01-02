shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// 도깨비불: 늘 사람을 보는 판 한 장. 흔들리며 타오르는 푸른 불꽃과 그 둘레의 안개에 번진 빛
#include "res://alley/shaders/common.gdshaderinc"
uniform vec3 tint : source_color = vec3(0.35, 0.85, 1.0);
uniform vec3 heart : source_color = vec3(0.92, 1.0, 0.95);
uniform float seed = 0.0;
uniform float much = 1.0;          // 타오르는 정도
uniform float rage = 0.0;          // 덤빌 때 붉게 부푼다

void vertex() {
	vec3 mid = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 side = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z));
	float s = length(MODEL_MATRIX[0].xyz);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(mid + (side * VERTEX.x + vec3(0.0, 1.0, 0.0) * VERTEX.y) * s, 1.0);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	p.y = -p.y;                     // 위가 +
	float t = TIME * 1.5 + seed * 17.0;
	float rise = clamp(p.y + 0.18, 0.0, 1.0);
	vec2 q = p;
	q.x += (value_noise(vec2(p.y * 2.6 - t * 1.3, t * 0.5 + seed * 9.0)) - 0.5) * 0.55 * rise;
	q.x += (value_noise(vec2(p.y * 7.0 - t * 2.6, seed * 5.0)) - 0.5) * 0.20 * rise;
	float tall = q.y > -0.12 ? 0.62 + 0.14 * sin(t * 1.7) : 0.155;
	float body = length(vec2(q.x / (0.155 * (1.0 - 0.55 * rise)), (q.y + 0.12) / tall));
	float lick = value_noise(vec2(q.x * 9.0 + seed, q.y * 4.5 - t * 2.4));
	float flame = smoothstep(1.0, 0.25, body + (lick - 0.45) * 0.75 * smoothstep(-0.1, 0.35, q.y));
	float core = exp(-dot(p + vec2(0.0, 0.11), p + vec2(0.0, 0.11)) * 130.0);
	float r = length(p + vec2(0.0, 0.06));
	float halo = max(exp(-r * 5.2) - 0.0055, 0.0) * smoothstep(1.0, 0.6, r);
	// 얼굴 같은 두 눈구멍이 얼핏 비친다
	float eyes = smoothstep(0.030, 0.014, length((vec2(abs(q.x + 0.0) - 0.050, q.y + 0.045)) * vec2(1.0, 0.75)));
	eyes = max(eyes, smoothstep(0.034, 0.016, length((q + vec2(0.0, 0.145)) * vec2(1.0, 0.7)))) * smoothstep(0.35, 0.75, value_noise(vec2(t * 0.4, seed)) + rage);
	vec3 hue = mix(tint, vec3(1.0, 0.24, 0.10), rage);
	vec3 c = hue * (flame * 1.15 + halo * 0.62) + mix(heart, vec3(1.0, 0.8, 0.5), rage) * (core * 1.5 + flame * flame * 0.45);
	ALBEDO = c * (1.0 - mix(0.22, 0.80, rage) * eyes * flame) * much;
}
