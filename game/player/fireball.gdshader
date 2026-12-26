shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// 날아가는 불덩이. 소용돌이치는 불길이 가장자리에서 찢어진다.
#include "res://alley/shaders/common.gdshaderinc"

uniform float power = 1.0;

void vertex() {
	float size = length(MODEL_MATRIX[0].xyz);
	vec3 world = MODEL_MATRIX[3].xyz + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * size;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(world, 1.0)).xyz;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p) + 0.0001;
	float t = TIME * 3.2;
	float turn = t * 0.7 - r * 2.4;
	vec2 q = vec2(p.x * cos(turn) - p.y * sin(turn), p.x * sin(turn) + p.y * cos(turn));
	float n = value_noise(q * 3.1 + vec2(0.0, t)) * 0.55 + value_noise(q * 7.3 - vec2(t * 1.4, 0.0)) * 0.3 + value_noise(q * 15.0 + t) * 0.15;
	float body = 0.74 - r * 1.25 + (n - 0.5) * 1.05;
	float core = smoothstep(0.12, 0.75, body);
	float rim = smoothstep(-0.05, 0.4, body);
	vec3 c = mix(vec3(1.0, 0.10, 0.01), vec3(1.0, 0.34, 0.04), core);
	c = mix(c, vec3(1.0, 0.80, 0.42), core * core);
	float halo = exp(-r * 4.0) * 0.16;
	ALBEDO = (c * rim * (0.6 + 2.6 * core) + vec3(1.0, 0.36, 0.08) * halo) * smoothstep(1.0, 0.7, r) * power;
}
