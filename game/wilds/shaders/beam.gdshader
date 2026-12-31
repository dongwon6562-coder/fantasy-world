shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// 천장의 구멍에서 곧게 내려오는 빛줄기. 세워 둔 얇은 막 여러 장
#include "res://alley/shaders/common.gdshaderinc"
global uniform vec3 sunshine;
uniform float power = 0.03;
varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float across = smoothstep(0.0, 0.42, UV.x) * smoothstep(1.0, 0.58, UV.x);
	float down = smoothstep(0.0, 0.06, UV.y) * smoothstep(1.0, 0.45, UV.y);
	float dust = 0.55 + 0.75 * value_noise(vec2(at.x + at.z, at.y) * 1.4 + vec2(TIME * 0.05, TIME * 0.03)) * value_noise(vec2(at.x - at.z, at.y) * 4.1 - TIME * 0.05);
	float near = smoothstep(0.3, 1.8, length(at - CAMERA_POSITION_WORLD));
	vec3 star = sunshine + vec3(0.14, 0.21, 0.42) * 1.2 * smoothstep(0.6, 1.0, night) * (1.0 - overcast) + grey_sky(1.0) * 0.5 * overcast;
	ALBEDO = star * across * down * dust * near * power;
}
