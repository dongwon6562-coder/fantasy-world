shader_type spatial;
render_mode ambient_light_disabled, shadows_disabled, specular_disabled, depth_draw_never;
// 소용돌이: 가운데로 감겨 드는 흰 거품의 줄과 어두운 눈
#include "wilds.gdshaderinc"

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float wind = a + 5.5 * log(max(r, 0.02)) + TIME * mix(1.5, 0.25, smoothstep(0.0, 0.8, r));
	vec2 q = vec2(cos(wind), sin(wind));
	float arms = value_noise(q * 2.3 + vec2(r * 3.0, 7.0)) * 0.6 + value_noise(q * 5.1 + vec2(r * 9.0 + TIME * 0.5, 3.0)) * 0.4;
	float foam = smoothstep(0.42, 0.62, arms) * smoothstep(1.0, 0.45, r) * smoothstep(0.03, 0.14, r);
	foam *= 0.55 + 0.45 * value_noise(p * 46.0 + q);
	float eye = smoothstep(0.13, 0.04, r);
	float dip = smoothstep(0.55, 0.10, r) * 0.75;          // 가운데로 꺼져 드는 그늘
	vec3 sky = sky_color(vec3(0.0, 1.0, 0.0));
	ALBEDO = vec3(0.0);
	EMISSION = mix(sky * vec3(0.03, 0.05, 0.05), sky * 0.85, foam * (1.0 - eye));
	ALPHA = clamp(max(foam * 0.85, max(eye * 0.95, dip)), 0.0, 1.0);
}
