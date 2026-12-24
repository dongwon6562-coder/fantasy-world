shader_type spatial;
render_mode unshaded;
// 숯과 타는 장작. 검은 겉에 붉은 금이 숨 쉬듯 밝아진다.
#include "res://alley/shaders/common.gdshaderinc"

global uniform float hearth;
varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	vec2 p = world_pos.xz * 34.0 + world_pos.y * vec2(27.0, -31.0);
	float n = value_noise(p) * 0.6 + value_noise(p * 2.7) * 0.4;
	float crack = 1.0 - smoothstep(0.0, 0.16, abs(n - 0.5));
	float breath = 0.55 + 0.6 * value_noise(world_pos.xz * 9.0 + vec2(TIME * 0.55, -TIME * 0.35));
	float under = clamp(0.75 - wn.y, 0.0, 1.0);
	float heat = clamp(crack * 0.8 + under * 0.9, 0.0, 1.0) * breath;
	vec3 ash = mix(vec3(0.012, 0.010, 0.009), vec3(0.16, 0.135, 0.12), smoothstep(0.35, 0.95, wn.y) * smoothstep(0.35, 0.7, value_noise(p * 0.6)));
	vec3 glow = mix(vec3(1.0, 0.07, 0.008), vec3(1.0, 0.34, 0.06), heat) * heat * heat * 2.4;
	ALBEDO = ash * (0.5 + 1.4 * hearth) + glow * (0.75 + 0.25 * hearth);
}
