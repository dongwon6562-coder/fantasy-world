// 쌓인 눈과 계절의 빛깔. 바깥 재질이 함께 쓴다. common.gdshaderinc를 먼저 넣는다.
global uniform float snowfall;           // 지금 내리는 눈
global uniform float snow;               // 쌓인 정도. 0 맨땅, 1 발목까지
global uniform vec4 season;              // x 단풍, y 잎이 진 정도, z 새봄, w 시든 풀

const vec3 SNOW = vec3(0.375, 0.398, 0.440);       // 볕에 타 버리지 않을 만큼 눌러 둔 흰빛

const float SNOW_CALM = 0.32;                    // 볕을 바로 받는 눈은 이만큼 더 눌러 결이 보이게 한다

// 위를 보는 면에 눈이 덮인 정도. up은 법선의 높이, hold는 눈이 걸리는 정도(틈과 얼룩, 0.5가 보통)
float snow_on(float up, float hold) {
	float edge = mix(1.35, 0.30, sqrt(snow));
	return smoothstep(edge - 0.10, edge + 0.13, up + (hold - 0.5) * 0.55) * smoothstep(0.0, 0.08, snow);
}

// 평평한 땅에 덮인 정도. trodden이 1이면 발길이 잦아 녹고 다져진 자리
float snow_ground(float hold, float trodden) {
	float deep = snow * mix(1.0, 0.40, trodden);
	return smoothstep(0.0, 0.16, deep * 1.25 - 0.17 - (1.0 - hold) * 0.55 * mix(1.0, 1.25, trodden));
}

// 자갈길에서 발길에 닳아 돌머리가 드러나는 자리. 눈이 내리는 동안에는 새 눈이 덮는다
float trodden_at(vec2 at, float broad) {
	return smoothstep(0.46, 0.66, value_noise(at * 0.31 + 9.0) * 0.55 + broad * 0.45) * (1.0 - 0.7 * snowfall);
}

// 바람이 다듬은 눈밭의 결. xz는 법선을 기울일 양, y는 밝기에 곱할 값
vec3 snow_relief(vec2 at) {
	vec2 e = vec2(0.16, 0.0);
	vec2 q = at * vec2(0.9, 1.5);
	float here = value_noise(q) + 0.45 * value_noise(q * 2.9 + 7.0);
	float right = value_noise(q + e.xy) + 0.45 * value_noise((q + e.xy) * 2.9 + 7.0);
	float down = value_noise(q + e.yx) + 0.45 * value_noise((q + e.yx) * 2.9 + 7.0);
	return vec3((here - right) * 1.15, 0.86 + 0.20 * here, (here - down) * 1.15);
}

// 볕을 받아 반짝이는 눈 알갱이. v는 눈 쪽(세상 기준)
float snow_glitter(vec3 at, vec3 v, float away) {
	vec2 cell = floor(at.xz * 260.0);
	vec3 h = fract(sin(vec3(dot(cell, vec2(127.1, 311.7)), dot(cell, vec2(269.5, 183.3)), dot(cell, vec2(419.2, 371.9)))) * 43758.5);
	vec3 facet = normalize(vec3(h.x - 0.5, 1.1, h.y - 0.5));
	return step(0.955, h.z) * pow(max(dot(reflect(-v, facet), sun_direction), 0.0), 160.0) * smoothstep(6.0, 1.5, away) * (1.0 - overcast);
}
