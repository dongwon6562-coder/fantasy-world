shader_type spatial;
render_mode ambient_light_disabled;
// 비룡의 살갗과 뿔. 정점 색: RGB 빛깔, A 몸이 스스로 가린 정도. 비늘은 몸을 감싸며 편 UV로 입힌다.
#include "res://alley/shaders/common.gdshaderinc"

uniform sampler2D scale_tex : filter_linear_mipmap_anisotropic, repeat_enable;    // RG 법선, B 틈의 그늘, A 비늘마다의 밝기
uniform bool bone = false;               // 뿔과 배의 판
instance uniform float scorch = 0.0;     // 방금 불에 덴 정도

void fragment() {
	vec3 a = COLOR.rgb;
	float ao = COLOR.a;
	float rough;
	vec3 n = normalize(NORMAL);
	if (bone) {
		// 자라며 생긴 가로 결과 세로 금
		float ring = value_noise(vec2(UV.x * 5.0, UV.y * 46.0));
		float crack = value_noise(vec2(UV.x * 34.0, UV.y * 5.0));
		a *= 0.72 + 0.34 * ring + 0.22 * crack;
		n = normalize(n + BINORMAL * (ring - 0.5) * 0.22 + TANGENT * (crack - 0.5) * 0.20);
		rough = 0.42 + 0.25 * ring;
	} else {
		vec4 d = texture(scale_tex, UV);
		vec2 bump = d.xy * 2.0 - 1.0;
		n = normalize(n + (TANGENT * bump.x + BINORMAL * bump.y) * 1.15);
		float tone = d.a;
		a *= mix(0.52, 1.0, d.b) * (0.62 + 0.76 * tone);
		a = mix(a, a * vec3(1.18, 1.00, 0.76), smoothstep(0.55, 0.85, tone));
		ao *= mix(0.6, 1.0, d.b);
		rough = mix(0.72, 0.46, d.b) + 0.12 * (tone - 0.5);
	}
	a = mix(a * 0.80, vec3(0.012), scorch * 0.5);
	NORMAL = n;
	ALBEDO = a;
	ROUGHNESS = rough;
	SPECULAR = 0.30;
	vec3 wn = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	vec3 wv = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
	vec3 bounce = dusk(vec3(0.24, 0.18, 0.12)) * clamp(0.5 - wn.y * 0.6, 0.0, 1.0);
	EMISSION = (a * (sky_color(normalize(wn + vec3(0.0, 0.4, 0.0))) * 0.85 + bounce)) * ao + sky_reflection(wv, wn, rough, ao) * 0.10 * ao;
}
