shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// 바람결. UV.x는 손에서 멀어진 정도, UV.y는 띠의 폭
#include "res://alley/shaders/common.gdshaderinc"
global uniform vec4 orb;
instance uniform float front = 0.0;    // 바람의 앞머리가 다다른 곳
varying float lit;

void vertex() {
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 to = orb.xyz - at;
	// 둘레가 밝을수록 바람결이 또렷하고, 캄캄해도 희미하게 스스로 빛난다
	lit = 0.09 + 0.30 * daylight * (1.0 - cave) + 0.30 * orb.w / (1.0 + dot(to, to) * 0.25);
}

void fragment() {
	float behind = front - UV.x;
	float body = smoothstep(0.0, 0.06, behind) * smoothstep(0.62, 0.10, behind);
	float strand = value_noise(vec2(UV.x * 9.0 - front * 6.0, UV.y * 3.0 + COLOR.r * 40.0));
	float edge = sin(UV.y * 3.14159);
	ALBEDO = mix(vec3(0.78, 0.92, 0.95), vec3(0.45, 0.95, 0.88), 0.4) * lit * body * edge * smoothstep(0.25, 0.8, strand) * smoothstep(0.02, 0.14, UV.x) * smoothstep(1.0, 0.7, UV.x);
}
