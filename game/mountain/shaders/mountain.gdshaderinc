// 산의 빛. 산이 스스로에게 드리우는 큰 그늘은 해의 길마다 미리 셈해 둔 그림(sunny)에서, 작은 그늘은 실시간 그림자에서 온다.
#include "res://forest/shaders/forest.gdshaderinc"

uniform sampler2D relief_tex : filter_linear_mipmap, repeat_disable;     // 법선 XZ, 하늘이 트인 정도, 길
uniform sampler2D sunny_tex : filter_linear, repeat_disable;             // 볕이 드는 때의 처음과 끝
const vec4 AREA = vec4(-440.0, -270.0, 384.0, 420.0);                    // art/mountain/relief.py의 네모와 같다

vec2 area_uv(vec2 xz) {
	return (xz - AREA.xy) / AREA.zw;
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
