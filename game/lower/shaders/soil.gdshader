shader_type spatial;
render_mode ambient_light_disabled;
// 아랫마을의 땅. 정점 색: R 흙길, G 갈아 놓은 밭, B 얼룩, A 구운 빛을 쓰는 정도(가장자리는 옛 들판의 빛으로 이어진다).
#include "res://alley/shaders/common.gdshaderinc"
#include "res://weather/shaders/wet.gdshaderinc"
#include "res://weather/shaders/snow.gdshaderinc"

uniform sampler2D grass_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_detail : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mud_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mud_detail : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stone_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stone_detail : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D lightmap : filter_linear, repeat_disable;
uniform sampler2D nightmap : filter_linear, repeat_disable;
uniform sampler2D daymap : filter_linear, repeat_disable;

varying vec3 world_pos;
varying float level_;        // 1이면 평평하고, 비탈질수록 작다

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	level_ = normalize(MODEL_NORMAL_MATRIX * NORMAL).y;
}

void fragment() {
	vec2 at = world_pos.xz;
	float broad = value_noise(at * 0.35);
	float fine = value_noise(at * 1.7);
	vec3 t = texture(grass_tex, UV).rgb;
	vec4 near = texture(grass_detail, UV);
	float grey = dot(t, vec3(0.33));
	vec3 grass = mix(vec3(0.085, 0.105, 0.032), vec3(0.165, 0.145, 0.055), COLOR.b);
	vec3 a = grass * (0.35 + 3.0 * grey) * (0.7 + 0.6 * broad) * mix(vec3(0.78, 0.74, 0.55), vec3(1.0), smoothstep(22.0, 55.0, length(at)));
	// 풀이 무더기로 난 자리와 성긴 자리. 비탈에는 흙이 드러난다
	float clump = value_noise(at * 2.3 + 5.0) * 0.55 + value_noise(at * 6.1) * 0.45;
	a *= 0.62 + 0.76 * smoothstep(0.25, 0.75, clump);
	float scar = smoothstep(0.97, 0.86, level_ + (clump - 0.5) * 0.10) * 0.8;
	float bank = smoothstep(-150.0, -151.5, at.y) * smoothstep(-164.0, -162.0, at.y) * smoothstep(-5.35, -5.75, world_pos.y + (clump - 0.5) * 0.5);          // 해자의 물이 적신 기슭
	a = mix(a, grey * vec3(0.34, 0.27, 0.19), max(scar * 0.75, bank));
	a *= 1.0 - 0.45 * bank;

	// 갈아 놓은 밭: 짙고 부슬부슬한 흙
	float field = smoothstep(0.3, 0.7, COLOR.g + (fine - 0.5) * 0.3);
	// 흙길: 풀이 벗겨진 자리부터 번진다
	float path = smoothstep(0.30, 0.70, COLOR.r + (fine - 0.5) * 0.50 + (grey - 0.3) * 0.35);
	float bare = max(path, field);
	float stony = 0.0;
	if (bare > 0.0) {
		vec4 md = texture(mud_detail, at * 0.52);
		vec3 m = texture(mud_tex, at * 0.52).rgb;
		m = mix(m, vec3(dot(m, vec3(0.33))), 0.45);
		vec3 lane = m * vec3(1.18, 1.00, 0.80) * (0.72 + 0.55 * broad) * (0.85 + 0.3 * fine);
		// 군데군데 박힌 자갈
		if (path > 0.4 && field < 0.5) {
			vec4 sd = texture(stone_detail, at * 0.66);
			stony = smoothstep(0.50, 0.68, value_noise(at * 0.62 + 7.0) * 0.62 + value_noise(at * 2.3) * 0.25 + sd.a * 0.22) * smoothstep(0.55, 0.9, path);
			vec3 s = texture(stone_tex, at * 0.66).rgb;
			lane = mix(lane, mix(s, vec3(dot(s, vec3(0.33))), 0.3) * vec3(0.80, 0.74, 0.64), stony * 0.75);
			md = mix(md, sd, stony * 0.8);
		}
		vec3 tilled = m * vec3(0.72, 0.56, 0.43) * (0.75 + 0.4 * fine);
		a = mix(a, mix(lane, tilled, field), bare);
		near = mix(near, md, bare);
	}
	vec2 nxy = (near.xy * 2.0 - 1.0) * mix(0.8, 1.15, bare);
	vec3 nm = vec3(nxy, sqrt(max(1.0 - dot(nxy, nxy), 0.05)));
	vec3 n = normalize(TANGENT * nm.x + BINORMAL * nm.y + NORMAL * nm.z);
	vec3 bump = (INV_VIEW_MATRIX * vec4(n - NORMAL, 0.0)).xyz;
	vec3 flat_normal = NORMAL;

	float rough = mix(1.0, 0.75 + 0.25 * near.b, bare);
	float ao = near.a;
	float soaked = 0.0;
	float pool = 0.0;
	if (wet > 0.01) {
		soaked = wet * (1.0 - shelter(at));
		float hollow = value_noise(at * 0.42 + 11.0) * 0.62 + value_noise(at * 1.3 + 3.0) * 0.38 + (0.5 - near.a) * 0.2;
		pool = smoothstep(0.52, 0.62, hollow + (soaked - 1.0) * 0.35) * smoothstep(0.2, 0.7, soaked) * path * (1.0 - field);
		a *= mix(1.0, mix(0.72, 0.50, bare), soaked);
		rough = mix(rough, mix(0.8, 0.45, bare), soaked);
		rough = mix(rough, 0.05, pool);
		n = normalize(mix(n, flat_normal, pool * 0.97));
		if (pool > 0.05 && rain > 0.02) {
			vec2 ring = ripples(at) * rain * pool;
			n = normalize(n + (VIEW_MATRIX * vec4(ring.x, 0.0, ring.y, 0.0)).xyz);
		}
		a *= 1.0 - 0.35 * pool;
		ao = mix(ao, 1.0, pool);
	}
	if (season.w > 0.0) {
		a = mix(a, dot(a, vec3(0.33)) * vec3(1.35, 1.06, 0.62), season.w * 0.75 * (1.0 - bare));
	}
	if (season.z > 0.0) {
		a = mix(a, a * vec3(0.80, 1.18, 0.62), season.z * (1.0 - bare));
	}
	float white = 0.0;
	if (snow > 0.01) {
		float trodden = path * (1.0 - field) * smoothstep(0.25, 0.60, broad * 0.6 + fine * 0.4 + 0.05);
		white = snow_ground(0.45 * broad + 0.25 * fine + 0.4 * (1.0 - near.a) + 0.15, max(trodden, field * 0.75 * near.a)) * (1.0 - smoothstep(0.25, 0.75, shelter(at) + (fine - 0.5) * 0.4));
		vec3 relief = snow_relief(at);
		a = mix(a, SNOW * relief.y * mix(1.0, 0.72, trodden * (1.0 - 0.5 * fine)), white);
		rough = mix(rough, 0.85, white);
		ao = mix(ao, 1.0, white * 0.8);
		n = normalize(mix(n, flat_normal + (VIEW_MATRIX * vec4(relief.x, 0.0, relief.z, 0.0)).xyz, white * 0.85));
		soaked *= 1.0 - white;
		pool *= 1.0 - white;
		stony *= 1.0 - white;
	}
	NORMAL = n;
	vec3 light = dusk(vec3(0.50, 0.40, 0.46));
	if (COLOR.a > 0.0) {
		light = mix(light, baked_light(lightmap, nightmap, daymap, UV2), smoothstep(0.0, 1.0, COLOR.a));
	}
	light *= clamp(1.0 + dot(bump, vec3(0.0, 0.4, 0.0) + sun_direction * 0.6), 0.35, 1.7);
	ALBEDO = a * (1.0 - SNOW_CALM * white) * mix(0.55, 1.0, ao);
	ROUGHNESS = rough;
	SPECULAR = mix(0.1, 0.4, max(soaked, stony * 0.5));
	if (white > 0.1) {
		ALBEDO += white * snow_glitter(world_pos, (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz, length(VERTEX)) * 6.0;
	}
	EMISSION = a * light * mix(0.65, 1.0, ao);
	if (soaked > 0.05 || stony > 0.2) {
		vec3 wn = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
		vec3 wv = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
		float open = clamp(dot(light, vec3(0.5)) * 1.6, 0.0, 1.0);
		EMISSION += sky_reflection(wv, wn, rough, open * ao) * max(1.6 * soaked, stony * 0.5);
		if (soaked > 0.05 && glint_a.w > 0.01) {
			EMISSION += lamp_glints(world_pos, wv, normalize(mix(wn, vec3(0.0, 1.0, 0.0), 0.6)), mix(14.0, 260.0, pool)) * soaked * mix(0.12 * near.a, 0.9, pool);
		}
	}
}
