shader_type spatial;
render_mode ambient_light_disabled;
// 빵 껍질과 속살. 속살은 빛이 조금 스민다.
#include "res://alley/shaders/common.gdshaderinc"

uniform sampler2D color_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float soft = 0.0;    // 1이면 속살
uniform float ambient = 1.0;

void fragment() {
	vec3 c = texture(color_tex, UV).rgb;
	vec2 nxy = texture(normal_tex, UV).xy * 2.0 - 1.0;
	NORMAL = normalize(NORMAL + (TANGENT * nxy.x + BINORMAL * nxy.y));
	ALBEDO = c;
	ROUGHNESS = mix(0.55, 0.95, soft);
	SPECULAR = mix(0.4, 0.15, soft);
	vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	vec3 bounce = vec3(0.34, 0.20, 0.13) * clamp(0.5 - wn.y * 0.6, 0.0, 1.0);
	EMISSION = c * (sky_color(normalize(wn + vec3(0.0, 0.35, 0.0))) * vec3(0.52, 0.54, 0.50) + bounce * mix(1.0, 1.7, soft)) * ambient * mix(1.0, 1.35, soft);
}
