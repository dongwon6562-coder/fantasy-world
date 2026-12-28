shader_type spatial;
render_mode ambient_light_disabled;
// 들판 너머 지평선까지의 먼 땅. 밭과 숲의 얼룩, 먼 산의 바위와 눈.
#include "res://alley/shaders/common.gdshaderinc"
#include "res://weather/shaders/snow.gdshaderinc"
#include "plain.gdshaderinc"

varying vec3 at;
varying vec3 way;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	way = NORMAL;
}

void fragment() {
	float mid = value_noise(at.xz * 0.021 + 3.0);
	float fine = value_noise(at.xz * 0.09);
	vec3 a = plain_color(at);
	float bare = smoothstep(0.86, 0.72, normalize(way).y + (fine - 0.5) * 0.15) * smoothstep(60.0, 130.0, at.y);
	a = mix(a, vec3(0.17, 0.16, 0.15) * (0.6 + 0.8 * fine), bare);
	float white = smoothstep(210.0 - 190.0 * snow, 290.0 - 190.0 * snow, at.y + (mid - 0.5) * 90.0) * smoothstep(0.55, 0.8, normalize(way).y + (fine - 0.5) * 0.3);
	a = mix(a, vec3(0.72, 0.76, 0.84), white);
	ALBEDO = a * (1.0 - 0.3 * overcast);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = a * sky_color(normalize(way + vec3(0.0, 0.6, 0.0)));
}
