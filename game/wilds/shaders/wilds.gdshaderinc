// 동쪽 벌판의 땅과 풀이 함께 쓰는 것. 높이와 바닥의 그림은 art/wilds/maps.py가 만든다.
#include "res://forest/shaders/forest.gdshaderinc"

uniform sampler2D height_tex : filter_nearest, repeat_disable;           // 1m마다의 높이
uniform sampler2D relief_tex : filter_linear_mipmap, repeat_disable;     // 법선 XZ, 하늘이 트인 정도, 길
uniform sampler2D cover_tex : filter_linear_mipmap, repeat_disable;      // 낙엽, 맨바위, 젖은 바닥, 나무 사이로 트인 정도
uniform sampler2D sunny_tex : filter_linear, repeat_disable;             // 볕이 드는 때의 처음과 끝
const vec3 AREA = vec3(84.0, -250.0, 520.0);                             // art/wilds/plan.py의 네모와 같다

vec2 area_uv(vec2 xz) {
	return ((xz - AREA.xy) * 2.0 + 0.5) / (AREA.z * 2.0 + 1.0);
}

float height_at(vec2 xz) {
	vec2 p = clamp(xz - AREA.xy, vec2(0.0), vec2(AREA.z - 0.001));
	ivec2 i = ivec2(floor(p));
	vec2 f = p - vec2(i);
	float a = texelFetch(height_tex, i, 0).r, b = texelFetch(height_tex, i + ivec2(1, 0), 0).r;
	float c = texelFetch(height_tex, i + ivec2(0, 1), 0).r, d = texelFetch(height_tex, i + ivec2(1, 1), 0).r;
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

// 해가 하늘의 길에서 어디쯤인가: 0은 동틀 녘, 1은 노을과 달
float sun_time() {
	return clamp((204.0 - degrees(atan(sun_direction.x, -sun_direction.z))) / 180.0, 0.0, 1.0);
}

float in_sun(vec2 uv, float time) {
	vec2 span = texture(sunny_tex, uv).rg * 1.2 - 0.1;
	float lit = smoothstep(span.x - 0.02, span.x + 0.03, time) * smoothstep(span.y + 0.02, span.y - 0.03, time);
	return mix(lit, 1.0, overcast);
}

// 들풀의 빛깔. 땅과 풀잎이 같은 식을 써서 멀리서 풀이 사라져도 색이 이어진다
vec3 meadow(vec2 at) {
	float broad = value_noise(at * 0.021 + 5.0);
	float mid = value_noise(at * 0.085);
	float fine = value_noise(at * 0.41);
	vec3 a = mix(vec3(0.090, 0.112, 0.030), vec3(0.235, 0.190, 0.072), smoothstep(0.25, 0.75, broad * 0.62 + mid * 0.38));
	a = mix(a, vec3(0.150, 0.150, 0.045), smoothstep(0.55, 0.8, mid) * 0.5);
	a = mix(a, dot(a, vec3(0.3, 0.59, 0.11)) * vec3(1.12, 1.0, 0.56), 0.35);
	a *= 0.82 + 0.36 * fine;
	a = mix(a, dot(a, vec3(0.33)) * vec3(1.42, 1.06, 0.58), season.w * 0.8);
	return mix(a, a * vec3(0.72, 1.16, 0.60), season.z * 0.85);
}
