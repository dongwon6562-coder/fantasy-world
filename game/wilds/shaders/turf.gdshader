shader_type spatial;
render_mode ambient_light_disabled;
// 숲의 땅과 벌판의 땅 사이를 메우는 풀밭. 벌판의 땅(ground)과 같은 풀빛이다.
#include "wilds.gdshaderinc"

uniform sampler2D turf_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float g = dot(texture(turf_tex, at.xz * 0.42).rgb, vec3(0.33));
	float mid = value_noise(at.xz * 0.37 - at.y * 0.21);
	vec3 a = meadow(at.xz) * (0.30 + 2.7 * g) * mix(vec3(0.62, 0.68, 0.56), vec3(0.95), mid);
	a *= 1.0 - 0.3 * wet;
	vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	a = mix(a, SNOW, snow_on(wn.y, value_noise(at.xz * 1.1) * 0.6 + mid * 0.4) * 0.92);
	ALBEDO = a;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = a * under_canopy(wn, 0.6);
}
