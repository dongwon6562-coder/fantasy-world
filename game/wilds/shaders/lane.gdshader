shader_type spatial;
render_mode ambient_light_disabled, depth_draw_never, blend_mix;
// 아랫마을의 밭 사이로 난 길. 이미 깔린 땅에 얹는 얇은 띠다. 정점 색 R은 가장자리에서 옅어지는 정도.
#include "res://forest/shaders/forest.gdshaderinc"

uniform sampler2D gravel_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D gravel_detail : filter_linear_mipmap, repeat_enable;
varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float fine = value_noise(at.xz * 1.1);
	float mid = value_noise(at.xz * 0.37);
	vec3 a = texture(gravel_tex, at.xz * 0.48).rgb * vec3(0.95, 0.84, 0.68) * (0.72 + 0.5 * mid);
	vec4 d = texture(gravel_detail, at.xz * 0.48);
	float white = snow > 0.01 ? snow_ground(0.40 * mid + 0.30 * fine + 0.25, 0.55 * fine) : 0.0;
	a = mix(a, SNOW, white) * mix(1.0, 0.62, wet * (1.0 - white));
	vec2 dn = d.xy * 2.0 - 1.0;
	vec3 n = normalize(vec3(dn.x, 1.0, -dn.y));
	NORMAL = (VIEW_MATRIX * vec4(n, 0.0)).xyz;
	ALBEDO = a * mix(0.7, 1.0, d.a);
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
	EMISSION = a * under_canopy(n, 1.0) * d.a;
	ALPHA = smoothstep(0.30, 0.72, COLOR.r + (fine - 0.5) * 0.55 + (mid - 0.5) * 0.2);
}
