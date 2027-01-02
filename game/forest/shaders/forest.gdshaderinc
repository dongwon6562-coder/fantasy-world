// 숲속의 빛. 나무 사이로 새어 드는 햇살은 그림자 대신 식으로 어림한다.
#include "res://alley/shaders/common.gdshaderinc"
#include "res://weather/shaders/snow.gdshaderinc"
global uniform float wet;
global uniform float rain;
global uniform sampler2D dapple_tex : filter_linear_mipmap, repeat_enable;      // 잎 사이로 새는 볕(art/forest/dapple.py), 10m

// 잎 사이로 볕이 드는 정도. open이 1이면 하늘이 트인 곳, 0이면 울창한 나무 밑
float sunbeams(vec3 at, float open) {
	vec2 slope = sun_direction.xz / max(sun_direction.y, 0.28);
	vec2 p = at.xz - slope * at.y + 0.05 * sin(TIME * vec2(0.5, 0.37) + at.xz * 0.4);
	float n = texture(dapple_tex, p * 0.1).r;
	float low = 0.66 - 0.95 * open;
	return smoothstep(low, low + 0.15, n);
}

// 숲이 가리고 남은 하늘빛. 잎에 물들어 조금 푸르다
vec3 under_canopy(vec3 n, float open) {
	vec3 light = sky_color(normalize(n + vec3(0.0, 0.7, 0.0)));
	light = mix(sky_color(vec3(0.0, -1.0, 0.0)), light, clamp(n.y * 0.4 + 0.6, 0.0, 1.0));
	return light * mix(mix(vec3(0.34, 0.40, 0.27), vec3(0.85, 0.95, 0.95), night), vec3(mix(1.0, 1.25, night)), open);
}
