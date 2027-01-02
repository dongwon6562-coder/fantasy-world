shader_type spatial;
render_mode ambient_light_disabled;
// 들판에서 숲으로 이어지는 땅. 정점 색: R 오솔길, G 숲 바닥, B 개울 바닥, A 얼룩. UV2: 하늘이 트인 정도, 물에서 솟은 높이.
#include "forest.gdshaderinc"

uniform sampler2D litter_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D litter_detail : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mud_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D mud_detail : filter_linear_mipmap, repeat_enable;
uniform sampler2D pebble_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pebble_detail : filter_linear_mipmap_anisotropic, repeat_enable;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float broad = value_noise(world_pos.xz * 0.35);
	float fine = value_noise(world_pos.xz * 1.7);
	vec3 t = texture(litter_tex, UV).rgb;
	vec4 d = texture(litter_detail, UV);
	float grey = dot(t, vec3(0.33));
	// 볕 드는 곳은 풀밭(옛 들판과 같은 색), 나무 밑은 떨어진 바늘잎과 이끼
	vec3 grass = mix(vec3(0.085, 0.105, 0.032), vec3(0.165, 0.145, 0.055), COLOR.a);
	vec3 meadow = grass * (0.35 + 3.0 * grey) * (0.7 + 0.6 * broad) * mix(vec3(0.62, 0.50, 0.24), vec3(1.0), smoothstep(22.0, 55.0, length(world_pos.xz)));
	meadow *= mix(vec3(1.0), vec3(0.66, 0.66, 0.46), smoothstep(-56.0, -66.0, world_pos.z) * (0.55 + 0.45 * fine));
	float clump = value_noise(world_pos.xz * 2.3 + 5.0) * 0.55 + value_noise(world_pos.xz * 6.1) * 0.45;          // 풀이 무더기로 난 자리와 성긴 자리
	meadow *= 0.62 + 0.76 * smoothstep(0.25, 0.75, clump);
	meadow = mix(meadow, grey * vec3(0.36, 0.28, 0.18), smoothstep(0.60, 0.74, value_noise(world_pos.xz * 0.16 + 21.0) * 0.6 + clump * 0.4) * 0.6);          // 흙이 드러난 자리
	vec3 litter = mix(t, vec3(grey), 0.62) * vec3(0.56, 0.42, 0.28) * (0.65 + 0.6 * broad);
	float moss = smoothstep(0.50, 0.72, broad * 0.55 + fine * 0.35 + (1.0 - d.a) * 0.3);
	litter = mix(litter, grey * vec3(0.20, 0.27, 0.075) * 1.5, moss * 0.85);
	float woods = smoothstep(0.25, 0.75, COLOR.g + (fine - 0.5) * 0.5);
	vec3 a = mix(meadow, litter, woods);
	vec4 near = d;

	float west = smoothstep(1.5, 0.35, abs(world_pos.z + 54.2 - 1.5 * sin(world_pos.x * 0.13))) * smoothstep(-4.0, -8.0, world_pos.x);     // 산기슭으로 가는 길
	float path = smoothstep(0.30, 0.70, max(COLOR.r, west * 0.85) + (fine - 0.5) * 0.55 + (grey - 0.3) * 0.4);
	float depth = 0.0;
	if (path > 0.0) {
		vec2 uv = world_pos.xz * 0.55;
		vec4 md = texture(mud_detail, uv);
		vec3 m = texture(mud_tex, uv).rgb;
		m = mix(m, vec3(dot(m, vec3(0.33))), 0.62) * vec3(0.88, 0.76, 0.60) * (0.75 + 0.5 * fine);
		a = mix(a, m, path * 0.92);
		near = mix(near, md, path);
	}
	float bed = smoothstep(0.25, 0.75, COLOR.b + (fine - 0.5) * 0.7);
	if (bed > 0.0) {
		vec2 uv = world_pos.xz * 0.62;
		vec4 pd = texture(pebble_detail, uv);
		vec3 p = texture(pebble_tex, uv).rgb;
		p = mix(p, vec3(dot(p, vec3(0.33))), 0.35) * vec3(0.60, 0.57, 0.50);
		a = mix(a, p, bed);
		near = mix(near, pd, bed);
		depth = smoothstep(0.02, -0.40, UV2.y);
	}
	a = mix(a, dot(a, vec3(0.33)) * vec3(1.35, 1.06, 0.62), season.w * 0.75 * (1.0 - woods) * (1.0 - path) * (1.0 - bed));
	a = mix(a, a * vec3(0.80, 1.18, 0.62), season.z * (1.0 - woods) * (1.0 - path) * (1.0 - bed));
	// 물가는 늘 젖어 있고, 비가 오면 어디나 젖는다
	float damp = max(bed * smoothstep(0.30, 0.04, UV2.y), wet * mix(0.55, 1.0, max(path, bed)));
	a *= mix(1.0, 0.55, damp);
	a = mix(a, a * vec3(0.50, 0.68, 0.55), depth);

	float white = 0.0;
	if (snow > 0.01) {
		// 나무 밑에는 눈이 덜 쌓이고, 물에 잠긴 바닥에는 없다
		float cover = clamp(UV2.x, 0.0, 1.0);
		white = snow_ground(0.40 * broad + 0.30 * fine + 0.35 * (1.0 - near.a) + 0.22 - 0.30 * (1.0 - cover), path * 0.55 * fine) * smoothstep(0.03, 0.12, UV2.y + (1.0 - bed) * 10.0);
		vec3 relief = snow_relief(world_pos.xz);
		a = mix(a, SNOW * relief.y * mix(1.0, 0.86, path), white);
		near = mix(near, vec4(0.5 + 0.5 * relief.x, 0.5 - 0.5 * relief.z, 0.9, 1.0), white * 0.85);
		damp *= 1.0 - white;
	}
	vec3 nm = vec3(near.xy * 2.0 - 1.0, 0.0) * 0.9;
	vec3 n = normalize(TANGENT * nm.x + BINORMAL * nm.y + NORMAL);
	NORMAL = n;
	vec3 wn = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	float open = clamp(UV2.x, 0.0, 1.0);
	float sun = sunbeams(world_pos, open);
	float rough = mix(mix(0.75, 1.0, near.b), 0.35, damp * mix(0.5, 1.0, path));
	ALBEDO = a * (1.0 - SNOW_CALM * white) * sun * mix(0.65, 1.0, near.a);
	ROUGHNESS = rough;
	SPECULAR = 0.12 * sun;
	vec3 wv = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
	if (white > 0.1) {
		ALBEDO += white * sun * snow_glitter(world_pos, wv, length(VERTEX)) * 6.0;
	}
	vec3 far_glow = a * dusk(vec3(0.50, 0.40, 0.46));       // 옛 들판의 빛과 이어지게
	EMISSION = mix(a * under_canopy(wn, open) * 0.95, far_glow, (1.0 - woods) * open) * mix(0.7, 1.0, near.a);
	if (damp > 0.05) {
		EMISSION += sky_reflection(wv, wn, rough, damp * mix(0.35, 1.0, open));
	}
}
