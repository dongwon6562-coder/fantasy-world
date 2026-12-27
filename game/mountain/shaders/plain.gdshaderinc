// 먼 들판의 빛깔: 밭과 숲의 얼룩. common.gdshaderinc를 먼저 넣는다.
vec3 plain_color(vec3 at) {
	float broad = value_noise(at.xz * 0.006);
	float mid = value_noise(at.xz * 0.021 + 3.0);
	float fine = value_noise(at.xz * 0.09);
	vec3 a = mix(vec3(0.085, 0.105, 0.032), vec3(0.165, 0.145, 0.055), smoothstep(0.35, 0.65, mid)) * (0.75 + 0.5 * fine) * 1.5;
	float woods = smoothstep(0.50, 0.58, broad * 0.6 + mid * 0.3 + fine * 0.12) * smoothstep(230.0, 150.0, at.y);
	a = mix(a, vec3(0.022, 0.034, 0.018) * (0.6 + 0.8 * fine), woods);
	return a;
}
