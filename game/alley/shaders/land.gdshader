shader_type spatial;
render_mode ambient_light_disabled;
// 골목 밖의 들판과 먼 언덕.
#include "common.gdshaderinc"

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
global uniform float wet;
varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 t = texture(albedo_tex, UV).rgb;
	vec3 grass = mix(vec3(0.085, 0.105, 0.032), vec3(0.165, 0.145, 0.055), COLOR.r);
	grass *= 0.75 + 0.5 * COLOR.g;
	vec3 a = grass * (0.35 + 3.2 * dot(t, vec3(0.33))) * (0.7 + 0.6 * value_noise(world_pos.xz * 0.35));
	// 가까운 땅은 풀 포기 사이로 비치므로 풀 밑동 색에 맞춘다
	a *= mix(vec3(0.62, 0.50, 0.24), vec3(1.0), smoothstep(22.0, 55.0, length(world_pos.xz)));
	a *= 1.0 - 0.30 * wet;
	ALBEDO = a;
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
	EMISSION = a * dusk(vec3(0.50, 0.40, 0.46));
}
