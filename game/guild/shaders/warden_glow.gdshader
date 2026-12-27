shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
// 돌지기의 몸에 메워진 푸른 돌. awake가 0이면 식은 돌이고, 오를수록 줄을 따라 빛이 흐른다
#include "res://alley/shaders/common.gdshaderinc"

uniform float awake = 0.0;
uniform float hurt = 0.0;              // 맞은 순간 하얗게 튄다
uniform float strength = 1.0;
uniform vec3 cool = vec3(0.030, 0.058, 0.070);
uniform vec3 shine = vec3(0.03, 0.42, 1.00);

varying vec3 at;

void vertex() {
	at = CUSTOM0.xyz;
}

void fragment() {
	float flow = 0.62 + 0.38 * sin(at.y * 9.0 + at.x * 5.0 - TIME * 2.6) * sin(at.z * 7.0 + TIME * 1.7);
	float speck = value_noise(at.xy * 90.0 + at.z * 70.0);
	ALBEDO = cool * (0.6 + 0.8 * speck);
	float face = pow(clamp(dot(NORMAL, VIEW), 0.0, 1.0), 0.6);
	vec3 hot = mix(shine, vec3(0.75, 0.95, 1.0), clamp((face * face * 0.30 - 0.10) * strength + hurt, 0.0, 1.0));
	EMISSION = hot * awake * strength * flow * mix(0.22, 1.0, fract(dot(floor(NORMAL * 3.0 + 0.5), vec3(0.37, 0.71, 0.53))))  * (0.55 + 0.6 * speck) * (1.0 + 3.0 * hurt);
	ROUGHNESS = 0.35;
}
