shader_type spatial;
render_mode ambient_light_disabled;
// 들판 너머 지평선까지의 먼 땅. 밭과 숲의 얼룩, 먼 산의 바위와 눈.
#include "res://alley/shaders/common.gdshaderinc"
#include "res://weather/shaders/snow.gdshaderinc"
#include "plain.gdshaderinc"

uniform sampler2D relief : filter_linear_mipmap, repeat_disable;          // 북쪽 먼 산의 기울기(rg)와 패인 정도(b)

varying vec3 at;
varying vec3 way;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	way = NORMAL;
}

void fragment() {
	// 북쪽 산은 모형보다 촘촘한 결을 그림에서 읽는다
	vec2 q = (at.xz - vec2(-900.0, -3700.0)) / vec2(3900.0, 2800.0);
	vec2 rim = min(q, 1.0 - q);
	float carved = smoothstep(0.0, 0.08, min(rim.x, rim.y));
	vec3 r = texture(relief, q).rgb;
	vec2 lean = r.rg * 2.0 - 1.0;
	vec3 up = normalize(mix(normalize(way), vec3(lean.x, sqrt(max(1.0 - dot(lean, lean), 0.02)), lean.y), carved));
	float dip = mix(0.5, r.b, carved);
	float mid = value_noise(at.xz * 0.021 + 3.0);
	float fine = value_noise(at.xz * 0.09);
	vec3 a = plain_color(at);
	// 동쪽 벌판과 맞닿은 데는 벌판의 누런 풀빛으로 이어진다
	vec2 off = max(vec2(90.0, -1810.0) - at.xz, at.xz - vec2(2144.0, 2870.0));
	float close = smoothstep(520.0, 40.0, length(max(off, vec2(0.0))));
	vec3 straw = mix(vec3(0.112, 0.120, 0.040), vec3(0.215, 0.180, 0.072), smoothstep(0.25, 0.75, mid * 0.62 + value_noise(at.xz * 0.085) * 0.38));
	straw = mix(straw, a, season.w * 0.7 + snow * 0.3);
	a = mix(a, straw * mix(vec3(1.0), vec3(0.72, 1.16, 0.60), season.z * 0.85), close * 0.85);
	float bare = smoothstep(0.86, 0.72, up.y + (fine - 0.5) * 0.15) * smoothstep(60.0, 130.0, at.y);
	a = mix(a, vec3(0.17, 0.16, 0.15) * (0.6 + 0.8 * fine), bare);
	float white = smoothstep(210.0 - 190.0 * snow, 290.0 - 190.0 * snow, at.y + (mid - 0.5) * 90.0) * smoothstep(0.55, 0.8, up.y + (fine - 0.5) * 0.3);
	// 북쪽 산지(art/wilds/north.py)의 둘레는 그 땅과 같은 높이에서 눈이 시작된다
	float north = smoothstep(-760.0, -1000.0, at.z) * smoothstep(-900.0, -300.0, at.x);
	float high = at.y + 26.0 * (value_noise(at.xz * 0.019) - 0.5);
	a = mix(a, vec3(0.20, 0.195, 0.185) * (0.7 + 0.6 * fine), north * smoothstep(94.0, 126.0, high));
	white = max(white, north * smoothstep(126.0, 150.0, high) * smoothstep(0.62, 0.80, up.y + (fine - 0.5) * 0.22 + (0.5 - dip) * 0.55));
	a = mix(a, mix(vec3(0.72, 0.76, 0.84), vec3(0.43, 0.455, 0.50), north), white);
	a *= mix(0.62, 1.12, smoothstep(0.1, 0.75, dip) * carved + 0.8 * (1.0 - carved));
	NORMAL = normalize((VIEW_MATRIX * vec4(up, 0.0)).xyz);
	ALBEDO = a * (1.0 - 0.3 * overcast);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = a * sky_color(normalize(up + vec3(0.0, 0.6, 0.0)));
}
