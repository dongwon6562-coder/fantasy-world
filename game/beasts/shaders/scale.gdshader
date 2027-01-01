shader_type spatial;
render_mode ambient_light_disabled;
// 비늘 덮인 짐승: 강악어, 강의 큰 뱀, 바위집게의 껍질. 등뼈의 점(p)과 옆쪽(r)을 받아 곧게 만든 몸을 휜다.
// 정점 색: RGB 색, A 젖은 정도. UV: 몸을 두른 길이와 몸을 따라 잰 길이(m). 모형은 art/beasts/river_beasts.py
#include "res://alley/shaders/common.gdshaderinc"

uniform float bent = 0.0;              // 1이면 등뼈를 따라 휜다
uniform vec3 spine[40];
uniform vec3 flank[40];
uniform int count = 2;
uniform float seg = 1.0;               // 등뼈 점 사이의 거리
uniform float front = 0.0;             // 첫 점이 놓인 z
uniform vec2 tile = vec2(9.0, 9.0);    // 1m에 든 비늘의 수
uniform float scales = 1.0;            // 비늘의 깊이. 0이면 매끈하다
uniform sampler2D stone_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform float stony = 0.0;             // 바위의 결을 입힌 정도(바위집게)
uniform float hurt = 0.0;
uniform float glow = 0.0;              // 눈
uniform vec3 shine = vec3(0.16, 0.30, 0.26);      // 비늘 모서리에 도는 빛깔

varying vec3 at;

void vertex() {
	at = VERTEX;
	if (bent > 0.5) {
		float t = (front - VERTEX.z) / seg;
		int i = int(clamp(floor(t), 0.0, float(count - 2)));
		float f = t - float(i), g = clamp(f, 0.0, 1.0);
		vec3 a = spine[max(i - 1, 0)], b = spine[i], c = spine[i + 1], d = spine[min(i + 2, count - 1)];
		if (i == 0) { a = 2.0 * b - c; }
		if (i == count - 2) { d = 2.0 * c - b; }
		vec3 here = 0.5 * (2.0 * b + (c - a) * g + (2.0 * a - 5.0 * b + 4.0 * c - d) * g * g + (3.0 * b - a - 3.0 * c + d) * g * g * g);
		vec3 run = 0.5 * ((c - a) + 2.0 * (2.0 * a - 5.0 * b + 4.0 * c - d) * g + 3.0 * (3.0 * b - a - 3.0 * c + d) * g * g);
		here += run * (f - g);
		vec3 z = -normalize(run);
		vec3 x = mix(flank[i], flank[i + 1], g);
		x = normalize(x - z * dot(x, z));
		vec3 y = cross(z, x);
		VERTEX = here + x * VERTEX.x + y * VERTEX.y;
		NORMAL = normalize(x * NORMAL.x + y * NORMAL.y + z * NORMAL.z);
	}
}

// 겹친 비늘. x 높이, y 어느 비늘인가
vec2 plate(vec2 q) {
	float row = floor(q.y);
	vec2 best = vec2(0.0);
	for (int k = 0; k < 2; k++) {
		float y = row + float(k);
		vec2 c = vec2(floor(q.x + 0.5 * mod(y, 2.0)) + 0.5 - 0.5 * mod(y, 2.0), y);
		vec2 d = (q - c) * vec2(1.0, 0.78);
		float l = length(d);
		float h = smoothstep(0.62, 0.50, l) * (0.55 + 0.45 * (q.y - y + 0.5) * 0.7 + 0.18 * (1.0 - smoothstep(0.0, 0.14, abs(d.x))));
		if (h > best.x) {
			best = vec2(h, hash12(c + 3.7));
		}
	}
	return best;
}

void fragment() {
	vec3 n = normalize(NORMAL);
	float fine = smoothstep(0.55, 0.12, max(fwidth(UV.x) * tile.x, fwidth(UV.y) * tile.y));          // 멀어지면 비늘이 뭉개지지 않게 지운다
	float deep = scales * fine * step(UV.x, 50.0);
	vec2 s = plate(UV * tile);
	if (bent > 0.5 && UV.x < 50.0) {       // 배는 가로로 넓은 비늘판이 겹친다
		float under = smoothstep(-0.18, -0.34, at.y);
		float step_ = fract(at.z * 3.4);
		s = mix(s, vec2(0.45 + 0.55 * step_ * smoothstep(1.0, 0.88, step_), 0.5), under);
	}
	float high = s.x * deep;
	// 높이의 기울기로 법선을 눕힌다
	vec3 dx = dFdx(VERTEX), dy = dFdy(VERTEX);
	vec3 rx = cross(dy, n), ry = cross(n, dx);
	float det = dot(dx, rx);
	vec3 bump = (dFdx(high) * rx + dFdy(high) * ry) * sign(det);
	n = normalize(n - clamp(bump / max(abs(det), 1e-9) * 0.35 / tile.x, vec3(-0.55), vec3(0.55)));
	NORMAL = n;
	vec3 c = COLOR.rgb * mix(1.0, (0.50 + 0.62 * s.x) * (0.82 + 0.36 * s.y), deep);
	c *= 0.88 + 0.24 * value_noise(at.xz * 7.0 + at.y * 5.0);
	if (stony > 0.0) {
		vec3 face = pow(abs(normalize(cross(dFdx(at), dFdy(at)) + 1e-9)), vec3(4.0));
		face /= face.x + face.y + face.z;
		vec3 t = texture(stone_tex, at.zy * 0.62).rgb * face.x + texture(stone_tex, at.xz * 0.62).rgb * face.y + texture(stone_tex, at.xy * 0.62).rgb * face.z;
		c *= mix(vec3(1.0), pow(t / 0.30, vec3(1.35)), stony);
	}
	float wetness = COLOR.a;
	ALBEDO = c + hurt * vec3(0.20, 0.02, 0.01);
	ROUGHNESS = mix(0.80, 0.24, wetness) + 0.10 * (1.0 - s.x) * deep;
	SPECULAR = mix(0.25, 0.55, wetness);
	vec3 wn = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	vec3 wv = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
	vec3 bounce = dusk(vec3(0.16, 0.19, 0.15)) * clamp(0.5 - wn.y * 0.6, 0.0, 1.0);
	float rim = pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 3.0);
	vec3 above = sky_color(normalize(wn + vec3(0.0, 0.4, 0.0)));
	EMISSION = c * (above * 0.6 + bounce) + sky_reflection(wv, wn, ROUGHNESS, wetness) + shine * above * rim * wetness * 0.35 + COLOR.rgb * glow;
}
