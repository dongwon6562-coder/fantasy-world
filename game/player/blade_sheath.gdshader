shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled, depth_test_disabled;
// 칼날을 감싸고 끝으로 흐르는 불이나 바람, 날에 앉은 서리. UV.y 1은 손잡이, 0은 칼끝, UV.x 0.5가 칼날의 가운데

uniform float fire = 0.0;
uniform float wind = 0.0;
uniform float ice = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	float across = UV.x * 2.0 - 1.0;
	float along = 1.0 - UV.y;
	float ends = smoothstep(0.0, 0.07, along) * smoothstep(1.0, 0.90, along);
	vec3 light = vec3(0.0);
	if (fire > 0.0) {
		float rough = noise(vec2(across * 2.2 + 4.0, along * 9.0 - TIME * 3.4)) * 0.65 + noise(vec2(across * 5.0, along * 21.0 - TIME * 6.1)) * 0.35;
		float edge = abs(across) + (rough - 0.5) * 0.9;
		float body = smoothstep(0.62, 0.12, edge);
		float core = smoothstep(0.30, 0.0, edge);
		light += (vec3(1.0, 0.27, 0.035) * body * 0.85 + vec3(1.0, 0.62, 0.20) * core * 0.75) * fire * ends * (0.7 + 0.6 * rough);
	}
	if (wind > 0.0) {
		// 칼날을 휘감아 도는 바람 세 가닥. 뒤로 돌아간 데는 흐리다
		float turn = along * 15.0 - TIME * 9.0;
		for (int i = 0; i < 3; i++) {
			float phase = turn + float(i) * 2.094;
			float thin = 0.055 + 0.05 * along;
			float line = smoothstep(thin, 0.0, abs(across - sin(phase) * (0.42 + 0.3 * along)));
			light += vec3(0.42, 0.85, 0.80) * line * (0.30 + 0.35 * cos(phase)) * (0.5 + noise(vec2(phase, along * 6.0)));
		}
		light += vec3(0.30, 0.62, 0.60) * smoothstep(0.35, 0.0, abs(across)) * 0.22;
		light = mix(light, light * ends, 1.0) * wind;
	}
	if (ice > 0.0) {
		// 날을 따라 자란 결정과 아래로 흘러내리는 찬 김
		float grain = noise(vec2(across * 7.0, along * 34.0));
		float spike = noise(vec2(along * 46.0, 3.0)) * 0.34 + 0.10;
		float rime = smoothstep(spike, spike * 0.35, abs(across)) * (0.35 + 0.9 * step(0.62, grain) * (0.6 + 0.4 * sin(TIME * 3.0 + grain * 40.0)));
		float mist = noise(vec2(across * 1.8, along * 6.0 + TIME * 0.7)) * smoothstep(0.95, 0.2, abs(across));
		light += (vec3(0.42, 0.68, 0.88) * rime * 0.62 + vec3(0.30, 0.46, 0.58) * mist * 0.26) * ends * ice;
	}
	ALBEDO = max(light, vec3(0.0));
}
