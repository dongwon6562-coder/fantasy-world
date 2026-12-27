shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// 천천히 흐르는 안개 한 덩이. 늘 보는 사람 쪽을 향해 서고, 눈앞에서는 옅어진다.
#include "res://alley/shaders/common.gdshaderinc"

uniform float dense = 1.0;
instance uniform float seed = 0.0;
varying float away;

void vertex() {
	vec3 middle = MODEL_MATRIX[3].xyz;
	vec3 side = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z) + vec3(0.0001, 0.0, 0.0));
	vec3 world = middle + side * (VERTEX.x + 0.6 * sin(TIME * 0.13 + seed)) + vec3(0.0, VERTEX.y, 0.0);
	away = distance(CAMERA_POSITION_WORLD, middle);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(world, 1.0)).xyz;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	vec2 q = UV * vec2(3.0, 2.2) + seed + vec2(TIME * 0.05, TIME * 0.02);
	float n = value_noise(q) * 0.55 + value_noise(q * 2.3 + 7.0) * 0.3 + value_noise(q * 5.1) * 0.15;
	float shape = smoothstep(1.0, 0.25, length(p * vec2(1.0, 1.0)));
	vec3 light = sky_color(normalize(vec3(0.0, 0.8, 0.0) + (INV_VIEW_MATRIX * vec4(0.0, 0.0, 1.0, 0.0)).xyz * -0.4));
	ALBEDO = mix(light, vec3(dot(light, vec3(0.33))), 0.4) * mix(0.62, 0.9, UV.y * 0.4 + 0.3);
	ALPHA = clamp(shape * smoothstep(0.12, 0.72, n + 0.25 * shape) * dense, 0.0, 1.0) * smoothstep(0.8, 3.6, away);
}
