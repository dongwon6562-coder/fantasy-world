shader_type canvas_item;
// 눈에 든 모래: 굵은 얼룩과 잔 알갱이가 가장자리에서부터 걷힌다
uniform float much = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec2 at = UV * vec2(2.16, 1.0);
	float rough = noise(at * 5.0) * 0.55 + noise(at * 13.0) * 0.30 + noise(at * 40.0) * 0.15;
	float away = length((UV - 0.5) * vec2(1.6, 1.7));
	float smear = smoothstep(0.95 - 0.85 * much, 1.45 - 0.70 * much, away + rough * 0.75);
	float grain = step(0.985 - 0.02 * much, hash(floor(at * 190.0))) * much;
	COLOR = vec4(mix(vec3(0.24, 0.18, 0.11), vec3(0.40, 0.32, 0.21), rough), clamp(smear * 0.92 + grain * 0.7, 0.0, 0.95) * smoothstep(0.0, 0.25, much));
}
