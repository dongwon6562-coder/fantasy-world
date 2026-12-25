// 구운 빛으로만 밝히는 실내 재질의 공통 계산(빵집, 여관).

// 거친 정도에 따라 번지는 하이라이트
float glint(vec3 n, vec3 v, vec3 to_light, float rough) {
	vec3 h = normalize(to_light + v + vec3(0.0003, 0.0002, 0.0001));
	float a = max(rough * rough, 0.02);
	a *= a;
	float nh = clamp(dot(n, h), 0.0, 1.0);
	float d = max(nh * nh * (a - 1.0) + 1.0, 0.0001);
	float f = 0.04 + 0.96 * pow(1.0 - clamp(dot(v, h), 0.0, 1.0), 5.0);
	return min(a / (PI * d * d), 40.0) * f * clamp(dot(n, to_light) * 3.0, 0.0, 1.0);
}

// 굴곡이 빛 쪽을 보면 밝고 등지면 어둡게
float relief(vec3 bumped, vec3 plain, vec3 to_light) {
	return clamp((max(dot(bumped, to_light), 0.0) + 0.30) / (max(dot(plain, to_light), 0.0) + 0.30), 0.25, 2.2);
}
