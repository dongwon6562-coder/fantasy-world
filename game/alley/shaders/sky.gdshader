shader_type sky;
// 스캔한 하늘 위쪽 절반. 지평선 아래는 안개 색으로 잇는다. 밤은 해 반대쪽 하늘부터 내려온다.
global uniform vec3 sun_direction;
global uniform float night;
global uniform float daylight;
global uniform vec3 day_tint;
uniform sampler2D panorama : filter_linear, repeat_enable;
uniform sampler2D stars : filter_linear, repeat_enable;
uniform sampler2D clouds : filter_linear, repeat_enable;   // 낮 하늘. 해는 그려져 있지 않다
global uniform float overcast;
uniform sampler2D rainclouds : filter_linear, repeat_enable;   // 비구름
uniform vec3 sunset = vec3(0.397, 0.216, -0.892);          // 노을의 해와 달이 있는 쪽
uniform float dawn = 0.0;     // 1이면 노을 그림을 반대쪽으로 돌려 해가 뜨는 하늘로 쓴다
uniform float coverage = 0.53125;   // 그림이 담은 세로 범위(천정에서부터)
uniform float energy = 1.0;

float crater(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 h = fract(sin(vec4(dot(i, vec2(127.1, 311.7)), dot(i + vec2(1.0, 0.0), vec2(127.1, 311.7)), dot(i + vec2(0.0, 1.0), vec2(127.1, 311.7)), dot(i + vec2(1.0), vec2(127.1, 311.7)))) * 43758.5);
	return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y);
}

// 높은 산에서는 그림 속 지평선보다 아래까지 보인다. 거기는 옆으로 번진 안개 빛깔로 이어 세로줄이 서지 않게 한다
vec3 skyline(sampler2D map, vec2 at, float under) {
	vec3 c = textureLod(map, at, 0.0).rgb;
	if (under > 0.0) {
		vec3 sum = vec3(0.0);
		for (int i = -4; i < 4; i++) {
			sum += textureLod(map, vec2(at.x + (float(i) + 0.5) * 0.012, at.y), 0.0).rgb;
		}
		c = mix(c, sum / 8.0, under);
	}
	return c;
}

void sky() {
	float u = atan(EYEDIR.x, -EYEDIR.z) / TAU;
	float v = acos(clamp(EYEDIR.y, -1.0, 1.0)) / PI / coverage;
	float under = smoothstep(0.915, 0.942, v);
	v = min(v, 0.938);          // 지평선 아래는 지평선의 빛깔로 잇는다
	vec3 to_sunset = dawn > 0.5 ? vec3(-sunset.x, sunset.y, -sunset.z) : sunset;
	// 해가 뜨기 전에는 그림 속의 해를 지평선 밑으로 가라앉힌다
	float low = min(v + dawn * 0.075 * (1.0 - v), 0.995);
	vec3 c = daylight < 1.0 ? skyline(panorama, vec2(u + 0.5 * dawn, low), under) * energy : vec3(0.0);
	if (night > 0.0) {
		float glow = pow(clamp(dot(EYEDIR, to_sunset) * 0.5 + 0.5, 0.0, 1.0), 3.0) * (1.0 - clamp(EYEDIR.y, 0.0, 1.0));
		float k = smoothstep(0.0, 1.0, night * 1.9 - 0.9 * glow);
		vec3 dark = textureLod(stars, vec2(u, v), 0.0).rgb;
		dark = mix(min(dark, vec3(0.05, 0.065, 0.13)), dark, smoothstep(0.35, 0.95, night));   // 별은 어두워진 다음에 돋는다
		// 달: 해가 지던 쪽 위에 뜬다
		vec3 moon = normalize(sunset + vec3(0.0, 0.16, 0.0));
		vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), moon));
		vec2 p = vec2(dot(EYEDIR, side), dot(EYEDIR, cross(moon, side))) / 0.0125;
		float r = length(p);
		float disc = smoothstep(1.0, 0.93, r) * step(0.0, dot(EYEDIR, moon));
		float seas = crater(p * 1.6 + 3.0) * 0.6 + crater(p * 4.1) * 0.28 + crater(p * 9.0) * 0.12;
		vec3 face = vec3(1.0, 0.95, 0.84) * mix(0.75, 1.75, smoothstep(0.30, 0.68, seas)) * (0.75 + 0.25 * sqrt(max(1.0 - r * r, 0.0)));
		float halo = exp(-max(r - 1.0, 0.0) * 0.30) * 0.20 + exp(-r * 0.045) * 0.07;
		dark += vec3(0.62, 0.70, 0.85) * halo * step(0.0, dot(EYEDIR, moon));
		dark = mix(dark, face, disc);
		// 어스름: 붉은 띠가 가장 늦게까지 남고 푸르게 식는다
		vec3 cool = c * mix(vec3(1.0), vec3(0.22, 0.24, 0.42), smoothstep(0.1, 0.8, night));
		c = mix(cool, dark, k);
	}
	if (daylight > 0.0) {
		// 구름은 아침저녁으로 해 쪽부터 붉게 물든다
		vec3 blue = skyline(clouds, vec2(u, v), under);
		float toward = clamp(dot(EYEDIR, sun_direction) * 0.5 + 0.5, 0.0, 1.0);
		vec3 lit = blue * mix(day_tint, vec3(1.0), 0.35 * (1.0 - pow(toward, 2.0)));
		float ang = acos(clamp(dot(EYEDIR, sun_direction), -1.0, 1.0));
		vec3 warm = day_tint / max(max(day_tint.r, day_tint.g), day_tint.b);
		lit += warm * (exp(-ang * 7.0) * 0.55 + exp(-ang * 24.0) * 1.6);
		lit += warm * 14.0 * smoothstep(0.0085, 0.0070, ang);
		c = mix(c, lit, smoothstep(0.0, 1.0, daylight));
	}
	if (overcast > 0.0) {
		vec3 cloud = skyline(rainclouds, vec2(u, v), under);
		float toward = pow(clamp(dot(EYEDIR, sun_direction) * 0.5 + 0.5, 0.0, 1.0), 3.0);
		vec3 tone = mix(mix(vec3(0.58, 0.55, 0.60) * (1.0 + 0.35 * toward), vec3(0.034, 0.040, 0.056), smoothstep(0.0, 0.9, night)), mix(day_tint, vec3(dot(day_tint, vec3(0.3, 0.59, 0.11))), 0.6), daylight);
		// 구름은 옅은 자리부터 덮인다
		float cover = smoothstep(0.0, 0.35, overcast * 1.35 - (1.0 - clamp(cloud.g, 0.0, 1.0)) * 0.35);
		c = mix(c, cloud * tone, cover);
	}
	COLOR = c;
}
