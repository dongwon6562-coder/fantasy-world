shader_type spatial;
render_mode ambient_light_disabled;
// 짐승의 눈. UV는 바라보는 쪽에서 본 자리. 밤에 플레이어의 빛을 받으면 번쩍인다.
#include "res://alley/shaders/common.gdshaderinc"
global uniform vec4 orb;

uniform float shine = 0.0;      // 어둠에서 빛나는 정도
uniform vec3 inner = vec3(0.40, 0.17, 0.020);     // 눈동자 가까이의 홍채
uniform vec3 outer = vec3(0.72, 0.40, 0.075);
uniform vec2 pupil = vec2(1.0);   // 눈동자의 생김새. 클수록 그 방향으로 좁다
uniform float pupil_size = 0.33;
uniform float iris_size = 0.90;   // 1을 넘으면 흰자위가 안 보인다

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float ang = atan(p.y, p.x);
	float fiber = value_noise(vec2(ang * 9.0, r * 5.0)) * 0.6 + value_noise(vec2(ang * 23.0, r * 9.0 + 4.0)) * 0.4;
	vec3 iris = mix(inner, outer, smoothstep(0.34, 0.72, r)) * (0.55 + 0.75 * fiber);
	iris *= 1.0 - 0.85 * smoothstep(iris_size - 0.16, iris_size, r);
	vec3 c = mix(iris, vec3(0.10, 0.07, 0.05), smoothstep(iris_size - 0.04, iris_size + 0.04, r));
	c = mix(vec3(0.004), c, smoothstep(pupil_size - 0.03, pupil_size + 0.03, length(p * pupil)));
	ALBEDO = c * 0.8;
	ROUGHNESS = 0.06;
	SPECULAR = 0.6;
	vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	vec3 wv = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
	EMISSION = c * sky_color(normalize(wn + vec3(0.0, 0.5, 0.0))) * 0.45 + sky_reflection(wv, wn, 0.06, 0.7);
	EMISSION += vec3(0.95, 0.95, 0.45) * shine * smoothstep(0.62, 0.1, r) * pow(clamp(dot(NORMAL, VIEW), 0.0, 1.0), 6.0);
}
