#include "res://alley/shaders/common.gdshaderinc"
#include "res://bakery/shaders/room.gdshaderinc"

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D detail_tex : filter_linear_mipmap_anisotropic, repeat_enable;   // 법선 XY, 거칠기, 가림
uniform sampler2D lightmap : filter_linear, repeat_disable;
uniform sampler2D nightmap : filter_linear, repeat_disable;
uniform sampler2D daymap : filter_linear, repeat_disable;
uniform sampler2D firemap : filter_linear, repeat_disable;
uniform vec3 tint = vec3(1.0);
uniform float saturation = 1.0;
uniform float normal_depth = 1.0;
uniform float roughness_scale = 1.0;
uniform float metal = 0.0;
uniform float shine = 1.0;
uniform float clean = 0.0;        // 얼룩진 그림을 고른 색 쪽으로 눕힌다
uniform vec3 clean_color = vec3(0.6);
global uniform vec4 orb;       // 플레이어가 띄운 빛의 자리와 세기
global uniform float hearth;   // 화덕 불의 지금 세기

// 빛이 오는 자리. 처음 값은 빵집이고, 아랫마을의 집들은 저마다 제 자리를 넣는다
uniform vec3 window_a = vec3(-2.0, 1.45, -7.5);
uniform vec3 window_b = vec3(-2.0, 1.45, -11.4);
uniform vec3 lantern = vec3(-3.75, 1.9, -7.62);
uniform vec3 mouth = vec3(-5.45, 1.22, -9.40);

varying vec3 world_pos;
varying vec3 along;    // 접선. 아주 작은 면에서는 0이 될 수 있어 길이를 맞추지 않고 쓴다
varying vec3 across;

#ifdef WORLD_UV
// 동굴처럼 그림을 펴 붙일 수 없는 돌벽: 세 방향에서 비춘 그림을 섞는다. 늘어나거나 비틀리지 않는다
vec4 three(sampler2D tex, vec3 p, vec3 w) {
	vec4 sum = vec4(0.0);
	if (w.x > 0.01) { sum += textureGrad(tex, p.zy, dFdx(p.zy), dFdy(p.zy)) * w.x; }
	if (w.y > 0.01) { sum += textureGrad(tex, p.xz, dFdx(p.xz), dFdy(p.xz)) * w.y; }
	if (w.z > 0.01) { sum += textureGrad(tex, p.xy, dFdx(p.xy), dFdy(p.xy)) * w.z; }
	return sum;
}
#endif

void vertex() {
	along = (MODELVIEW_MATRIX * vec4(TANGENT, 0.0)).xyz;
	across = (MODELVIEW_MATRIX * vec4(BINORMAL, 0.0)).xyz;
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
#ifdef WORLD_UV
	vec3 flat_n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 w = pow(abs(flat_n), vec3(5.0));
	w = max(w / (w.x + w.y + w.z) - 0.04, 0.0);
	w /= w.x + w.y + w.z;
	vec3 at = world_pos / 2.1;
	vec3 a = three(albedo_tex, at, w).rgb;
	vec4 d = three(detail_tex, at, w);
#else
	vec3 a = texture(albedo_tex, UV).rgb;
	vec4 d = texture(detail_tex, UV);
#endif
	a = mix(a, clean_color, clean);
	a = mix(vec3(dot(a, vec3(0.3, 0.59, 0.11))), a, saturation) * tint * COLOR.rgb;

	// 내려앉은 밀가루: 오목한 곳과 얼룩진 자리에 더 많다
	float cover = 1.0 - COLOR.a;
	if (cover > 0.01) {
		vec2 p = world_pos.xz * 6.0 + world_pos.y * 4.0;
		float patches = value_noise(p) * 0.55 + value_noise(p * 3.7) * 0.3 + value_noise(p * 17.0) * 0.15;
		float dust = smoothstep(1.02 - cover, 1.45 - cover, patches + (1.0 - d.a) * 0.5 + 0.12);
		a = mix(a, vec3(0.74, 0.68, 0.58), dust * 0.8);
		d.b = mix(d.b, 1.0, dust);
	}

	vec3 nm = vec3(d.xy * 2.0 - 1.0, 0.0);
	nm.xy *= normal_depth;
	nm.z = sqrt(max(1.0 - dot(nm.xy, nm.xy), 0.05));
#ifdef WORLD_UV
	vec3 bend = vec3(w.y * nm.x + w.z * nm.x, w.x * nm.y + w.z * nm.y, w.x * nm.x + w.y * nm.y);      // 세 그림의 굴곡을 벽의 방향에 더한다
	vec3 n = normalize((VIEW_MATRIX * vec4(flat_n * nm.z + bend, 0.0)).xyz);
#else
	vec3 n = normalize(along * nm.x + across * nm.y + NORMAL * nm.z);
#endif
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(n, 0.0)).xyz);
	vec3 plain = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 wv = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);

	vec3 qa = window_a - world_pos;
	vec3 qb = window_b - world_pos;
	vec3 ql = lantern - world_pos;
	float windows = 1.0 - 0.9 * night * (1.0 - daylight);
	vec3 to_day = normalize((qa / pow(dot(qa, qa), 1.5) + qb / pow(dot(qb, qb), 1.5)) * windows + 0.35 * ql / pow(dot(ql, ql) + 0.05, 1.5) + vec3(0.0, 0.12, 0.0));
	vec3 to_fire = normalize(mouth - world_pos);
	vec3 still = baked_light(lightmap, nightmap, daymap, UV2);
	vec3 fire = texture(firemap, UV2).rgb * hearth;
	vec3 light = still * relief(wn, plain, to_day) + fire * relief(wn, plain, to_fire);

	float rough = clamp(mix(0.30, 1.0, d.b) * roughness_scale, 0.08, 1.0);
	vec3 gloss = fire * glint(wn, wv, to_fire, rough) * 0.55;
	gloss += still * (glint(wn, wv, normalize(qa), max(rough, 0.35)) + glint(wn, wv, normalize(qb), max(rough, 0.35))) * 0.30 * windows;
	gloss += still * glint(wn, wv, normalize(ql), rough) * 0.35;
	if (orb.w > 0.01) {   // 마법의 빛은 실시간으로 더한다
		vec3 q = orb.xyz - world_pos;
		float far = dot(q, q);
		vec3 to_orb = q / sqrt(far + 0.0001);
		vec3 glow = vec3(1.0, 0.80, 0.52) * orb.w * 0.55 / (far + 0.12) * smoothstep(50.0, 9.0, far);
		light += glow * max(dot(wn, to_orb), 0.0);
		gloss += glow * glint(wn, wv, to_orb, rough) * 0.4;
	}
	vec3 base = a * d.a * (1.0 - metal);
	// 쇠와 구리는 방 안 빛을 제 색으로 비춘다
	vec3 r = reflect(-wv, wn);
	vec3 around = still * 0.9 + fire * (0.5 + 1.3 * pow(clamp(dot(r, to_fire), 0.0, 1.0), 6.0)) + still * 1.8 * pow(clamp(dot(r, to_day), 0.0, 1.0), 8.0);
	ALBEDO = base * light + gloss * mix(vec3(1.0), a * 9.0, metal) * shine * d.a + a * around * metal * 1.6;
}
