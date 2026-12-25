shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back;
// 안으로 열어 둔 창짝의 유리. 납선으로 엮은 마름모가 하늘을 옅게 비춘다.
#include "res://alley/shaders/common.gdshaderinc"

void fragment() {
	vec2 p = UV * vec2(4.6, 3.4);
	vec2 q = vec2(p.x + p.y, p.x - p.y);
	vec2 f = abs(fract(q) - 0.5);
	float edge = 0.5 - max(f.x, f.y);
	float w = fwidth(edge) + 0.0001;
	float lead = 1.0 - smoothstep(0.045 - w, 0.045 + w, edge);
	float tilt = hash12(floor(q) + 3.0);
	float graze = pow(1.0 - abs(dot(NORMAL, VIEW)), 3.0);
	vec3 sheen = mix(mix(vec3(0.95, 0.60, 0.42), vec3(0.05, 0.07, 0.12), night), vec3(1.0, 1.08, 1.18) * day_tint, daylight);
	ALBEDO = mix(sheen, vec3(0.035, 0.03, 0.026), lead);
	ALPHA = mix(0.07 + 0.06 * tilt + 0.35 * graze, 0.95, lead);
}
