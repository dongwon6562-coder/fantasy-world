shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
// 돌지기가 내려찍은 자리에서 바닥의 돌 틈을 타고 퍼지는 푸른 빛의 고리
#include "res://alley/shaders/common.gdshaderinc"
uniform float size = 1.0;              // 고리의 반지름(미터)
uniform float much = 1.0;

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float r = length(UV - 0.5) * 2.0 * size;
	float ragged = value_noise(at.xz * 3.1) * 0.35 + value_noise(at.xz * 11.0) * 0.15;
	float behind = size - r - ragged * 0.8;
	float front = smoothstep(0.0, 0.10, behind) * exp(-max(behind, 0.0) * 5.0);
	float trail = smoothstep(0.0, 0.3, behind) * exp(-max(behind, 0.0) * 1.3);
	float cracks = smoothstep(0.42, 0.5, value_noise(at.xz * 5.0)) * smoothstep(0.58, 0.5, value_noise(at.xz * 5.0));
	ALBEDO = (vec3(0.30, 0.75, 1.0) * front * 1.6 + vec3(0.03, 0.36, 1.0) * trail * cracks * 1.8) * much;
}
