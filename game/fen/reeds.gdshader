shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
// 안개 갈대밭의 갈대. 벌판의 풀처럼 같은 포기 묶음을 칸마다 놓고, 자리와 키는 갈대의 그림(reeds.png)과 땅의 높이에서 읽는다.
// 정점 색: R 높이(0 밑동, 1 끝), G 잎마다 다른 값, B 줄기 끝의 것(0.5 이삭, 1 부들)
#define COUNTRY
#include "res://wilds/shaders/wilds.gdshaderinc"

uniform sampler2D reed_tex : filter_linear, repeat_disable;
uniform vec4 reed_box = vec4(-2982.0, 1598.0, 1684.0, 1824.0);
uniform float reach = 60.0;
uniform float from = 0.0;
uniform float last = 1.0;
uniform vec3 walker = vec3(0.0, -999.0, 0.0);
uniform vec4 flat_[4];               // 큰 짐승이 눕힌 자리: x, z, 반지름, 눕힌 정도

varying float tall;
varying float tone;
varying float tip;
varying float open;
varying float gleam;
varying vec2 spot;

void vertex() {
	vec3 root = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float seed = hash12(root.xz * 5.17);
	root.xz += (vec2(hash12(root.xz + 3.7), hash12(root.zx + 9.1)) - 0.5) * mix(0.5, 2.6, smoothstep(20.0, 90.0, from));
	vec2 uv = (root.xz - reed_box.xy) / reed_box.zw;
	float much = texture(reed_tex, uv).r * step(0.0, min(uv.x, uv.y)) * step(max(uv.x, uv.y), 1.0);
	float clumps = value_noise(root.xz * 0.11 + 40.0) * 0.6 + value_noise(root.xz * 0.37) * 0.4;
	float grows = smoothstep(0.30, 0.62, much * mix(0.72, 1.35, smoothstep(0.25, 0.7, clumps)));
	float size = grows * mix(0.72, 1.18, seed) * mix(0.78, 1.22, smoothstep(0.2, 0.8, value_noise(root.xz * 0.021 + 7.0)));
	float away = distance(root.xz, CAMERA_POSITION_WORLD.xz);
	float edge = away * (0.90 + 0.20 * hash12(root.zx * 3.1));
	size *= mix(step(edge, reach), smoothstep(reach, reach * 0.66, away), last) * step(from, edge);
	size *= step(0.16, size);
	float turn = seed * 6.283;
	mat2 spin = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn)));
	vec3 v = VERTEX;
	vec3 nn = NORMAL;
	v.xz = spin * v.xz;
	nn.xz = spin * nn.xz;
	v.y *= size;
	v *= step(0.01, size);
	float t = TIME;
	float wave = value_noise(root.xz * 0.035 - vec2(t * 0.34, t * 0.13)) * 0.7 + value_noise(root.xz * 0.14 - vec2(t * 0.8, t * 0.3)) * 0.3;
	float gust = smoothstep(0.30, 0.80, wave) * (0.7 + 0.8 * rain);
	float bend = COLOR.r * COLOR.r * size;
	v.xz += vec2(0.92, 0.38) * bend * (0.10 + 0.55 * gust) + vec2(sin(t * 2.3 + seed * 40.0 + COLOR.g * 5.0), cos(t * 1.9 + seed * 31.0)) * 0.045 * bend;
	v.y -= bend * gust * 0.14;
	vec2 off = root.xz - walker.xz;
	float press = smoothstep(1.25, 0.2, length(off));
	float ground = height_at(root.xz);
	press *= step(abs(ground - walker.y), 2.5);
	for (int i = 0; i < 4; i++) {
		vec2 gap = root.xz - flat_[i].xy;
		float down = smoothstep(flat_[i].z, flat_[i].z * 0.7, length(gap) + seed * 0.9) * flat_[i].w;
		if (down > press) {
			press = down;
			off = gap;
		}
	}
	v.xz += normalize(off + 0.001) * press * COLOR.r * 1.1;
	v.y *= 1.0 - 0.80 * press;
	VERTEX = vec3(root.x + v.x, ground + v.y - 0.05, root.z + v.z) - MODEL_MATRIX[3].xyz;
	NORMAL = normalize(mix(nn, vec3(0.0, 1.0, 0.0), 0.55));
	tall = COLOR.r;
	tone = fract(COLOR.g + seed);
	tip = COLOR.b;
	open = mix(1.0, 0.72, grows);
	gleam = gust;
	spot = root.xz;
}

void fragment() {
	vec3 green = mix(vec3(0.060, 0.082, 0.024), vec3(0.150, 0.158, 0.050), smoothstep(0.1, 0.9, tall));
	vec3 gold = mix(vec3(0.120, 0.096, 0.042), vec3(0.290, 0.225, 0.105), smoothstep(0.1, 0.9, tall));
	float dry = clamp(0.34 + 0.55 * (value_noise(spot * 0.045 + 3.0) - 0.4) + 0.45 * (tone - 0.5) + 0.35 * season.z + 0.75 * season.w, 0.0, 1.0);
	vec3 a = mix(green, gold, dry) * (0.78 + 0.44 * tone);
	a = mix(a, vec3(0.225, 0.158, 0.098) * (0.65 + 0.6 * tone), smoothstep(0.2, 0.5, tip));
	a = mix(a, vec3(0.040, 0.020, 0.010), smoothstep(0.7, 0.9, tip));
	a = mix(a, SNOW, snow * smoothstep(0.6, 1.0, tall) * 0.6);
	a *= 1.0 - 0.22 * wet;
	vec3 n = normalize(FRONT_FACING ? NORMAL : mix(-NORMAL, NORMAL, 0.8));
	NORMAL = n;
	vec3 wn = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	float ao = mix(0.30, 1.0, smoothstep(0.0, 0.62, tall));
	float sun = cloud_shade(spot, length(VERTEX)) * (0.90 + 0.35 * gleam) * sunbeams(vec3(spot.x, 0.0, spot.y), 1.0);
	ALBEDO = a * ao * sun;
	ROUGHNESS = 1.0;
	BACKLIGHT = a * vec3(0.90, 0.84, 0.48) * ao * sun * (1.0 - 0.7 * smoothstep(0.7, 0.9, tip));
	EMISSION = a * under_canopy(wn, open) * ao * 0.95;
}
