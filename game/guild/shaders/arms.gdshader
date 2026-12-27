shader_type spatial;
render_mode cull_disabled, ambient_light_disabled;
// 칼과 방패, 몽둥이. kind가 0이면 쇠, 1이면 나무나 가죽. UV는 자리마다 그림의 크기에 맞춰 두었다.
// 정점 색: R 가림, G 녹슨 정도, B 닳아서 반들거리는 정도
#include "res://alley/shaders/common.gdshaderinc"

uniform sampler2D color_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float kind = 0.0;
uniform vec3 tint = vec3(1.0);
uniform vec3 metal = vec3(0.42, 0.415, 0.40);   // 쇠붙이의 빛깔
uniform float polish = 0.0;                    // 갓 갈아 낸 쇠처럼 매끈한 정도
uniform float shade = 1.0;                     // 지붕 밑에서만 쓰는 연장은 하늘빛을 덜 받는다
uniform float tiling = 1.0;
uniform float depth = 1.0;
uniform float blood = 0.0;                     // 짐승을 벤 뒤 잠깐 남는 얼룩
uniform float cut = 0.0;                       // 방패에 난 이빨과 몽둥이 자국

varying vec3 at;
varying vec3 geo_normal;

void vertex() {
	at = VERTEX;
}

float layers(vec3 p) {
	return value_noise(p.xy + p.z * 0.83) * 0.55 + value_noise(p.zy * 2.7 + p.x * 1.9 + 11.0) * 0.45;
}

void fragment() {
	vec3 look = texture(color_tex, UV * tiling).rgb;
	vec2 nxy = (texture(normal_tex, UV * tiling).xy * 2.0 - 1.0) * depth;
	vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
	geo_normal = n;
	float iron = 1.0 - kind;
	float fine = layers(at * 210.0);
	float old = layers(at * 38.0) * 0.6 + fine * 0.4;
	float rust = smoothstep(0.78 - COLOR.g * 0.70, 1.02 - COLOR.g * 0.62, old + (1.0 - COLOR.r) * 0.35) * iron;
	if (dot(TANGENT, TANGENT) > 0.5 && dot(BINORMAL, BINORMAL) > 0.5) {
		n += TANGENT * nxy.x * mix(1.0, 0.16 + rust * 0.9, iron) + BINORMAL * nxy.y * mix(1.0, 0.16 + rust * 0.9, iron);
	}
	n = normalize(n);
	NORMAL = n;
	float o = max(COLOR.r, 0.12);
	float scratch = smoothstep(0.72, 0.80, value_noise(vec2(at.z * 23.0 + at.y * 160.0, at.y * 900.0 - at.z * 420.0))) * COLOR.b;
	vec3 bare = metal * mix(0.80 + 0.13 * polish, 1.12 - 0.06 * polish, fine) * (0.72 + 0.42 * COLOR.b) + scratch * 0.12 * (1.0 - 0.6 * polish);
	vec3 brown = mix(vec3(0.115, 0.050, 0.022), vec3(0.27, 0.115, 0.040), fine) * (0.6 + look.r);
	vec3 c = mix(look * tint, mix(bare, brown, rust), iron);
	float marks = smoothstep(0.66, 0.74, value_noise(vec2(at.x * 31.0 + at.y * 9.0, at.y * 130.0 - at.x * 44.0))) * cut * kind;
	c = mix(c, c * 1.7 + 0.03, marks);
	c = mix(c, vec3(0.10, 0.012, 0.008), smoothstep(0.62 - blood * 0.35, 0.72 - blood * 0.30, layers(at * 27.0 + 4.0)) * blood);
	ALBEDO = c;
	ROUGHNESS = mix(mix(0.72, 0.52, COLOR.b), mix((0.36 + 0.14 * fine - 0.10 * COLOR.b) * (1.0 - 0.35 * polish), 0.92, rust), iron);
	LIGHT_VERTEX += geo_normal * 0.006;
	vec3 wn = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	vec3 soft = sky_color(normalize(wn + vec3(0.0, 0.35, 0.0)));
	vec3 bounce = dusk(vec3(0.34, 0.20, 0.13)) * clamp(0.5 - wn.y * 0.6, 0.0, 1.0);
	vec3 r = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, n), 0.0)).xyz;
	vec3 mirror = sky_color(normalize(r + vec3(0.0, 0.10, 0.0))) * mix(0.28, 1.0, smoothstep(-0.05, 0.7, r.y));
	mirror = mix(mirror, soft * 0.6, ROUGHNESS);
	float edge = pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 5.0);
	vec3 plain = c * (soft * vec3(0.52, 0.54, 0.50) + bounce);
	vec3 shiny = mix(c, vec3(0.7), edge * 0.35 * (1.0 - rust)) * mirror + c * bounce * 0.8;
	EMISSION = mix(plain, shiny, iron * (1.0 - rust * 0.8)) * pow(o, 1.2) * shade;
}

void light() {
	float d = clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * smoothstep(-0.05, 0.15, dot(geo_normal, LIGHT));
	DIFFUSE_LIGHT += d * ATTENUATION * LIGHT_COLOR / PI * mix(0.35, 1.0, max(kind, step(0.8, ROUGHNESS)));
	vec3 h = normalize(LIGHT + VIEW);
	float nh = clamp(dot(NORMAL, h), 0.0, 1.0);
	float a = ROUGHNESS * ROUGHNESS;
	float q = nh * nh * (a * a - 1.0) + 1.0;
	SPECULAR_LIGHT += mix(ALBEDO * 0.5, vec3(0.012), kind) * a * a / (PI * q * q) * d * ATTENUATION * LIGHT_COLOR;
}
