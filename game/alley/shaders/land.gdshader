shader_type spatial;
render_mode ambient_light_disabled;
// 골목 밖의 들판과 먼 언덕.
#include "common.gdshaderinc"

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 t = texture(albedo_tex, UV).rgb;
	vec3 grass = mix(vec3(0.085, 0.11, 0.035), vec3(0.20, 0.17, 0.075), COLOR.r);
	grass *= 0.75 + 0.5 * COLOR.g;
	vec3 a = grass * (0.35 + 3.2 * dot(t, vec3(0.33))) * (0.7 + 0.6 * value_noise(world_pos.xz * 0.35));
	ALBEDO = a;
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
	EMISSION = a * vec3(0.42, 0.38, 0.45);
}
