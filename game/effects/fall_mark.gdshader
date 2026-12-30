shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// 무언가 떨어질 자리. 가운데는 그림자처럼 어둡고, 붉은 테두리가 때에 맞춰 안으로 조여든다
uniform float near = 0.0;
uniform float much = 1.0;

void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float shade = smoothstep(1.0, 0.35, r) * mix(0.15, 0.62, near);
	float rim = smoothstep(0.06, 0.0, abs(r - 0.90));
	float close = smoothstep(0.05, 0.0, abs(r - mix(0.90, 0.10, near)));
	float line = max(rim * 0.55, close * 0.85) * smoothstep(1.0, 0.95, r);
	ALBEDO = mix(vec3(0.01), vec3(0.95, 0.24, 0.07), clamp(line * 1.4, 0.0, 1.0));
	ALPHA = clamp(max(shade, line), 0.0, 0.9) * much;
}
