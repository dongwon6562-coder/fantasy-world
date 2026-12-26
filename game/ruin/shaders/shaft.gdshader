shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// 무너진 천장으로 비껴 드는 빛줄기. 네모난 틈을 해의 방향으로 늘인 얇은 막 여러 장
#include "res://alley/shaders/common.gdshaderinc"
global uniform vec3 sunshine;

varying vec3 at;

void vertex() {        // VERTEX.xz는 틈 안의 자리(-0.5~0.5), y는 내려간 정도(0~1)
	vec3 s = sun_direction;
	float long = 4.7 / max(s.y, 0.35);
	at = vec3(-37.5, -5.7, -112.5) + vec3(VERTEX.x, 0.0, VERTEX.z) * (1.0 + 0.12 * VERTEX.y) - s * long * VERTEX.y;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(at, 1.0)).xyz;
}

void fragment() {
	float across = smoothstep(0.0, 0.28, UV.x) * smoothstep(1.0, 0.72, UV.x);
	float down = smoothstep(0.0, 0.04, UV.y) * mix(1.0, 0.25, UV.y) * smoothstep(1.0, 0.86, UV.y);
	float dust = 0.55 + 0.75 * value_noise(vec2(at.x + at.z, at.y) * 1.6 + vec2(TIME * 0.06, TIME * 0.03)) * value_noise(vec2(at.x - at.z, at.y) * 4.3 - TIME * 0.05);
	float near = smoothstep(0.3, 1.6, length(at - CAMERA_POSITION_WORLD));
	vec3 star = sunshine + vec3(0.14, 0.21, 0.42) * 1.6 * smoothstep(0.6, 1.0, night) * (1.0 - overcast) + grey_sky(1.0) * 0.5 * overcast;
	ALBEDO = star * across * down * dust * near * 0.020;
}
