shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, depth_draw_always, alpha_to_coverage;
// 짐승의 털. 정점 색: RGB 털색(가림 포함), A 털끝이 검은 정도.
#include "res://alley/shaders/common.gdshaderinc"

uniform sampler2D strand_tex : filter_linear_mipmap_anisotropic;
uniform float ambient = 1.0;
uniform float mossless = 0.0;    // 털에 밴 이끼 빛을 뺀다
uniform float coarse = 0.0;      // 큰 짐승의 넓은 띠에 굵은 센털의 결을 더 새긴다

uniform float snow = 0.0;        // 온몸의 털이 흰 짐승

varying vec3 strand_dir;

void fragment() {
	vec2 span = fwidth(UV) * vec2(6.0, 1.0);
	float thin = smoothstep(0.15, 0.8, max(span.x, span.y));   // 멀어서 올이 화소보다 가늘면 뭉쳐 그린다
	vec4 t = texture(strand_tex, UV, mix(-0.8, -0.2, thin));
	float a = smoothstep(mix(0.30, 0.12, thin), mix(0.80, 0.95, thin), t.a * mix(1.25, 1.35, thin));
	if (a < 0.08) {
		discard;
	}
	ALPHA = a;
	float out_ = 1.0 - UV.y;                                   // 뿌리 0, 털끝 1
	vec3 own = mix(COLOR.rgb, vec3(COLOR.r, min(COLOR.g, COLOR.r * 0.76), min(COLOR.b, COLOR.r * 0.58)), mossless);
	own = mix(own, vec3(0.62, 0.60, 0.55) * (0.8 + 0.8 * COLOR.r), snow);
	vec3 c = own * mix(0.70, 1.30, mix(t.r, 0.5, thin * 0.85));
	if (coarse > 0.0) {
		float hair = value_noise(vec2(UV.x * 190.0, UV.y * 3.0 + COLOR.r * 90.0));
		float lock = value_noise(vec2(UV.x * 52.0 + 7.0, UV.y * 1.5 + COLOR.g * 70.0));
		c *= mix(1.0, (0.35 + 1.05 * hair) * (0.55 + 0.9 * lock), coarse * (1.0 - thin * 0.85));
	}
	c *= mix(mix(0.50, 1.10, smoothstep(0.0, 0.55, out_)), 0.92, thin * 0.6);           // 뿌리 쪽은 그늘지고 속털이 어둡다
	c = mix(c, c * 1.35 + vec3(0.02, 0.016, 0.012), smoothstep(0.35, 0.60, out_) * (1.0 - smoothstep(0.60, 0.85, out_)) * COLOR.a);   // 검은 끝 바로 밑의 밝은 띠
	c = mix(c, vec3(0.022, 0.018, 0.016), smoothstep(0.55, 0.95, out_ + (t.r - 0.5) * 0.35) * COLOR.a * 0.9 * (1.0 - snow));
	vec3 n = normalize(NORMAL);
	NORMAL = n;
	LIGHT_VERTEX += n * 0.012;
	strand_dir = normalize(BINORMAL);
	ALBEDO = c;
	ROUGHNESS = 0.6;
	vec3 wn = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	vec3 bounce = dusk(vec3(0.30, 0.19, 0.12)) * clamp(0.5 - wn.y * 0.6, 0.0, 1.0);
	EMISSION = c * (sky_color(normalize(wn + vec3(0.0, 0.4, 0.0))) * vec3(0.72, 0.72, 0.68) + bounce) * ambient;
}

void light() {
	float nl = dot(NORMAL, LIGHT);
	float tl = dot(strand_dir, LIGHT);
	float d = clamp((nl + 0.30) / 1.30, 0.0, 1.0) * mix(0.65, 1.0, sqrt(max(1.0 - tl * tl, 0.0)));
	DIFFUSE_LIGHT += d * ATTENUATION * LIGHT_COLOR / PI;
	vec3 h = normalize(LIGHT + VIEW);
	float th = dot(normalize(strand_dir + NORMAL * 0.15), h);
	float s = pow(sqrt(max(1.0 - th * th, 0.0)), 24.0);
	float rim = pow(clamp(dot(-LIGHT, VIEW), 0.0, 1.0), 3.0) * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);   // 해를 등지면 털끝이 빛난다
	SPECULAR_LIGHT += (s * 0.035 * (ALBEDO + 0.02) * clamp(nl + 0.25, 0.0, 1.0) + rim * ALBEDO * 0.16) * ATTENUATION * LIGHT_COLOR;
}
