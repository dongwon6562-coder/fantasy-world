shader_type spatial;
render_mode ambient_light_disabled, cull_disabled;
// 국물의 겉면. 저으면 돌고, 끓으면 방울이 맺혔다 터진다. 모형은 반지름 1인 동그라미다.
#include "res://alley/shaders/common.gdshaderinc"

uniform vec3 color : source_color = vec3(0.5, 0.45, 0.35);
uniform float thick = 0.0;        // 0 맹물, 1 걸쭉한 죽
uniform float boil = 0.0;
uniform float turn = 0.0;         // 지금까지 돈 각도
uniform float swirl = 0.0;        // 지금 도는 빠르기
uniform float herbs = 0.0;        // 떠 있는 풀잎
uniform float fat = 0.3;          // 떠 있는 기름방울
uniform float scorch = 0.0;
uniform float size = 0.14;        // 실제 반지름(미터)
uniform float ambient = 1.0;

varying vec2 at;

void vertex() {
	at = VERTEX.xz;
	float r = length(at);
	VERTEX.y += (r * r - 0.5) * swirl * 0.10 / max(size * 7.0, 0.2);     // 저으면 가운데가 우묵해진다
}

// 칸마다 하나씩 부풀었다 터지는 방울. x 테두리의 높이, y 안쪽
vec2 bubbles(vec2 p, float cells, float rate, float amount) {
	vec2 found = vec2(0.0);
	vec2 q = p * cells;
	for (int i = 0; i < 4; i++) {
		vec2 cell = floor(q - 0.5) + vec2(float(i & 1), float(i >> 1));
		float seed = hash12(cell + cells);
		float t = TIME * rate * (0.6 + seed) + seed * 17.0;
		float life = fract(t);
		float pick = hash12(cell + floor(t) * 7.3 + 3.0);
		if (pick > amount) {
			continue;
		}
		vec2 middle = cell + 0.5 + (vec2(hash12(cell + floor(t)), hash12(cell - floor(t))) - 0.5) * 0.7;
		float big = (0.16 + 0.26 * pick / max(amount, 0.01)) * smoothstep(0.0, 0.5, life) * (1.0 - smoothstep(0.90, 1.0, life));
		float d = length(q - middle);
		found.x = max(found.x, (1.0 - smoothstep(0.0, 0.055, abs(d - big))) * step(0.03, big));
		found.y = max(found.y, smoothstep(big, big * 0.6, d) * step(0.03, big));
	}
	return found;
}

void fragment() {
	float r = length(at);
	float spin = turn * (1.25 - 0.55 * r);
	vec2 p = mat2(vec2(cos(spin), sin(spin)), vec2(-sin(spin), cos(spin))) * at;
	vec2 m = p * size;                                      // 미터
	vec2 drift = vec2(TIME * 0.013, -TIME * 0.009) * boil;
	float clouds = value_noise(m * 38.0 + drift * 30.0) * 0.6 + value_noise(m * 95.0 - drift * 50.0) * 0.4;
	vec3 c = color * mix(0.80, 1.22, clouds);
	// 맑은 국물은 가장자리로 갈수록 솥 바닥이 비친다
	c = mix(c * mix(0.42, 1.0, smoothstep(0.0, 0.55, thick)), c, smoothstep(1.0, 0.75, r) * 0.6 + thick * 0.4);
	vec2 slow = m + vec2(value_noise(m * 60.0) - 0.5, value_noise(m * 60.0 + 9.0) - 0.5) * 0.010;
	float drop = 0.0;
	for (int k = 0; k < 2; k++) {                           // 기름방울
		float cells = k == 0 ? 52.0 : 110.0;
		vec2 q = slow * cells;
		vec2 cell = floor(q);
		float s = hash12(cell + float(k) * 31.0);
		vec2 o = vec2(hash12(cell + 1.7), hash12(cell + 5.1)) * 0.5 + 0.25;
		float d = length(q - cell - o);
		float big = 0.10 + 0.20 * s;
		if (s < fat) {
			drop = max(drop, smoothstep(big, big * 0.8, d));
			c *= 1.0 - 0.25 * (1.0 - smoothstep(0.0, 0.05, abs(d - big)));
		}
	}
	c = mix(c, c * vec3(1.45, 1.15, 0.62), drop * 0.55);
	vec2 leaf = m * 210.0;
	vec2 cell = floor(leaf);
	float speck = step(hash12(cell + 11.0), herbs * 0.16) * smoothstep(0.55, 0.25, length((leaf - cell - 0.5) * vec2(1.0, 1.0 + hash12(cell))));
	c = mix(c, vec3(0.045, 0.075, 0.022), speck * 0.9);
	c = mix(c, vec3(0.035, 0.022, 0.014), scorch * 0.65 * smoothstep(0.35, 0.75, value_noise(m * 70.0) + scorch * 0.35));
	vec2 b = bubbles(m, 34.0, 1.3, boil * 0.55) + bubbles(m + 3.0, 78.0, 1.9, boil * 0.75) * 0.8;
	float rim = smoothstep(0.90, 1.0, r) * (0.35 + 0.65 * value_noise(p * 14.0)) * (0.35 + boil * 0.65);       // 가장자리의 거품
	c = mix(c, c * 1.15 + color * 0.35 + 0.06, clamp(b.x * 0.75 + rim * 0.7, 0.0, 1.0));
	float e = 0.0016;
	float wave = 26.0;
	vec2 w = m * wave + vec2(TIME * 0.7, TIME * 0.5) * (0.25 + boil);
	float h0 = value_noise(w);
	vec2 slope = vec2(value_noise(w + vec2(e * wave * 8.0, 0.0)) - h0, value_noise(w + vec2(0.0, e * wave * 8.0)) - h0) * (0.35 + boil * 1.5 + abs(swirl) * 0.5);
	slope += vec2(b.y - 0.5 * b.x) * 0.5 * (hash12(floor(m * 34.0)) - 0.5);
	vec3 n = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(normalize(vec3(-slope.x, 1.0, -slope.y)), 0.0)).xyz);
	NORMAL = n;
	c = calm_in_sun(c);
	ALBEDO = c;
	ROUGHNESS = mix(0.10, 0.32, thick) + drop * 0.02;
	SPECULAR = 0.5;
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(n, 0.0)).xyz);
	vec3 wv = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	EMISSION = c * sky_color(normalize(wn + vec3(0.0, 0.35, 0.0))) * vec3(0.52, 0.54, 0.50) * ambient;
	EMISSION += sky_reflection(wv, wn, 0.12, 1.0) * 0.8 * ambient;
}
