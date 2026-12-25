shader_type canvas_item;
// 다친 정도에 따라 시야의 가장자리가 어둡고 붉게 조여 온다. 물린 순간에는 그쪽이 번쩍인다.

uniform float weak = 0.0;
uniform float pain = 0.0;
uniform float pulse = 0.0;
uniform float side = 0.0;
global uniform sampler2D noise_tex : filter_linear, repeat_enable;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float ragged = texture(noise_tex, UV * vec2(0.021, 0.011)).r * 0.6 + texture(noise_tex, UV * vec2(0.06, 0.03) + 0.3).r * 0.4;
	float edge = length(p * vec2(0.82, 0.95)) + (ragged - 0.5) * 0.34;
	float ring = smoothstep(1.18 - 0.62 * weak - 0.05 * pulse * weak, 1.45 - 0.30 * weak, edge) * smoothstep(0.0, 0.12, weak);
	float hit = pain * (smoothstep(0.35, 1.25, edge + p.x * side * 0.45) * 0.85 + 0.16);
	vec3 blood = mix(vec3(0.05, 0.002, 0.002), vec3(0.26, 0.012, 0.008), 0.35 + 0.4 * ragged + 0.25 * pulse);
	float a = ring * (0.72 + 0.2 * pulse);
	COLOR = vec4(mix(blood, vec3(0.42, 0.015, 0.01), hit), clamp(max(a, hit), 0.0, 0.96));
}
