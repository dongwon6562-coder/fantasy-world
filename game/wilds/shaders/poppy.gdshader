shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
// 붉은 꽃 언덕의 양귀비. 송이마다 칸 하나를 맡아 카메라를 따라다니고, 땅의 그림이 붉은 데서만 핀다. 정점 색: R 꽃이면 1(줄기는 0), G 꽃잎 안쪽에서 바깥으로
#include "wilds.gdshaderinc"

uniform float gap = 0.70;
uniform float side = 56.0;

varying float petal;
varying float out_;
varying float lit;
varying float mood;

void vertex() {
	vec2 eye = CAMERA_POSITION_WORLD.xz;
	vec2 cell = floor(MODEL_MATRIX[3].xz + 0.5);
	vec2 at = cell + side * floor((eye / gap - cell) / side + 0.5);          // 멀어진 칸은 맞은편으로 옮겨 심는다
	float seed = hash12(at * 1.37 + 5.0);
	vec2 root = (at + vec2(hash12(at + 2.3), hash12(at.yx + 8.1)) - 0.5) * gap;
	vec2 uv = area_uv(root);
	float red = tone_at(uv, 0.0).y;
	float clump = smoothstep(0.30, 0.62, value_noise(root * 0.33) * 0.65 + value_noise(root * 0.9 + 7.0) * 0.35);
	float up = step(seed, red * mix(0.40, 1.0, clump)) * smoothstep(0.30, 0.08, textureLod(path_tex, path_uv(root), 0.0).r) * (1.0 - season.w) * (1.0 - snow);
	float away = distance(root, eye);
	float size = up * smoothstep(gap * side * 0.49, gap * side * 0.36, away) * mix(0.75, 1.2, fract(seed * 7.7)) * step(2760.0, root.y);
	float turn = seed * 40.0;
	vec3 v = VERTEX;
	v.xz = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * v.xz;
	if (COLOR.r < 0.5) {          // 멀어도 줄기가 사라져 꽃만 떠 있지 않게 조금씩 굵어진다
		vec2 to = (root - eye) / max(away, 0.1);
		v.xz = vec2(-to.y, to.x) * VERTEX.x * (1.0 + away * 0.16);
	}
	float tilt = (fract(seed * 13.1) - 0.5) * 0.9 * COLOR.r;
	float high = mix(0.52, 0.86, fract(seed * 5.3));
	v.y = COLOR.r > 0.5 ? high + v.y + v.x * tilt : v.y * high;
	float wave = smoothstep(0.3, 0.8, value_noise(root * 0.045 - vec2(TIME * 0.42, TIME * 0.16)) * 0.7 + value_noise(root * 0.16 - vec2(TIME * 0.9, TIME * 0.3)) * 0.3);
	v.xz += (vec2(0.92, 0.38) * (0.05 + 0.24 * wave) + vec2(sin(TIME * 2.7 + turn), cos(TIME * 2.3 + turn)) * 0.02) * smoothstep(0.0, high, v.y);
	vec3 world = vec3(root.x, height_at(root) - 0.02, root.y) + v * size;
	VERTEX = world - MODEL_MATRIX[3].xyz;
	NORMAL = normalize(vec3(NORMAL.x, NORMAL.y + 0.6, NORMAL.z));
	petal = COLOR.r;
	out_ = COLOR.g;
	mood = fract(seed * 3.9);
	lit = in_sun(uv, sun_time());
}

void fragment() {
	vec3 red = mix(vec3(0.46, 0.020, 0.010), vec3(0.62, 0.075, 0.020), mood);
	vec3 a = petal > 0.5 ? mix(vec3(0.030, 0.012, 0.018), red * mix(0.75, 1.1, out_), smoothstep(0.16, 0.34, out_)) : vec3(0.10, 0.14, 0.04);
	vec3 n = normalize(NORMAL);
	NORMAL = FRONT_FACING ? n : -n;
	ALBEDO = a * lit * (1.0 - 0.2 * wet);
	ROUGHNESS = 1.0;
	BACKLIGHT = a * 0.8 * lit;
	EMISSION = a * sky_color(vec3(0.0, 1.0, 0.0)) * 0.9;
}
