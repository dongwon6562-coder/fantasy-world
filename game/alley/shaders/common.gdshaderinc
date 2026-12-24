// 골목 장면의 재질이 함께 쓰는 계산. 해는 실시간 빛, 나머지 빛은 라이트맵이나 간단한 식으로 받는다.
global uniform vec3 sun_direction;   // 해가 있는 쪽

float hash12(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash12(i), hash12(i + vec2(1.0, 0.0)), f.x),
			mix(hash12(i + vec2(0.0, 1.0)), hash12(i + vec2(1.0, 1.0)), f.x), f.y);
}

// 노을 하늘을 대신하는 부드러운 색. 반사와 잎의 은은한 빛에 쓴다.
vec3 sky_color(vec3 d) {
	float toward = pow(clamp(dot(d, sun_direction) * 0.5 + 0.5, 0.0, 1.0), 3.0);
	vec3 c = mix(vec3(0.52, 0.38, 0.44), vec3(0.28, 0.29, 0.46), clamp(d.y, 0.0, 1.0));
	c = mix(c, vec3(1.9, 0.85, 0.30), toward * 0.75);
	return mix(vec3(0.10, 0.075, 0.05), c, smoothstep(-0.25, 0.15, d.y));
}

vec3 sky_reflection(vec3 view_dir, vec3 n, float roughness, float occlusion) {
	vec3 r = reflect(-view_dir, n);
	float f = 0.04 + (max(1.0 - roughness, 0.04) - 0.04) * pow(1.0 - clamp(dot(view_dir, n), 0.0, 1.0), 5.0);
	return sky_color(r) * f * occlusion;
}
