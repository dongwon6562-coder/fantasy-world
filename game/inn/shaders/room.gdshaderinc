// 여관 안의 물체. 구운 빛 그림 한 장의 빨강(하늘), 초록(등불), 파랑(벽난로)에 때에 맞는 빛깔을 곱해 밝힌다.
// 창으로 드는 햇살은 굽지 않고, 그 자리에서 해 쪽을 보아 창이 보이는지 따져 그린다. 그래서 해를 따라 움직인다.
#include "res://alley/shaders/common.gdshaderinc"
#include "res://bakery/shaders/room.gdshaderinc"

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D detail_tex : filter_linear_mipmap_anisotropic, repeat_enable;   // 법선 XY, 거칠기, 가림
#ifdef LOOSE
uniform sampler3D volume : filter_linear, repeat_disable;     // 방 안 곳곳에서 여섯 쪽으로 잰 하늘빛과 등불빛
uniform vec3 volume_low;
uniform vec3 volume_high;
instance uniform float mark = 0.0;     // 고르고 있으면 +, 놓을 수 없으면 -
#else
uniform sampler2D lights : filter_linear, repeat_disable;
#endif
uniform vec3 tint = vec3(1.0);
uniform float saturation = 1.0;
uniform float normal_depth = 1.0;
uniform float roughness_scale = 1.0;
uniform float metal = 0.0;
uniform float shine = 1.0;
uniform float clean = 0.0;             // 얼룩진 그림을 고른 색 쪽으로 눕힌다
uniform vec3 clean_color = vec3(0.6);
uniform int which = 0;                 // 0 주점, 1 복도, 2 내 방
uniform float lamp_by_day = 1.0;       // 낮에도 켜 두는 등불이면 1
uniform mat3 to_room;                  // 세상 방향을 건물에서 본 방향으로
uniform vec3 base;                     // 건물의 자리
global uniform vec3 sunshine;          // 지금 햇빛의 빛깔과 세기
global uniform vec4 orb;
global uniform float hearth;
global uniform vec4 my_lamp;           // 내 방에 놓은 촛대의 불꽃 자리와 세기
global uniform float my_lamp_rest;     // 촛대를 받친 상의 반폭. 그 아래로는 빛이 닿지 않는다

const vec3 HEARTH = vec3(-5.55, 0.42, -6.85);

varying vec3 here;                     // 건물에서 본 자리
varying vec3 along;
varying vec3 across;

void vertex() {
	along = (MODELVIEW_MATRIX * vec4(TANGENT, 0.0)).xyz;
	across = (MODELVIEW_MATRIX * vec4(BINORMAL, 0.0)).xyz;
	here = to_room * ((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - base);
}

float hole(vec2 at, vec2 low, vec2 high, float blur) {
	vec2 d = min(at - low, high - at);
	return smoothstep(-blur, blur, d.x) * smoothstep(-blur, blur, d.y);
}

// 길 쪽 창(유리와 창살이 있다)으로 해가 보이는 정도
float front_window(vec3 p, vec3 s, float plane, vec2 low, vec2 high) {
	float t = (plane - p.x) / s.x;
	vec3 h = p + s * t;
	float blur = 0.004 + 0.005 * t;
	vec2 middle = vec2((low.x + high.x) * 0.5, mix(low.y, high.y, 0.62));
	float bars = 1.0 - (1.0 - smoothstep(0.022, 0.030 + blur, abs(h.z - middle.x))) * 0.95;
	bars *= 1.0 - (1.0 - smoothstep(0.018, 0.026 + blur, abs(h.y - middle.y))) * 0.95;
	// 튀어나온 2층과 처마가 높은 해를 가린다
	float roof = plane < 0.0 ? 2.72 : 5.30;
	float eave = p.y + s.y * (plane + 0.55 - p.x) / s.x;
	return hole(h.zy, low + 0.06, high - 0.06, blur) * bars * smoothstep(roof + 0.02, roof - 0.02, eave) * 0.62;
}

#ifdef LOOSE
vec2 around_here(vec3 p, vec3 n) {
	vec3 size = vec3(textureSize(volume, 0));
	float deep = size.z / 6.0;
	vec3 t = clamp((p - volume_low) / (volume_high - volume_low), 0.0, 1.0);
	vec2 at = (t.xy * (size.xy - 1.0) + 0.5) / size.xy;
	float z = t.z * (deep - 1.0) + 0.5;
	vec3 slab = mix(vec3(0.0, 2.0, 4.0), vec3(1.0, 3.0, 5.0), vec3(lessThan(n, vec3(0.0))));
	vec3 part = n * n;
	return texture(volume, vec3(at, (slab.x * deep + z) / size.z)).rg * part.x
			+ texture(volume, vec3(at, (slab.y * deep + z) / size.z)).rg * part.y
			+ texture(volume, vec3(at, (slab.z * deep + z) / size.z)).rg * part.z;
}
#endif

float sun_seen(vec3 p, vec3 s) {
	if (s.y < 0.01 || which == 1) {
		return 0.0;
	}
	float seen = 0.0;
	if (s.x > 0.03) {
		if (which == 2) {
			seen += front_window(p, s, 0.25, vec2(-2.05, 4.12), vec2(-1.10, 5.10));
		} else {
			seen += front_window(p, s, -0.32, vec2(-2.60, 0.95), vec2(-1.30, 1.95));
			seen += front_window(p, s, -0.32, vec2(-7.60, 0.95), vec2(-6.30, 1.95));
		}
	}
	if (which == 2 && s.z > 0.03) {      // 활짝 열린 아치 쪽 창
		float t = (-0.20 - p.z) / s.z;
		if (t > 0.0) {
			vec3 inner = p + s * t;
			vec3 outer = p + s * (t + 0.27 / s.z);
			float blur = 0.003 + 0.005 * t;
			seen += hole(inner.xy, vec2(-2.90, 3.92), vec2(-1.95, 5.00), blur) * hole(outer.xy, vec2(-2.82, 4.00), vec2(-2.03, 4.92), blur);
		}
	}
	return seen;
}

void fragment() {
	vec3 a = texture(albedo_tex, UV).rgb;
	vec4 d = texture(detail_tex, UV);
	a = mix(a, clean_color, clean);
	a = mix(vec3(dot(a, vec3(0.3, 0.59, 0.11))), a, saturation) * tint * COLOR.rgb;

	vec3 nm = vec3(d.xy * 2.0 - 1.0, 0.0);
	nm.xy *= normal_depth;
	nm.z = sqrt(max(1.0 - dot(nm.xy, nm.xy), 0.05));
	vec3 n = normalize(along * nm.x + across * nm.y + NORMAL * nm.z);
	vec3 wn = normalize(to_room * (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz);
	vec3 plain = normalize(to_room * (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 wv = normalize(to_room * (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);

	// 빛이 오는 쪽: 가장 가까운 창
	vec3 qa = which == 2 ? vec3(-2.42, 4.46, -0.1) - here : vec3(-0.3, 1.5, clamp(here.z, -7.0, -1.9)) - here;
	vec3 to_day = normalize(qa + vec3(0.0, 0.5, 0.0));
	vec3 to_fire = normalize(HEARTH - here);
#ifdef LOOSE
	vec3 baked = vec3(around_here(here, plain), 0.0);
#else
	vec3 baked = texture(lights, UV2).rgb;
#endif
	vec3 s = to_room * sun_direction;
	float sunny = which == 2 ? max(s.z, 0.0) + 0.4 * max(s.x, 0.0) : 0.5 * max(s.x, 0.0);

	vec3 sky = mix(mix(vec3(3.4, 2.0, 1.35), vec3(0.15, 0.20, 0.34), night), vec3(4.6, 5.0, 5.7) * day_tint, daylight);
	sky += sunshine * vec3(1.0, 0.92, 0.80) * sunny * smoothstep(0.0, 0.12, s.y) * 0.85;      // 방 안에서 튕긴 햇빛
	vec3 lamp = vec3(2.9, 1.55, 0.62) * mix(1.0, lamp_by_day * 0.8, daylight);
	vec3 still = sky * baked.r + lamp * baked.g;
	vec3 fire = vec3(2.2, 0.98, 0.34) * baked.b * hearth;
	vec3 light = still * relief(wn, plain, to_day) + fire * relief(wn, plain, to_fire);

	float rough = clamp(mix(0.30, 1.0, d.b) * roughness_scale, 0.08, 1.0);
	vec3 gloss = fire * glint(wn, wv, to_fire, rough) * 0.55 + still * glint(wn, wv, normalize(qa), max(rough, 0.35)) * 0.30;
	float facing = dot(wn, s);
	if (facing > 0.0 && dot(plain, s) > 0.0) {
		float seen = sun_seen(here, s);
		light += sunshine * facing * seen;
		gloss += sunshine * seen * glint(wn, wv, s, max(rough, 0.3)) * 0.5;
	}
	if (orb.w > 0.01) {
		vec3 q = to_room * (orb.xyz - base) - here;
		float far = dot(q, q);
		vec3 to_orb = q / sqrt(far + 0.0001);
		vec3 glow = vec3(1.0, 0.80, 0.52) * orb.w * 0.55 / (far + 0.12) * smoothstep(50.0, 9.0, far);
		light += glow * max(dot(wn, to_orb), 0.0);
		gloss += glow * glint(wn, wv, to_orb, rough) * 0.4;
	}
	if (which == 2 && my_lamp.w > 0.01) {
		vec3 q = to_room * (my_lamp.xyz - base) - here;
		float far = dot(q, q);
		vec3 to_lamp = q / sqrt(far + 0.0001);
		// 받친 상의 가장자리 너머로만 아래쪽이 밝다
		float edge = length(q.xz) * 0.37 / max(q.y, 0.37);
		float open = q.y < 0.40 ? 1.0 : smoothstep(my_lamp_rest * 0.75, my_lamp_rest * 1.35, edge);
		vec3 glow = vec3(1.0, 0.60, 0.27) * my_lamp.w / (far + 0.05);
		light += (glow * (max(dot(wn, to_lamp), 0.0) * 0.85 + 0.15) + vec3(1.0, 0.60, 0.30) * my_lamp.w * 0.10) * open;
		gloss += glow * open * glint(wn, wv, to_lamp, max(rough, 0.2)) * 0.4;
	}
	vec3 base_color = a * d.a * (1.0 - metal);
	vec3 r = reflect(-wv, wn);
	vec3 around = still * 0.9 + fire * (0.5 + 1.3 * pow(clamp(dot(r, to_fire), 0.0, 1.0), 6.0)) + still * 1.8 * pow(clamp(dot(r, to_day), 0.0, 1.0), 8.0);
	ALBEDO = base_color * light + gloss * mix(vec3(1.0), a * 9.0, metal) * shine * d.a + a * around * metal * 1.6;
#ifdef LOOSE
	ALBEDO = mix(ALBEDO * (1.0 + 0.45 * max(mark, 0.0)) + vec3(0.050, 0.032, 0.012) * max(mark, 0.0), dot(ALBEDO, vec3(0.4)) * vec3(1.9, 0.38, 0.28) + vec3(0.06, 0.0, 0.0), max(-mark, 0.0) * 0.75);
#endif
}
