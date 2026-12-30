shader_type spatial;
render_mode ambient_light_disabled, depth_draw_never;
// 성문 앞에서 왕의 길로 이어지는 흙길. 정점 색 R: 흙이 드러난 정도. 가장자리는 풀 밑으로 스며든다.
#include "res://forest/shaders/forest.gdshaderinc"

uniform sampler2D gravel_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D gravel_detail : filter_linear_mipmap, repeat_enable;

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float fine = value_noise(at.xz * 1.1 + at.y * 0.7);
	float mid = value_noise(at.xz * 0.37 - at.y * 0.21);
	vec3 a = texture(gravel_tex, at.xz * 0.48).rgb * vec3(0.60, 0.535, 0.44) * (0.72 + 0.5 * mid);
	vec4 d = texture(gravel_detail, at.xz * 0.48);
	a *= 1.0 - 0.4 * wet;
	a = mix(a, SNOW, snow_on(1.0, fine * 0.6 + mid * 0.4) * 0.85);
	vec2 dn = d.xy * 2.0 - 1.0;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(dn.x, 0.0, -dn.y, 0.0)).xyz * 0.8);
	vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	ALBEDO = a * mix(0.6, 1.0, d.a);
	ROUGHNESS = mix(mix(0.7, 1.0, d.b), 0.4, wet);
	SPECULAR = 0.2;
	EMISSION = a * under_canopy(wn, 0.85) * d.a;
	ALPHA = smoothstep(0.30, 0.72, COLOR.r + (fine - 0.5) * 0.55 + (mid - 0.5) * 0.2);
}
