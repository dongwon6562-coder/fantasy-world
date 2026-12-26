// 비에 젖은 바닥과 벽이 함께 쓰는 계산. 지붕의 그림(art/weather/weather.py)으로 비가 닿는 곳을 안다.
global uniform float wet;                // 땅이 젖은 정도
global uniform float rain;               // 지금 내리는 비의 세기
global uniform sampler2D roofs : filter_linear, repeat_disable;     // RG 가장 높은 곳의 높이, B 지붕 밑인 정도
global uniform vec4 glint_a;             // 젖은 바닥에 비치는 가까운 등불: 자리, 밝기
global uniform vec4 glint_b;
global uniform vec4 glint_c;
global uniform vec4 my_roof;             // 내가 지은 집: x, z, 돌린 각도, 처마의 높이(지붕이 없으면 아주 낮다)

#include "ripples.gdshaderinc"

const vec2 ROOF_LOW = vec2(-32.0, -64.0);
const vec2 ROOF_SIZE = vec2(102.0, 128.0);

// 그 자리에서 가장 높은 지붕이나 땅의 높이
float roof_height(vec2 at) {
	ivec2 size = textureSize(roofs, 0);
	ivec2 cell = ivec2((at - ROOF_LOW) / ROOF_SIZE * vec2(size));
	if (any(lessThan(cell, ivec2(0))) || any(greaterThanEqual(cell, size))) {
		return -20.0;
	}
	vec2 h = floor(texelFetch(roofs, cell, 0).rg * 255.0 + 0.5);
	return (h.x * 256.0 + h.y) / 65535.0 * 40.0 - 10.0;
}

// 내가 지은 집의 지붕까지 셈한 높이. 크기는 house_model.gd와 같다
float top_height(vec2 at) {
	float top = roof_height(at);
	if (my_roof.w > -50.0) {
		vec2 d = at - my_roof.xy;
		float c = cos(my_roof.z);
		float s = sin(my_roof.z);
		vec2 p = abs(vec2(c * d.x - s * d.y, s * d.x + c * d.y));
		if (p.x < 3.7 && p.y < 3.0) {
			top = max(top, my_roof.w + (2.4 - p.y) * 0.93);
		}
	}
	return top;
}

float shelter(vec2 at) {
	return textureLod(roofs, (at - ROOF_LOW) / ROOF_SIZE, 0.0).b;
}

vec3 glint(vec4 lamp, vec3 at, vec3 mirrored, float sharp) {
	vec3 to = lamp.xyz - at;
	float away = length(to);
	return vec3(1.0, 0.55, 0.22) * lamp.w * pow(max(dot(mirrored, to / away), 0.0), sharp) / (1.0 + away * away * 0.02);
}

// 젖은 바닥에 늘어지는 등불. v는 눈 쪽, n은 법선(세상 기준)
vec3 lamp_glints(vec3 at, vec3 v, vec3 n, float sharp) {
	vec3 r = reflect(-v, n);
	return glint(glint_a, at, r, sharp) + glint(glint_b, at, r, sharp) + glint(glint_c, at, r, sharp);
}
