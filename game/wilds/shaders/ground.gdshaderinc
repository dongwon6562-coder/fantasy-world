// 동쪽 벌판의 땅. 평평한 격자를 높이 그림만큼 들어 올린다. UV.y가 1인 정점은 조각 사이의 틈을 가리는 치마다.

uniform sampler2D turf_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D turf_detail : filter_linear_mipmap, repeat_enable;
uniform sampler2D litter_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D litter_detail : filter_linear_mipmap, repeat_enable;
uniform sampler2D cliff_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cliff_detail : filter_linear_mipmap, repeat_enable;
uniform sampler2D gravel_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D gravel_detail : filter_linear_mipmap, repeat_enable;
uniform sampler2D pebble_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pebble_detail : filter_linear_mipmap, repeat_enable;

varying vec3 at;
varying flat float time;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
#ifdef COUNTRY
	at.y = height_at(at.xz) - UV.y * (0.3 + 0.02 * MODEL_MATRIX[0].x);
	at.y -= sunk(at.xz, MODEL_MATRIX[0].x / 32.0, distance(at.xz, CAMERA_POSITION_WORLD.xz));
	at.y += canopy(at.xz, distance(at.xz, CAMERA_POSITION_WORLD.xz)) * (7.0 + 6.0 * hash12(at.xz * 0.37));
#else
	at.y = texelFetch(height_tex, ivec2(clamp(floor(at.xz - AREA.xy + 0.5), vec2(0.0), AREA.zw)), 0).r - UV.y * UV.x;
#endif
	VERTEX.y = at.y - MODEL_MATRIX[3].y;
	NORMAL = vec3(0.0, 1.0, 0.0);
	time = sun_time();
}

void fragment() {
	vec2 uv = area_uv(at.xz);
	vec4 form = form_at(at.xz);
	vec4 cover = cover_at(at.xz);
	vec3 wn = vec3(form.x * 2.0 - 1.0, 0.0, form.y * 2.0 - 1.0);
	wn.y = sqrt(max(0.02, 1.0 - dot(wn.xz, wn.xz)));
	float away = length(VERTEX);
	float fade = smoothstep(18.0, 90.0, away);
	float broad = value_noise(at.xz * 0.11);
	float fine = value_noise(at.xz * 1.1 + at.y * 0.7);
	float mid = value_noise(at.xz * 0.37 - at.y * 0.21);

	float bare = smoothstep(0.38, 0.66, cover.g + (fine - 0.5) * 0.35 + (mid - 0.5) * 0.25);
	float wetland = smoothstep(0.30, 0.66, cover.b + (fine - 0.5) * 0.45) * (1.0 - bare);
	float path = smoothstep(0.30, 0.72, path_at(at.xz) + (fine - 0.5) * 0.55 + (mid - 0.5) * 0.2) * (1.0 - wetland);
	vec3 crop = crop_at(at.xz);
	float field = smoothstep(0.25, 0.75, crop.x + (fine - 0.5) * 0.5) * step(0.5, crop.y) * (1.0 - step(4.5, crop.y)) * (1.0 - path);
	float litter = smoothstep(0.30, 0.66, cover.r + (fine - 0.5) * 0.45 + (mid - 0.5) * 0.25) * (1.0 - bare) * (1.0 - path) * (1.0 - wetland);
	vec2 tone = tone_at(uv, 0.0);
	vec2 alp = alpine(at);
	bare *= 1.0 - field;
	wetland *= 1.0 - field;
	litter *= 1.0 - field;
	float scree = alp.x * smoothstep(0.20, 0.62, fine * 0.4 + mid * 0.35 + alp.x * 0.5) * (1.0 - bare) * (1.0 - wetland);      // 높은 데의 돌밭
	path = max(path, scree);
	litter *= 1.0 - scree;
	float turf = max(0.0, 1.0 - bare * (1.0 - path) - wetland - path - litter - field);
	bare *= 1.0 - path;

	vec3 a = vec3(0.0);
	vec3 bump = vec3(0.0);
	float rough = 0.0;
	float hole = 0.0;
	if (turf > 0.003) {
		vec3 t = texture(turf_tex, at.xz * 0.42).rgb;
		vec4 d = texture(turf_detail, at.xz * 0.42);
		float g = dot(t, vec3(0.33));
		a += mix(meadow(at.xz), heather(at.xz), tone.y * smoothstep(0.25, 0.60, mid * 0.6 + fine * 0.4) * (at.z > 2760.0 ? 0.80 * smoothstep(14.0, 46.0, away) : 0.85)) * mix(0.04 + 3.6 * g, 1.0, fade * 0.7) * mix(vec3(0.20, 0.25, 0.16), vec3(1.0), smoothstep(10.0, 56.0, away) * 0.86 + 0.14 * smoothstep(0.35, 0.7, mid)) * turf;      // 풀이 서 있는 가까운 땅은 그늘져 있다
		// 풀 포기를 그리지 않는 먼 풀밭도 포기마다 그늘이 지고 마른 이삭이 얼룩진다
		float tuft = fine * 0.5 + mid * 0.3 + broad * 0.2;
		float beyond = smoothstep(36.0, 110.0, away) * smoothstep(1100.0, 300.0, away) * turf;
		a *= mix(1.0, 0.50 + 0.96 * smoothstep(0.22, 0.78, tuft), beyond);
		a = mix(a, a * vec3(1.28, 1.10, 0.86), beyond * smoothstep(0.52, 0.74, mid * 0.5 + broad * 0.5));
		vec2 dn = d.xy * 2.0 - 1.0;
		bump += vec3(dn.x, 0.0, -dn.y) * turf * mix(0.9, 0.25, fade);
		rough += turf;
		hole += d.a * turf;
	}
	if (litter > 0.003) {
		vec3 t = texture(litter_tex, at.xz * 0.40).rgb;
		vec4 d = texture(litter_detail, at.xz * 0.40);
		float grey = dot(t, vec3(0.33));
		vec3 c = mix(t, vec3(grey), 0.45) * vec3(0.56, 0.44, 0.31) * (0.65 + 0.6 * broad);
		float moss = smoothstep(0.46, 0.70, broad * 0.55 + mid * 0.35 + (1.0 - d.a) * 0.3);
		c = mix(c, grey * vec3(0.185, 0.300, 0.075) * 1.5, moss * 0.9);
		a += c * litter;
		vec2 dn = d.xy * 2.0 - 1.0;
		bump += vec3(dn.x, 0.0, -dn.y) * litter * mix(1.0, 0.4, fade);
		rough += mix(0.75, 1.0, d.b) * litter;
		hole += d.a * litter;
	}
	if (bare > 0.003) {
		vec3 w = pow(abs(wn), vec3(5.0));
		w /= w.x + w.y + w.z;
		vec2 q = w.x > w.z ? vec2(at.z * sign(wn.x), -at.y) : vec2(-at.x * sign(wn.z), -at.y);
		vec3 along = w.x > w.z ? vec3(0.0, 0.0, sign(wn.x)) : vec3(-sign(wn.z), 0.0, 0.0);
		vec3 updir = vec3(0.0, 1.0, 0.0);
		if (w.y > max(w.x, w.z) * 0.8) {
			q = at.xz;
			along = vec3(1.0, 0.0, 0.0);
			updir = vec3(0.0, 0.0, -1.0);
		}
		vec3 c = texture(cliff_tex, q * 0.30).rgb;
		vec4 d = texture(cliff_detail, q * 0.30);
		vec3 c2 = texture(cliff_tex, q * 0.043 + 0.37).rgb;
		c = mix(c, c2, mix(0.35, 0.75, fade));
		vec2 dn = (d.xy * 2.0 - 1.0) * mix(1.0, 0.35, fade);
		bump += (along * dn.x + updir * dn.y) * bare;
		c *= mix(vec3(0.74, 0.73, 0.74), vec3(1.16, 1.10, 1.0), value_noise(vec2(at.y * 0.7 + at.x * 0.09, broad * 2.0)));
		c = pow(c, vec3(1.35)) * 0.95;
		if (tone.x > 0.0) {          // 백악: 희고 켜가 얇으며 군데군데 누런 줄과 풀이 붙었다
			float grain = dot(c, vec3(0.33));
			float band = value_noise(vec2(at.y * 1.9 + broad * 1.4, 3.0));
			vec3 pale = CHALK * (0.55 + 2.3 * grain) * (0.78 + 0.34 * d.a) * mix(vec3(0.86, 0.84, 0.78), vec3(1.06, 1.05, 1.02), band);
			pale = mix(pale, vec3(0.36, 0.32, 0.22), smoothstep(0.62, 0.85, value_noise(vec2((at.x + at.z) * 0.35, at.y * 0.09))) * 0.45);
			c = mix(c, min(pale, vec3(0.70, 0.69, 0.65)), tone.x);
		}
		float green = (1.0 - 0.6 * tone.x) * smoothstep(0.45, 0.75, fine * 0.5 + mid * 0.5) * smoothstep(0.0, 0.7, wn.y);
		c = mix(c, vec3(0.16, 0.18, 0.06) * (0.4 + 1.6 * c.g), green * 0.6);
		a += c * bare;
		rough += mix(0.7, 1.0, d.b) * bare;
		hole += d.a * bare;
	}
	if (wetland > 0.003) {
		vec3 c = texture(pebble_tex, at.xz * 0.55).rgb;
		vec4 d = texture(pebble_detail, at.xz * 0.55);
		c = mix(c, vec3(dot(c, vec3(0.33))), 0.35) * vec3(0.66, 0.60, 0.50);
		float bog = marsh_at(at.xz);
		if (bog > 0.0) {          // 늪의 바닥은 자갈이 아니라 검은 진흙과 이끼다
			vec3 mud = texture(litter_tex, at.xz * 0.27).rgb;
			mud = mix(mud, texture(litter_tex, at.xz.yx * 0.071 + 0.4).rgb, 0.5);
			mud = vec3(dot(mud, vec3(0.33))) * mix(vec3(0.40, 0.33, 0.23), vec3(0.34, 0.42, 0.14), smoothstep(0.45, 0.7, mid * 0.6 + fine * 0.4) * (1.0 - smoothstep(0.7, 0.95, cover.b)));
			c = mix(c, mud, bog);
		}
		c *= mix(1.0, 0.52, smoothstep(0.72, 0.95, cover.b));                 // 물가와 물 밑은 젖어 있다
		a += c * wetland;
		vec2 dn = d.xy * 2.0 - 1.0;
		bump += vec3(dn.x, 0.0, -dn.y) * wetland;
		rough += mix(0.6, 1.0, d.b) * wetland * mix(1.0, 0.6, smoothstep(0.72, 0.95, cover.b));
		hole += d.a * wetland;
	}
	if (path > 0.003) {
		vec3 c = texture(gravel_tex, at.xz * 0.48).rgb;
		c = mix(c, texture(gravel_tex, at.xz * 0.093 + 0.3).rgb, 0.5 * scree) * mix(vec3(0.60, 0.535, 0.44), vec3(0.56, 0.55, 0.54), scree);
		vec4 d = texture(gravel_detail, at.xz * 0.48);
		c = mix(c, CHALK * (0.45 + 1.2 * dot(c, vec3(0.33))), tone.x * 0.85);
#ifdef COUNTRY
		c = mix(c, vec3(0.46, 0.40, 0.29) * (0.55 + 1.1 * dot(c, vec3(0.33))), smoothstep(-26.0, -28.6, at.y + fine));          // 바닷가의 모래
		float peat = peat_at(at.xz);          // 갈대밭의 길과 이탄밭은 검게 젖은 흙이다
		c = mix(c, vec3(dot(c, vec3(0.33))) * mix(vec3(0.33, 0.235, 0.155), vec3(0.20, 0.15, 0.11), smoothstep(0.35, 0.7, mid)), peat);
#endif
		a += c * (0.72 + 0.5 * mid) * path;
		vec2 dn = d.xy * 2.0 - 1.0;
		bump += vec3(dn.x, 0.0, -dn.y) * path;
#ifdef COUNTRY
		rough += mix(0.7, 1.0, d.b) * path * (1.0 - peat_at(at.xz) * mix(0.15, 0.55, smoothstep(0.4, 0.65, mid)));
#else
		rough += mix(0.7, 1.0, d.b) * path;
#endif
		hole += d.a * path;
	}
	if (field > 0.003) {          // 밭: 흙 위에 이랑이 지고, 멀어지면 심은 것의 빛깔이 된다
		vec3 c = texture(litter_tex, at.xz * 0.33).rgb;
		vec4 d = texture(gravel_detail, at.xz * 0.9);
		vec3 soil = mix(c, vec3(dot(c, vec3(0.33))), 0.4) * vec3(0.62, 0.45, 0.30) * (0.75 + 0.5 * mid);
		float wide = crop.y < 1.5 ? 0.0 : crop.y < 2.5 ? 7.2 : crop.y < 3.5 ? 5.6 : 6.28;
		float row = sin(across(at.xz, crop.z) * wide);
		float still = smoothstep(70.0, 22.0, away) * (crop.y < 1.5 ? 0.0 : 1.0);
		vec3 along = vec3(-sin(crop.z), 0.0, cos(crop.z));
		vec3 k = soil;
		if (crop.y < 1.5) {
			k = mix(soil * vec3(0.75, 0.62, 0.45), wheat(at.xz) * 1.05, smoothstep(26.0, 74.0, away) * (1.0 - season.w * 0.8));
		} else if (crop.y < 2.5) {
			vec3 straw = vec3(0.262, 0.192, 0.088) * (0.7 + 0.6 * d.b);
			k = mix(soil, straw, mix(0.62, 0.30 + 0.55 * smoothstep(-0.2, 0.7, row), still));
		} else if (crop.y < 3.5) {
			k = soil * mix(0.72, 0.62 + 0.42 * row, still) * vec3(0.95, 0.88, 0.82);
		} else {
			vec3 green = vec3(0.085, 0.135, 0.030) * (0.75 + 0.6 * fine) * (1.0 - season.w * 0.7);
			k = mix(soil, green, mix(0.55, smoothstep(-0.1, 0.55, row), still));
		}
		a += k * field;
		bump += (vec3(d.x * 2.0 - 1.0, 0.0, 1.0 - d.y * 2.0) * mix(0.9, 0.3, fade) - along * cos(across(at.xz, crop.z) * wide) * still * (crop.y > 2.5 && crop.y < 3.5 ? 0.75 : 0.28) * step(1.5, crop.y)) * field;
		rough += field;
		hole += mix(1.0, d.a, still) * field;
	}
#ifdef COUNTRY
	float pool = smoothstep(0.62, 0.90, raw_cover(at.xz).b) * (1.0 - inside(at.xz));          // 물판이 없는 먼 강과 호수는 땅에 물빛으로 칠한다
	if (pool > 0.003) {
		a = mix(a, vec3(0.045, 0.075, 0.090), pool);
		bump *= 1.0 - pool;
		wn = normalize(mix(wn, vec3(0.0, 1.0, 0.0), pool));
	}
	float crown = canopy(at.xz, away);
	if (crown > 0.003) {
		float leafy = value_noise(at.xz * 0.16) * 0.55 + value_noise(at.xz * 0.43 + 7.0) * 0.45;
		vec3 c = mix(vec3(0.020, 0.030, 0.011), vec3(0.075, 0.092, 0.028), leafy) * mix(vec3(0.8, 0.95, 0.9), vec3(1.25, 1.1, 0.8), broad);
		a = mix(a, c, crown);
		bump = mix(bump, vec3(value_noise(at.xz * 0.16 + 3.0) - 0.5, 0.0, value_noise(at.xz * 0.16 + 19.0) - 0.5) * 1.5, crown);
		rough = mix(rough, 1.0, crown);
		hole = mix(hole, smoothstep(0.15, 0.6, leafy), crown);
	}
#endif
	float white = 0.0;
	if (snow > 0.01) {
		white = snow_ground(0.40 * broad + 0.30 * fine + 0.35 * (1.0 - hole) + 0.22 - 0.30 * (1.0 - cover.a), path * 0.55 * fine) * smoothstep(0.96, 0.80, cover.b) * smoothstep(0.35, 0.65, wn.y);
		a = mix(a, SNOW * snow_relief(at.xz).y, white);
	}
	if (alp.y > 0.003) {
		float cap = alp.y * smoothstep(0.52, 0.80, wn.y + (fine - 0.5) * 0.22 + (mid - 0.5) * 0.16) * (1.0 - 0.45 * smoothstep(0.55, 0.8, path_at(at.xz)));
		cap = smoothstep(0.25, 0.60, cap + (hole - 0.6) * 0.25);
		a = mix(a, SNOW * snow_relief(at.xz).y, cap);
		white = max(white, cap);
	}
	bump *= 1.0 - 0.7 * white;
	rough = mix(rough, 0.75, white);
	a *= mix(1.0, 0.62, wet * (1.0 - white));
	rough = mix(rough, 0.35, wet * 0.6 * (1.0 - white));

	vec3 n = normalize(wn + bump);
	NORMAL = (VIEW_MATRIX * vec4(n, 0.0)).xyz;
	float open = cover.a;
	float sky = form.b * mix(0.55, 1.0, open);
	float ao = mix(0.35, 1.0, hole);
	float sun = cloud_shade(at.xz, away) * in_sun(uv, time) * mix(sunbeams(at, open), 1.0, smoothstep(0.75, 0.98, open));
#ifdef COUNTRY
	sun = max(sun, 0.85 * night);          // 밤에는 등불과 버섯의 빛이 숲 바닥에 떨어진다
#endif
	ALBEDO = a * (1.0 - SNOW_CALM * white) * sun * mix(0.7, 1.0, ao);
	ROUGHNESS = rough;
	SPECULAR = 0.15 * sun;
	EMISSION = a * under_canopy(n, open) * sky * ao;
	if (wet > 0.05) {
		vec3 wv = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
		EMISSION += sky_reflection(wv, n, rough, wet * sky);
	}
}
