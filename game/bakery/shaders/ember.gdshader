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
	// 어느 쪽을 보는 면이든 무늬가 늘어지지 않게 가장 넓게 보이는 쪽에서 그린다
	vec3 side = abs(wn);
	vec2 p = (side.y > side.x && side.y > side.z ? world_pos.xz : (side.x > side.z ? world_pos.zy : world_pos.xy)) * 62.0;
	float n = value_noise(p) * 0.55 + value_noise(p * 2.3) * 0.30 + value_noise(p * 5.1) * 0.15;
	float crack = 1.0 - smoothstep(0.0, 0.085, abs(n - 0.5));
	float breath = 0.35 + 0.9 * value_noise(world_pos.xz * 11.0 + vec2(TIME * 0.55, -TIME * 0.35));
	float under = smoothstep(0.15, -0.9, wn.y);
	float heat = clamp(crack * 0.75 + under * 0.8 + smoothstep(0.55, 0.8, n) * 0.25, 0.0, 1.0) * breath;
	vec3 ash = mix(vec3(0.012, 0.010, 0.009), vec3(0.07, 0.058, 0.05), smoothstep(0.35, 0.95, wn.y) * smoothstep(0.35, 0.7, value_noise(p * 0.4)) * (0.6 + 0.8 * n));
	vec3 glow = mix(vec3(0.75, 0.035, 0.003), vec3(1.0, 0.19, 0.018), heat) * heat * 0.95;
	ALBEDO = ash * (0.4 + 0.8 * hearth) + glow * (0.75 + 0.25 * hearth);
}
