shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, depth_draw_always, alpha_to_coverage_and_one, specular_disabled;   // 깊이를 남겨 뒤에 가려진 잎은 그리지 않는다
// 떡갈나무와 깊은 숲 큰 나무의 잎(골목의 foliage와 같은 식). INSTANCE_CUSTOM: 하늘이 트인 정도, 나무마다 다른 색. far가 1이면 줄기까지 한 장에 든 먼 그림이다.
#include "res://alley/shaders/common.gdshaderinc"
#include "res://weather/shaders/snow.gdshaderinc"

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform float far = 0.0;
uniform vec3 tint = vec3(1.0);
uniform vec3 dry_tint = vec3(1.25, 1.05, 0.55);
uniform float dry_amount = 0.22;
uniform float translucency = 0.6;
uniform float day_calm = 0.15;          // 낮에 풋빛을 이만큼 가라앉힌다
uniform float ambient = 1.0;
uniform float normal_depth = 0.7;
uniform float alpha_boost = 1.0;
uniform float sway = 0.05;
uniform float through = 0.7;
uniform float card_fade = 0.22;
uniform float falls = 1.0;              // 가을에 물들고 겨울에 지는 잎이면 1
uniform sampler2D detail_tex : hint_normal, filter_linear_mipmap, repeat_enable;     // 잎 한 장 한 장이 보는 쪽
uniform sampler2D twig_tex : source_color, filter_linear_mipmap, repeat_enable;     // 잎이 진 자리에 남는 잔가지
uniform float scaffold = 0.0;           // 잎 속에 숨는 성긴 가지면 1. 잎이 지면 잔가지 그림이 대신한다
uniform float grassy = 0.0;             // 풀이면 1. 눈이 쌓이면 절반 넘게 묻힌다
uniform float woody = 0.0;              // 줄기와 가지면 1. 위쪽에만 눈이 얹힌다
uniform float withers = 0.0;            // 겨울에 스러지는 꽃과 이삭이면 1
global uniform float wet;
global uniform float rain;

varying float ao;
varying float vary_color;
varying float high;
varying float tree;
varying vec3 world_pos;

void vertex() {
	VERTEX *= step(season.w * withers, 0.98) * step(season.y * scaffold, 0.55) * step(COLOR.b * grassy, 1.0 - 0.62 * smoothstep(0.2, 0.9, snow)) * step(season.y * falls * COLOR.b, 0.46);      // 잔가지는 잎보다 성기다
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float gust = 0.55 + 0.6 * rain + 0.45 * sin(TIME * 0.45 + w.x * 0.12 + w.z * 0.09);
	vec2 wave = vec2(sin(TIME * 1.7 + w.x * 1.3 + w.y * 0.9 + COLOR.b * 6.0), cos(TIME * 1.35 + w.z * 1.1 + COLOR.b * 5.0));
	VERTEX.xz += wave * gust * sway * COLOR.g;
	ao = mix(COLOR.r, 1.0, 0.6 * season.y * falls);
	vary_color = COLOR.b;
	high = COLOR.g;
	tree = INSTANCE_CUSTOM.y;
	world_pos = w;
}

void fragment() {
	vec4 t = texture(albedo_tex, UV, -0.7);
	vec4 d = vec4(texture(detail_tex, UV, -0.3).xy, 0.9, 1.0);
	// 멀리서 잎이 사라지지 않도록 투명도 경계를 화면 크기에 맞춘다
	vec2 texel = UV * vec2(textureSize(albedo_tex, 0));
	float lod = max(0.0, 0.5 * log2(max(dot(dFdx(texel), dFdx(texel)), dot(dFdy(texel), dFdy(texel)))));
	float alpha = t.a * (1.0 + max(lod - 0.7, 0.0) * 0.07 * alpha_boost);
	float twig = 0.0;
	float wood = far * step(t.g * 0.98, t.r);          // 먼 그림에서 줄기는 붉은 기가 돈다
	if (season.y * falls > 0.0) {       // 잎은 무리 지어 지고, 그 자리에 앙상한 잔가지가 남는다
		float still = smoothstep(-0.05, 0.05, value_noise(world_pos.xz * 5.0 + world_pos.y * 7.0) + 0.3 * vary_color - season.y * 1.45 + 0.05);
		vec4 bare = texture(twig_tex, UV, -0.5) * vec4(1.0, 1.0, 1.0, 1.0 - far);
		alpha *= max(still, wood);
		bare.a *= 1.0 + lod * 0.35;
		twig = step(alpha, bare.a);
		alpha = max(alpha, bare.a);
		t.rgb = mix(t.rgb, bare.rgb, twig);
	}
	if (grassy > 0.5 && snow > 0.01) {       // 밑동은 눈에 묻혀 있다
		alpha *= smoothstep(0.02, 0.10, high + 0.02 - snow * (0.16 + 0.34 * value_noise(world_pos.xz * 4.3)));
	}
	// 옆에서 본 카드는 종잇장처럼 보이므로 지운다
	vec3 face = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	alpha *= smoothstep(card_fade * 0.6 * (1.0 - 0.7 * far), card_fade + 0.001, abs(dot(face, VIEW)));
	alpha = clamp((alpha - 0.5) / max(fwidth(alpha), 0.001) + 0.5, 0.0, 1.0);
	if (alpha < 0.05) {
		discard;
	}
	ALPHA = alpha;

	vec3 a = t.rgb * mix(tint, vec3(1.15), twig);
	a = mix(a, a * dry_tint, smoothstep(0.45, 1.0, vary_color) * dry_amount);
	a *= 0.94 + 0.12 * fract(vary_color * 7.3);
	a *= mix(vec3(0.82, 0.92, 0.80), vec3(1.22, 1.12, 0.78), tree);
	a = mix(a, vec3(dot(a, vec3(0.3, 0.59, 0.11))) * vec3(0.80, 0.86, 0.62), day_calm * daylight);

	float grey = dot(a, vec3(0.3, 0.59, 0.11));
	if (season.x > 0.0 && falls > 0.0) {
		vec3 leaf = mix(vec3(1.95, 1.02, 0.16), vec3(1.90, 0.50, 0.14), smoothstep(0.35, 0.75, vary_color * 0.6 + value_noise(world_pos.xz * 0.35) * 0.5));
		a = mix(a, grey * leaf * 1.25, season.x * falls * (1.0 - twig) * (1.0 - wood) * smoothstep(0.0, 0.5, season.x * 1.4 - 0.4 * value_noise(world_pos.xz * 1.7)));
	}
	if (falls + woody < 0.5) {
		a = mix(a, grey * vec3(1.35, 1.10, 0.66), season.w * (0.55 + 0.35 * high));
	}
	a = mix(a, grey * vec3(0.92, 1.28, 0.42) * 1.15, season.z * 0.6 * (1.0 - woody));

	a = mix(a, vec3(dot(a, vec3(0.3, 0.59, 0.11))) * mix(vec3(1.06, 0.98, 0.72), vec3(0.50, 0.60, 0.66), night), (1.0 - daylight) * mix(0.38, 0.72, night));          // 어두우면 눈이 잎의 푸른빛을 잘 못 본다
	a *= 1.0 - 0.22 * wet;

	vec2 nxy = d.xy * 2.0 - 1.0;
	vec3 base = FRONT_FACING ? NORMAL : -NORMAL;   // 뒷면이라고 뒤집힌 법선을 되돌린다
	vec3 n = normalize(base + (TANGENT * nxy.x + BINORMAL * nxy.y) * normal_depth);
	NORMAL = n;
	vec3 wn = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;

	float white = 0.0;
	if (snow > 0.01) {
		white = snow_on(mix(clamp(wn.y * 0.55 + 0.22, 0.0, 1.0), wn.y, woody), value_noise(world_pos.xz * 6.0 + world_pos.y * 9.0) + 0.10) * mix(mix(0.55 - 0.20 * high, 0.22, grassy), 0.95, woody);
		a = mix(a, SNOW, white);
	}
	// 해를 등진 쪽에서 보면 잎을 뚫고 온 어두운 빛만 보인다
	float facing = smoothstep(-0.6, 0.6, dot(n, VIEW));
	float shade = cloud_shade(world_pos.xz, length(VERTEX));
	ALBEDO = a * shade * (1.0 - SNOW_CALM * white) * mix(0.6, 1.0, ao) * mix(vec3(0.95, 1.0, 0.48) * through, vec3(1.0), max(facing, white));
	ROUGHNESS = clamp(d.b, 0.35, 1.0);
	BACKLIGHT = a * shade * vec3(1.02, 0.98, 0.40) * translucency * ao * (1.0 - twig);
	vec3 amb = mix(sky_color(vec3(0.0, -1.0, 0.0)), sky_color(normalize(wn + vec3(0.0, 0.6, 0.0))), clamp(wn.y * 0.5 + 0.6, 0.0, 1.0));
	EMISSION = a * amb * ao * ambient * 0.75;
}
