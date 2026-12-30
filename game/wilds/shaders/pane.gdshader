shader_type spatial;
render_mode ambient_light_disabled;
// 넓은 땅에 있는 집들의 창. 낮에는 하늘이 비치는 어두운 유리, 밤에는 등불이 켜진다. 집마다 불을 켜고 끄는 때가 조금씩 다르다.
#include "res://alley/shaders/common.gdshaderinc"

varying vec3 at;
varying flat float who;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 home = floor((MODEL_MATRIX * vec4(floor(VERTEX.xz / 2.2 + 0.5) * 2.2, 0.0, 1.0)).xz);
	who = fract(sin(dot(home, vec2(12.9898, 78.233)) + floor(VERTEX.y / 2.0) * 3.1) * 43758.5453);
}

void fragment() {
	vec3 n = normalize(NORMAL + vec3(value_noise(at.xy * 9.0) - 0.5, value_noise(at.zy * 9.0 + 4.0) - 0.5, 0.0) * 0.12);
	vec3 r = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, n), 0.0)).xyz;
	float edge = pow(1.0 - max(dot(n, VIEW), 0.0), 4.0);
	vec2 q = abs(fract(UV * vec2(4.0, 6.0) + vec2(UV.y * 2.0, 0.0)) - 0.5);
	float lead = smoothstep(0.42, 0.47, max(q.x, q.y));
	float lit = smoothstep(0.25, 0.75, night) * (1.0 - daylight) * step(0.36, who);
	vec3 lamp = vec3(1.0, 0.52, 0.17) * (0.55 + 0.6 * (1.0 - length(UV - vec2(0.5, 0.62)))) * lit;
	ALBEDO = vec3(0.02, 0.022, 0.02);
	ROUGHNESS = 0.2;
	SPECULAR = 0.4;
	EMISSION = mix(sky_color(normalize(r + vec3(0.0, 0.15, 0.0))) * mix(0.10, 0.6, edge) + lamp * 1.5, vec3(0.006), lead * 0.85);
}
