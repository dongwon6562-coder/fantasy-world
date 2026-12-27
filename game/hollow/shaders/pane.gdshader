shader_type spatial;
render_mode ambient_light_disabled, cull_disabled, shadows_disabled;
// 고목 집의 둥근 창. 뿌연 유리 너머로 화덕의 불빛이 비친다.
#include "res://alley/shaders/common.gdshaderinc"

uniform float glow = 0.3;

void fragment() {
	float grain = value_noise(UV * 9.0 + 3.0) * 0.5 + value_noise(UV * 23.0) * 0.3;
	float flick = 0.9 + 0.1 * sin(TIME * 7.0) * sin(TIME * 4.3);
	vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	vec3 wv = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
	float f = 0.06 + 0.6 * pow(1.0 - abs(dot(wv, wn)), 4.0);
	ALBEDO = vec3(0.02, 0.022, 0.018);
	ROUGHNESS = 0.25;
	EMISSION = vec3(1.0, 0.56, 0.22) * (0.35 + 0.9 * grain) * glow * flick * (1.0 - 0.45 * length(UV)) + sky_color(reflect(-wv, wn)) * f * 0.6;
	ALPHA = 0.86;
}
