shader_type spatial;
render_mode specular_disabled, ambient_light_disabled, shadows_disabled, depth_draw_never, cull_disabled;
// 땅에 눌린 발굽 자국과 떨어진 피. 곱하기로 섞으면 iPhone의 렌더러에서 네모가 비쳐서 어두운 색을 얇게 덮는다. INSTANCE_CUSTOM: 종류(0 발굽, 1 피, 2 누웠던 자리), 진하기, 제멋대로의 수
#include "res://forest/shaders/forest.gdshaderinc"
uniform float keen = 0.0;        // 자국을 읽는 눈이 뜨인 정도
varying vec3 mine;

void vertex() {
	mine = INSTANCE_CUSTOM.xyz;
}

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float grain(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

// 갈라진 발굽의 한쪽: 앞이 뾰족하고 뒤가 둥글다. 안쪽이면 음수
float toe(vec2 p, float side) {
	float y = clamp(p.y * 0.55 + 0.5, 0.0, 1.0);
	float wide = 0.40 * pow(1.0 - y * 0.985, 0.55) * pow(min(y * 4.0, 1.0), 0.45);
	float x = p.x * side - 0.45 + 0.30 * y * y;
	return abs(x) - wide;
}

float under(float edge, float soft, float d) { return 1.0 - smoothstep(edge - soft, edge + soft, d); }

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	p.y = -p.y;
	float rough = grain(UV * 9.0 + mine.z * 40.0) - 0.5;
	vec3 tint = vec3(0.0);
	float much = 0.0;
	if (mine.x < 0.5) {
		float d = min(toe(p, 1.0), toe(p, -1.0)) + rough * 0.10;
		float edge = smoothstep(1.0, 0.88, max(abs(p.x), abs(p.y)));
		float deep = under(-0.02, 0.05, d) * edge;
		float wall = deep * smoothstep(-0.20, -0.04, d);      // 파인 벽은 그늘지고 바닥은 눌린 흙이 보인다
		float rim = under(0.09, 0.06, d) * (1.0 - deep) * edge;      // 밀려 올라온 마른 흙
		much = mine.y * max(deep * mix(0.78, 0.94, max(wall, keen)), rim * 0.12);
		tint = mix(mix(vec3(0.030, 0.019, 0.012), vec3(0.010, 0.006, 0.004), max(wall, keen)), vec3(0.20, 0.145, 0.090), rim / max(rim + deep, 0.01));
	} else if (mine.x < 1.5) {
		vec2 q = p * vec2(1.0, 0.8 + 0.5 * mine.z);
		float d = length(q) - 0.26 + rough * 0.85;
		vec2 cell = floor(p * 3.2 + mine.z * 9.0);
		vec2 off = fract(p * 3.2 + mine.z * 9.0) - 0.5 + (vec2(hash(cell), hash(cell + 3.7)) - 0.5) * 0.5;
		float drops = under(0.06 + 0.16 * hash(cell + 1.3), 0.03, length(off)) * step(0.55, hash(cell + mine.z)) * smoothstep(1.0, 0.75, length(p));
		much = max(under(0.0, 0.03, d), drops) * mine.y * 0.93;
		tint = mix(vec3(0.075, 0.0045, 0.003), vec3(0.130, 0.006, 0.004), smoothstep(-0.02, -0.22, d) * 0.6 + keen * 0.6);
	} else {
		float r = length(p) + rough * 0.35;
		much = smoothstep(0.95, 0.35, r) * 0.45 * mine.y * (0.7 + 0.6 * grain(UV * 22.0));
		tint = vec3(0.060, 0.050, 0.026);
	}
	if (mine.x < 0.5 || mine.x > 1.5) {      // 눈 위의 자국은 흙빛 대신 푸른 그늘이다
		tint = mix(tint, SNOW * vec3(0.34, 0.40, 0.52), smoothstep(0.1, 0.5, snow));
	}
	float near = smoothstep(26.0, 17.0, length(VERTEX) * (1.0 - 0.3 * keen));
	ALBEDO = vec3(0.0);               // 얇게 덮는 것은 나무 그림자를 받지 못해 그늘에서 떠 보인다. 볕은 빼고 하늘빛만 받는다
	ALPHA = clamp(much, 0.0, 1.0) * near;
	EMISSION = tint * under_canopy(vec3(0.0, 1.0, 0.0), 0.55) * (mine.x > 0.5 && mine.x < 1.5 ? 2.6 : 1.0);
	ROUGHNESS = 1.0;
}
