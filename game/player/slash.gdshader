shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// 칼끝에서 날아가는 바람의 초승달. UV.x는 한쪽 끝에서 다른 끝, UV.y는 바깥 날 0에서 안쪽 1
#include "res://alley/shaders/common.gdshaderinc"
instance uniform float front = 0.0;    // 날아간 정도

void fragment() {
	float edge = pow(1.0 - UV.y, 2.2);
	float strand = 0.55 + 0.45 * value_noise(vec2(UV.x * 13.0, UV.y * 3.0 - TIME * 8.0));
	float life = smoothstep(0.0, 0.08, front) * smoothstep(1.0, 0.45, front);
	ALBEDO = vec3(0.50, 0.95, 0.90) * edge * strand * life * smoothstep(0.0, 0.2, UV.x) * smoothstep(1.0, 0.8, UV.x) * (0.22 + 0.55 * daylight);
}
