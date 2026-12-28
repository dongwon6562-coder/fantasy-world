shader_type spatial;
render_mode ambient_light_disabled;
// 산의 땅. 풀, 돌부스러기, 길은 위에서 입히고 절벽은 옆에서 입힌다. 무엇이 덮였는지는 그림(cover)에 있다.
#include "mountain.gdshaderinc"

uniform sampler2D cover_tex : filter_linear_mipmap, repeat_disable;      // 풀, 돌부스러기, 눈
uniform sampler2D cliff_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cliff_detail : filter_linear_mipmap, repeat_enable;
uniform sampler2D scree_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D scree_detail : filter_linear_mipmap, repeat_enable;
uniform sampler2D gravel_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D gravel_detail : filter_linear_mipmap, repeat_enable;
uniform sampler2D turf_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D turf_detail : filter_linear_mipmap, repeat_enable;

varying vec3 at;
varying flat float time;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	time = sun_time();
}

void fragment() {
	vec2 uv = area_uv(at.xz);
	vec4 form = texture(relief_tex, uv);
	vec3 cover = texture(cover_tex, uv).rgb;
	vec3 wn = vec3(form.x * 2.0 - 1.0, 0.0, form.y * 2.0 - 1.0);
	wn.y = sqrt(max(0.02, 1.0 - dot(wn.xz, wn.xz)));
	float away = length(VERTEX);
	float fade = smoothstep(18.0, 90.0, away);
	float broad = value_noise(at.xz * 0.11);
	float fine = value_noise(at.xz * 1.1 + at.y * 0.7);
	float mid = value_noise(at.xz * 0.37 - at.y * 0.21);

	// 맨바위: 가파른 쪽에서 옆으로 입힌 그림을 두 크기로 겹친다
	float bare = 1.0 - smoothstep(0.30, 0.62, max(cover.r, max(cover.g, form.a)) + (fine - 0.5) * 0.30);
	vec3 a = vec3(0.0);
	vec3 bump = vec3(0.0);
	float rough = 0.0;
	float hole = 0.0;
	if (bare > 0.003) {
		vec3 w = pow(abs(wn), vec3(5.0));
		w /= w.x + w.y + w.z;
		vec2 q = w.x > w.z ? vec2(at.z * sign(wn.x), -at.y) : vec2(-at.x * sign(wn.z), -at.y);
		vec3 along = w.x > w.z ? vec3(0.0, 0.0, sign(wn.x)) : vec3(-sign(wn.z), 0.0, 0.0);
		vec3 updir = vec3(0.0, 1.0, 0.0);
		if (w.y > max(w.x, w.z)) {
			q = at.xz;
			along = vec3(1.0, 0.0, 0.0);
			updir = vec3(0.0, 0.0, -1.0);
		}
		vec3 c = texture(cliff_tex, q * 0.34).rgb;
		vec4 d = texture(cliff_detail, q * 0.34);
		vec3 c2 = texture(cliff_tex, q * 0.043 + 0.37).rgb;
		vec4 d2 = texture(cliff_detail, q * 0.043 + 0.37);
		c = mix(c, c2, mix(0.40, 0.80, fade));
		vec2 dn = (d.xy * 2.0 - 1.0) * mix(1.0, 0.35, fade) + (d2.xy * 2.0 - 1.0) * 0.9;
		bump += (along * dn.x + updir * dn.y) * bare;
		// 켜마다 빛깔이 조금씩 다르고, 물이 흐른 자리는 검고, 볕 바른 데는 지의류가 낀다
		float layer = value_noise(vec2(at.y * 0.55 + at.x * 0.09 - at.z * 0.055, broad * 2.0));
		c *= mix(vec3(0.74, 0.73, 0.74), vec3(1.16, 1.10, 1.0), layer);
		c *= mix(0.62, 1.0, smoothstep(0.25, 0.55, value_noise(vec2((q.x) * 0.55, at.y * 0.05)) + 0.15));
		float lichen = smoothstep(0.62, 0.80, fine * 0.5 + mid * 0.5) * smoothstep(-0.1, 0.5, wn.y);
		c = mix(c, vec3(0.30, 0.29, 0.17) * (0.5 + c.g), lichen * 0.45);
		c = pow(c, vec3(1.42)) * 0.98;
		a += c * bare;
		rough += mix(0.70, 1.0, d.b) * bare;
		hole += d.a * d2.a * bare;
	}
	float rest = 1.0 - bare;
	if (rest > 0.003) {
		float path = smoothstep(0.30, 0.72, form.a + (fine - 0.5) * 0.5);
		float stony = smoothstep(0.32, 0.68, cover.g * (1.0 - 0.55 * cover.r) + (fine - 0.5) * 0.45 + (mid - 0.5) * 0.3);
		float rubble = stony * (1.0 - path);
		float turf = (1.0 - stony) * (1.0 - path);
		if (turf > 0.003) {
			vec3 t = texture(turf_tex, at.xz * 0.42).rgb;
			vec4 d = texture(turf_detail, at.xz * 0.42);
			float g = dot(t, vec3(0.33));
			float high = smoothstep(8.0, 95.0, at.y + (broad - 0.5) * 40.0);
			vec3 low = mix(vec3(0.085, 0.105, 0.032), vec3(0.150, 0.140, 0.052), broad);
			vec3 up = mix(vec3(0.125, 0.115, 0.045), vec3(0.200, 0.158, 0.075), mid);
			vec3 c = mix(low, up, high) * (0.30 + 2.7 * g) * (0.72 + 0.56 * mid);
			c = mix(c, vec3(0.13, 0.055, 0.060) * (0.5 + 1.6 * g), smoothstep(0.62, 0.78, mid * 0.55 + broad * 0.45) * high * 0.55);      // 마른 헤더
			a += c * turf * rest;
			vec2 dn = d.xy * 2.0 - 1.0;
			bump += vec3(dn.x, 0.0, -dn.y) * turf * rest * mix(0.9, 0.3, fade);
			rough += turf * rest;
			hole += d.a * turf * rest;
		}
		if (rubble > 0.003) {
			vec3 c = texture(scree_tex, at.xz * 0.36).rgb;
			vec4 d = texture(scree_detail, at.xz * 0.36);
			float silt = smoothstep(0.40, 0.62, value_noise(at.xz * 0.23 + 7.0) * 0.65 + fine * 0.35);      // 잔돌이 덮은 자리
			c = mix(c * 0.86, texture(gravel_tex, at.xz * 0.31).rgb * vec3(0.80, 0.78, 0.76), silt);
			d = mix(d, texture(gravel_detail, at.xz * 0.31), silt);
			c *= mix(vec3(0.80, 0.80, 0.82), vec3(1.12, 1.07, 0.98), broad);
			a += c * rubble * rest;
			vec2 dn = d.xy * 2.0 - 1.0;
			bump += vec3(dn.x, 0.0, -dn.y) * rubble * rest * 1.1;
			rough += mix(0.7, 1.0, d.b) * rubble * rest;
			hole += d.a * rubble * rest;
		}
		if (path > 0.003) {
			vec3 c = texture(gravel_tex, at.xz * 0.48).rgb * vec3(0.95, 0.88, 0.78);
			vec4 d = texture(gravel_detail, at.xz * 0.48);
			a += c * (0.72 + 0.5 * mid) * path * rest;
			vec2 dn = d.xy * 2.0 - 1.0;
			bump += vec3(dn.x, 0.0, -dn.y) * path * rest;
			rough += mix(0.7, 1.0, d.b) * path * rest;
			hole += d.a * path * rest;
		}
	}
	a = mix(a, dot(a, vec3(0.33)) * vec3(1.30, 1.06, 0.66), season.w * 0.6 * rest);
	float white = smoothstep(0.35, 0.65, max(cover.b, snow * 1.15 * smoothstep(0.50, 0.80, wn.y)) * (1.0 - smoothstep(0.02, 0.4, form.a) * (1.0 - 0.52 * snow)) + (fine - 0.5) * 0.5 + (hole - 0.7) * 0.3);
	a = mix(a, mix(vec3(0.31, 0.33, 0.365), SNOW * snow_relief(at.xz).y, snow), white);
	bump *= 1.0 - 0.7 * white;
	rough = mix(rough, 0.75, white);
	a *= mix(1.0, 0.62, wet * (1.0 - white));
	rough = mix(rough, 0.35, wet * 0.6 * (1.0 - white));

	vec3 n = normalize(wn + bump);
	NORMAL = (VIEW_MATRIX * vec4(n, 0.0)).xyz;
	float sky = form.b;
	float ao = mix(0.35, 1.0, hole);
	float sun = in_sun(uv, time);
	ALBEDO = a * (1.0 - SNOW_CALM * white * snow) * sun * mix(0.7, 1.0, ao);
	ROUGHNESS = rough;
	SPECULAR = 0.15 * sun;
	vec3 light = sky_color(normalize(n + vec3(0.0, 0.6, 0.0)));
	light = mix(sky_color(vec3(0.0, -1.0, 0.0)), light, clamp(n.y * 0.4 + 0.6, 0.0, 1.0));
	// 볕 든 비탈에서 튕겨 오는 빛이 그늘을 조금 데운다
	vec3 bounce = vec3(0.30, 0.26, 0.20) * dusk(vec3(0.5)) * (1.0 - sky) * 0.8;
	EMISSION = a * (light * sky * sky * mix(1.0, 1.25, night) + bounce) * ao;
	if (wet > 0.05) {
		vec3 wv = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
		EMISSION += sky_reflection(wv, n, rough, wet * sky);
	}
}
