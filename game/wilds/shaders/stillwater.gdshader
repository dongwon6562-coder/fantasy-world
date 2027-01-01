shader_type spatial;
render_mode ambient_light_disabled, shadows_disabled;
// 땅 밑에 고인 물. 하늘이 비치지 않고, 불빛만 어른거린다
#include "wilds.gdshaderinc"

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float swell(vec2 p) {
	return value_noise(p * 0.9 + TIME * 0.12) + 0.45 * value_noise(p * 2.7 - TIME * 0.21);
}

void fragment() {
	vec2 e = vec2(0.12, 0.0);
	float here = swell(at.xz);
	vec3 wn = normalize(vec3((here - swell(at.xz + e.xy)) * 0.16, 1.0, (here - swell(at.xz + e.yx)) * 0.16));
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
	vec3 wv = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
	float f = 0.04 + 0.96 * pow(1.0 - clamp(dot(wv, wn), 0.0, 1.0), 5.0);
	ALBEDO = vec3(0.004, 0.008, 0.009);
	SPECULAR = 0.9;
	ROUGHNESS = 0.16;
	EMISSION = vec3(0.0008, 0.0022, 0.0026) + f * vec3(0.006, 0.010, 0.011) * (0.7 + 0.6 * here);
}
