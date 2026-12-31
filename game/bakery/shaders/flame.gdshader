shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// 타오르는 불꽃 한 줄기. 카메라 쪽으로만 옆으로 돌고 곧게 서 있다.
#include "res://alley/shaders/common.gdshaderinc"

uniform float speed = 1.0;
uniform float wild = 1.0;      // 촛불은 0에 가깝게, 장작불은 1
uniform float strength = 3.0;
uniform float ghost = 0.0;     // 1이면 묻힌 병사들의 푸른 불
varying float seed;

void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz;
	seed = fract(at.x * 7.13 + at.z * 3.71 + at.y * 5.3) * 40.0;
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), CAMERA_POSITION_WORLD - at));
	float width = length(MODEL_MATRIX[0].xyz);
	float tall = length(MODEL_MATRIX[1].xyz);
	vec3 world = at + side * VERTEX.x * width + vec3(0.0, VERTEX.y * tall, 0.0);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(world, 1.0)).xyz;
}

void fragment() {
	float y = 1.0 - UV.y;
	float x = UV.x * 2.0 - 1.0;
	float t = TIME * speed;
	vec2 p = vec2(x * 1.3 + seed, y * 1.6 - t * 1.5);
	float n = value_noise(p * 1.7) * 0.6 + value_noise(p * 4.1 + 3.0) * 0.28 + value_noise(p * 9.0) * 0.12;
	float sway = (value_noise(vec2(seed, t * 1.1 - y * 1.2)) - 0.5) * y * mix(0.25, 1.1, wild);
	float high = 0.72 + 0.35 * (value_noise(vec2(t * 0.9, seed)) - 0.3) * wild;
	float shape = (1.0 - y / high) * (0.35 + 1.1 * smoothstep(0.0, 0.18, y));
	float body = shape - abs(x + sway) * mix(2.0, 1.25, wild) + (n - 0.5) * mix(0.25, 1.35, wild) * smoothstep(0.02, 0.5, y);
	float core = smoothstep(0.05, 0.75, body);
	float glow = smoothstep(-0.05, 0.35, body);
	vec3 c = mix(vec3(1.0, 0.09, 0.008), vec3(1.0, 0.26, 0.025), core);
	c = mix(c, mix(vec3(1.0, 0.72, 0.30), vec3(1.0, 0.50, 0.10), wild), core * core);
	c = mix(c, vec3(c.g * 0.55, c.r * 0.50 + c.g * 0.25, c.r * 1.05), ghost);
	// 바닥 쪽은 푸르스름하게 비친다
	float fade = smoothstep(0.0, mix(0.06, 0.35, wild), y) * smoothstep(1.0, 0.8, y) * smoothstep(1.0, 0.8, abs(x));
	ALBEDO = c * glow * (0.35 + 0.9 * core) * fade * strength;
}
