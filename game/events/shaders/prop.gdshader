shader_type spatial;
render_mode ambient_light_disabled;
// 모임에 내놓는 작은 물건: 결이 보이는 나무(grain 1)와 물들인 돌(grain 0). 결은 그림 없이 셈으로 그린다.
#include "res://alley/shaders/common.gdshaderinc"

uniform vec3 hue = vec3(0.17, 0.105, 0.058);
uniform float grain = 1.0;
uniform vec3 stretch = vec3(3.0, 60.0, 60.0);     // 결이 뻗은 축만 작게
uniform float seed = 0.0;
uniform float shine = 0.75;

varying vec3 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	vec3 q = at * stretch + seed * 7.3;
	float bend = value_noise(q.xy * 0.22 + q.z * 0.17) * 3.0;
	float line = value_noise(vec2(q.x + q.y + bend, q.z + bend * 0.6));
	float fine = value_noise(vec2(q.x * 2.7 + q.y * 3.1, q.z * 3.3 + bend));
	float blot = value_noise(at.xz * 7.0 + at.y * 5.0 + seed);
	vec3 wood = hue * (0.50 + 0.62 * line + 0.30 * fine) * (0.82 + 0.34 * blot);
	wood = mix(wood, vec3(dot(wood, vec3(0.33))) * vec3(1.10, 1.02, 0.92), 0.30);
	vec3 stone = hue * (0.75 + 0.5 * value_noise(at.xy * 130.0 + at.z * 90.0 + seed));
	vec3 a = mix(stone, wood, grain);
	vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	ALBEDO = calm_in_sun(a);
	ROUGHNESS = shine - 0.12 * fine * grain;
	SPECULAR = 0.30;
	EMISSION = a * sky_color(normalize(wn + vec3(0.0, 0.5, 0.0))) * mix(0.45, 0.85, smoothstep(-0.6, 0.6, wn.y));
}
