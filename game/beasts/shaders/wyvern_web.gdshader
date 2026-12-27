shader_type spatial;
render_mode cull_disabled, ambient_light_disabled;
// 비룡의 날개막. 얇아서 해를 등지면 붉게 비치고 핏줄이 드러난다. 정점 색 A는 바람에 떨리는 정도.
#include "res://alley/shaders/common.gdshaderinc"

uniform sampler2D web_tex : filter_linear_mipmap_anisotropic, repeat_disable;     // RG 법선, B 핏줄, A 얼룩
instance uniform float flutter = 0.3;
instance uniform float scorch = 0.0;

void vertex() {
	float k = COLOR.a * COLOR.a;
	VERTEX += NORMAL * k * flutter * (sin(TIME * 21.0 + UV.x * 27.0 + UV.y * 15.0) + 0.6 * sin(TIME * 33.0 - UV.y * 40.0)) * 0.022;
}

void fragment() {
	vec4 d = texture(web_tex, vec2(UV.x, 1.0 - UV.y));
	vec3 n = normalize(NORMAL);
	n = normalize(n + (TANGENT * (d.x * 2.0 - 1.0) + BINORMAL * (d.y * 2.0 - 1.0)) * 0.55);
	NORMAL = n;
	float blot = d.a;
	vec3 a = COLOR.rgb * vec3(0.50, 0.62, 0.66) * (0.45 + 0.90 * blot);
	a = mix(a, a * vec3(0.42, 0.34, 0.36), d.b * 0.85);
	a = mix(a, vec3(0.012), scorch * 0.5);
	ALBEDO = a;
	ROUGHNESS = 0.62;
	SPECULAR = 0.28;
	// 뒤에서 비친 빛
	float thin = mix(1.0, 0.25, d.b) * (0.65 + 0.5 * blot);
	BACKLIGHT = vec3(0.26, 0.062, 0.024) * thin * smoothstep(0.06, 0.13, COLOR.r);
	vec3 wn = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	vec3 behind = sky_color(normalize(-wn + vec3(0.0, 0.2, 0.0)));
	EMISSION = a * sky_color(normalize(wn + vec3(0.0, 0.4, 0.0))) * 0.8 + BACKLIGHT * behind * 0.35;
}
