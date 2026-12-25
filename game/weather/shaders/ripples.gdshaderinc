// 빗방울이 물에 그리는 동그라미.
float drop_ring(vec2 p, float time) {
	vec2 cell = floor(p);
	vec3 h = fract(sin(vec3(dot(cell, vec2(127.1, 311.7)), dot(cell, vec2(269.5, 183.3)), dot(cell, vec2(419.2, 371.9)))) * 43758.5);
	float t = fract(time * 1.3 + h.z);
	float r = length(fract(p) - 0.25 - 0.5 * h.xy) - t * 0.42;
	return sin(r * 46.0) * smoothstep(0.09, 0.0, abs(r)) * (1.0 - t) * (1.0 - t);
}

// 물웅덩이에 떨어진 빗방울의 동그라미. 기울기를 돌려준다
vec2 ripples(vec2 at) {
	vec2 p = at * 5.0;
	vec2 e = vec2(0.06, 0.0);
	float here = drop_ring(p, TIME) + drop_ring(p * 1.37 + 5.3, TIME * 0.9 + 3.0);
	float right = drop_ring(p + e.xy, TIME) + drop_ring((p + e.xy) * 1.37 + 5.3, TIME * 0.9 + 3.0);
	float down = drop_ring(p + e.yx, TIME) + drop_ring((p + e.yx) * 1.37 + 5.3, TIME * 0.9 + 3.0);
	return (vec2(right, down) - here) * 0.55;
}
