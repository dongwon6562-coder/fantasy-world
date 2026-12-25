shader_type spatial;
render_mode ambient_light_disabled;
// 짐승의 눈. UV는 바라보는 쪽에서 본 자리. 밤에 플레이어의 빛을 받으면 번쩍인다.
#include "res://alley/shaders/common.gdshaderinc"
global uniform vec4 orb;

uniform float shine = 0.0;      // 어둠에서 빛나는 정도

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float ang = atan(p.y, p.x);
	float fiber = value_noise(vec2(ang * 9.0, r * 5.0)) * 0.6 + value_noise(vec2(ang * 23.0, r * 9.0 + 4.0)) * 0.4;
	vec3 iris = mix(vec3(0.40, 0.17, 0.020), vec3(0.72, 0.40, 0.075), smoothstep(0.34, 0.72, r)) * (0.55 + 0.75 * fiber);
	iris *= 1.0 - 0.85 * smoothstep(0.74, 0.90, r);
	vec3 c = mix(iris, vec3(0.10, 0.07, 0.05), smoothstep(0.86, 0.94, r));
	c = mix(vec3(0.004), c, smoothstep(0.30, 0.36, r));
	ALBEDO = c * 0.8;
	ROUGHNESS = 0.06;
	SPECULAR = 0.6;
	vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	vec3 wv = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
	EMISSION = c * sky_color(normalize(wn + vec3(0.0, 0.5, 0.0))) * 0.45 + sky_reflection(wv, wn, 0.06, 0.7);
	EMISSION += vec3(0.95, 0.95, 0.45) * shine * smoothstep(0.62, 0.1, r) * pow(clamp(dot(NORMAL, VIEW), 0.0, 1.0), 6.0);
}
