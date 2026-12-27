shader_type spatial;
render_mode cull_disabled, shadows_disabled;
// 손 위에 자라는 얼음 결정
void fragment() {
	float edge = 1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	edge *= edge;
	ALBEDO = mix(vec3(0.34, 0.55, 0.68), vec3(0.90, 0.97, 1.0), clamp(edge + COLOR.r * 0.35, 0.0, 1.0));
	ROUGHNESS = 0.10;
	SPECULAR = 0.8;
	EMISSION = vec3(0.10, 0.22, 0.30) * (0.4 + edge);
}
