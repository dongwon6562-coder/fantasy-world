shader_type spatial;
render_mode ambient_light_disabled, fog_disabled;
// 고드름. 정점 색: R 가림, G 낮빛, B 뿌리(0)에서 끝(1)
#include "ice.gdshaderinc"

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 n = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	vec3 wv = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
	n = normalize(n + vec3(0.0, 0.13 * sin(at.y * 37.0 + at.x * 9.0) + 0.09 * sin(at.y * 97.0 + at.z * 21.0), 0.0));
	NORMAL = (VIEW_MATRIX * vec4(n, 0.0)).xyz;
	float edge = pow(1.0 - clamp(dot(n, wv), 0.0, 1.0), 2.2);
	vec3 light = outside > 0.5 ? sky_color(normalize(n + vec3(0.0, 0.5, 0.0))) : through_ice(COLOR.g * COLOR.g * 3.0) + vec3(0.0010, 0.0030, 0.0072);
	vec3 near = orb.xyz - at;
	vec3 seep = orb.w * vec3(0.72, 0.94, 1.0) * 0.40 / (1.2 + dot(near, near) * 0.32);
	vec3 c = mix(vec3(0.16, 0.42, 0.55), vec3(0.62, 0.86, 0.95), edge * 0.7 + COLOR.b * 0.25);
	ALBEDO = c * 0.7;
	ROUGHNESS = 0.12;
	SPECULAR = 0.6;
	EMISSION = (light * 1.25 + seep) * c * (0.75 + 0.9 * edge);
}

void light() {
	float l = dot(NORMAL, LIGHT);
	vec3 c = LIGHT_COLOR * ATTENUATION * (LIGHT_IS_DIRECTIONAL ? outside : 1.0);
	DIFFUSE_LIGHT += c * (max(l, 0.0) * 0.5 + 0.35) / PI;
	vec3 h = normalize(VIEW + LIGHT);
	SPECULAR_LIGHT += c * pow(max(dot(NORMAL, h), 0.0), 240.0) * 0.55;
}
