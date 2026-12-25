shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, depth_draw_always, alpha_to_coverage_and_one, specular_disabled;   // 깊이를 남겨 뒤에 가려진 잎은 그리지 않는다
// 잎과 풀. 정점 색: R 가림, G 바람에 흔들리는 정도, B 포기마다 다른 색.
#include "common.gdshaderinc"

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D detail_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 tint = vec3(1.0);
uniform vec3 dry_tint = vec3(1.25, 1.05, 0.55);
uniform float dry_amount = 0.5;
uniform float translucency = 0.6;
uniform float day_calm = 0.15;          // 낮에 풋빛을 이만큼 가라앉힌다
uniform float ambient = 1.0;
uniform float normal_depth = 0.7;
uniform float alpha_boost = 1.0;
uniform float sway = 0.05;
uniform float through = 0.7;
uniform float card_fade = 0.0;
global uniform float wet;
global uniform float rain;

varying float ao;
varying float vary_color;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float gust = 0.55 + 0.6 * rain + 0.45 * sin(TIME * 0.45 + w.x * 0.12 + w.z * 0.09);
	vec2 wave = vec2(sin(TIME * 1.7 + w.x * 1.3 + w.y * 0.9 + COLOR.b * 6.0), cos(TIME * 1.35 + w.z * 1.1 + COLOR.b * 5.0));
	VERTEX.xz += wave * gust * sway * COLOR.g;
	ao = COLOR.r;
	vary_color = COLOR.b;
}

void fragment() {
	vec4 t = texture(albedo_tex, UV, -0.7);
	vec4 d = texture(detail_tex, UV);
	// 멀리서 잎이 사라지지 않도록 투명도 경계를 화면 크기에 맞춘다
	vec2 texel = UV * vec2(textureSize(albedo_tex, 0));
	float lod = max(0.0, 0.5 * log2(max(dot(dFdx(texel), dFdx(texel)), dot(dFdy(texel), dFdy(texel)))));
	float alpha = t.a * (1.0 + max(lod - 0.7, 0.0) * 0.07 * alpha_boost);
	// 옆에서 본 카드는 종잇장처럼 보이므로 지운다
	vec3 face = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	alpha *= smoothstep(card_fade * 0.6, card_fade + 0.001, abs(dot(face, VIEW)));
	alpha = clamp((alpha - 0.5) / max(fwidth(alpha), 0.001) + 0.5, 0.0, 1.0);
	if (alpha < 0.05) {
		discard;
	}
	ALPHA = alpha;

	vec3 a = t.rgb * tint;
	a = mix(a, a * dry_tint, smoothstep(0.45, 1.0, vary_color) * dry_amount);
	a *= 0.9 + 0.2 * fract(vary_color * 7.3);
	a = mix(a, vec3(dot(a, vec3(0.3, 0.59, 0.11))) * vec3(0.80, 0.86, 0.62), day_calm * daylight);

	a *= 1.0 - 0.22 * wet;

	vec2 nxy = d.xy * 2.0 - 1.0;
	vec3 base = FRONT_FACING ? NORMAL : -NORMAL;   // 뒷면이라고 뒤집힌 법선을 되돌린다
	vec3 n = normalize(base + (TANGENT * nxy.x + BINORMAL * nxy.y) * normal_depth);
	NORMAL = n;
	vec3 wn = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;

	// 해를 등진 쪽에서 보면 잎을 뚫고 온 어두운 빛만 보인다
	float facing = smoothstep(-0.6, 0.6, dot(n, VIEW));
	ALBEDO = a * mix(0.6, 1.0, ao) * mix(vec3(0.95, 1.0, 0.48) * through, vec3(1.0), facing);
	ROUGHNESS = clamp(d.b, 0.35, 1.0);
	BACKLIGHT = a * vec3(1.02, 0.98, 0.40) * translucency * ao;
	vec3 amb = mix(sky_color(vec3(0.0, -1.0, 0.0)), sky_color(normalize(wn + vec3(0.0, 0.6, 0.0))), clamp(wn.y * 0.5 + 0.6, 0.0, 1.0));
	EMISSION = a * amb * ao * ambient * 0.75;
}
