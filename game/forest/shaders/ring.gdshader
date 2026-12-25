shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled;
// 물에 번지는 둥근 물결
#include "res://alley/shaders/common.gdshaderinc"
uniform float power = 1.0;

void fragment() {
	float r = length(UV * 2.0 - 1.0);
	float wave = smoothstep(0.10, 0.0, abs(r - 0.86)) + 0.6 * smoothstep(0.08, 0.0, abs(r - 0.58));
	ALBEDO = sky_color(vec3(0.0, 1.0, 0.0)) * 1.15;
	ALPHA = wave * power * 0.30;
}
