shader_type spatial;
render_mode ambient_light_disabled, cull_disabled;
// 짚가리가 탄 자리. 가운데는 까맣고, 가장자리로 갈수록 잿빛이 성기게 흩어진다.
#include "res://alley/shaders/common.gdshaderinc"

uniform sampler2D mud : source_color, filter_linear_mipmap_anisotropic, repeat_enable;

void fragment() {
	float grain = texture(mud, UV).g;
	float bits = value_noise(UV * 44.0) * 0.55 + value_noise(UV * 118.0) * 0.4;
	float keep = COLOR.a * 1.5 + (bits - 0.5) * 0.9;
	ALPHA = smoothstep(0.0, 0.50, keep) * 0.94;      // 흙과 자갈 위에 그을음이 스며든 것처럼 옅어진다
	float grey = smoothstep(0.55, 0.85, value_noise(UV * 9.0 + 4.0)) * smoothstep(0.5, 0.75, bits);
	vec3 a = mix(vec3(0.010, 0.009, 0.008), vec3(0.17, 0.165, 0.16), grey * 0.75) * (0.55 + 0.9 * grain);
	vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	ALBEDO = calm_in_sun(a);
	ROUGHNESS = 0.97;
	SPECULAR = 0.05;
	EMISSION = a * sky_color(normalize(wn + vec3(0.0, 0.5, 0.0))) * 0.85;
}
