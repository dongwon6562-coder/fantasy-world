shader_type spatial;
render_mode ambient_light_disabled;
// 이끼엄니의 살갗과 창 자루. 정점 색: RGB 빛깔(가림 포함), A 젖은 정도. 살갗의 결은 돌의 법선 그림을 가늘게 입혀 만든다.
#include "res://alley/shaders/common.gdshaderinc"

uniform sampler2D detail_tex : filter_linear_mipmap_anisotropic, repeat_enable;   // 법선 XY, 거칠기, 가림
uniform sampler2D wood_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool wood = false;
uniform float mossless = 0.0;    // 털에 밴 이끼 빛을 뺀다
instance uniform vec3 sink = vec3(0.0);     // 큰 창이 밀려 들어간 만큼
instance uniform float scorch = 0.0;     // 방금 불에 덴 정도

varying vec3 at;

void vertex() {
	at = VERTEX;
	if (wood && UV.x > 5.0) {
		VERTEX += sink;
	}
}

void fragment() {
	vec3 a = mix(COLOR.rgb, vec3(COLOR.r, min(COLOR.g, COLOR.r * 0.76), min(COLOR.b, COLOR.r * 0.58)), mossless);
	vec3 n = normalize(NORMAL);
	float ao = 1.0;
	if (wood) {
		vec2 q = vec2(UV.x * 0.42, UV.y * 3.1);
		float bark = dot(texture(wood_tex, q).rgb, vec3(0.333));
		float side = dot(texture(wood_tex, q + vec2(0.006, 0.0)).rgb, vec3(0.333));
		float crack = smoothstep(0.62, 0.72, value_noise(vec2(UV.x * 11.0, UV.y * 7.0)) * 0.7 + 0.45 * (0.5 - bark));
		float moss = smoothstep(0.52, 0.75, value_noise(vec2(UV.x * 3.0 + at.x * 7.0, UV.y * 13.0)) * 0.75 + bark * 0.5) * smoothstep(1.34, 1.08, at.y);
		a *= 0.30 + 2.6 * bark;
		a *= 1.0 - 0.65 * crack;
		a = mix(a, vec3(0.055, 0.075, 0.018) * (0.6 + 1.8 * bark), moss * 0.75);
		n = normalize(n + TANGENT * (bark - side) * 7.0);
	} else {
		vec4 d = texture(detail_tex, UV * 1.7);
		vec4 e = texture(detail_tex, UV * 5.3 + 0.37);
		vec2 bump = (d.xy * 2.0 - 1.0) * 0.9 + (e.xy * 2.0 - 1.0) * 0.7;
		n = normalize(n + TANGENT * bump.x + BINORMAL * bump.y);
		ao = d.a * mix(0.6, 1.0, e.a);
		a *= mix(0.55, 1.12, d.b * 0.5 + e.b * 0.5);
	}
	a = mix(a, vec3(0.012), scorch * 0.5);
	NORMAL = n;
	ALBEDO = a * mix(0.6, 1.0, ao);
	ROUGHNESS = mix(0.86, 0.30, COLOR.a);
	SPECULAR = mix(0.2, 0.5, COLOR.a);
	vec3 wn = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	vec3 wv = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
	vec3 bounce = dusk(vec3(0.26, 0.20, 0.12)) * clamp(0.5 - wn.y * 0.6, 0.0, 1.0);
	EMISSION = a * (sky_color(normalize(wn + vec3(0.0, 0.4, 0.0))) * 0.65 + bounce) * ao + sky_reflection(wv, wn, ROUGHNESS, COLOR.a * ao);
}
