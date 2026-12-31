shader_type spatial;
render_mode ambient_light_disabled, shadows_disabled, specular_disabled;
// 스스로 빛나는 것. hot이 1이면 화덕 안의 벌건 숯불, 0이면 밤에만 푸르게 비치는 선돌의 글자
#include "wilds.gdshaderinc"

uniform float hot = 1.0;
uniform float dawn = 0.05;      // 낮에도 남는 빛. 별돌의 결정은 낮에도 비친다
varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (hot > 0.5) {
		float coal = value_noise(at.xy * 7.0 + at.z * 5.0) * 0.6 + value_noise(at.xy * 17.0) * 0.4;
		float flick = 0.82 + 0.18 * value_noise(vec2(TIME * 3.1, at.x * 2.0));
		float low = smoothstep(0.0, 0.85, UV.y);
		vec3 c = mix(vec3(0.30, 0.025, 0.004), vec3(3.2, 1.05, 0.22), smoothstep(0.30, 0.85, coal * 0.7 + low * 0.45));
		ALBEDO = vec3(0.0);
		EMISSION = c * flick * mix(0.35, 1.0, low);
	} else {
		float breath = 0.72 + 0.28 * sin(TIME * 0.7 + at.x * 0.6 + at.z * 0.4);
		vec3 stone = vec3(0.10, 0.11, 0.12);
		ALBEDO = stone;
		EMISSION = stone * sky_color(vec3(0.0, 1.0, 0.0)) * 0.6 + vec3(0.16, 0.52, 0.72) * breath * mix(dawn, 1.3, night);
	}
	ROUGHNESS = 1.0;
}
