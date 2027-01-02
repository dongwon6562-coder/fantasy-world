// 나라 전체의 밑땅이 읽는 그림. 창(window) 안은 4m마다, 그 밖은 나라 전체를 담은 먼 그림(far_)에서 읽는다.
uniform sampler2D height_tex : filter_nearest, repeat_disable;
uniform sampler2D relief_tex : filter_linear, repeat_disable;         // 법선 XZ, 움푹한 정도
uniform sampler2D cover_tex : filter_linear, repeat_disable;          // 낙엽, 맨바위, 젖은 바닥, 길
uniform sampler2D tint_tex : filter_linear, repeat_disable;           // 고장마다의 풀빛, 밭
uniform sampler2D far_height : filter_nearest, repeat_disable;        // 16m
uniform sampler2D far_cover : filter_linear_mipmap, repeat_disable;   // 32m
uniform sampler2D far_tint : filter_linear_mipmap, repeat_disable;
uniform vec4 window = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec2 crowd = vec2(540.0, 760.0);        // 나무를 하나씩 그리는 데가 끝나는 거리
uniform vec4 country = vec4(0.0, 0.0, 1.0, 1.0);

// 창 안쪽으로 들어온 정도. 가장자리 200m에서 먼 그림으로 넘어간다
float inside(vec2 xz) {
	vec2 q = min(xz - window.xy, window.xy + window.zw - xz);
	return smoothstep(20.0, 220.0, min(q.x, q.y));
}

float lean(sampler2D tex, vec2 p) {
	p = clamp(p, vec2(0.0), vec2(textureSize(tex, 0)) - 1.001);
	ivec2 i = ivec2(floor(p));
	vec2 f = p - vec2(i);
	return mix(mix(texelFetch(tex, i, 0).r, texelFetch(tex, i + ivec2(1, 0), 0).r, f.x), mix(texelFetch(tex, i + ivec2(0, 1), 0).r, texelFetch(tex, i + ivec2(1, 1), 0).r, f.x), f.y);
}

// 나라의 네모 밖은 가장자리를 거울처럼 접어 읽는다
vec2 fold(vec2 p) {
	return clamp(country.zw - 24.0 - abs(country.zw - 24.0 - abs(p)), vec2(0.0), country.zw);
}

float height_at(vec2 xz) {
	float k = inside(xz);
	float near = k > 0.0 ? lean(height_tex, (xz - window.xy) / 4.0) : 0.0;
	return k < 1.0 ? mix(lean(far_height, fold(xz - country.xy) / 16.0), near, k) : near;
}

vec2 area_uv(vec2 xz) {
	return (xz - window.xy + 2.0) / window.zw;
}

vec2 far_uv(vec2 xz) {
	return (fold(xz - country.xy) + 2.0) / country.zw;
}

vec4 form_at(vec2 xz) {
	float k = inside(xz);
	vec4 near = texture(relief_tex, area_uv(xz));
	if (k >= 1.0) {
		return near;
	}
	vec2 p = xz - country.xy;
	vec2 g = vec2(lean(far_height, fold(p + vec2(16.0, 0.0)) / 16.0) - lean(far_height, fold(p - vec2(16.0, 0.0)) / 16.0), lean(far_height, fold(p + vec2(0.0, 16.0)) / 16.0) - lean(far_height, fold(p - vec2(0.0, 16.0)) / 16.0)) / 32.0;
	return mix(vec4(0.5 - 0.5 * g / sqrt(1.0 + dot(g, g)), 0.9, 1.0), near, k);
}

vec4 raw_cover(vec2 xz) {
	return mix(texture(far_cover, far_uv(xz)), texture(cover_tex, area_uv(xz)), inside(xz));
}

vec4 cover_at(vec2 xz) {
	vec3 c = raw_cover(xz).rgb;
	return vec4(c, 1.0 - 0.76 * smoothstep(0.42, 0.80, c.r));          // 우거진 데의 바닥에는 잎 사이로 새는 볕만 든다
}

float path_at(vec2 xz) {
	return raw_cover(xz).a;
}

vec4 raw_tint(vec2 xz) {
	return mix(textureLod(far_tint, far_uv(xz), 0.0), textureLod(tint_tex, area_uv(xz), 0.0), inside(xz));
}

vec3 tint_at(vec2 xz) {
	return pow(raw_tint(xz).rgb / vec3(0.698, 0.690, 0.439), vec3(2.0));
}

// 밭은 고장의 그림에서 밭이 드는 데마다 모양이 저마다 다른 뙈기로 나뉜다. x 밭둑에서 들어온 정도, y 심은 것, z 이랑의 방향
vec3 crop_at(vec2 xz) {
	if (raw_tint(xz).a < 0.06) {
		return vec3(0.0);
	}
	vec2 q = (xz + 22.0 * (vec2(value_noise(xz * 0.013), value_noise(xz * 0.013 + 31.0)) - 0.5)) / 92.0;
	vec2 i = floor(q), f = q - i, own = vec2(0.0), first = vec2(9.0);
	for (int k = 0; k < 9; k++) {
		vec2 g = vec2(float(k % 3), float(k / 3)) - 1.0;
		vec2 p = g + 0.12 + 0.76 * vec2(hash12(i + g + 7.0), hash12((i + g).yx + 53.0)) - f;
		float d = length(p);
		if (d < first.x) {
			first = vec2(d, first.x);
			own = i + g;
		} else {
			first.y = min(first.y, d);
		}
	}
	float dice = hash12(own + 91.0);
	float has = step(0.35, raw_tint((own + 0.5) * 92.0).a);
	return vec3(smoothstep(0.03, 0.09, first.y - first.x) * has, dice < 0.46 ? 1.0 : dice < 0.60 ? 2.0 : dice < 0.72 ? 3.0 : dice < 0.76 ? 4.0 : 5.0, hash12(own + 17.0) * 3.14159);
}

// 지은 북쪽 산지에서는 눈이 126m부터 덮이고, 거기서 멀어지면 훨씬 높은 데서야 덮인다
float treeline(vec2 xz) {
	vec2 off = max(max(vec2(64.0, -1810.0) - xz, xz - vec2(2144.0, 4222.0)), vec2(0.0));
	return 190.0 * smoothstep(700.0, 3600.0, distance(xz, vec2(1000.0, -1700.0))) * smoothstep(0.0, 700.0, length(off));
}

// 멀리 있는 숲은 나무를 하나씩 그리지 않고, 땅을 나무 높이만큼 들어 올려 우듬지로 칠한다
float canopy(vec2 xz, float away) {
	return smoothstep(0.30, 0.55, raw_cover(xz).r) * smoothstep(crowd.x, crowd.y, away);
}

// 촘촘한 벌판의 네모 안에서는 밑땅을 숨긴다. 격자 한 칸(step_)보다 안쪽부터, 멀수록 깊이 내린다
float sunk(vec2 xz, float step_, float away) {
	vec2 q = min(xz - vec2(64.0, -1810.0), vec2(2144.0, 4222.0) - xz);
	return step(step_ + 1.0, min(q.x, q.y)) * (2.5 + 0.014 * away);
}

float in_sun(vec2 uv, float time) {
	return 1.0;
}

vec2 tone_at(vec2 uv, float lod) {
	return vec2(0.0);
}

// 안개 갈대밭(7번 땅)에 든 정도. 물이 검붉고 바닥이 진흙이다
uniform sampler2D fen_tex : filter_linear, repeat_disable;
float fen_at(vec2 xz) {
	vec2 uv = (xz - vec2(-2982.0, 1598.0)) / vec2(1684.0, 1824.0);
	if (min(uv.x, uv.y) < 0.0 || max(uv.x, uv.y) > 1.0) {
		return 0.0;
	}
	return texture(fen_tex, uv).g;
}
// 이탄을 캐는 밭과 진흙밭의 검고 젖은 흙
float peat_at(vec2 xz) {
	vec2 uv = (xz - vec2(-2982.0, 1598.0)) / vec2(1684.0, 1824.0);
	if (min(uv.x, uv.y) < 0.0 || max(uv.x, uv.y) > 1.0) {
		return 0.0;
	}
	vec3 m = texture(fen_tex, uv).rgb;
	return max(m.b, m.g * 0.72);
}
