shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// 회오리의 바람결. UV.x는 띠를 따라 0에서 1, UV.y는 띠의 너비
#include "res://alley/shaders/common.gdshaderinc"
uniform float much = 1.0;

void fragment() {
	float across = 1.0 - abs(UV.y * 2.0 - 1.0);
	float strand = 0.45 + 0.55 * value_noise(vec2(UV.x * 9.0 - TIME * 6.0 + COLOR.r * 30.0, UV.y * 4.0));
	float ends = smoothstep(0.0, 0.2, UV.x) * smoothstep(1.0, 0.65, UV.x);
	ALBEDO = vec3(0.52, 0.86, 0.80) * across * across * strand * ends * much * (0.10 + 0.34 * daylight * (1.0 - cave) + 0.10 * cave);
}
