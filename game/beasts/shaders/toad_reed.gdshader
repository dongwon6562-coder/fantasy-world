shader_type spatial;
render_mode cull_disabled, ambient_light_disabled;
// 갈대등의 등에 자란 갈대와 부들. 정점 색: RGB 빛깔, A 바람에 흔들리는 정도.
#include "res://alley/shaders/common.gdshaderinc"

instance uniform vec3 whip = vec3(0.0);     // 몸이 움직여 뒤로 쏠리는 정도(모형 좌표)

void vertex() {
	float k = COLOR.a;
	VERTEX += (vec3(sin(TIME * 1.3 + VERTEX.x * 5.0 + VERTEX.z * 3.0), 0.0, cos(TIME * 1.1 + VERTEX.z * 6.0)) * 0.012 + whip) * k;
}

void fragment() {
	vec3 c = COLOR.rgb * (0.82 + 0.36 * value_noise(vec2(UV.x * 7.0, UV.y * 26.0)));
	vec3 n = normalize(FRONT_FACING ? NORMAL : -NORMAL);
	NORMAL = n;
	ALBEDO = c;
	ROUGHNESS = 0.62;
	SPECULAR = 0.25;
	BACKLIGHT = c * 0.6;
	vec3 wn = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	EMISSION = c * sky_color(normalize(wn + vec3(0.0, 0.6, 0.0))) * 0.65;
}
