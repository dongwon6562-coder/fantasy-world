shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, alpha_to_coverage;
// 수염, 눈썹, 머리카락, 속눈썹. 정점 색: R 가림, G 센 정도, B 올마다 다른 색.
#include "res://alley/shaders/common.gdshaderinc"
#include "res://people/shaders/face.gdshaderinc"

uniform sampler2D strand_tex : filter_linear_mipmap_anisotropic;
uniform vec3 dark : source_color = vec3(0.33, 0.225, 0.15);
uniform vec3 bright : source_color = vec3(0.52, 0.38, 0.26);
uniform vec3 grey : source_color = vec3(0.74, 0.69, 0.63);
uniform float shade_glow = 1.0;   // 그늘에서 받는 하늘빛. 어두운 머리가 새까맣게 뭉치지 않게 한다
uniform float alpha_boost = 1.35;
uniform float far_soften = 0.0;   // 가는 눈썹이 멀리서 점선처럼 보이지 않게 옅어지는 정도

varying vec3 strand_dir;

void vertex() {
	face_move(VERTEX_ID, VERTEX, NORMAL);
}

void fragment() {
	// 털 한 올이 화소보다 가늘어지는 거리에서는 올을 따로 그리지 않고 뭉쳐 그린다. 그러지 않으면 점처럼 반짝인다
	vec2 span = fwidth(UV) * vec2(8.0, 1.0);
	float thin = smoothstep(0.10, 0.55, max(span.x, span.y));
	vec4 t = texture(strand_tex, UV, mix(-0.8, 0.0, thin));
	// 띠의 양옆과 끝으로 갈수록 올이 성겨져, 띠 하나하나가 끈처럼 보이지 않는다
	float across = abs(fract(UV.x * 4.0) * 2.0 - 1.0);
	float bare = smoothstep(0.35, 1.0, across) * 0.45 + smoothstep(0.45, 1.0, 1.0 - UV.y) * 0.35;
	float a = t.a * alpha_boost;
	a = smoothstep(mix(0.34, 0.04, thin) + bare * 0.35, mix(0.95, 0.52, thin) + bare * 0.35, a);
	if (a < 0.05) {
		discard;
	}
	ALPHA = a * (1.0 - far_soften * thin);
	float root = 1.0 - UV.y;
	vec3 c = mix(dark, bright, clamp(COLOR.b * 0.45 + (t.r - 0.6) * 1.3 + 0.2, 0.0, 1.0));
	// 센 털은 한 올씩 섞인다
	c = mix(c, grey * (0.75 + 0.5 * t.r), smoothstep(0.30, 0.70, mix(0.42, COLOR.g, 0.6) + (t.r - 0.6) * 1.1));
	vec3 blend = mix(mix(dark, bright, 0.45), grey * 1.05, smoothstep(0.10, 0.80, COLOR.g) * 0.75);
	c = mix(c, blend, thin * 0.85);
	float o = COLOR.r * mix(1.0, 0.6, smoothstep(0.55, 1.0, UV.y));
	c = max(mix(vec3(dot(c, vec3(0.3, 0.6, 0.1))), c, 0.84), vec3(0.030, 0.023, 0.018));
	c *= mix(0.62, 1.25, fract(COLOR.b * 7.31));       // 띠마다 밝기가 달라 결이 보인다
	vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
	n = normalize(n + TANGENT * (fract(COLOR.b * 13.7) - 0.5) * 0.9 + TANGENT * (t.r - 0.6) * 0.5);
	NORMAL = n;
	LIGHT_VERTEX += n * 0.010;
	strand_dir = normalize(BINORMAL);
	ALBEDO = c * mix(0.55, 1.0, o);
	ROUGHNESS = 0.45;
	vec3 wn = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	EMISSION = c * o * shade_glow * (sky_color(normalize(wn + vec3(0.0, 0.4, 0.0))) * 0.85 + dusk(vec3(0.10, 0.065, 0.045)));
}

void light() {
	float nl = dot(NORMAL, LIGHT);
	float tl = dot(strand_dir, LIGHT);
	float sin_tl = sqrt(max(1.0 - tl * tl, 0.0));
	float d = clamp((nl + 0.35) / 1.35, 0.0, 1.0) * mix(0.6, 1.0, sin_tl);
	DIFFUSE_LIGHT += d * ATTENUATION * LIGHT_COLOR / PI;
	vec3 h = normalize(LIGHT + VIEW);
	float th = dot(normalize(strand_dir + NORMAL * 0.12), h);
	float s = pow(sqrt(max(1.0 - th * th, 0.0)), 60.0);
	float th2 = dot(normalize(strand_dir - NORMAL * 0.10), h);
	float s2 = pow(sqrt(max(1.0 - th2 * th2, 0.0)), 18.0);
	float g = clamp(nl + 0.2, 0.0, 1.0);
	SPECULAR_LIGHT += (s * 0.007 + s2 * 0.11 * ALBEDO) * g * ATTENUATION * LIGHT_COLOR;
}
