shader_type spatial;
render_mode ambient_light_disabled, cull_disabled;
// 반쯤 타다 남은 짚더미. 꼭짓점 색의 붉은 값이 아직 누런 정도다.
#include "res://alley/shaders/common.gdshaderinc"

uniform sampler2D mud : source_color, filter_linear_mipmap_anisotropic, repeat_enable;

void fragment() {
	float grain = texture(mud, UV).g;
	float bits = value_noise(UV * 44.0) * 0.55 + value_noise(UV * 118.0) * 0.4;
	float grey = smoothstep(0.55, 0.85, value_noise(UV * 9.0 + 4.0)) * smoothstep(0.5, 0.75, bits);
	vec3 a = mix(vec3(0.010, 0.009, 0.008), vec3(0.17, 0.165, 0.16), grey * 0.75) * (0.55 + 0.9 * grain);
	{
		vec3 straw = texture(mud, UV).rgb;
		float left = smoothstep(0.84, 1.18, COLOR.r + (bits - 0.5) * 0.5);
		a = mix(vec3(0.012, 0.010, 0.009) + straw * 0.05, mix(vec3(grain), straw, 0.55) * vec3(0.30, 0.255, 0.19), left);
		a = mix(a, vec3(0.20, 0.19, 0.185) * (0.6 + grain), smoothstep(0.55, 0.9, bits * (0.6 + 0.7 * value_noise(UV * 7.0))) * (1.0 - left) * 0.6);
	}
	vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	ALBEDO = calm_in_sun(a);
	ROUGHNESS = 0.97;
	SPECULAR = 0.05;
	EMISSION = a * sky_color(normalize(wn + vec3(0.0, 0.5, 0.0))) * 0.85;
}
