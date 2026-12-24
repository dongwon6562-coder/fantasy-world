shader_type spatial;
render_mode cull_disabled, ambient_light_disabled;
// 들고 다니는 바구니. 정점 색 R 가림.
#include "res://alley/shaders/common.gdshaderinc"

uniform sampler2D color_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tint = vec3(1.7, 1.55, 1.3);

void fragment() {
	vec3 c = texture(color_tex, UV).rgb * tint;
	vec3 d = texture(normal_tex, UV).xyz;
	vec2 nxy = d.xy * 2.0 - 1.0;
	vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
	NORMAL = normalize(n + TANGENT * nxy.x + BINORMAL * nxy.y);
	float o = COLOR.r;
	ALBEDO = c * mix(0.6, 1.0, o);
	ROUGHNESS = clamp(d.z, 0.4, 1.0);
	vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	EMISSION = c * o * (sky_color(normalize(wn + vec3(0.0, 0.35, 0.0))) * 0.55 + dusk(vec3(0.34, 0.20, 0.13)) * clamp(0.5 - wn.y * 0.6, 0.0, 1.0));
}
