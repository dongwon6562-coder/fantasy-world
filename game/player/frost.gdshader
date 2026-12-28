shader_type canvas_item;
// 몸이 식을수록 시야의 가장자리에서 서리꽃이 자라 들어온다.
uniform float much = 0.0;
global uniform sampler2D noise_tex : filter_linear, repeat_enable;

float n(vec2 p) {
	return textureLod(noise_tex, p, 0.0).r;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	vec2 q = UV * vec2(2.16, 1.0);
	float edge = max(abs(p.x) * 0.98, abs(p.y) * 0.94) * 0.6 + length(p * vec2(0.80, 0.80)) * 0.4;
	float broad = n(q * 0.018) * 0.6 + n(q * 0.05 + 0.37) * 0.4;
	// 바늘처럼 뻗는 결
	float needles = 1.0 - abs(n(q * vec2(0.16, 0.05) + broad * 0.03) * 2.0 - 1.0);
	needles = max(needles, 1.0 - abs(n(q * vec2(0.05, 0.17) + 0.5 - broad * 0.03) * 2.0 - 1.0));
	float grown = edge + (broad - 0.5) * 0.30 + (needles - 0.6) * 0.16;
	float ice = smoothstep(1.16 - 0.40 * much, 1.42 - 0.34 * much, grown) * smoothstep(0.0, 0.15, much);
	COLOR = vec4(mix(vec3(0.62, 0.74, 0.86), vec3(0.93, 0.97, 1.0), pow(needles, 3.0)), clamp(ice * (0.42 + 0.45 * pow(needles, 2.0)), 0.0, 0.85));
}
