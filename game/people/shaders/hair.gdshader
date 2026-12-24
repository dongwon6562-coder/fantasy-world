shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, alpha_to_coverage;
// 수염, 눈썹, 머리카락, 속눈썹. 정점 색: R 가림, G 센 정도, B 올마다 다른 색.
#include "res://alley/shaders/common.gdshaderinc"

uniform sampler2D strand_tex : filter_linear_mipmap_anisotropic;
uniform vec3 dark : source_color = vec3(0.33, 0.225, 0.15);
uniform vec3 bright : source_color = vec3(0.52, 0.38, 0.26);
uniform vec3 grey : source_color = vec3(0.74, 0.69, 0.63);
uniform float alpha_boost = 1.35;

varying vec3 strand_dir;

void fragment() {
	vec4 t = texture(strand_tex, UV, -0.8);
	float a = t.a * alpha_boost;
	a = smoothstep(0.12, 0.72, a);
	if (a < 0.05) {
		discard;
	}
	ALPHA = a;
	float root = 1.0 - UV.y;
	vec3 c = mix(dark, bright, clamp(COLOR.b * 0.8 + (t.r - 0.6) * 0.6, 0.0, 1.0));
	// 센 털은 한 올씩 섞인다
	c = mix(c, grey * (0.75 + 0.5 * t.r), smoothstep(0.35, 0.65, COLOR.g + (t.r - 0.6) * 0.7));
	float o = COLOR.r * mix(1.0, 0.6, smoothstep(0.55, 1.0, UV.y));
	vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
	NORMAL = n;
	LIGHT_VERTEX += n * 0.010;
	strand_dir = normalize(BINORMAL);
	ALBEDO = c * mix(0.55, 1.0, o);
	ROUGHNESS = 0.45;
	vec3 wn = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	EMISSION = c * o * (sky_color(normalize(wn + vec3(0.0, 0.4, 0.0))) * 0.85 + vec3(0.10, 0.065, 0.045));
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
	SPECULAR_LIGHT += (s * 0.045 + s2 * 0.10 * ALBEDO) * g * ATTENUATION * LIGHT_COLOR;
}
