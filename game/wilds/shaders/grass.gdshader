shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
// 벌판의 풀. 칸마다 같은 포기 묶음을 놓고, 자리와 키는 땅의 그림에서 읽는다. 정점 색: R 높이(0 밑동, 1 끝), G 잎마다 다른 값, B 이삭. UV.x는 잎이 휘는 정도.
#include "wilds.gdshaderinc"

uniform float reach = 60.0;          // 여기서부터는 땅의 빛깔만 남는다
uniform float from = 0.0;            // 이보다 가까운 포기는 더 자세한 것이 그린다
uniform float last = 1.0;            // 가장 먼 둘레면 1. 그 끝에서는 서서히 낮아진다
uniform vec3 walker = vec3(0.0, -999.0, 0.0);      // 플레이어의 발. 밟힌 풀은 눕는다
uniform float fern = 0.0;            // 숲 바닥의 고사리면 1

varying float tall;
varying float vary_color;
varying float head;
varying float open;
varying float lit;
varying vec2 spot;

void vertex() {
	vec3 root = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float seed = hash12(root.xz * 7.31);
	root.xz += (vec2(hash12(root.xz + 3.7), hash12(root.zx + 9.1)) - 0.5) * 0.9;
	vec2 uv = area_uv(root.xz);
	vec4 cover = textureLod(cover_tex, uv, 0.0);
	vec4 form = textureLod(relief_tex, uv, 0.0);
	float grows = smoothstep(0.62, 0.25, cover.r) * smoothstep(0.42, 0.15, cover.g) * smoothstep(0.34, 0.12, cover.b) * smoothstep(0.30, 0.08, form.a);
	float patchy = value_noise(root.xz * 0.13 + 11.0) * 0.6 + value_noise(root.xz * 0.47) * 0.4;
	float size = grows * mix(0.62, 1.25, smoothstep(0.2, 0.8, patchy)) * mix(0.75, 1.2, seed);
	float away = distance(root.xz, CAMERA_POSITION_WORLD.xz);
	float edge = away * (0.88 + 0.24 * hash12(root.zx * 3.1));          // 둘레가 바뀌는 곳이 줄로 보이지 않게 포기마다 어긋난다
	size *= mix(step(edge, reach), smoothstep(reach, reach * 0.72, away), last) * step(from, edge);
	size *= step(0.10, size);
	size *= 1.0 - 0.45 * snow;
	float turn = seed * 6.283;
	vec3 v = VERTEX;
	v.xz = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * v.xz;
	vec3 nn = NORMAL;
	nn.xz = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * nn.xz;
	v *= vec3(mix(0.8, 1.0, min(size, 1.0)), size, mix(0.8, 1.0, min(size, 1.0))) * step(0.01, size);
	// 벌판을 가로질러 밀려오는 바람의 물결
	float t = TIME;
	float wave = value_noise(root.xz * 0.045 - vec2(t * 0.42, t * 0.16)) * 0.7 + value_noise(root.xz * 0.16 - vec2(t * 0.9, t * 0.3)) * 0.3;
	float gust = smoothstep(0.30, 0.80, wave) * (0.75 + 0.8 * rain);
	float bend = COLOR.r * COLOR.r * size;
	v.xz += vec2(0.92, 0.38) * bend * (0.10 + 0.42 * gust) + vec2(sin(t * 3.1 + seed * 40.0 + COLOR.g * 5.0), cos(t * 2.7 + seed * 31.0)) * 0.035 * bend;
	v.y -= bend * gust * 0.16;
	vec2 off = root.xz - walker.xz;
	float press = smoothstep(0.75, 0.15, length(off)) * step(abs(root.y + height_at(root.xz) - walker.y), 1.5);
	v.xz += normalize(off + 0.001) * press * COLOR.r * 0.38;
	v.y *= 1.0 - 0.62 * press;
	vec3 ground = vec3(form.x * 2.0 - 1.0, 0.0, form.y * 2.0 - 1.0);
	ground.y = sqrt(max(0.05, 1.0 - dot(ground.xz, ground.xz)));
	float slope = -clamp(dot(ground.xz, v.xz) / ground.y, -0.8, 0.8);          // 비탈을 따라 포기의 밑동을 맞춘다
	vec3 world = vec3(root.x + v.x, height_at(root.xz) + v.y + slope - 0.03, root.z + v.z);
	VERTEX = world - MODEL_MATRIX[3].xyz;          // 묶음은 돌리거나 늘리지 않는다
	NORMAL = normalize(mix(nn, ground, 0.72));
	tall = COLOR.r;
	vary_color = fract(COLOR.g + seed);
	head = COLOR.b;
	open = cover.a;
	lit = in_sun(uv, sun_time()) * (0.92 + 0.35 * gust);
	spot = root.xz;
}

void fragment() {
	vec3 a = meadow(spot);
	a = mix(a * vec3(0.72, 0.86, 0.62), a * vec3(1.34, 1.30, 1.16), smoothstep(0.0, 0.8, tall));
	a = mix(a, a * vec3(1.35, 1.12, 0.72), vary_color * 0.55);
	a = mix(a, dot(a, vec3(0.33)) * vec3(1.95, 1.52, 0.86), head);
	a = mix(a, SNOW, snow * smoothstep(0.35, 0.95, tall) * 0.6);
	a *= 1.0 - 0.22 * wet;
	vec3 n = normalize(FRONT_FACING ? NORMAL : mix(-NORMAL, NORMAL, 0.85));
	NORMAL = n;
	vec3 wn = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	float ao = mix(0.50, 1.0, smoothstep(0.0, 0.42, tall));
	float sun = lit * sunbeams(vec3(spot.x, 0.0, spot.y), open);
	ALBEDO = a * ao * sun;
	ROUGHNESS = 1.0;
	BACKLIGHT = a * vec3(1.05, 1.0, 0.50) * 0.75 * ao * sun;
	EMISSION = a * under_canopy(wn, mix(open, 1.0, 0.2)) * ao * 0.95;
}
