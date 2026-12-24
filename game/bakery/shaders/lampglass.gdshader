shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never;
// 등불 유리: 안의 촛불을 받아 은은하게 빛난다.

void fragment() {
	float rim = 1.0 - abs(dot(NORMAL, VIEW));
	ALBEDO = vec3(1.0, 0.42, 0.12) * (0.10 + 0.25 * rim);
}
