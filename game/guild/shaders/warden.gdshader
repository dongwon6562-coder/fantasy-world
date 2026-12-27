shader_type spatial;
render_mode cull_disabled, ambient_light_disabled;
// 돌지기의 갑옷과 큰 칼. 오래 묵어 푸른 녹과 이끼, 먼지가 앉은 쇠.
// 정점 색: R 가림, G 녹, B 닳아 드러난 쇠. UV2.x는 부위마다 다른 수
#include "res://alley/shaders/common.gdshaderinc"
global uniform vec4 orb;               // 빛 마법: 자리와 세기

uniform sampler2D color_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float kind = 0.0;              // 0 쇠, 1 돌이나 가죽
uniform vec3 metal = vec3(0.2);
uniform vec3 tint = vec3(1.0);
uniform vec3 patina = vec3(0.10, 0.22, 0.19);   // 녹의 빛깔
uniform float green = 0.5;             // 녹이 앉은 정도
uniform float moss = 0.4;
uniform float tiling = 1.0;
uniform float depth = 0.8;
uniform float sway = 0.0;              // 천이 흔들리는 정도. 정점 색 G가 끝일수록 크다

varying vec3 at;                       // 선 자세의 자리. 움직여도 무늬가 미끄러지지 않는다
varying vec3 geo;

void vertex() {
	at = CUSTOM0.xyz;
	geo = CUSTOM1.xyz;
	if (sway > 0.0) {
		float loose = COLOR.g * COLOR.g * sway;
		VERTEX += loose * vec3(sin(TIME * 1.3 + at.y * 4.0) * 0.022, 0.0, sin(TIME * 0.9 + at.x * 7.0 + at.y * 3.0) * 0.035);
	}
}

float cloud(vec3 p) {
	return value_noise(p.xy + p.z * 0.83) * 0.5 + value_noise(p.zy * 1.7 + p.x * 1.3 + 11.0) * 0.3 + value_noise(p.xz * 3.9 + p.y * 2.1 + 5.0) * 0.2;
}

void fragment() {
	vec3 look = texture(color_tex, UV * tiling).rgb;
	vec2 nxy = (texture(normal_tex, UV * tiling).xy * 2.0 - 1.0) * depth;
	vec3 n = sway > 0.0 ? (dot(NORMAL, VIEW) < 0.0 ? -NORMAL : NORMAL) : FRONT_FACING ? NORMAL : -NORMAL;
	vec3 flat_n = n;
	float iron = 1.0 - kind;
	float ao = COLOR.r;
	float worn = COLOR.b;
	float big = cloud(at * 9.0);
	float mid = cloud(at * 41.0);
	float fine = cloud(at * 170.0);
	float grain = dot(look, vec3(0.33));
	// 녹: 우묵한 곳과 아래로 흘러내린 자리에 짙다
	float streak = value_noise(vec2(at.x * 34.0 + at.z * 27.0, at.y * 5.0));
	float rust = smoothstep(0.62, 0.86, COLOR.g * 0.55 + green * 0.35 + big * 0.42 + mid * 0.22 + (1.0 - ao) * 0.55 + streak * 0.18 - worn * 0.42) * iron;
	float grow = smoothstep(0.80, 0.98, moss * 0.72 + geo.y * 0.32 + big * 0.40 + mid * 0.18 + (1.0 - ao) * 0.30 - worn * 0.25);
	if (dot(TANGENT, TANGENT) > 0.5 && dot(BINORMAL, BINORMAL) > 0.5) {
		float much = mix(1.0, 0.30 + rust * 0.8, iron);
		n += TANGENT * nxy.x * much + BINORMAL * nxy.y * much;
	}
	n = normalize(n + (vec3(fine, mid, value_noise(at.zx * 190.0)) - 0.5) * (0.10 + 0.9 * grow + 0.25 * rust));
	NORMAL = n;
	float o = max(ao, 0.10);
	float scratch = smoothstep(0.74, 0.82, value_noise(vec2(at.y * 37.0 + at.x * 170.0, at.x * 260.0 - at.y * 210.0 + at.z * 240.0))) * (0.35 + 0.65 * worn);
	vec3 bare = metal * (0.62 + 0.55 * fine * grain * 2.0 + 0.75 * worn * worn) + metal * scratch * 0.9;
	vec3 stain = mix(patina * 0.42, patina, smoothstep(0.3, 0.75, mid)) * (0.55 + 0.9 * grain);
	stain = mix(stain, vec3(0.085, 0.048, 0.026) * (0.6 + grain), smoothstep(0.50, 0.70, value_noise(at.xy * 13.0 + at.z * 9.0)) * 0.65);
	vec3 c = mix(look * tint, mix(bare, stain, rust), iron);
	c = mix(c, vec3(0.030, 0.046, 0.012) * (0.5 + 1.5 * fine), grow);
	c = mix(c, vec3(0.115, 0.105, 0.090) * (0.7 + 0.5 * fine), clamp(geo.y, 0.0, 1.0) * (1.0 - grow) * 0.42 * smoothstep(0.35, 0.7, big + 0.15));   // 어깨와 투구에 쌓인 먼지
	ALBEDO = c * mix(0.45, 1.0, ao);
	float dull = max(max(rust, grow), kind);
	ROUGHNESS = mix(0.33 + 0.22 * fine - 0.10 * worn, 0.92, dull);
	METALLIC = 0.0;
	LIGHT_VERTEX += flat_n * 0.012;
	vec3 wn = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	vec3 r = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, n), 0.0)).xyz;
	vec3 soft = sky_color(normalize(wn + vec3(0.0, 0.35, 0.0)));
	vec3 mirror = mix(sky_color(normalize(r + vec3(0.0, 0.10, 0.0))) * mix(0.28, 1.0, smoothstep(-0.05, 0.7, r.y)), soft * 0.6, ROUGHNESS);
	vec3 here = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 near = orb.xyz - here;
	vec3 glow = cave * vec3(1.0, 0.90, 0.74) * orb.w * 0.16 / (1.6 + dot(near, near) * 0.16) * (0.75 + 0.25 * wn.y);
	EMISSION = (mix(c * soft * 0.55, c * mirror, iron * (1.0 - dull * 0.8)) + c * glow) * pow(o, 1.3);
}

void light() {
	vec3 lit = LIGHT_COLOR * ATTENUATION;
	lit /= 1.0 + max(lit.r, max(lit.g, lit.b)) / 9.0;         // 빛이 코앞에 떠 있어도 하얗게 타지 않는다
	float d = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	float metal_here = (1.0 - kind) * step(ROUGHNESS, 0.7);
	DIFFUSE_LIGHT += d * lit / PI * mix(1.0, 0.42, metal_here);
	vec3 h = normalize(LIGHT + VIEW);
	float nh = clamp(dot(NORMAL, h), 0.0, 1.0);
	float a = ROUGHNESS * ROUGHNESS;
	float q = nh * nh * (a * a - 1.0) + 1.0;
	SPECULAR_LIGHT += mix(vec3(0.014), ALBEDO * 0.75 + 0.02, metal_here) * a * a / (PI * q * q) * d * lit;
}
