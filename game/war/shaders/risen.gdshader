shader_type spatial;
render_mode cull_disabled, ambient_light_disabled;
// 묻힌 병사와 그 무리의 몸, 갑옷, 무기. 재질이 여럿이지만 한 번에 그리려고 UV.x로 무엇인지 가른다(차례는 art/war/clay.py의 STUFF).
// 정점 색: R 가림, G 녹이나 물든 정도(깃발은 흔들리는 정도), B 닳은 정도. CUSTOM0.xyz 선 자세의 자리, w 위를 보는 정도
#include "res://alley/shaders/common.gdshaderinc"
global uniform vec4 orb;               // 빛 마법: 자리와 세기

uniform sampler2D mud_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D weave_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D rock_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 dye = vec3(0.030, 0.075, 0.190);    // 편의 빛깔
uniform vec3 fire = vec3(0.30, 0.62, 1.00);      // 눈 속의 불씨
uniform float awake = 0.0;             // 일어난 정도 0~1
uniform float hurt = 0.0;              // 맞은 순간
uniform float sunk = 0.0;              // 흙으로 되돌아가는 정도 0~1
uniform vec3 pelt = vec3(1.0);             // 털가죽의 빛깔을 곱한다
uniform vec3 hide = vec3(0.30, 0.225, 0.155);   // 살갗의 빛깔
instance uniform float lie = 0.0;      // 나뭇결이 z쪽으로 뻗은 것(통나무, 빗장)
uniform float wet = 0.0;               // 물에 젖어 번들거리는 정도(물에 빠져 죽은 이들)
uniform float oozing = 0.0;             // 갓 흘러내린 젖은 진흙(진흙 사람): 갈라지지 않고 아래로 흐른 결이 있다
uniform float stone_all = 0.0;         // 1이면 불씨와 빈 속 말고는 모두 돌이다(돌 기사)
uniform float black = 0.0;             // 검게 그을린 쇠(검은 기수)
uniform float clean = 0.0;             // 잘 닦은 쇠와 새 천(마상 시합의 기사)
uniform vec3 dye_b = vec3(0.62, 0.56, 0.44);    // clean일 때 둘째 빛깔(linen)
uniform float scale = 1.0;             // 몸집이 큰 것은 무늬도 키운다

varying vec3 at;
varying flat float stuff;
varying float up;

void vertex() {
	at = CUSTOM0.xyz / scale;
	up = CUSTOM0.w;
	stuff = floor(UV.x * 32.0);
	if (stone_all > 0.5 && stuff != 8.0 && stuff != 10.0) {
		stuff = 16.0;
	}
	if (stuff == 15.0) {               // 깃발
		float loose = COLOR.g * COLOR.g;
		VERTEX += loose * vec3(sin(TIME * 1.7 + at.y * 5.0) * 0.03, 0.0, sin(TIME * 2.3 + at.x * 8.0 + at.y * 6.0) * 0.07);
	} else if (stuff == 6.0 || stuff == 7.0) {
		VERTEX.xz += sin(TIME * vec2(1.9, 1.4) + at.yx * 17.0) * 0.004;
	}
}

float cloud(vec3 p) {
	return value_noise(p.xy + p.z * 0.83) * 0.6 + value_noise(p.zy * 1.7 + p.x * 1.3 + 11.0) * 0.4;
}

vec3 wrapped(sampler2D what, vec3 p, vec3 n) {
	vec3 w = pow(abs(n), vec3(5.0));
	w /= w.x + w.y + w.z;
	return texture(what, p.zy).rgb * w.x + texture(what, p.xz).rgb * w.y + texture(what, p.xy).rgb * w.z;
}

void fragment() {
	vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
	vec3 flat_n = n;
	vec3 rest = normalize(cross(dFdx(at), dFdy(at)) + 1e-9);     // 선 자세에서 본 면의 방향. 무늬를 세 쪽에서 비춘다
	float ao = COLOR.r;
	float big = cloud(at * 9.0);
	float mid = cloud(at * 43.0);
	float fine = cloud(at * 190.0);
	bool metal = stuff == 3.0 || stuff == 11.0 || stuff == 14.0;
	bool cloth = stuff == 1.0 || stuff == 2.0 || stuff == 15.0;
	vec3 c;
	float bump;                        // 겉의 높낮이
	float rough = 0.94;
	float shine = 0.0;
	float caked = smoothstep(0.50, 0.78, big * 0.62 + mid * 0.24 + (1.0 - ao) * 0.55 + max(up, 0.0) * 0.16 - at.y * 0.10 + COLOR.g * 0.10);   // 흙이 말라붙은 데
	vec3 mud = wrapped(mud_tex, at * 2.6, rest);
	float clay = dot(mud, vec3(0.33));
	float crack = smoothstep(0.045, 0.012, abs(value_noise(at.xy * 21.0 + at.z * 13.0 + mid * 1.6) - 0.5)) + smoothstep(0.040, 0.010, abs(value_noise(at.zy * 27.0 - at.x * 17.0 + mid) - 0.5));
	crack = clamp(crack, 0.0, 1.0);
	vec3 soil = mix(vec3(0.070, 0.044, 0.026), vec3(0.150, 0.104, 0.066), smoothstep(0.25, 0.70, big * 0.6 + clay * 0.9)) * (0.55 + 1.1 * clay);
	if (stuff == 0.0) {
		c = mix(soil, vec3(0.018, 0.011, 0.007), crack * 0.85);
		c = mix(c, vec3(0.034, 0.055, 0.014) * (0.5 + 1.4 * fine), smoothstep(0.60, 0.80, big * 0.7 + max(up, 0.0) * 0.32 + mid * 0.14));     // 이끼
		bump = clay * 1.6 + mid * 0.7 + fine * 0.35 - crack * 1.2;
		if (oozing > 0.0) {
			float run = value_noise(vec2(at.x * 31.0 + at.z * 23.0 + big * 4.0, at.y * 5.0 + mid * 1.5)) * 0.6 + value_noise(vec2(at.x * 67.0 - at.z * 59.0, at.y * 7.0 + 3.0)) * 0.4;
			float thick = smoothstep(0.35, 0.62, run * 0.7 + big * 0.35);
			c = mix(vec3(0.020, 0.0145, 0.0095), vec3(0.066, 0.049, 0.032), thick) * (0.65 + 0.7 * clay);
			bump = run * 1.1 + mid * 0.9 + clay * 1.1;
			rough = 0.86;
			crack = 0.0;
		}
		caked = 0.0;
	} else if (cloth) {
		vec3 w = wrapped(weave_tex, at * 5.5, rest);
		float thread = dot(w, vec3(0.33));
		vec3 base = stuff == 2.0 ? vec3(0.215, 0.175, 0.118) : dye * 1.25;
		base = mix(base, vec3(dot(base, vec3(0.33))) * vec3(1.25, 1.12, 0.92), 0.22 + 0.40 * big);       // 바랜 데
		c = base * (0.35 + 1.25 * thread) * (0.75 + 0.5 * mid);
		if (clean > 0.5) {
			c = (stuff == 2.0 ? dye_b : dye) * (0.62 + 0.95 * thread) * (0.92 + 0.16 * mid);
		} else c = mix(c, c * vec3(0.36, 0.27, 0.20), smoothstep(0.50, 0.75, value_noise(at.xy * 7.0 + at.z * 5.0 + 3.0) * 0.8 + mid * 0.25));     // 오래된 얼룩
		bump = thread * 1.1 + mid * 0.3;
		caked *= 0.85;
	} else if (metal) {
		float grain = dot(wrapped(rock_tex, at * 3.4, rest), vec3(0.33));
		float link = 0.0;
		vec3 bare = stuff == 14.0 ? vec3(0.36, 0.22, 0.075) : vec3(0.135, 0.132, 0.130);
		bare = mix(bare, stuff == 14.0 ? vec3(0.62, 0.40, 0.13) : vec3(0.205, 0.210, 0.220), clean);
		if (stuff == 11.0) {           // 사슬
			vec2 g = vec2(atan(at.x, at.z - 0.02) * 0.17, at.y) * 150.0;
			g.x += 0.5 * mod(floor(g.y), 2.0);
			vec2 q = fract(g) - 0.5;
			link = smoothstep(0.17, 0.05, abs(length(q) - 0.33)) * smoothstep(0.9, 0.3, fwidth(g.y));
			bare = mix(bare * 0.30, bare * 0.95, mix(0.45, link, smoothstep(0.9, 0.3, fwidth(g.y))));
		}
		float streak = value_noise(vec2(at.x * 34.0 + at.z * 27.0, at.y * 5.0));
		float rust = smoothstep(0.42, 0.74, COLOR.g * 0.62 + big * 0.45 + mid * 0.20 + (1.0 - ao) * 0.35 + streak * 0.18 - COLOR.b * 0.50 - black * 0.30) * (1.0 - 0.94 * clean);
		vec3 brown = mix(vec3(0.070, 0.030, 0.014), vec3(0.185, 0.078, 0.028), smoothstep(0.3, 0.8, mid * 0.6 + fine * 0.5)) * (0.55 + grain);
		brown = stuff == 14.0 ? vec3(0.060, 0.105, 0.085) * (0.5 + grain) : brown;
		float scratch = smoothstep(0.74, 0.82, value_noise(vec2(at.y * 37.0 + at.x * 170.0, at.x * 260.0 - at.y * 210.0 + at.z * 240.0))) * COLOR.b * (1.0 - 0.85 * clean);
		c = mix(bare * (0.60 + 0.5 * grain + 0.35 * COLOR.b) + scratch * 0.12, brown, rust);
		c *= mix(1.0, stuff == 14.0 ? 0.55 : 0.24, black);
		caked *= 1.0 - max(black, clean);
		bump = mix(0.12 * fine, grain * 1.1 + fine * 0.6, rust) + link * 1.2;
		shine = (1.0 - rust) * (1.0 - caked);
		rough = mix(0.94, mix(0.40, 0.27, clean) + 0.18 * fine, shine);
	} else if (stuff == 16.0) {        // 성벽에서 떨어진 돌
		float grain = dot(wrapped(rock_tex, at * 1.6, rest), vec3(0.33));
		c = mix(vec3(0.150, 0.140, 0.122), vec3(0.265, 0.245, 0.210), smoothstep(0.2, 0.7, grain + big * 0.3)) * (0.55 + grain);
		c = mix(c, vec3(0.040, 0.062, 0.018) * (0.5 + 1.4 * fine), smoothstep(0.62, 0.84, big * 0.7 + max(up, 0.0) * 0.36 + mid * 0.12));
		bump = grain * 2.2 + fine * 0.5;
		caked *= 0.5;
	} else if (stuff == 17.0) {        // 살갗: 두껍고 얽은 가죽, 핏줄과 때
		float pore = value_noise(at.xy * 260.0 + at.z * 210.0);
		float fold = dot(wrapped(mud_tex, at * vec3(3.0, 5.5, 3.0), rest), vec3(0.33));
		c = hide * (0.50 + 0.30 * mid + 0.45 * fold) * (0.86 + 0.28 * pore);
		c = mix(c, c * vec3(1.25, 0.66, 0.58), smoothstep(0.48, 0.75, value_noise(at.xy * 5.0 + at.z * 4.0 + 7.0)) * 0.55);       // 붉게 튼 데
		c = mix(c, c * vec3(0.52, 0.60, 0.56), smoothstep(0.50, 0.70, value_noise(at.zy * 6.0 + at.x * 3.0)) * 0.55);
		float vein = smoothstep(0.030, 0.008, abs(value_noise(at.xy * 8.0 + at.z * 6.0 + mid * 0.5) - 0.5)) * smoothstep(0.45, 0.65, big);
		c = mix(c, c * vec3(0.62, 0.66, 0.78), vein * 0.6);
		bump = fold * 0.9 + pore * 0.16 + mid * 0.35 + vein * 0.4;
		caked = smoothstep(0.55, 0.9, caked) * 0.7;
		rough = 0.80;
	} else if (stuff == 18.0) {        // 눈알
		c = vec3(0.30, 0.21, 0.05);
		bump = 0.0;
		caked = 0.0;
		rough = 0.25;
	} else if (stuff == 19.0) {        // 털가죽
		float hair = value_noise(vec2(at.x * 130.0 + at.z * 110.0, at.y * 9.0)) * 0.6 + value_noise(vec2(at.x * 290.0 - at.z * 240.0, at.y * 17.0)) * 0.4;
		c = mix(vec3(0.030, 0.021, 0.014), vec3(0.150, 0.108, 0.068), smoothstep(0.2, 0.8, hair)) * (0.7 + 0.6 * mid) * pelt;
		bump = hair * 2.0;
		caked *= 0.5;
	} else if (stuff == 20.0) {        // 호박
		float pit = smoothstep(0.55, 0.75, value_noise(at.xy * 60.0 + at.z * 47.0));
		c = mix(vec3(0.46, 0.135, 0.012), vec3(0.58, 0.23, 0.030), mid) * (0.55 + 0.5 * COLOR.b + 0.25 * fine);
		c = mix(c, vec3(0.10, 0.045, 0.016), smoothstep(0.55, 0.85, big * 0.75 + COLOR.g * 0.5 + (1.0 - ao) * 0.35) * 0.75);
		c *= 1.0 - 0.25 * pit;
		bump = mid * 0.5 + fine * 0.2 - pit * 0.3;
		caked *= 0.3;
		rough = 0.72;
	} else if (stuff == 21.0) {        // 짚
		float stalk = value_noise(vec2(at.x * 330.0 + at.z * 290.0, at.y * 14.0));
		c = mix(vec3(0.150, 0.098, 0.036), vec3(0.47, 0.345, 0.135), stalk * 0.7 + UV.y * 0.3) * (0.7 + 0.5 * mid);
		bump = stalk;
		caked *= 0.3;
	} else if (stuff == 6.0) {
		c = mix(vec3(0.050, 0.085, 0.018), vec3(0.135, 0.150, 0.045), UV.y);
		bump = 0.0;
		caked = 0.0;
	} else if (stuff == 7.0) {
		c = vec3(0.46, 0.022, 0.014) * (0.75 + 0.5 * mid);
		bump = 0.0;
		caked = 0.0;
	} else if (stuff == 10.0) {
		c = vec3(0.002);
		bump = 0.0;
		caked = 0.0;
	} else if (stuff == 13.0) {        // 나무: 결을 따라 갈라지고 볕에 바랬다
		vec3 q = lie > 0.5 ? at.xzy : at;
		float line = value_noise(vec2(q.x * 95.0 + q.z * 80.0, q.y * 4.0)) * 0.55 + value_noise(vec2(q.x * 240.0 - q.z * 210.0, q.y * 9.0)) * 0.45;
		float split = smoothstep(0.40, 0.30, value_noise(vec2(q.x * 42.0 + q.z * 37.0, q.y * 1.9 + 5.0)));
		c = mix(vec3(0.062, 0.040, 0.024), vec3(0.185, 0.138, 0.094), smoothstep(0.2, 0.8, line)) * (0.70 + 0.55 * big);
		c = mix(c, vec3(dot(c, vec3(0.36))), 0.35 * smoothstep(0.4, 0.7, mid));
		c *= mix(1.0, 0.28, split) * (1.0 + 0.7 * COLOR.b);
		bump = line * 0.9 - split * 1.4 + fine * 0.15;
		caked *= 0.45;
	} else {
		float grain = dot(wrapped(rock_tex, at * vec3(9.0, 2.0, 9.0), rest), vec3(0.33));
		vec3 base = stuff == 4.0 ? vec3(0.072, 0.042, 0.024) : stuff == 5.0 ? vec3(0.105, 0.070, 0.042) : stuff == 9.0 ? vec3(0.42, 0.35, 0.23) : stuff == 12.0 ? vec3(0.115, 0.078, 0.048) : vec3(0.150, 0.098, 0.058);
		c = base * (0.45 + 1.15 * grain) * (0.75 + 0.5 * mid) * (1.0 + 0.8 * COLOR.b);
		bump = grain * 1.3 + fine * 0.4;
	}
	caked *= 1.0 - 0.92 * clean;
	c = mix(c, soil * 1.05, caked * 0.92);
	bump = mix(bump, clay * 1.7 + fine * 0.5, caked * 0.8);
	bump *= 1.0 - (metal ? 0.82 : 0.45) * clean;
	// 높낮이로 면을 흔든다. 접선이 없어도 된다
	vec3 px = dFdx(VERTEX);
	vec3 py = dFdy(VERTEX);
	vec3 r1 = cross(py, n);
	vec3 r2 = cross(n, px);
	float det = dot(px, r1);
	float near = clamp(1.6 - length(VERTEX) * 0.10, 0.0, 1.0);
	vec3 slope = sign(det) * (dFdx(bump) * r1 + dFdy(bump) * r2) * 0.0065 * scale * near;
	n = normalize(abs(det) * n - slope + n * 1e-12);
	NORMAL = n;
	if (sunk > 0.0) {                  // 흙이 되어 부서진다
		float gone = big * 0.5 + mid * 0.35 + fine * 0.15;
		if (gone < sunk * 1.05 - 0.02) discard;
		c = mix(c, soil * 0.6, smoothstep(0.12, 0.0, gone - sunk * 1.05) + smoothstep(0.0, 0.35, sunk) * 0.6);
	}
	float slick = wet * (stuff == 8.0 || stuff == 10.0 ? 0.0 : mix(0.45, 1.0, smoothstep(0.35, 0.65, big * 0.6 + mid * 0.4)));
	c *= 1.0 - 0.38 * wet * float(stuff != 17.0);
	ALBEDO = c * mix(0.40, 1.0, ao);
	ROUGHNESS = rough;
	SPECULAR = shine;
	METALLIC = 0.0;
	LIGHT_VERTEX += flat_n * 0.010;
	float o = pow(max(ao, 0.08), 1.3);
	vec3 wn = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	vec3 r = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, n), 0.0)).xyz;
	vec3 soft = sky_color(normalize(wn + vec3(0.0, 0.35, 0.0)));
	vec3 mirror = mix(sky_color(normalize(r + vec3(0.0, 0.10, 0.0))) * mix(0.28, 1.0, smoothstep(-0.05, 0.7, r.y)), soft * 0.6, rough);
	vec3 bounce = dusk(vec3(0.24, 0.20, 0.13)) * clamp(0.5 - wn.y * 0.6, 0.0, 1.0);
	vec3 here = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 to = orb.xyz - here;
	vec3 glow = cave * vec3(1.0, 0.90, 0.74) * orb.w * 0.16 / (1.6 + dot(to, to) * 0.16) * (0.75 + 0.25 * wn.y);
	EMISSION = (c * (soft * 0.52 + bounce) * (1.0 - shine * 0.6) + c * mirror * shine * 1.5 + c * glow) * o;
	if (wet > 0.0) {                   // 젖은 살과 천에 하늘과 불빛이 비친다
		float edge = 0.04 + 0.60 * pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 4.0);
		EMISSION += sky_color(normalize(r + vec3(0.0, 0.15, 0.0))) * smoothstep(-0.25, 0.5, r.y) * edge * slick * o * vec3(0.52, 0.50, 0.42);
	}
	// 밤에는 갈라진 틈으로 불씨의 빛이 새어 나온다
	float seam = stuff == 0.0 ? crack * smoothstep(0.52, 0.75, big) : 0.0;
	float beat = 0.75 + 0.25 * sin(TIME * 2.2 + big * 6.0);
	EMISSION += fire * seam * awake * mix(0.10, 0.80, night) * beat * (1.0 + 5.0 * hurt) * (1.0 - daylight * 0.7);
	float rim = pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 3.0);        // 달빛이 가장자리에 걸린다. 어두운 밤에도 몸의 모양이 읽힌다
	EMISSION += (c + 0.02) * vec3(0.30, 0.38, 0.55) * rim * night * (1.0 - cave) * 0.95 * smoothstep(-0.3, 0.6, wn.y);
	if (stuff == 8.0) {
		float face = pow(clamp(dot(flat_n, VIEW), 0.0, 1.0), 1.5);
		ALBEDO = vec3(0.02);
		EMISSION = mix(fire, vec3(1.0, 0.55, 0.20) * (black > 0.5 ? 1.0 : 0.0) + vec3(1.0) * (black > 0.5 ? 0.0 : 1.0), face * (black > 0.5 ? 0.12 : 0.45)) * awake * beat * (black > 0.5 ? 1.5 : 3.2) * (1.0 + 2.0 * hurt);
		if (wet > 0.0) {               // 흐려진 눈동자. 밤에만 희미하게 빛난다
			ALBEDO = vec3(0.17, 0.19, 0.16);
			EMISSION = (ALBEDO * soft * 0.6 + fire * (0.15 + 3.0 * night) * (0.5 + face)) * (1.0 + 2.0 * hurt);
		}
	}
}

void light() {
	vec3 lit = LIGHT_COLOR * ATTENUATION;
	lit /= 1.0 + max(lit.r, max(lit.g, lit.b)) / 9.0;
	float d = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	float shiny = step(ROUGHNESS, 0.75);
	DIFFUSE_LIGHT += d * lit / PI * mix(1.0, 0.45, shiny);
	vec3 h = normalize(LIGHT + VIEW);
	float nh = clamp(dot(NORMAL, h), 0.0, 1.0);
	float a = ROUGHNESS * ROUGHNESS;
	float q = nh * nh * (a * a - 1.0) + 1.0;
	if (wet > 0.0) {
		float s2 = nh * nh * (0.012 - 1.0) + 1.0;
		SPECULAR_LIGHT += vec3(0.035) * wet * 0.012 / (PI * s2 * s2) * d * lit * 0.28;
	}
	SPECULAR_LIGHT += mix(vec3(0.010), ALBEDO * 0.8 + 0.02, shiny) * a * a / (PI * q * q) * d * lit;
}
