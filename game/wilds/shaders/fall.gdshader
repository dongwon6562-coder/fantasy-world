shader_type spatial;
render_mode ambient_light_disabled, depth_draw_never, shadows_disabled, cull_disabled, specular_disabled;
// 큰 폭포의 물줄기. UV.x는 가로 자리(m), UV.y는 턱을 넘은 뒤 흐른 시간. 물은 떨어질수록 실처럼 갈라져 희어진다.
#include "wilds.gdshaderinc"

uniform float layer = 0.0;
uniform float half = 8.6;          // 물줄기의 반폭(m)
varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float s = UV.y - TIME * 0.92 + layer * 3.7;          // 시간으로 재므로 떨어질수록 저절로 빨라 보인다
	float x = UV.x + layer * 11.0;
	float down = max(UV.y, 0.0);
	float broad = value_noise(vec2(x * 0.55, s * 1.3));
	float strand = value_noise(vec2(x * 2.3 + broad, s * 2.6));
	float fine = value_noise(vec2(x * 7.5, s * 6.5));
	float veil = broad * 0.42 + strand * 0.36 + fine * 0.22;
	float torn = smoothstep(0.24 + 0.10 * down, 0.60 + 0.05 * down, veil);          // 밑으로 갈수록 성기게 찢어진다
	float edge = smoothstep(1.0, 0.72, abs(UV.x) / (half * (1.0 - layer * 0.174)) + 0.35 * (broad - 0.5));
	float white = mix(0.35, 1.0, smoothstep(-0.05, 0.45, down)) * (0.62 + 0.55 * veil);
	vec3 n = vec3(0.0, 0.5, 0.86);
	vec3 light = sky_color(normalize(n)) * 1.15 + sky_color(vec3(0.0, 1.0, 0.0)) * 0.35;
	float sun = in_sun(area_uv(at.xz), sun_time());
	vec3 c = mix(vec3(0.10, 0.17, 0.17), vec3(0.80, 0.86, 0.88), clamp(white, 0.0, 1.0));
	ALBEDO = c * 0.42 * sun;
	EMISSION = c * light * 0.75;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(NORMAL * 0.0 + n), 0.0)).xyz);
	ROUGHNESS = 1.0;
	ALPHA = clamp(edge * mix(0.88, torn, smoothstep(-0.2, 0.5, down)) * (0.96 - 0.16 * layer), 0.0, 1.0) * smoothstep(-0.35, -0.15, UV.y);
}
