shader_type spatial;
render_mode ambient_light_disabled;
// 털 밑의 살갗, 코, 이, 혀, 발톱. 정점 색: RGB 색, A 젖은 정도.
#include "res://alley/shaders/common.gdshaderinc"

varying vec3 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	float g = value_noise(at.xy * 900.0 + at.z * 700.0) - 0.5;   // 코의 오돌토돌한 결
	vec3 n = normalize(NORMAL + dFdx(VERTEX) * 0.0 + vec3(g, value_noise(at.yz * 900.0) - 0.5, 0.0) * 0.22 * COLOR.a);
	NORMAL = n;
	ALBEDO = COLOR.rgb;
	ROUGHNESS = mix(0.85, 0.28, COLOR.a);
	SPECULAR = mix(0.2, 0.5, COLOR.a);
	vec3 wn = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	vec3 wv = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
	vec3 bounce = dusk(vec3(0.30, 0.19, 0.12)) * clamp(0.5 - wn.y * 0.6, 0.0, 1.0);
	EMISSION = COLOR.rgb * (sky_color(normalize(wn + vec3(0.0, 0.4, 0.0))) * 0.6 + bounce) + sky_reflection(wv, wn, ROUGHNESS, COLOR.a);
}
