shader_type spatial;
render_mode ambient_light_disabled;
// 골목 밖의 들판과 먼 언덕.
#include "common.gdshaderinc"
#include "res://weather/shaders/snow.gdshaderinc"
#include "res://mountain/shaders/plain.gdshaderinc"

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
global uniform float wet;
varying vec3 world_pos;
varying vec3 way;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	way = NORMAL;
}

void fragment() {
	vec3 t = texture(albedo_tex, UV).rgb;
	vec3 grass = mix(vec3(0.085, 0.105, 0.032), vec3(0.165, 0.145, 0.055), COLOR.r);
	grass *= 0.75 + 0.5 * COLOR.g;
	vec3 a = grass * (0.35 + 3.2 * dot(t, vec3(0.33))) * (0.7 + 0.6 * value_noise(world_pos.xz * 0.35));
	// 가까운 땅은 풀 포기 사이로 비치므로 풀 밑동 색에 맞춘다
	a *= mix(vec3(0.62, 0.50, 0.24), vec3(1.0), smoothstep(22.0, 55.0, length(world_pos.xz)));
	a *= 1.0 - 0.30 * wet;
	a = mix(a, dot(a, vec3(0.33)) * vec3(1.35, 1.06, 0.62), season.w * 0.75);
	a = mix(a, a * vec3(0.80, 1.18, 0.62), season.z);
	float white = snow_ground(value_noise(world_pos.xz * 0.9) * 0.5 + value_noise(world_pos.xz * 3.7) * 0.3 + 0.25, 0.0) * 0.94;
	a = mix(a, SNOW, white);
	// 땅의 끝에서는 그 너머 먼 들판(far.gdshader)의 빛깔로 옮아간다. 산 위에서 내려다봐도 이음매가 보이지 않는다
	float edge = min(252.0 - abs(world_pos.x), min(world_pos.z + 340.0, 132.0 - world_pos.z));
	float out_there = smoothstep(105.0, 8.0, edge + 50.0 * (value_noise(world_pos.xz * 0.03) - 0.5));
	vec3 light = dusk(vec3(0.50, 0.40, 0.46));
	if (out_there > 0.0) {
		a = mix(a, plain_color(world_pos) * (1.0 - 0.3 * overcast), out_there);
		light = mix(light, sky_color(normalize(way + vec3(0.0, 0.6, 0.0))), out_there);
	}
	ALBEDO = a * (1.0 - SNOW_CALM * white);
	ROUGHNESS = 1.0;
	SPECULAR = 0.1 * (1.0 - out_there);
	EMISSION = a * light;
}
