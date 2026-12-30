shader_type spatial;
render_mode cull_back, shadows_disabled;
// 땅에서 솟은 얼음. 밑은 서리로 뿌옇고 끝으로 갈수록 맑고 푸르다
varying vec3 at;
varying float high;

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(12.99, 78.23, 37.71))) * 43758.55);
}

float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	at = VERTEX;
	high = COLOR.r;
}

void fragment() {
	float edge = 1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	float cloud = noise(at * vec3(9.0, 4.0, 9.0)) * 0.6 + noise(at * 27.0) * 0.4;
	float frost = smoothstep(0.55, 0.0, high) * 0.8 + smoothstep(0.55, 0.75, cloud) * 0.35;
	vec3 deep = mix(vec3(0.10, 0.27, 0.36), vec3(0.30, 0.52, 0.62), edge);
	ALBEDO = mix(deep, vec3(0.80, 0.89, 0.94), clamp(frost + edge * edge * 0.5, 0.0, 1.0));
	ROUGHNESS = mix(0.08, 0.65, clamp(frost, 0.0, 1.0));
	SPECULAR = 0.7;
	EMISSION = vec3(0.03, 0.08, 0.11) * (1.0 - frost);
}
