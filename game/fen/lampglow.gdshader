shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// 등불의 불빛과 안개에 번진 둥근 빛. 언제나 나를 본다
#include "res://alley/shaders/common.gdshaderinc"

varying float who;

void vertex() {
	who = fract(MODEL_MATRIX[3].x * 0.37 + MODEL_MATRIX[3].z * 0.19);
	float far = distance(CAMERA_POSITION_WORLD, MODEL_MATRIX[3].xyz);
	float big = 1.0 + 1.4 * smoothstep(20.0, 160.0, far);          // 멀리서도 점으로 보인다
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * big, INV_VIEW_MATRIX[1] * big, INV_VIEW_MATRIX[2] * big, MODEL_MATRIX[3]);
}

void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float beat = 0.88 + 0.08 * sin(TIME * 7.0 + who * 40.0) + 0.06 * sin(TIME * 17.0 + who * 90.0);
	float core = smoothstep(0.13, 0.04, length((UV - 0.5) * vec2(2.6, 1.9)));
	float halo = pow(max(1.0 - r, 0.0), 3.0);
	ALBEDO = (vec3(1.0, 0.72, 0.34) * core * 2.2 + vec3(1.0, 0.50, 0.16) * halo * 0.42) * beat;
}
