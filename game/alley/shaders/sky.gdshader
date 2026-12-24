shader_type sky;
// 스캔한 하늘 위쪽 절반. 지평선 아래는 안개 색으로 잇는다. 밤은 해 반대쪽 하늘부터 내려온다.
global uniform vec3 sun_direction;
global uniform float night;
uniform sampler2D panorama : filter_linear, repeat_enable;
uniform sampler2D stars : filter_linear, repeat_enable;
uniform float coverage = 0.53125;   // 그림이 담은 세로 범위(천정에서부터)
uniform float energy = 1.0;

float crater(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 h = fract(sin(vec4(dot(i, vec2(127.1, 311.7)), dot(i + vec2(1.0, 0.0), vec2(127.1, 311.7)), dot(i + vec2(0.0, 1.0), vec2(127.1, 311.7)), dot(i + vec2(1.0), vec2(127.1, 311.7)))) * 43758.5);
	return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y);
}

void sky() {
	float u = atan(EYEDIR.x, -EYEDIR.z) / TAU;
	float v = min(acos(clamp(EYEDIR.y, -1.0, 1.0)) / PI / coverage, 0.995);
	vec3 c = textureLod(panorama, vec2(u, v), 0.0).rgb * energy;
	if (night > 0.0) {
		float glow = pow(clamp(dot(EYEDIR, sun_direction) * 0.5 + 0.5, 0.0, 1.0), 3.0) * (1.0 - clamp(EYEDIR.y, 0.0, 1.0));
		float k = smoothstep(0.0, 1.0, night * 1.9 - 0.9 * glow);
		vec3 dark = textureLod(stars, vec2(u, v), 0.0).rgb;
		dark = mix(min(dark, vec3(0.05, 0.065, 0.13)), dark, smoothstep(0.35, 0.95, night));   // 별은 어두워진 다음에 돋는다
		// 달: 해가 지던 쪽 위에 뜬다
		vec3 moon = normalize(sun_direction + vec3(0.0, 0.16, 0.0));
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
	COLOR = c;
}
