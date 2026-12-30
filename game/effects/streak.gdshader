shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// 곧은 빛줄기. UV.x는 꼬리 0에서 머리 1
#include "res://alley/shaders/common.gdshaderinc"
uniform float left = 1.0;

void fragment() {
	float across = 1.0 - abs(UV.y * 2.0 - 1.0);
	float thin = mix(0.35, 1.0, left);
	float core = smoothstep(1.0 - 0.35 * thin, 1.0, across);
	float body = pow(smoothstep(1.0 - thin, 1.0, across), 2.0);
	float along = smoothstep(0.0, 0.75, UV.x) * smoothstep(1.0, 0.94, UV.x);
	ALBEDO = (vec3(1.0, 0.64, 0.26) * body * 0.7 + vec3(1.0, 0.88, 0.66) * core) * along * left * (0.25 + 0.95 * daylight * (1.0 - cave));
}
