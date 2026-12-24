shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// 굴뚝 연기. 알갱이마다 다른 모양의 부드러운 덩어리.
#include "common.gdshaderinc"

uniform vec3 smoke_color = vec3(0.13, 0.105, 0.13);
uniform vec3 lit_color = vec3(0.42, 0.29, 0.27);
varying float seed;

void vertex() {
	seed = INSTANCE_CUSTOM.x + float(INSTANCE_ID) * 3.7;
	// 카메라를 보면서 알갱이의 크기와 기울기는 지킨다
	float size = length(MODEL_MATRIX[0].xyz);
	float a = INSTANCE_CUSTOM.x;
	vec2 corner = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * VERTEX.xy * size;
	vec3 world = MODEL_MATRIX[3].xyz + INV_VIEW_MATRIX[0].xyz * corner.x + INV_VIEW_MATRIX[1].xyz * corner.y;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(world, 1.0)).xyz;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float n = value_noise(UV * 3.0 + seed) * 0.6 + value_noise(UV * 7.0 - seed) * 0.4;
	float body = smoothstep(1.0, 0.1, length(p) + (n - 0.5) * 0.7);
	ALBEDO = dusk(mix(smoke_color, lit_color, clamp(n * 0.7 + p.x * 0.25, 0.0, 1.0)));
	ALPHA = body * COLOR.a;
}
