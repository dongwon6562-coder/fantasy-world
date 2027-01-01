shader_type spatial;
// 그리핀 깃 망토: 큰 깃을 기와처럼 아래에서 위로 겹쳐 꿰맨 모습. 깃 하나마다 대, 결, 짙은 끝이 있다
render_mode cull_disabled;

uniform vec3 pale = vec3(0.40, 0.275, 0.145);
uniform vec3 deep = vec3(0.13, 0.072, 0.034);
uniform vec2 size = vec2(0.060, 0.072);   // 깃의 폭과 줄 사이

varying vec3 rest;

void vertex() {
	rest = VERTEX;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5);
}

// 그 줄의 깃 하나: (가로 -1~1, 위에서 아래로 0~1, 깃의 번호, 있음)
vec4 feather(vec2 at, float row) {
	float shift = mod(row, 2.0) * 0.5 + (hash(vec2(row, 3.0)) - 0.5) * 0.12;
	float col = floor(at.x / size.x + shift);
	float id = hash(vec2(col, row));
	float x = (fract(at.x / size.x + shift) - 0.5) * 2.0 + (id - 0.5) * 0.10;
	float down = (row * size.y - at.y) / (size.y * (2.05 + id * 0.16));
	float half_wide = 1.14 * sqrt(max(1.0 - pow(max(down, 0.0), 3.4), 0.0));
	return vec4(x / max(half_wide, 0.02), down, id, step(abs(x), half_wide) * step(0.0, down) * step(down, 1.0));
}

float lift(vec2 at, out vec4 one) {
	float top = ceil(at.y / size.y);
	one = vec4(0.0, 0.9, 0.5, 0.0);
	float high = 0.0;
	// 위의 줄이 아래 줄을 덮는다: 가장 높은 줄부터 찾는다
	for (int i = 3; i >= 0; i--) {
		vec4 f = feather(at, top + float(i));
		if (f.w > 0.5) {
			one = f;
			high = f.y * 0.55 + (1.0 - f.x * f.x) * 0.30 - smoothstep(0.10, 0.0, abs(f.x)) * 0.10;
			break;
		}
	}
	return high;
}

void fragment() {
	float round_ = atan(rest.x, rest.z) * 0.30;
	vec2 at = vec2(round_, rest.y);
	vec4 one;
	vec4 other;
	float h = lift(at, one);
	float e = 0.0016;
	float hx = lift(at + vec2(e, 0.0), other) - h;
	float hy = lift(at + vec2(0.0, e), other) - h;
	vec3 across = normalize(cross(vec3(0.0, 1.0, 0.0), NORMAL) + vec3(0.0001));
	vec3 upward = normalize(cross(NORMAL, across));
	NORMAL = normalize(NORMAL - (across * hx + upward * hy) * 1.9);
	float barb = sin((one.y * 74.0 - abs(one.x) * 15.0) + one.z * 20.0) * 0.5 + 0.5;
	float split = smoothstep(0.93, 1.0, sin(one.y * 9.0 - abs(one.x) * 3.2 + one.z * 37.0)) * smoothstep(0.35, 1.0, abs(one.x));
	float band = smoothstep(0.58, 0.96, one.y + abs(one.x) * 0.10 + (one.z - 0.5) * 0.10);
	vec3 color = mix(pale * mix(0.72, 1.18, one.z), deep, band * 0.86);
	color = mix(color, deep, smoothstep(0.34, 0.50, one.y) * smoothstep(0.62, 0.52, one.y) * 0.40);   // 깃 가운데의 흐린 띠
	color *= mix(0.80, 1.06, barb) * mix(1.0, 0.55, split);
	color = mix(color, vec3(0.62, 0.50, 0.34), smoothstep(0.070, 0.030, abs(one.x)) * (1.0 - one.y * 0.7) * 0.75);
	color *= mix(0.42, 1.0, smoothstep(0.30, 0.62, one.y));      // 위의 깃이 드리운 그늘
	ALBEDO = color;
	ROUGHNESS = mix(0.50, 0.70, barb);
	SPECULAR = 0.35;
}
