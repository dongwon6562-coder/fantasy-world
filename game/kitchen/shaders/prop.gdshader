shader_type spatial;
render_mode ambient_light_disabled, cull_disabled;
// 부엌의 물건과 재료. 손에 들고 나가도 어울리게 진짜 빛을 받고, 나머지 빛은 손과 같은 식으로 어림한다.
#include "res://alley/shaders/common.gdshaderinc"

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D detail_tex : filter_linear_mipmap_anisotropic, repeat_enable;   // 법선 XY, 거칠기, 가림
uniform bool detailed = true;
uniform vec3 tint = vec3(1.0);
uniform float saturation = 1.0;
uniform float normal_depth = 1.0;
uniform float roughness_scale = 1.0;
uniform float metal = 0.0;
uniform float soft = 0.0;             // 1이면 빛이 스미는 속살
uniform float tile = 1.0;
uniform float ambient = 1.0;
instance uniform float wet = 0.0;     // 물에 젖거나 익은 정도
instance uniform float shade = 0.0;   // 냄비 속처럼 어두운 곳

void fragment() {
	vec3 c = texture(albedo_tex, UV * tile).rgb;
	c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, saturation) * tint * COLOR.rgb;
	float rough = 0.6;
	float open = 1.0;
	if (detailed) {
		vec4 d = texture(detail_tex, UV * tile);
		vec2 nxy = (d.xy * 2.0 - 1.0) * normal_depth;
		NORMAL = normalize(NORMAL + TANGENT * nxy.x + BINORMAL * nxy.y);
		rough = d.z;
		open = d.w;
	}
	open *= 1.0 - shade * 0.75;
	c = calm_in_sun(c) * mix(1.0, 0.82, wet);
	rough = clamp(rough * roughness_scale * mix(1.0, 0.45, wet), 0.10, 1.0);
	ALBEDO = c;
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = 0.5;
	AO = open;
	AO_LIGHT_AFFECT = 0.8;
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 wv = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 bounce = dusk(vec3(0.34, 0.20, 0.13)) * clamp(0.5 - wn.y * 0.6, 0.0, 1.0);
	vec3 round_ = sky_color(normalize(wn + vec3(0.0, 0.35, 0.0))) * vec3(0.52, 0.54, 0.50);
	EMISSION = c * (round_ + bounce * mix(1.0, 1.7, soft)) * (1.0 - metal) * mix(1.0, 1.35, soft) * open * ambient;
	EMISSION += sky_reflection(wv, wn, rough, open) * mix(vec3(0.6), c * 14.0, metal) * ambient * mix(1.0, 0.5, rough);
}
