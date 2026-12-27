shader_type spatial;
render_mode ambient_light_disabled, blend_mix, depth_draw_never, shadows_disabled;
// 몸에 앉은 서리와 얼음. cold가 커질수록 결정이 번져 온몸을 덮는다
#include "res://alley/shaders/common.gdshaderinc"

uniform float cold = 0.0;
varying vec3 spot;

void vertex() {
	spot = VERTEX;
	VERTEX += NORMAL * 0.006 * cold;
}

void fragment() {
	vec3 p = spot * 9.0;
	float big = value_noise(p.xy + p.z * 0.7) * 0.6 + value_noise(p.yz * 2.3 + p.x) * 0.4;
	vec2 q = p.xy * 3.1 + p.zx * 1.7;
	float vein = 1.0 - abs(value_noise(q) * 2.0 - 1.0);
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	float over = smoothstep(1.0 - cold * 1.05, 1.18 - cold * 0.95, big);
	float white = clamp(pow(vein, 5.0) * 0.55 + edge * 0.8 + smoothstep(0.45, 0.75, big) * 0.35, 0.0, 1.0);
	vec3 stuff = mix(vec3(0.20, 0.36, 0.45), vec3(0.74, 0.84, 0.90), white);
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	ALBEDO = stuff * 0.45;
	EMISSION = stuff * open_sky(normalize(n + vec3(0.0, 0.9, 0.0))) * 0.62;
	ROUGHNESS = mix(0.32, 0.75, white);
	SPECULAR = 0.35;
	ALPHA = over * clamp(0.50 + white * 0.45, 0.0, 0.95);
}
