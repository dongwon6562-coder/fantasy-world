shader_type spatial;
render_mode ambient_light_disabled;
// 안개 너머의 성. 정점 색 R은 돌, G는 불 켜진 창, 둘 다 0이면 지붕.
#include "common.gdshaderinc"
#include "res://weather/shaders/snow.gdshaderinc"

void fragment() {
	vec3 stone = vec3(0.30, 0.25, 0.20) * (0.8 + 0.4 * value_noise(UV * 2.0));
	vec3 a = mix(vec3(0.09, 0.085, 0.11), stone, COLOR.r);
	a = mix(a, SNOW * 0.9, snow * (1.0 - max(COLOR.r, COLOR.g)) * 0.8);
	ALBEDO = a;
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
	EMISSION = a * dusk(vec3(0.40, 0.36, 0.45)) + COLOR.g * vec3(1.3, 0.6, 0.18);
}
