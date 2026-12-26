shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
// 눈알 속: 흰자와 홍채. 반짝임은 겉의 각막이 맡는다.
#include "res://alley/shaders/common.gdshaderinc"

uniform sampler2D color_tex : source_color, filter_linear_mipmap_anisotropic;
uniform float glow = 0.0;                      // 어둠 속에서 스스로 빛나는 짐승의 눈

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	vec3 c = texture(color_tex, UV).rgb;
	// 윗눈꺼풀과 속눈썹이 눈 위쪽에 드리우는 그늘
	float lid = mix(0.30, 1.0, smoothstep(0.62, 0.02, p.y)) * smoothstep(1.05, 0.55, abs(p.x));
	vec3 o = pow(vec3(clamp(COLOR.r * 1.5, 0.0, 1.0) * lid), vec3(0.8, 1.0, 1.05));
	vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	ALBEDO = c * o;
	EMISSION = c * o * (sky_color(normalize(wn + vec3(0.0, 0.3, 0.0))) * 0.9 + dusk(vec3(0.10, 0.07, 0.05))) + c * c * glow;
}

void light() {
	float l = clamp((dot(NORMAL, LIGHT) + 0.25) / 1.25, 0.0, 1.0);
	DIFFUSE_LIGHT += l * ATTENUATION * LIGHT_COLOR / PI;
}
