// 골목 장면의 재질이 함께 쓰는 계산. 해는 실시간 빛, 나머지 빛은 라이트맵이나 간단한 식으로 받는다.
global uniform vec3 sun_direction;   // 해가 있는 쪽
global uniform sampler2D noise_tex : filter_linear, repeat_enable;
global uniform float night;          // 0 노을, 1 깊은 밤
global uniform float daylight;       // 1이면 환한 낮, 0이면 노을이나 밤
global uniform vec3 day_tint;        // 낮의 빛깔과 세기. 아침과 저녁 무렵에는 붉고 약하다
global uniform float overcast;       // 1이면 하늘이 비구름으로 덮였다
global uniform float indoors;        // 1이면 플레이어가 문 닫힌 빵집 안에 있다
global uniform float feast;          // 축제의 등불이 켜진 정도
global uniform float cave;           // 1이면 플레이어가 빛이 들지 않는 지하에 있다

// 구름 낀 하늘에서 고르게 내려오는 빛. up이 1이면 머리 위
vec3 grey_sky(float up) {
	float level = mix(mix(0.40, 0.030, night), 0.66 * dot(day_tint, vec3(0.3, 0.59, 0.11)), daylight);
	return vec3(0.89, 0.97, 1.10) * level * (0.78 + 0.34 * up);
}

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

// 구름이 땅에 드리운 그늘. 바람을 따라 천천히 흐르고, 사람과 집이 밝은 채로 남지 않게 먼 데에만 든다
float cloud_shade(vec2 at, float away) {
	float far = smoothstep(45.0, 190.0, away) * (1.0 - overcast) * (1.0 - night);
	if (far <= 0.0) {
		return 1.0;
	}
	vec2 p = at - vec2(5.5, 2.5) * TIME;
	float n = value_noise(p * vec2(0.0036, 0.0049)) * 0.60 + value_noise(p * vec2(0.0111, 0.0137) + 7.0) * 0.27 + value_noise(p * 0.037) * 0.13;
	return 1.0 - 0.72 * far * smoothstep(0.50, 0.66, n);
}

// 노을 하늘을 대신하는 부드러운 색. 반사와 잎의 은은한 빛에 쓴다.
vec3 open_sky(vec3 d) {
	if (indoors > 2.5) {    // 성의 큰 방: 양쪽의 높은 창과 동쪽의 벽난로
		vec3 hall = mix(mix(vec3(0.58, 0.43, 0.34), vec3(0.34, 0.215, 0.125), night), vec3(0.60, 0.58, 0.55) * day_tint, daylight) * (0.78 + 0.28 * d.y);
		vec3 gleam = mix(mix(vec3(1.00, 0.62, 0.40), vec3(0.07, 0.09, 0.15), night), vec3(1.05, 1.08, 1.14) * day_tint, daylight);
		return hall + gleam * abs(d.x) * 0.75 * smoothstep(-0.6, 0.5, d.y) + vec3(1.15, 0.42, 0.11) * 0.55 * pow(max(d.x, 0.0), 3.0);
	}
	if (indoors > 1.5) {    // 얼음 동굴: 얼음을 지나온 푸른 빛
		return mix(vec3(0.05, 0.16, 0.26), vec3(0.20, 0.42, 0.56), clamp(d.y * 0.5 + 0.5, 0.0, 1.0)) * mix(mix(0.42, 0.10, night), 1.0, daylight);
	}
	if (indoors > 0.99) {   // 방 안에서는 창 쪽의 흐린 노을빛과 화덕 쪽의 붉은빛
		vec3 room = mix(vec3(0.62, 0.42, 0.30), vec3(0.34, 0.20, 0.11), night) * (0.75 + 0.25 * d.y);
		room = mix(room, vec3(0.62, 0.56, 0.48) * (0.75 + 0.25 * d.y), daylight);
		return room + mix(mix(vec3(0.95, 0.60, 0.40), vec3(0.06, 0.08, 0.13), night), vec3(1.0, 1.05, 1.12) * day_tint, daylight) * max(d.x, 0.0) + vec3(1.15, 0.42, 0.11) * pow(max(-d.x, 0.0), 2.0);
	}
	float toward = pow(clamp(dot(d, sun_direction) * 0.5 + 0.5, 0.0, 1.0), 3.0);
	vec3 c = mix(vec3(0.52, 0.38, 0.44), vec3(0.28, 0.29, 0.46), clamp(d.y, 0.0, 1.0));
	c = mix(c, vec3(1.9, 0.85, 0.30), toward * 0.75);
	vec3 dark = mix(vec3(0.050, 0.060, 0.100), vec3(0.028, 0.038, 0.080), clamp(d.y, 0.0, 1.0)) + vec3(0.16, 0.20, 0.27) * toward * toward;
	c = mix(c, dark, night);
	vec3 below = mix(vec3(0.10, 0.075, 0.05), vec3(0.010, 0.011, 0.015), night);
	if (daylight > 0.0) {
		vec3 bright = mix(vec3(0.78, 0.88, 1.02), vec3(0.42, 0.55, 0.88), clamp(d.y, 0.0, 1.0)) + vec3(0.9, 0.75, 0.52) * toward * toward;
		c = mix(c, bright * day_tint, daylight);
		below = mix(below, vec3(0.19, 0.18, 0.13) * day_tint, daylight);
	}
	if (overcast > 0.0) {
		c = mix(c, grey_sky(clamp(d.y, 0.0, 1.0)), overcast);
		below = mix(below, below * vec3(0.80, 0.95, 1.15), overcast);
	}
	return mix(below, c, smoothstep(-0.25, 0.15, d.y));
}

// 지금 플레이어가 있는 곳에서 본 하늘빛. 지하에서는 거의 비치지 않는다
vec3 sky_color(vec3 d) {
	return cave > 0.99 ? vec3(0.0016, 0.0020, 0.0028) : open_sky(d) * (1.0 - cave);
}

vec3 sky_reflection(vec3 view_dir, vec3 n, float roughness, float occlusion) {
	vec3 r = reflect(-view_dir, n);
	float f = 0.04 + (max(1.0 - roughness, 0.04) - 0.04) * pow(1.0 - clamp(dot(view_dir, n), 0.0, 1.0), 5.0);
	return sky_color(r) * f * occlusion;
}

// 땅과 벽에서 튕겨 오는 빛처럼, 식으로 어림한 노을빛이 밤과 낮에 바뀐 값
vec3 dusk(vec3 c) {
	vec3 day = vec3(dot(c, vec3(0.3, 0.59, 0.11))) * vec3(1.42, 1.45, 1.42) * day_tint;
	c = mix(c * mix(vec3(1.0), vec3(0.07, 0.09, 0.13), night), day, daylight);
	return mix(c, dot(c, vec3(0.3, 0.59, 0.11)) * vec3(0.72, 0.78, 0.87), overcast) * (1.0 - cave);
}

// 노을, 밤, 낮에 구운 빛을 시간에 맞춰 섞는다. 쓰지 않는 그림은 읽지 않는다
vec3 baked_light(sampler2D dusk_map, sampler2D night_map, sampler2D day_map, vec2 uv) {
	vec3 c = vec3(0.0);
	if (daylight < 1.0) {
		if (night < 1.0) {
			c += texture(dusk_map, uv).rgb * (1.0 - night);
		}
		if (night > 0.0) {
			c += texture(night_map, uv).rgb * night;
		}
		c *= 1.0 - daylight;
	}
	if (daylight > 0.0) {
		c += texture(day_map, uv).rgb * day_tint * daylight;
	}
	if (overcast > 0.0) {   // 해가 없으니 튕긴 빛도 식는다. 밤에는 등불이 남는다
		c = mix(c, dot(c, vec3(0.3, 0.59, 0.11)) * mix(vec3(0.60, 0.65, 0.74), vec3(0.80, 0.87, 0.98), daylight), overcast * (1.0 - 0.75 * night));
	}
	return c;
}

// 흰 천이 한낮의 햇볕에 하얗게 타 버리지 않게, 밝은 빛깔일수록 낮에 눌러 준다
vec3 calm_in_sun(vec3 c) {
	return c * mix(1.0, mix(0.86, 0.50, smoothstep(0.15, 0.65, dot(c, vec3(0.3, 0.59, 0.11)))), daylight);
}
