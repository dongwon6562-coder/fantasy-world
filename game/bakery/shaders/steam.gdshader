shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// 빵에서 오르는 김과 연기. 색과 짙기는 알갱이의 색을 따른다.
#include "res://alley/shaders/common.gdshaderinc"

void vertex() {
	float size = length(MODEL_MATRIX[0].xyz);
	vec3 world = MODEL_MATRIX[3].xyz + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * size;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(world, 1.0)).xyz;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float n = value_noise(UV * 3.0 + COLOR.a * 7.0) * 0.6 + value_noise(UV * 7.0) * 0.4;
	ALBEDO = COLOR.rgb * vec3(0.8, 0.45, 0.25);
	ALPHA = smoothstep(1.0, 0.0, length(p) + (n - 0.5) * 0.7) * COLOR.a;
}
