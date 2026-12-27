shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// 얼음 마법의 찬 김: 결이 있는 부드러운 덩이. 낮에는 밝고 밤에는 어둡다
#include "res://alley/shaders/common.gdshaderinc"

varying float own;

void vertex() {
	own = INSTANCE_CUSTOM.x * 3.0 + float(INSTANCE_ID) * 1.7;
	float size = length(MODEL_MATRIX[0].xyz);
	vec3 world = MODEL_MATRIX[3].xyz + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * size;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(world, 1.0)).xyz;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float wisp = value_noise(p * 1.7 + own * 3.1) * 0.65 + value_noise(p * 4.1 - own * 1.3) * 0.35;
	float body = smoothstep(1.0, 0.15, r + (wisp - 0.5) * 0.7);
	float near = smoothstep(0.25, 1.1, -VERTEX.z);
	ALBEDO = COLOR.rgb * mix(0.16, 0.85, clamp(daylight, 0.0, 1.0));
	ALPHA = clamp(COLOR.a * body * near, 0.0, 1.0);
}
