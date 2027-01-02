// 벌판의 풀. 칸마다 같은 포기 묶음을 놓고, 자리와 키는 땅의 그림에서 읽는다. 정점 색: R 높이(0 밑동, 1 끝), G 잎마다 다른 값, B 이삭. UV.x는 잎이 휘는 정도.

uniform float reach = 60.0;          // 여기서부터는 땅의 빛깔만 남는다
uniform float from = 0.0;            // 이보다 가까운 포기는 더 자세한 것이 그린다
uniform float last = 1.0;            // 가장 먼 둘레면 1. 그 끝에서는 서서히 낮아진다
uniform vec3 walker = vec3(0.0, -999.0, 0.0);      // 플레이어의 발. 밟힌 풀은 눕는다
uniform vec4 flat_[6];                // 큰 짐승이 깔고 앉은 자리: x, z, 반지름, 눕힌 정도
uniform float crop = 0.0;            // 밭에 심은 것이면 1
uniform float fern = 0.0;            // 숲 바닥의 고사리면 1

varying float tall;
varying float vary_color;
varying float head;
varying float open;
varying float lit;
varying vec2 spot;
varying float kind;
varying float bloom;

void vertex() {
	vec3 root = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float seed = hash12(root.xz * 7.31);
	root.xz += (vec2(hash12(root.xz + 3.7), hash12(root.zx + 9.1)) - 0.5) * mix(0.9, 0.35, crop);
	vec3 sown = crop_at(root.xz);
	float tilled = sown.x * step(0.5, sown.y) * (1.0 - step(4.5, sown.y));
	vec2 uv = area_uv(root.xz);
	vec4 cover = cover_at(root.xz);
	vec4 form = form_at(root.xz);
	// 숲 바닥에도 볕이 드는 데마다 짧은 풀이 무리 지어 나고, 고사리는 그늘에 모여 난다
	float glade = value_noise(root.xz * 0.19 + 23.0) * 0.6 + value_noise(root.xz * 0.53 + 4.0) * 0.4;
	float under = fern > 0.5 ? smoothstep(0.26, 0.52, cover.r) * smoothstep(0.50, 0.66, glade) : max(smoothstep(0.62, 0.25, cover.r), 0.50 * smoothstep(0.60, 0.42, glade));
	float grows = under * smoothstep(0.42, 0.15, cover.g) * smoothstep(0.34, 0.12, cover.b) * smoothstep(0.30, 0.08, path_at(root.xz));
	float patchy = value_noise(root.xz * 0.13 + 11.0) * 0.6 + value_noise(root.xz * 0.47) * 0.4;
	float size = grows * mix(0.62, 1.25, smoothstep(0.2, 0.8, patchy)) * mix(0.75, 1.2, seed) * (1.0 - smoothstep(0.1, 0.5, tilled)) * mix(1.0, 0.5, step(4.5, sown.y) * sown.x);
	float bog = marsh_at(root.xz) * (1.0 - crop) * (1.0 - fern);
	if (bog > 0.0) {          // 늪에는 물가를 따라 키 큰 갈대가 무리 지어 선다
		float reeds = smoothstep(0.12, 0.45, cover.b) * smoothstep(0.42, 0.58, value_noise(root.xz * 0.075 + 40.0) * 0.6 + value_noise(root.xz * 0.31) * 0.4) * smoothstep(0.30, 0.08, path_at(root.xz));
#ifdef COUNTRY
		reeds *= 0.5;          // 안개 갈대밭의 큰 갈대는 fen/reeds.gdshader가 따로 그린다. 여기서는 물가의 사초
#endif
		size = max(size, bog * reeds * mix(1.7, 2.6, seed));
	}
	kind = sown.y;
	bloom = tone_at(uv, 0.0).y * (1.0 - crop) * (1.0 - fern);
	if (crop > 0.5) {          // 밀은 고르게 서고, 그루터기와 푸성귀는 이랑을 따라 낮게 난다
		float row = smoothstep(-0.1, 0.5, sin(across(root.xz, sown.z) * (sown.y < 2.5 ? 7.2 : 6.28)));
		size = smoothstep(0.3, 0.8, tilled) * mix(0.90, 1.08, seed) * (sown.y < 1.5 ? 1.0 * (1.0 - 0.85 * season.w) * (1.0 - 0.35 * season.z) : sown.y < 2.5 ? 0.20 * row : sown.y > 3.5 ? 0.34 * row * (1.0 - season.w) : 0.0);
	}
	float away = distance(root.xz, CAMERA_POSITION_WORLD.xz);
	float edge = away * (0.88 + 0.24 * hash12(root.zx * 3.1));          // 둘레가 바뀌는 곳이 줄로 보이지 않게 포기마다 어긋난다
	size *= mix(step(edge, reach), smoothstep(reach, reach * 0.72, away), last) * step(from, edge);
	size *= mix(1.0, 0.55, smoothstep(72.0, 100.0, height_at(root.xz) - treeline(root.xz))) * (1.0 - alpine(vec3(root.x, height_at(root.xz), root.y)).x);          // 높이 오를수록 짧아지다가 끊긴다
	if (fern > 0.5) {
		size *= 1.0 - 0.85 * season.w;
	}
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
	float brush = mix(0.75, 1.35, smoothstep(1.2, 1.8, size));        // 키 큰 갈대는 헤치고 다닌 만큼 더 넓게 갈라진다
	float press = smoothstep(brush, 0.15, length(off)) * step(abs(root.y + height_at(root.xz) - walker.y), 1.5);
	for (int i = 0; i < 6; i++) {
		vec2 gap = root.xz - flat_[i].xy;
		float down = smoothstep(flat_[i].z, flat_[i].z * 0.72, length(gap) + seed * 0.7) * flat_[i].w;
		if (down > press) {
			press = down;
			off = gap;
		}
	}
	v.xz += normalize(off + 0.001) * press * COLOR.r * 0.38;
	v.y *= 1.0 - mix(0.62, 0.86, smoothstep(1.2, 1.8, size)) * press;
	vec3 ground = vec3(form.x * 2.0 - 1.0, 0.0, form.y * 2.0 - 1.0);
	ground.y = sqrt(max(0.05, 1.0 - dot(ground.xz, ground.xz)));
	float slope = -clamp(dot(ground.xz, v.xz) / ground.y, -0.8, 0.8);          // 비탈을 따라 포기의 밑동을 맞춘다
	vec3 world = vec3(root.x + v.x, height_at(root.xz) + v.y + slope - 0.03, root.z + v.z);
	VERTEX = world - MODEL_MATRIX[3].xyz;          // 묶음은 돌리거나 늘리지 않는다
	NORMAL = normalize(mix(nn, ground, mix(0.72, 0.90, crop)));
	tall = COLOR.r;
	vary_color = fract(COLOR.g + seed);
	head = COLOR.b;
	open = cover.a;
	lit = in_sun(uv, sun_time()) * (0.92 + 0.35 * gust);
	spot = root.xz;
	if (crop > 0.5) {
		open = max(open, 0.8);
	}
}

void fragment() {
	vec3 a = meadow(spot);
	if (fern < 0.5 && crop < 0.5) {          // 숲 그늘의 풀은 더 푸르다
		a = mix(a, dot(a, vec3(0.3, 0.59, 0.11)) * vec3(0.95, 1.62, 0.46), (1.0 - open) * 0.9);
	}
	a = mix(a * vec3(0.80, 0.98, 0.66), a * vec3(1.34, 1.30, 1.16), smoothstep(0.0, 0.8, tall));
	a = mix(a, a * vec3(1.28, 1.10, 0.72), vary_color * 0.45);
	a = mix(a, dot(a, vec3(0.33)) * vec3(1.50, 1.28, 0.72), head * 0.8);
	a = mix(a, heather(spot) * (0.8 + 0.7 * tall), bloom * smoothstep(0.32, 0.62, tall) * smoothstep(0.12, 0.30, vary_color) * (spot.y > 2760.0 ? 0.80 * smoothstep(16.0, 40.0, length(VERTEX)) : 1.0));          // 붉은 꽃은 가까이에서는 꽃송이(poppy.gdshader)가 따로 핀다
	// 들꽃: 무리마다 빛깔이 다르다
	float posy = value_noise(spot * 0.06 + 71.0);
	float petal = smoothstep(0.80, 0.90, tall * step(0.01, head)) * step(0.70, vary_color) * smoothstep(0.50, 0.60, value_noise(spot * 0.17 + 37.0)) * (1.0 - season.w) * (1.0 - bloom) * (1.0 - crop) * (1.0 - fern);
	a = mix(a, posy < 0.40 ? vec3(0.62, 0.60, 0.52) : posy < 0.56 ? vec3(0.62, 0.40, 0.03) : posy < 0.68 ? vec3(0.16, 0.17, 0.48) : vec3(0.42, 0.13, 0.30), petal * 0.9);
	if (fern > 0.5) {
		a = mix(vec3(0.030, 0.062, 0.012), vec3(0.082, 0.140, 0.026), smoothstep(0.05, 0.9, tall)) * (0.75 + 0.5 * vary_color);
		a = mix(a, vec3(0.170, 0.088, 0.028), max(season.x * 0.9, season.w));
	}
	float bog = marsh_at(spot) * (1.0 - fern);
	a = mix(a, mix(vec3(0.070, 0.092, 0.030), vec3(0.170, 0.150, 0.066), smoothstep(0.2, 1.0, tall)) * (0.7 + 0.6 * vary_color), bog * 0.75);
	if (crop > 0.5) {
		vec3 gold = wheat(spot);
		a = mix(gold * vec3(0.62, 0.66, 0.50), gold * vec3(1.02, 1.0, 0.92), smoothstep(0.15, 0.95, tall)) * (0.74 + 0.46 * vary_color);
		a = mix(a, gold * vec3(1.30, 1.18, 1.02) * (0.86 + 0.34 * vary_color) * (1.0 - 0.34 * smoothstep(-0.2, 0.7, sin(tall * 230.0)) * smoothstep(7.0, 2.0, length(VERTEX))), head * 0.85);
		if (kind > 1.5) {
			a = kind < 2.5 ? vec3(0.285, 0.210, 0.095) * (0.7 + 0.5 * vary_color) : vec3(0.085, 0.150, 0.032) * (0.7 + 0.9 * tall) * (0.8 + 0.5 * vary_color);
		}
	}
	a = mix(a, SNOW, snow * smoothstep(0.35, 0.95, tall) * 0.6);
	a *= 1.0 - 0.22 * wet;
	vec3 n = normalize(FRONT_FACING ? NORMAL : mix(-NORMAL, NORMAL, 0.85));
	NORMAL = n;
	vec3 wn = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	float ao = mix(0.55, 1.0, smoothstep(0.0, 0.34, tall));
	float sun = lit * cloud_shade(spot, length(VERTEX)) * sunbeams(vec3(spot.x, 0.0, spot.y), open);
	ALBEDO = a * ao * sun;
	ROUGHNESS = 1.0;
	BACKLIGHT = a * mix(vec3(1.05, 1.0, 0.50) * 0.75, vec3(0.55, 0.53, 0.38), crop) * ao * sun;
	EMISSION = a * under_canopy(wn, mix(open, 1.0, 0.2)) * ao * 0.95;
}
