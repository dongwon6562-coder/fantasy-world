shader_type spatial;
render_mode ambient_light_disabled, specular_disabled, shadows_disabled, cull_disabled;
// 종이 등불. 낮에는 흰 종이이고, 밤이면 속의 촛불이 종이를 뚫고 비친다
#include "wilds.gdshaderinc"

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 paper = vec3(0.72, 0.62, 0.44) * (0.85 + 0.25 * value_noise(at.xy * 23.0 + at.z * 19.0));
	float flick = 0.84 + 0.16 * value_noise(vec2(TIME * 2.3, floor(at.x * 2.0) * 3.1 + floor(at.z * 2.0) * 5.7));
	vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	float heart = pow(clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.5);          // 가운데가 가장 밝다
	ALBEDO = paper * 0.8;
	EMISSION = paper * sky_color(normalize(wn + vec3(0.0, 0.8, 0.0))) * 0.6 + mix(vec3(1.0, 0.30, 0.045), vec3(2.6, 1.15, 0.30), heart) * flick * smoothstep(0.25, 0.9, night);
	ROUGHNESS = 1.0;
}
