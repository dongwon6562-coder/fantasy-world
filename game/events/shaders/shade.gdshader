shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, cull_disabled;
// 불을 등진 사람의 그림자. 발밑에서는 또렷하고 멀어질수록 넓게 번진다. 불길을 따라 일렁인다.
global uniform float feast;

void fragment() {
	float far = UV.y;
	float wide = mix(0.30, 0.95, far);
	float x = abs(UV.x * 2.0 - 1.0) / wide;
	float legs = mix(0.75 + 0.25 * smoothstep(0.0, 0.5, x), 1.0, smoothstep(0.05, 0.35, far));
	float dark = smoothstep(1.0, mix(0.55, 0.0, far), x) * smoothstep(1.0, 0.25, far) * smoothstep(0.0, 0.04, far) * legs;
	ALBEDO = vec3(0.012, 0.008, 0.010);
	ALPHA = dark * 0.62 * clamp(feast, 0.0, 1.0) * (0.92 + 0.08 * sin(TIME * 9.0 + x * 3.0));
}
