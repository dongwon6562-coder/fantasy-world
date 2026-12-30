shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
// 날아오는 바람의 칼날. UV.x는 한쪽 끝에서 다른 끝, UV.y는 앞날 0에서 뒤로 흩어지는 꼬리 1
#include "res://alley/shaders/common.gdshaderinc"
instance uniform float front = 0.0;    // 날아간 정도

void fragment() {
	float ends = smoothstep(0.0, 0.25, UV.x) * smoothstep(1.0, 0.75, UV.x);
	float n = value_noise(vec2(UV.x * 16.0, UV.y * 2.5 - TIME * 7.0)) * 0.6 + value_noise(vec2(UV.x * 34.0, UV.y * 5.0 - TIME * 11.0)) * 0.4;
	float edge = smoothstep(0.16, 0.02, UV.y);
	float tail = smoothstep(0.35 + 0.5 * UV.y, 0.75 + 0.4 * UV.y, n) * (1.0 - UV.y);
	float life = smoothstep(0.0, 0.06, front) * smoothstep(1.0, 0.7, front);
	float lit = 0.22 + 0.95 * daylight * (1.0 - cave);
	ALBEDO = mix(vec3(0.62, 0.70, 0.66), vec3(0.93, 1.0, 0.97), edge) * lit;
	ALPHA = clamp(edge * 0.85 + tail * 0.55, 0.0, 1.0) * ends * life;
}
