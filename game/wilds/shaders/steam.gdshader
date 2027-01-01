shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// 더운 물에서 오르는 김: 덩어리마다 다르게 일그러지며 흩어진다. 가까이 가면 옅어져 화면을 가리지 않는다
#include "res://alley/shaders/common.gdshaderinc"

uniform float bright = 1.0;
varying float seed;
varying float near_;

void vertex() {
	seed = float(INSTANCE_ID) * 3.7;
	float size = length(MODEL_MATRIX[0].xyz);
	float a = seed * 2.4;
	vec2 corner = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * VERTEX.xy * size;
	vec3 world = MODEL_MATRIX[3].xyz + INV_VIEW_MATRIX[0].xyz * corner.x + INV_VIEW_MATRIX[1].xyz * corner.y;
	near_ = smoothstep(1.5, 7.0, distance(CAMERA_POSITION_WORLD, MODEL_MATRIX[3].xyz));
	VERTEX = (inverse(MODEL_MATRIX) * vec4(world, 1.0)).xyz;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	vec2 drift = vec2(TIME * 0.05, TIME * 0.09);
	float n = value_noise(UV * 2.6 + seed + drift) * 0.62 + value_noise(UV * 6.0 - seed + drift * 1.7) * 0.38;
	float body = smoothstep(1.0, 0.0, length(p) + (n - 0.5) * 0.9) * smoothstep(0.22, 0.72, n + 0.16);
	ALBEDO = COLOR.rgb * bright * mix(0.86, 1.0, n);
	ALPHA = body * COLOR.a * mix(0.15, 1.0, near_);
}
