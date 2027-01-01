// 짧은 털이 덮인 살갗. 정점 색: R 가림. 비스듬히 보면 털끝이 빛을 머금어 부옇다.
#include "res://alley/shaders/common.gdshaderinc"

uniform sampler2D color_tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic;
uniform float relief = 1.0;
uniform float gloss = 0.4;       // 말의 털처럼 매끄러운 정도
uniform vec3 tint = vec3(1.0);
uniform float lift = 0.0;        // 무늬의 어두운 데까지 밝힌다. 온몸이 흰 짐승
uniform float wash = 0.0;        // 1이면 무늬의 밝기만 남기고 tint로 물들인다. 볏과 얼굴의 분홍빛은 남는다

varying vec3 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	vec3 n = texture(normal_tex, UV).xyz * 2.0 - 1.0;
	float g = value_noise(vec2(at.y * 260.0, (at.z + at.x) * 900.0)) - 0.5;      // 가는 털결
	n.xy = n.xy * relief + vec2(g * 0.20, 0.0);
	NORMAL = normalize(TANGENT * n.x + BINORMAL * n.y + NORMAL * max(n.z, 0.2));
	vec4 t = texture(color_tex, UV);
#ifdef CUT
	if (t.a < 0.45) {
		discard;
	}
#endif
	vec3 c = t.rgb;
	float grey = pow(dot(c, vec3(0.30, 0.55, 0.15)), 0.72) * 0.75;
	c = mix(c, min(grey * tint, vec3(0.85)), wash * (1.0 - smoothstep(-0.02, 0.06, c.b - c.g * 0.80) * smoothstep(0.10, 0.22, c.r - c.g)));
	c = mix(c, tint * (lift + grey * 0.30), step(0.001, lift));
	c *= 1.0 + g * 0.22;
	float ao = COLOR.r;
	ALBEDO = c * mix(0.55, 1.0, ao);
	ROUGHNESS = mix(0.82, 0.50, gloss);
	SPECULAR = mix(0.12, 0.28, gloss);
	vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	vec3 wv = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
	vec3 bounce = dusk(vec3(0.30, 0.19, 0.12)) * clamp(0.5 - wn.y * 0.6, 0.0, 1.0);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = (c * (sky_color(normalize(wn + vec3(0.0, 0.4, 0.0))) * 0.62 + bounce) + sky_color(wn) * c * rim * 0.5) * ao + sky_reflection(wv, wn, 0.6, gloss * 0.10) * ao;
}
