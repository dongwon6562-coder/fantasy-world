shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, fog_disabled;
// 물건이 놓인 자리의 부드러운 그늘
uniform float dark = 0.6;

void fragment() {
	vec2 p = abs(UV * 2.0 - 1.0);
	float d = length(max(p - 0.45, 0.0)) / 0.55;
	ALBEDO = vec3(0.0);        // 곱하기로 섞으면 Mobile 렌더러에서 가장자리까지 어두워진다
	ALPHA = dark * (1.0 - smoothstep(0.0, 1.0, d));
}
