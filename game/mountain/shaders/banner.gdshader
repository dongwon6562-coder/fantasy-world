shader_type spatial;
render_mode ambient_light_disabled, cull_disabled;
// 산꼭대기 장대에 묶인 해진 천. UV.y가 장대에서 먼 정도다.
#include "res://alley/shaders/common.gdshaderinc"

uniform sampler2D weave : source_color, filter_linear_mipmap_anisotropic, repeat_enable;

void vertex() {
	float loose = UV.y;
	float t = TIME * 8.5;
	VERTEX.z += (sin(t - UV.y * 7.0) * 0.16 + sin(t * 1.7 - UV.y * 13.0 + VERTEX.y * 3.0) * 0.05) * loose;
	VERTEX.y += sin(t * 0.7 - UV.y * 4.0) * 0.07 * loose;
	NORMAL = normalize(NORMAL + vec3(cos(t - UV.y * 7.0) * 0.8 * loose, 0.0, 0.0));
}

void fragment() {
	vec3 a = texture(weave, vec2(UV.x * 1.6, UV.y * 1.4)).rgb * vec3(0.34, 0.055, 0.035) * COLOR.b;
	vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	ALBEDO = a;
	ROUGHNESS = 0.9;
	SPECULAR = 0.1;
	BACKLIGHT = a * 0.6;
	EMISSION = a * sky_color(normalize(wn + vec3(0.0, 0.6, 0.0))) * 0.9;
}
