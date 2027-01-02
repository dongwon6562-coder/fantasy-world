// 모든 바깥 물이 함께 쓰는 물빛. 잔물결의 기울기는 그림에서 읽고, 멀어서 뭉개진 잔물결은 해의 반짝임이 퍼지는 정도로 남긴다.
// forest.gdshaderinc 다음에 넣는다.
global uniform sampler2D ripple_tex : filter_linear_mipmap_anisotropic, repeat_enable;
global uniform sampler2D mirror_tex : source_color, filter_linear_mipmap, repeat_enable;      // 낮 하늘(제곱근으로 담은 것)

// xy 기울기, z 한 점 안에서 기울기가 흩어진 정도
vec3 ripple_at(vec2 uv, float size) {
	vec3 t = texture(ripple_tex, uv).rgb;
	vec2 s = (t.rg * 2.0 - 1.0) * 3.2;
	return vec3(s * size, max(t.b * 10.0 - dot(s, s), 0.0) * size * size);
}

// 바람이 스치는 곳은 거칠고 사이사이는 거울처럼 잔잔하다
float gust_at(vec2 p, float t) {
	float g = value_noise(p * vec2(0.021, 0.034) + vec2(t * 0.05, t * 0.02)) * 0.62 + value_noise(p * vec2(0.083, 0.11) - vec2(t * 0.07, 0.0)) * 0.38;
	return mix(0.35, 1.45, smoothstep(0.32, 0.68, g));
}

// 고인 물: 크기와 방향이 다른 물결 셋
vec3 still_waves(vec2 p, float t, float size) {
	mat2 turn = mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80));
	vec3 a = ripple_at(p / 17.0 - vec2(t * 0.016, t * 0.009), 0.030);
	vec3 b = ripple_at(turn * p / 5.3 - vec2(t * 0.045, -t * 0.012), 0.032);
	vec3 c = ripple_at(p.yx / 1.9 + vec2(t * 0.06, t * 0.09), 0.026);
	b.xy = b.xy * turn;
	return vec3((a.xy + b.xy + c.yx) * size, (a.z + b.z + c.z) * size * size);
}

// 흐르는 물: 물살을 따라 밀리는 그림 두 장을 번갈아 겹친다
vec3 running_waves(vec2 p, vec2 run, float t, float size) {
	float a = fract(t * 0.42), b = fract(t * 0.42 + 0.5);
	vec2 pa = p - run * (a - 0.5) * 4.4, pb = p - run * (b - 0.5) * 4.4 + 7.3;
	vec3 one = ripple_at(pa / 9.5, 0.040) + ripple_at(pa.yx / 3.3, 0.026).yxz;
	vec3 two = ripple_at(pb / 9.5, 0.040) + ripple_at(pb.yx / 3.3, 0.026).yxz;
	vec3 w = mix(one, two, abs(a * 2.0 - 1.0));
	return vec3(w.xy * size, w.z * size * size);
}

// 물에 비치는 정도. 거친 물은 멀리서도 거울이 되지 않는다
float water_fresnel(float c, float var) {
	float s = sqrt(var);
	return 0.02 + 0.98 * pow(1.0 - clamp(c, 0.0, 1.0), 5.0 * exp(-2.69 * s)) / (1.0 + 22.7 * s * sqrt(s));
}

// 물에 비친 하늘. 낮에는 구름까지 비친다
vec3 mirrored_sky(vec3 r, float var) {
	vec3 c = sky_color(r);
	float clear = daylight * (1.0 - overcast) * (1.0 - cave);
	if (clear > 0.01) {
		float u = atan(r.x, -r.z) / TAU;
		float v = acos(clamp(r.y, -1.0, 1.0)) / PI / 0.53125;
		vec3 day = textureLod(mirror_tex, vec2(u, min(v, 0.93)), 1.0 + 14.0 * sqrt(var)).rgb * 2.0 * day_tint;
		c = mix(c, day, clear);
	}
	return c;
}

// 물가의 나무와 언덕. 우듬지의 들쭉날쭉한 선이 물에 거꾸로 비친다. high는 나무가 가린 높이
vec3 mirrored_land(vec3 r, vec3 sky, float high, vec3 leaf) {
	float turn = atan(r.x, r.z);
	float top = high * (0.62 + 0.40 * value_noise(vec2(turn * 9.0, 3.0)) + 0.30 * value_noise(vec2(turn * 41.0, 9.0)));
	float land = smoothstep(top + 0.035, top - 0.015, r.y) * step(0.001, high);
	return mix(sky, leaf * (0.65 + 0.7 * value_noise(vec2(turn * 60.0, r.y * 38.0))), land * 0.94);
}

// 해(달)의 반짝임: 기울기가 흩어진 만큼 퍼진다
vec3 sun_glint(vec3 wv, vec2 slope, float var) {
	vec3 h = normalize(sun_direction + wv);
	float up = max(h.y, 0.05);
	float s2 = max(var, 0.0) + 0.0011;
	vec2 z = h.xz / up + slope;
	float p = exp(-dot(z, z) / (2.0 * s2)) / (TAU * s2);
	float f = 0.02 + 0.98 * pow(1.0 - max(dot(wv, h), 0.0), 5.0);
	float g = p * f / (4.0 * max(wv.y, 0.12) * up * up * up * up);
	vec3 warm = mix(mix(vec3(1.0, 0.56, 0.26) * 0.62, vec3(0.055, 0.065, 0.085), night), day_tint, daylight);          // 노을의 해, 달, 낮의 해
	return min(g * 1.1, 9.0) * pow(1.0 - overcast, 3.0) * warm;
}
