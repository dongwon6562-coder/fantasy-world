shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// 저녁 하늘을 도는 새 떼. 날갯짓은 정점을 움직여 만든다.
varying float phase;

void vertex() {
	phase = INSTANCE_CUSTOM.x;
	// 몇 번 퍼덕이고 잠깐 활공한다
	float beat = smoothstep(-0.3, 0.4, sin(TIME * 0.7 + phase * 6.28));
	float flap = sin(TIME * 9.0 + phase * 20.0) * 0.55 * beat + 0.12;
	VERTEX.y += abs(VERTEX.x) * flap;
}

void fragment() {
	ALBEDO = vec3(0.035, 0.026, 0.030);
}
