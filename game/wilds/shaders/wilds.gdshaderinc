// 동쪽 벌판의 땅과 풀이 함께 쓰는 것. 높이와 바닥의 그림은 art/wilds/maps.py가 만든다.
#include "res://forest/shaders/forest.gdshaderinc"

#ifdef COUNTRY
#include "res://country/shaders/country.gdshaderinc"
#else
uniform sampler2D height_tex : filter_nearest, repeat_disable;           // 1m마다의 높이
uniform sampler2D relief_tex : filter_linear_mipmap, repeat_disable;     // 법선 XZ, 하늘이 트인 정도
uniform sampler2D path_tex : filter_linear_mipmap, repeat_disable;       // 길(0.5m)
uniform sampler2D crop_tex : filter_linear, repeat_disable;              // 밭: 밭둑에서 안쪽으로 들어온 정도, 무엇을 심었나(여덟로 나눈 값), 이랑의 방향
uniform sampler2D cover_tex : filter_linear_mipmap, repeat_disable;      // 낙엽, 맨바위, 젖은 바닥, 나무 사이로 트인 정도
uniform sampler2D sunny_tex : filter_linear, repeat_disable;             // 볕이 드는 때의 처음과 끝, 땅의 빛깔(0.5보다 밝으면 하얀 백악, 어두우면 보랏빛 꽃)
const vec4 AREA = vec4(64.0, -1810.0, 2080.0, 6032.0);                    // art/wilds/region.py의 네모와 같다

#endif
const vec3 MARSH = vec3(1720.0, 176.0, 128.0);                         // 안개 늪의 가운데와 둘레

// 늪에 든 정도
float marsh_at(vec2 xz) {
#ifdef COUNTRY
	return fen_at(xz);
#endif
	return smoothstep(MARSH.z, MARSH.z * 0.72, distance(xz, MARSH.xy));
}

#ifndef COUNTRY
vec2 area_uv(vec2 xz) {
	return (xz - AREA.xy + 0.5) / (AREA.zw + 1.0);
}

vec2 path_uv(vec2 xz) {
	return ((xz - AREA.xy) * 2.0 + 0.5) / (AREA.zw * 2.0 + 1.0);
}

// 밭에 심은 것: x 들어온 정도, y 종류(1 밀, 2 그루터기, 3 갈아 놓은 밭, 4 푸성귀, 5 풀밭), z 이랑의 방향
vec3 crop_at(vec2 xz) {
	vec3 c = textureLod(crop_tex, area_uv(xz), 0.0).rgb;
	vec2 own = texelFetch(crop_tex, ivec2(clamp(floor(xz - AREA.xy + 0.5), vec2(0.0), AREA.zw)), 0).gb;
	return vec3(c.r, floor(own.x * 8.0 + 0.5), own.y * 3.14159);
}

vec4 form_at(vec2 xz) {
	return texture(relief_tex, area_uv(xz));
}

vec4 cover_at(vec2 xz) {
	return texture(cover_tex, area_uv(xz));
}

float path_at(vec2 xz) {
	return texture(path_tex, path_uv(xz)).r;
}

vec3 tint_at(vec2 xz) {
	return vec3(1.0);
}

// 풀이 끊기는 높이가 북쪽 산지보다 얼마나 높은가
float treeline(vec2 xz) {
	return 0.0;
}
#endif

// 이랑을 가로지르는 자리(m)
float across(vec2 xz, float turn) {
	return xz.y * cos(turn) - xz.x * sin(turn) + 0.10 * sin(dot(xz, vec2(cos(turn), sin(turn))) * 0.35);
}

// 여문 밀의 빛깔. 봄에는 푸르다
vec3 wheat(vec2 at) {
	float broad = value_noise(at * 0.03 + 9.0);
	float mid = value_noise(at * 0.17);
	vec3 a = mix(vec3(0.188, 0.136, 0.046), vec3(0.262, 0.198, 0.080), broad * 0.6 + mid * 0.4);
	return mix(a, vec3(0.115, 0.165, 0.035) * (0.8 + 0.4 * mid), season.z * 0.92);
}

#ifndef COUNTRY
float height_at(vec2 xz) {
	vec2 p = clamp(xz - AREA.xy, vec2(0.0), AREA.zw - 0.001);
	ivec2 i = ivec2(floor(p));
	vec2 f = p - vec2(i);
	float a = texelFetch(height_tex, i, 0).r, b = texelFetch(height_tex, i + ivec2(1, 0), 0).r;
	float c = texelFetch(height_tex, i + ivec2(0, 1), 0).r, d = texelFetch(height_tex, i + ivec2(1, 1), 0).r;
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}
#endif

// 북쪽 산지: 풀이 끊기고 돌밭이 되는 정도(x), 여름에도 녹지 않는 눈이 덮인 정도(y)
vec2 alpine(vec3 at) {
	float high = at.y - treeline(at.xz) + 26.0 * (value_noise(at.xz * 0.019) - 0.5) + 12.0 * (value_noise(at.xz * 0.11) - 0.5);
	return vec2(smoothstep(94.0, 126.0, high), smoothstep(126.0, 150.0, high));
}

// 해가 하늘의 길에서 어디쯤인가: 0은 동틀 녘, 1은 노을과 달
float sun_time() {
	return clamp((204.0 - degrees(atan(sun_direction.x, -sun_direction.z))) / 180.0, 0.0, 1.0);
}

#ifndef COUNTRY
float in_sun(vec2 uv, float time) {
	vec2 span = texture(sunny_tex, uv).rg * 1.2 - 0.1;
	float lit = smoothstep(span.x - 0.02, span.x + 0.03, time) * smoothstep(span.y + 0.02, span.y - 0.03, time);
	return mix(lit, 1.0, overcast);
}
#endif

#ifndef COUNTRY
// 하얀 백악이 드러난 정도(x), 보랏빛 꽃이 덮은 정도(y)
vec2 tone_at(vec2 uv, float lod) {
	float tone = textureLod(sunny_tex, uv, lod).b;
	return vec2(smoothstep(0.56, 0.80, tone), smoothstep(0.46, 0.18, tone));
}
#endif

const vec3 CHALK = vec3(0.60, 0.58, 0.52);

// 보랏빛 꽃의 빛깔. 옛 전쟁의 들(남쪽)에서는 붉은 양귀비가 풀 사이에 핀다
vec3 heather(vec2 at) {
	float mid = value_noise(at * 0.13 + 3.0);
	if (at.y > 2760.0) {
		float dots = smoothstep(0.30, 0.62, value_noise(at * 3.1) * 0.6 + mid * 0.45);
		return mix(vec3(0.120, 0.125, 0.036), mix(vec3(0.330, 0.028, 0.012), vec3(0.460, 0.060, 0.018), mid), dots) * (0.8 + 0.4 * value_noise(at * 0.9)) * (1.0 - 0.75 * season.w);
	}
	return mix(vec3(0.185, 0.085, 0.235), vec3(0.270, 0.120, 0.250), mid) * (0.75 + 0.5 * value_noise(at * 0.9)) * (1.0 - 0.75 * season.w);
}

// 들풀의 빛깔. 땅과 풀잎이 같은 식을 써서 멀리서 풀이 사라져도 색이 이어진다
vec3 meadow(vec2 at) {
	float broad = value_noise(at * 0.021 + 5.0);
	float mid = value_noise(at * 0.085);
	float fine = value_noise(at * 0.41);
	vec3 a = mix(vec3(0.060, 0.102, 0.022), vec3(0.158, 0.162, 0.052), smoothstep(0.25, 0.80, broad * 0.62 + mid * 0.38));
	a = mix(a, vec3(0.120, 0.142, 0.036), smoothstep(0.55, 0.8, mid) * 0.5);
	a = mix(a, dot(a, vec3(0.3, 0.59, 0.11)) * vec3(1.02, 1.03, 0.50), 0.35);
	a *= 0.82 + 0.36 * fine;
	a = mix(a, dot(a, vec3(0.33)) * vec3(1.42, 1.06, 0.58), season.w * 0.8);
	return mix(a, a * vec3(0.72, 1.16, 0.60), season.z * 0.85) * tint_at(at);
}
