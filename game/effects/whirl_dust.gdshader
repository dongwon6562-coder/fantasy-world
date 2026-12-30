shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
// 회오리의 몸: 휘감아 도는 흙먼지. UV.x는 둘레, UV.y는 땅 0에서 꼭대기 1
#include "res://alley/shaders/common.gdshaderinc"
uniform float much = 1.0;

void fragment() {
	vec2 at = vec2(UV.x * 6.0 + UV.y * 5.0 + TIME * 2.4, UV.y * 3.2 - TIME * 1.3);
	float n = value_noise(at * vec2(1.0, 1.6)) * 0.6 + value_noise(at * vec2(2.0, 4.6) + 7.3) * 0.4;
	float streak = smoothstep(0.34, 0.80, n);
	float edge = 1.0 - abs(dot(normalize(NORMAL), VIEW));
	float body = smoothstep(0.0, 0.10, UV.y) * smoothstep(1.0, 0.45, UV.y);
	ALBEDO = mix(vec3(0.24, 0.20, 0.14), vec3(0.52, 0.47, 0.37), n) * (0.14 + 0.95 * daylight * (1.0 - cave) + 0.12 * cave);
	ALPHA = streak * body * mix(0.62, 0.20, edge * edge * edge) * much;
}
