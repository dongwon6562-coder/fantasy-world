shader_type spatial;
render_mode unshaded, blend_mul, depth_draw_never, shadows_disabled;
// 물건이 놓인 자리의 부드러운 그늘
uniform float dark = 0.6;

void fragment() {
	vec2 p = abs(UV * 2.0 - 1.0);
	float d = length(max(p - 0.45, 0.0)) / 0.55;
	ALBEDO = vec3(1.0 - dark * smoothstep(1.0, 0.0, d));
}
