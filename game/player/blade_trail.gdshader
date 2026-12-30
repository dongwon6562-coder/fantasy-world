shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// 칼이 지나간 자리에 남는 빛줄기. UV.x는 지나간 지 얼마나 되었는가(0 방금, 1 사라짐), UV.y는 손잡이 쪽 0에서 칼끝 1
#include "res://alley/shaders/common.gdshaderinc"
uniform float fire = 0.0;      // 칼에 불이 붙은 정도
uniform float wind = 0.0;      // 칼에 바람을 실은 정도
uniform float art = 0.0;       // 기술을 펼치는 동안. 금빛이 더해지고 자국이 짙다
uniform float bright = 1.0;

void fragment() {
	float left = 1.0 - UV.x;
	float tip = smoothstep(0.15, 0.95, UV.y) * smoothstep(1.0, 0.97, UV.y);
	float day = 0.05 + 0.16 * daylight * (1.0 - cave);
	vec3 steel = vec3(0.85, 0.90, 1.0) * day * tip * left * left;
	float n = value_noise(vec2(UV.x * 5.0 - TIME * 5.0, UV.y * 9.0)) * 0.65 + value_noise(vec2(UV.x * 17.0 - TIME * 9.0, UV.y * 13.0)) * 0.35;
	float flame = smoothstep(0.26 + 0.42 * UV.x, 0.62 + 0.42 * UV.x, n * smoothstep(0.0, 0.45, UV.y)) * left;
	vec3 burning = mix(vec3(1.0, 0.10, 0.01), vec3(1.0, 0.55, 0.16), flame * flame) * flame * 1.7;
	float strand = smoothstep(0.45, 0.85, value_noise(vec2(UV.y * 22.0, UV.x * 2.0 - TIME * 3.0)));
	vec3 breeze = vec3(0.50, 0.95, 0.90) * strand * left * smoothstep(0.1, 0.6, UV.y) * (0.14 + 0.35 * daylight);
	vec3 gold = vec3(1.0, 0.66, 0.26) * smoothstep(0.05, 0.9, UV.y) * smoothstep(1.0, 0.97, UV.y) * left * (0.22 + 0.75 * daylight * (1.0 - cave)) * (0.7 + 0.5 * n);
	gold += vec3(1.0, 0.86, 0.62) * smoothstep(0.80, 0.95, UV.y) * smoothstep(1.0, 0.97, UV.y) * left * left * (0.35 + 1.1 * daylight * (1.0 - cave));      // 칼끝이 그은 밝은 금
	ALBEDO = (steel + gold * art + burning * fire + breeze * wind) * bright;
}
