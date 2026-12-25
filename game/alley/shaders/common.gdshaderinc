// 골목 장면의 재질이 함께 쓰는 계산. 해는 실시간 빛, 나머지 빛은 라이트맵이나 간단한 식으로 받는다.
global uniform vec3 sun_direction;   // 해가 있는 쪽
global uniform sampler2D noise_tex : filter_linear, repeat_enable;
global uniform float night;          // 0 노을, 1 깊은 밤
global uniform float indoors;        // 1이면 플레이어가 문 닫힌 빵집 안에 있다

float hash12(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

// 격자점마다 정해 둔 난수를 그림에서 읽는다. 식으로 만들면 화소마다 수십 번 계산해야 한다
float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	return textureLod(noise_tex, (i + f + 0.5) / 256.0, 0.0).r;
}

// 노을 하늘을 대신하는 부드러운 색. 반사와 잎의 은은한 빛에 쓴다.
vec3 sky_color(vec3 d) {
	if (indoors > 0.99) {   // 방 안에서는 창 쪽의 흐린 노을빛과 화덕 쪽의 붉은빛
		vec3 room = mix(vec3(0.62, 0.42, 0.30), vec3(0.34, 0.20, 0.11), night) * (0.75 + 0.25 * d.y);
		return room + mix(vec3(0.95, 0.60, 0.40), vec3(0.06, 0.08, 0.13), night) * max(d.x, 0.0) + vec3(1.15, 0.42, 0.11) * pow(max(-d.x, 0.0), 2.0);
	}
	float toward = pow(clamp(dot(d, sun_direction) * 0.5 + 0.5, 0.0, 1.0), 3.0);
	vec3 c = mix(vec3(0.52, 0.38, 0.44), vec3(0.28, 0.29, 0.46), clamp(d.y, 0.0, 1.0));
	c = mix(c, vec3(1.9, 0.85, 0.30), toward * 0.75);
	vec3 dark = mix(vec3(0.050, 0.060, 0.100), vec3(0.028, 0.038, 0.080), clamp(d.y, 0.0, 1.0)) + vec3(0.16, 0.20, 0.27) * toward * toward;
	c = mix(c, dark, night);
	return mix(mix(vec3(0.10, 0.075, 0.05), vec3(0.010, 0.011, 0.015), night), c, smoothstep(-0.25, 0.15, d.y));
}

vec3 sky_reflection(vec3 view_dir, vec3 n, float roughness, float occlusion) {
	vec3 r = reflect(-view_dir, n);
	float f = 0.04 + (max(1.0 - roughness, 0.04) - 0.04) * pow(1.0 - clamp(dot(view_dir, n), 0.0, 1.0), 5.0);
	return sky_color(r) * f * occlusion;
}

// 땅과 벽에서 튕겨 오는 빛처럼, 식으로 어림한 노을빛이 밤에 남는 정도
vec3 dusk(vec3 c) {
	return c * mix(vec3(1.0), vec3(0.07, 0.09, 0.13), night);
}

// 노을 때와 밤에 구운 빛을 시간에 맞춰 섞는다
vec3 baked_light(sampler2D day_map, sampler2D night_map, vec2 uv) {
	if (night <= 0.0) {
		return texture(day_map, uv).rgb;
	}
	return mix(texture(day_map, uv).rgb, texture(night_map, uv).rgb, night);
}
