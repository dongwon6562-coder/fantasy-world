shader_type spatial;
render_mode ambient_light_disabled;
// 빵 껍질과 속살. 속살은 빛이 조금 스민다.
#include "res://alley/shaders/common.gdshaderinc"

uniform sampler2D color_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float soft = 0.0;    // 1이면 속살
uniform float ambient = 1.0;
instance uniform float baked = 1.0;   // 0 반죽, 1 노릇한 빵, 2 숯

void fragment() {
	vec3 c = texture(color_tex, UV).rgb;
	vec2 nxy = texture(normal_tex, UV).xy * 2.0 - 1.0;
	// 반죽은 희고 매끈하다. 익으면서 튀어나온 곳부터 색이 난다
	float early = dot(c, vec3(0.3, 0.59, 0.11));
	float done = smoothstep(0.0, 1.0, baked * 1.25 - early * 0.5);
	vec3 raw = vec3(0.72, 0.555, 0.42) * (0.85 + early * 0.5);
	c = mix(raw, c, mix(done, sqrt(clamp(baked, 0.0, 1.0)), soft));
	float char_ = smoothstep(1.05, 1.9, baked + (0.35 - early) * 0.7);
	c = mix(c, vec3(0.012, 0.009, 0.008) + c * 0.05, char_ * mix(1.0, 0.45, soft));
	nxy *= mix(0.35, 1.0, clamp(baked, 0.0, 1.0));
	NORMAL = normalize(NORMAL + (TANGENT * nxy.x + BINORMAL * nxy.y));
	c = calm_in_sun(c);
	ALBEDO = c;
	ROUGHNESS = mix(0.55, 0.95, soft);
	SPECULAR = mix(0.4, 0.15, soft);
	vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	vec3 bounce = dusk(vec3(0.34, 0.20, 0.13)) * clamp(0.5 - wn.y * 0.6, 0.0, 1.0);
	EMISSION = c * (sky_color(normalize(wn + vec3(0.0, 0.35, 0.0))) * vec3(0.52, 0.54, 0.50) + bounce * mix(1.0, 1.7, soft)) * ambient * mix(1.0, 1.35, soft);
}
