shader_type canvas_item;
// 별자리 화면의 밤하늘. 은하수가 비스듬히 흐르고 먼 별이 흩어져 있다
float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

float cloud(vec2 p) {
	return noise(p) * 0.5 + noise(p * 2.1 + 7.0) * 0.27 + noise(p * 4.3 + 3.0) * 0.15 + noise(p * 9.1) * 0.08;
}

void fragment() {
	vec2 at = UV * vec2(2.16, 1.0);
	float band = abs(at.y - 0.15 - at.x * 0.33 + (cloud(at * 2.0) - 0.5) * 0.35);
	float milk = smoothstep(0.42, 0.0, band) * (0.35 + 0.9 * cloud(at * 5.0 + 11.0));
	float dark = smoothstep(0.50, 0.72, cloud(at * 4.0 + 31.0)) * smoothstep(0.22, 0.0, band);
	vec3 sky = mix(vec3(0.010, 0.016, 0.040), vec3(0.030, 0.036, 0.085), UV.y);
	sky += vec3(0.070, 0.080, 0.135) * milk * (1.0 - 0.75 * dark) + vec3(0.05, 0.025, 0.045) * milk * milk;
	for (int i = 0; i < 3; i++) {
		float size = 60.0 + 55.0 * float(i);
		vec2 cell = floor(at * size);
		float dice = hash(cell + float(i) * 17.0);
		vec2 spot = vec2(hash(cell + 3.1), hash(cell + 8.7)) * 0.6 + 0.2;
		float star = smoothstep(0.16, 0.0, length(fract(at * size) - spot)) * step(0.955 - 0.03 * milk, dice);
		float blink = 0.75 + 0.25 * sin(TIME * (1.0 + dice * 2.0) + dice * 90.0);
		sky += mix(vec3(0.75, 0.84, 1.0), vec3(1.0, 0.86, 0.70), hash(cell + 5.0)) * star * blink * (0.30 + 0.5 * hash(cell + 2.0));
	}
	float edge = smoothstep(1.25, 0.45, length((UV - 0.5) * vec2(1.5, 1.5)));
	COLOR = vec4(sky * mix(0.55, 1.0, edge), 0.985 * COLOR.a);
}
