shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// 떠 있는 빛: 밝은 속, 감도는 결, 부드러운 테두리.
#include "res://alley/shaders/common.gdshaderinc"

uniform float power = 1.0;

void vertex() {
	float size = length(MODEL_MATRIX[0].xyz);
	vec3 world = MODEL_MATRIX[3].xyz + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * size;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(world, 1.0)).xyz;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = sqrt(dot(p, p) + 0.00001);
	vec2 way = p / r;
	float turn = TIME * 0.5 - r * 3.0;
	// 천천히 감도는 빛의 결
	vec2 q = vec2(way.x * cos(turn) - way.y * sin(turn), way.x * sin(turn) + way.y * cos(turn)) * (1.2 + r * 2.0);
	float wisp = value_noise(q * 1.9 + TIME * 0.25) * 0.6 + value_noise(q * 4.3 - TIME * 0.4) * 0.4;
	float core = exp(-r * r * 190.0) * 3.2;
	float body = exp(-r * 13.0) * (0.55 + 1.1 * wisp);
	float halo = exp(-r * 4.6) * 0.10 * (0.6 + 0.8 * wisp);
	float edge = smoothstep(1.0, 0.55, r);
	ALBEDO = (vec3(1.0, 0.95, 0.82) * core + vec3(1.0, 0.72, 0.36) * body + vec3(1.0, 0.62, 0.30) * halo) * edge * power;
}
