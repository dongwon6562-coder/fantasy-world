shader_type spatial;
render_mode ambient_light_disabled;
// 갈대등의 젖은 살갗. 정점 색: RGB 빛깔(가림 포함), A 젖은 정도. 잔 돌기는 빚은 자리의 좌표에서 셈해, 몸이 휘어도 미끄러지지 않는다.
#include "res://alley/shaders/common.gdshaderinc"

uniform sampler2D detail_tex : filter_linear_mipmap_anisotropic, repeat_enable;   // 법선 XY, 거칠기, 가림
instance uniform float scorch = 0.0;     // 방금 불에 덴 정도
instance uniform float line = -1.0;      // 이 아래는 물에 젖었다(모형 좌표의 높이)

uniform bool pinned = false;              // UV와 UV2.x에 빚은 자리가 들어 있다
instance uniform float puff = 0.0;       // 목주머니가 부푼 정도

varying vec3 at;
varying float high;
varying float swell;

void vertex() {
	at = pinned ? vec3(UV, UV2.x) : VERTEX;
	swell = 0.0;
	if (pinned) {
		float near = smoothstep(0.36, 0.0, distance(at * vec3(0.8, 1.0, 1.0), vec3(0.0, 0.26, 0.60))) * smoothstep(0.47, 0.36, at.y);
		VERTEX += (NORMAL * 0.20 + vec3(0.0, -0.05, 0.07)) * near * puff;
		swell = smoothstep(0.55, 0.35, distance(at, vec3(0.0, 0.32, 0.62))) * puff;
	}
	high = VERTEX.y;
}

// 좁쌀 같은 돌기의 높이
float grain(vec2 p) {
	vec2 i = floor(p);
	float best = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 c = i + vec2(float(x), float(y));
			vec2 h = fract(sin(vec2(dot(c, vec2(127.1, 311.7)), dot(c, vec2(269.5, 183.3)))) * 43758.5453);
			float d = length(p - c - h);
			best = max(best, (0.35 + 0.65 * h.x) * smoothstep(0.62, 0.0, d));
		}
	}
	return best;
}

void fragment() {
	vec3 a = COLOR.rgb;
	float wet = COLOR.a;
	vec3 n = normalize(NORMAL);
	// 살갗이 바라보는 쪽에 맞는 면에서 돌기를 셈한다. 몸이 움직여도 빚은 자리의 좌표라 미끄러지지 않는다
	vec3 w = abs(normalize(cross(dFdx(at), dFdy(at)) + vec3(1e-9)));
	vec3 ax = dFdx(at);
	vec3 ay = dFdy(at);
	bool flat_ = w.y > w.x && w.y > w.z;
	bool side_ = w.x > w.z;
	vec2 p = flat_ ? at.xz : side_ ? at.zy : at.xy;
	vec2 px = flat_ ? ax.xz : side_ ? ax.zy : ax.xy;       // 면이 바뀌는 자리에서 튀지 않게 고른 뒤에 미분하지 않는다
	vec2 py = flat_ ? ay.xz : side_ ? ay.zy : ay.xy;
	vec2 q = p * 62.0;
	float fine = 1.0 - smoothstep(6.0, 16.0, length(VERTEX));      // 멀리서는 셈하지 않는다
	float flesh = smoothstep(1.9, 2.6, COLOR.r / (COLOR.g + 0.0005));      // 입 안과 혀는 매끈하다
	fine *= 1.0 - flesh;
	// 살갗이 늘어난 자리에서는 돌기가 펴져 매끈해진다
	float taut = smoothstep(1.35, 2.2, max(length(dFdx(VERTEX)) / (length(ax) + 1e-6), length(dFdy(VERTEX)) / (length(ay) + 1e-6)) / 2.5);
	fine *= 1.0 - taut;
	float g = 0.0;
	vec2 slope = vec2(0.0);
	if (fine > 0.01) {
		g = grain(q);
		slope = vec2(grain(q + vec2(0.08, 0.0)) - g, grain(q + vec2(0.0, 0.08)) - g) / 0.08 * 0.0085 * fine;
	}
	wet *= (1.0 - 0.55 * taut) * (1.0 - 0.75 * swell);       // 팽팽해진 살갗은 덜 번들거린다
	vec4 e = textureGrad(detail_tex, p * 5.2, px * 5.2, py * 5.2);
	vec3 sx = dFdx(VERTEX);
	vec3 sy = dFdy(VERTEX);
	vec3 r1 = cross(sy, n);
	vec3 r2 = cross(n, sx);
	float det = dot(sx, r1);
	slope += (e.xy * 2.0 - 1.0) * -0.0022 * (1.0 - taut) * (1.0 - 0.7 * flesh);
	vec3 grad = sign(det) * (dot(slope, px * 62.0) * r1 + dot(slope, py * 62.0) * r2);
	n = normalize(abs(det) * n - grad);
	wet *= 1.0 - 0.25 * flesh;
	a *= mix(0.92, 0.72 + 0.62 * g, fine) * mix(0.8, 1.1, e.b);
	float soaked = smoothstep(0.04, -0.03, high - line);
	a *= 1.0 - 0.35 * soaked;
	wet = max(wet, soaked * 0.9);
	a = mix(a, vec3(0.012), scorch * 0.5);
	NORMAL = n;
	ALBEDO = a;
	ROUGHNESS = mix(0.82, 0.20, wet) + 0.10 * (1.0 - g) * fine;
	SPECULAR = mix(0.2, 0.55, wet);
	vec3 wn = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	vec3 wv = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
	vec3 bounce = dusk(vec3(0.20, 0.17, 0.10)) * clamp(0.5 - wn.y * 0.6, 0.0, 1.0);
	EMISSION = a * (sky_color(normalize(wn + vec3(0.0, 0.4, 0.0))) * 0.65 + bounce) + sky_reflection(wv, wn, ROUGHNESS, wet * 0.8);
}
