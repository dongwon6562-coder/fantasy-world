shader_type spatial;
render_mode ambient_light_disabled, cull_disabled;
// 넓은 땅의 집과 돌로 지은 것. 구운 빛이 없는 대신, 땅에 가까운 데는 흙이 튀고 처마 밑은 그늘지고 오래된 돌은 층마다 빛깔이 다르다.
// 정점 색: R 가림, B 밝기. 모형의 원점은 땅이다.
#include "res://forest/shaders/forest.gdshaderinc"

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D detail_tex : filter_linear_mipmap, repeat_enable;     // 법선 XY, 거칠기, 가림
uniform vec3 tint = vec3(1.0);
uniform float saturation = 1.0;
uniform float roughness_scale = 1.0;
uniform float metal = 0.0;
uniform float moss = 0.0;
uniform float grime = 0.0;             // 밑동에 흙이 튀고 빗물이 흐른 자국
uniform float age = 0.0;               // 돌벽의 얼룩. 넓은 벽이 한 그림의 되풀이로 보이지 않게 한다
uniform float reed = 0.0;              // 짚을 엮은 지붕이면 1. UV.y는 처마에서 용마루로 잰 길이

uniform float gloss = 1.0;             // 하늘이 비치는 정도. 검은 진흙은 낮춰야 희게 뜨지 않는다
uniform float sway = 0.0;              // 바람에 나부끼는 천과 지붕의 풀. 정점 색 G가 흔들리는 정도다

varying vec3 here;
varying vec3 at;

void vertex() {
	here = VERTEX;
	if (sway > 0.0) {
		vec3 from = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		float t = TIME * 2.3 + from.x * 0.55 + from.z * 0.4;
		vec3 blow = vec3(0.26 + 0.20 * sin(t) + 0.09 * sin(t * 2.7 + from.y * 2.0), 0.07 * sin(t * 1.9 + from.y), 0.14 * cos(t * 1.3 + from.y * 1.7));
		VERTEX += transpose(mat3(MODEL_MATRIX)) * blow * COLOR.g * sway;
	}
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = UV;
	float side = here.x + here.z;
	float mid = value_noise(vec2(side * 0.9, here.y * 0.9) + at.xz * 0.05);
	float fine = value_noise(vec2(side * 5.1, here.y * 4.3));
	vec3 t = texture(albedo_tex, uv).rgb;
	vec4 d = texture(detail_tex, uv);
	if (age > 0.9) {          // 같은 그림을 어긋나게 한 번 더 얹어 되풀이를 감춘다
		float swap = smoothstep(0.44, 0.56, value_noise(vec2(side * 0.62, here.y * 0.7) + 21.0) * 0.8 + fine * 0.2);
		vec2 other = uv * vec2(-1.0, 1.0) + vec2(0.37, 0.5);
		vec4 e = texture(detail_tex, other);
		t = mix(t, texture(albedo_tex, other).rgb, swap);
		d = mix(d, vec4(1.0 - e.x, e.yzw), swap);
	}
	float ao = d.a * COLOR.r;
	vec3 stain = vec3(1.0);
	if (reed > 0.5) {
		// 짚은 비탈을 따라 흘러내리고, 한 켜씩 겹쳐 있다
		vec2 q = vec2(UV.x * 1.9, UV.y * 0.42);
		t = mix(texture(albedo_tex, q).rgb, texture(albedo_tex, q * vec2(3.3, 1.7) + 0.31).rgb, 0.45);
		d = texture(detail_tex, q);
		float run = UV.y * 1.1;
		float wave = (value_noise(vec2(UV.x * 2.6, floor(run / 0.40) * 3.7)) - 0.5) * 0.24 + (value_noise(vec2(UV.x * 17.0, floor(run / 0.40))) - 0.5) * 0.12;
		float lap = fract(run / 0.40 + wave);
		float streak = value_noise(vec2(UV.x * 46.0, UV.y * 1.6)) * 0.6 + value_noise(vec2(UV.x * 120.0, UV.y * 3.0)) * 0.4;
		ao = COLOR.r * mix(0.55, 1.0, smoothstep(0.0, 0.16, lap)) * mix(0.72, 1.12, streak);
		stain = mix(vec3(0.62, 0.60, 0.58), vec3(1.12, 1.02, 0.86), smoothstep(0.25, 0.75, mid * 0.7 + fine * 0.3));          // 볕에 바랜 데와 비에 삭은 데
		stain *= mix(0.80, 1.06, smoothstep(0.0, 0.5, lap));
	}
	vec3 a = mix(vec3(dot(t, vec3(0.3, 0.59, 0.11))), t, saturation) * tint * COLOR.b * stain;
	if (age > 0.0) {
		float coarse = value_noise(vec2(side * 0.23, here.y * 0.31) + 7.0) * 0.6 + mid * 0.4;
		float drip = value_noise(vec2(side * 2.2, here.y * 0.16)) * value_noise(vec2(side * 0.5, here.y * 0.1) + 3.0);
		a *= mix(vec3(1.0), mix(vec3(0.70, 0.70, 0.72), vec3(1.34, 1.24, 1.06), smoothstep(0.25, 0.75, coarse)), age);
		a *= 1.0 - 0.45 * age * smoothstep(0.28, 0.55, drip);
	}
	if (grime > 0.0) {
		float splash = smoothstep(1.5, 0.1, here.y + (mid - 0.5) * 1.1 + (fine - 0.5) * 0.4);
		float streak = smoothstep(0.55, 0.85, value_noise(vec2(side * 3.1, here.y * 0.35)));
		a = mix(a, a * vec3(0.62, 0.50, 0.37), grime * splash * 0.85);
		a *= 1.0 - 0.22 * grime * streak;
		a *= mix(vec3(1.0), vec3(1.05, 0.98, 0.88), grime * mid);
	}
	vec3 nm = vec3(d.xy * 2.0 - 1.0, 0.0);
	vec3 flat_n = FRONT_FACING ? NORMAL : -NORMAL;
	vec3 n = normalize(TANGENT * nm.x + BINORMAL * nm.y + flat_n);
	NORMAL = n;
	vec3 wn = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	float up = max((INV_VIEW_MATRIX * vec4(flat_n, 0.0)).y, 0.0);
	float rough = mix(0.45, 1.0, d.b) * roughness_scale;
	float north = clamp(0.5 - wn.z * 0.0 + wn.x * 0.25, 0.0, 1.0);
	float green = moss * smoothstep(0.46, 0.74, mid * 0.45 + fine * 0.3 + up * 0.22 + north * 0.14 + 0.12 * smoothstep(1.2, 0.0, here.y));
	a = mix(a, (0.05 + dot(a, vec3(0.33))) * vec3(0.52, 0.66, 0.22), green);
	float damp = wet * smoothstep(-0.2, 0.5, up + 0.1);
	a *= mix(1.0, 0.58, damp);
	rough = mix(rough, 0.36, damp * (1.0 - reed * 0.7));
	if (snow > 0.01) {
		float white = snow_on(up, mid * 0.5 + fine * 0.5 + 0.15);
		a = mix(a, SNOW, white);
		rough = mix(rough, 0.85, white);
	}
	vec3 light = under_canopy(wn, 0.94) * mix(0.50, 1.0, clamp(here.y * 0.8 + 0.6, 0.0, 1.0));
	vec3 wv = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
	ALBEDO = a * mix(0.65, 1.0, ao) * (1.0 - metal * 0.6);
	// 해의 그림자가 닿지 않는 먼 데서도, 깊은 안쪽이 볕을 받은 듯 환해지지 않게 한다
	ALBEDO *= 1.0 - 0.94 * smoothstep(34.0, 46.0, -VERTEX.z) * (1.0 - smoothstep(0.24, 0.30, COLOR.r));
	ROUGHNESS = rough;
	METALLIC = metal * 0.6;
	SPECULAR = 0.25 * (1.0 - reed) * gloss;
	EMISSION = a * light * ao + sky_reflection(wv, wn, rough, ao) * (1.0 - reed) * gloss;
	if (sway > 0.0) {          // 얇은 천과 풀은 뒤에서 드는 볕이 비친다
		BACKLIGHT = a * 0.9;
		EMISSION += a * sky_color(vec3(0.0, 1.0, 0.0)) * 0.35;
	}
}
