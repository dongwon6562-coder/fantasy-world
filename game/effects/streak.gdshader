shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// 곧은 빛줄기. UV.x는 꼬리 0에서 머리 1
#include "res://alley/shaders/common.gdshaderinc"
uniform float left = 1.0;

void fragment() {
	float across = 1.0 - abs(UV.y * 2.0 - 1.0);
	float thin = mix(0.35, 1.0, left);
	float core = smoothstep(1.0 - 0.35 * thin, 1.0, across);
	float body = pow(smoothstep(1.0 - thin, 1.0, across), 2.0);
	float along = smoothstep(0.0, 0.75, UV.x) * smoothstep(1.0, 0.94, UV.x);
	float lit = 0.35 + 1.0 * daylight * (1.0 - cave);
	ALBEDO = mix(vec3(1.0, 0.70, 0.30), vec3(1.0, 0.96, 0.84), core) * lit * 1.25;
	ALPHA = clamp(body * 0.55 + core, 0.0, 1.0) * along * left;
}
