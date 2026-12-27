shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled;
// 횃불이 발밑의 땅에 떨구는 빛. 땅은 구운 빛만 받으므로 빛을 더한다.
instance uniform float power = 1.0;

void fragment() {
	float r = length(UV * 2.0 - 1.0);
	float fall = pow(max(1.0 - r, 0.0), 2.0);
	ALBEDO = vec3(0.17, 0.066, 0.018) * fall * power;
}
