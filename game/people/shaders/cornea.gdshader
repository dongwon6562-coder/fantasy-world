shader_type spatial;
render_mode blend_add, ambient_light_disabled, shadows_disabled, depth_draw_never;
// 젖은 눈의 겉면. 반사만 더한다.
#include "res://alley/shaders/common.gdshaderinc"

void fragment() {
	ALBEDO = vec3(0.0);
	ROUGHNESS = 0.08;
	SPECULAR = 0.5;
	vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	vec3 wv = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
	vec3 r = reflect(-wv, wn);
	float f = 0.03 + 0.97 * pow(1.0 - clamp(dot(wv, wn), 0.0, 1.0), 5.0);
	// 하늘과 어두운 땅의 경계, 속눈썹 그늘
	float lash = smoothstep(0.95, 0.45, r.y);
	// 처마 사이로 열린 밝은 하늘이 눈동자에 맺힌다. 골목은 z축으로 뻗어 있다
	float gap = smoothstep(0.20, 0.34, r.y) * smoothstep(0.80, 0.62, r.y) * smoothstep(0.62, 0.42, abs(r.x));
	EMISSION = (sky_color(r) * 1.6 * lash + mix(vec3(1.0, 0.80, 0.66) * 11.0, vec3(1.0, 0.62, 0.30) * 3.0, night) * gap) * f * COLOR.r;
}

void light() {
	float nh = clamp(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0, 1.0);
	SPECULAR_LIGHT += vec3(pow(nh, 900.0) * 6.0) * ATTENUATION * LIGHT_COLOR * step(0.0, dot(NORMAL, LIGHT));
}
