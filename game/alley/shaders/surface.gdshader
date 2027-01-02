shader_type spatial;
render_mode ambient_light_disabled;
// 라이트맵을 쓰는 단단한 물체: 돌담, 회벽, 나무, 기와, 소품.
#include "common.gdshaderinc"
#include "res://weather/shaders/wet.gdshaderinc"
#include "res://weather/shaders/snow.gdshaderinc"

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D detail_tex : filter_linear_mipmap_anisotropic, repeat_enable;   // 법선 XY, 거칠기, 가림
uniform float ajar = 0.0;        // 문이 열린 정도. 닫힌 채로 구운 빛은 열리면 맞지 않는다
uniform sampler2D lightmap : filter_linear, repeat_disable;
uniform sampler2D nightmap : filter_linear, repeat_disable;
uniform sampler2D daymap : filter_linear, repeat_disable;
uniform sampler2D feastmap : filter_linear, repeat_disable;   // 축제의 등불과 모닥불에서 오는 빛
uniform float feasting = 0.0;    // 축제의 빛을 받는 곳이면 1
uniform vec3 tint = vec3(1.0);
uniform float saturation = 1.0;
uniform float normal_depth = 1.0;
uniform float roughness_scale = 1.0;
uniform float metal = 0.0;
uniform float street = -100.0;   // 땅이 이보다 낮지 않은 곳(큰 도시)의 땅 높이
uniform float slated = 0.0;      // 정점 색이 푸른 기와는 붉은 기와 그림에서 잿빛 돌판으로 바꿔 그린다
uniform float grime = 0.0;   // 땅 가까운 곳과 위쪽 면에 끼는 때와 이끼

varying vec3 world_pos;
varying vec3 world_normal;
varying float rained;        // 비가 닿는 정도
varying float open_above;    // 눈이 내려앉을 수 있는 정도

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = MODEL_NORMAL_MATRIX * NORMAL;
	rained = 0.0;
	open_above = 0.0;
	if (max(wet, snow) > 0.01) {
		float top = roof_height(world_pos.xz + normalize(world_normal.xz + vec2(1e-4)) * 0.12);
		open_above = smoothstep(0.45, 0.25, top - world_pos.y);
		rained = wet * open_above * smoothstep(-0.3, 0.4, world_normal.y + 0.25);
	}
}

void fragment() {
	vec3 a = texture(albedo_tex, UV).rgb;
	vec4 d = texture(detail_tex, UV);
	a = mix(vec3(dot(a, vec3(0.3, 0.59, 0.11))), a, saturation) * tint * COLOR.rgb;
	if (slated > 0.0) {
		a = mix(a, vec3(0.50, 0.58, 0.70) * (0.35 + 0.65 * dot(a, vec3(0.45, 0.45, 0.25)) / 0.30) * 0.25, smoothstep(1.2, 1.4, COLOR.b / max(COLOR.r, 0.01)) * slated);
	}

	vec2 side = vec2(world_pos.x + world_pos.z, world_pos.y);
	float broad = value_noise(side * 0.55) * 0.6 + value_noise(side * 1.9) * 0.4;
	a *= mix(1.0, 0.72 + 0.5 * broad, clamp(grime * 1.4, 0.0, 1.0));
	float ground_y = -0.0045 * pow(clamp(-world_pos.z - 14.0, 0.0, 12.0), 2.0) - 0.108 * max(-world_pos.z - 26.0, 0.0);
	ground_y = max(ground_y, street);
	float low = exp(-max(world_pos.y - ground_y, 0.0) * 2.6);
	float moss = grime * smoothstep(0.42, 0.75, broad * 0.75 + low * 0.45 + max(world_normal.y, 0.0) * 0.35 + (1.0 - d.a) * 0.25);
	a = mix(a, a * vec3(0.50, 0.60, 0.27) + vec3(0.006, 0.010, 0.0), moss * 0.8);
	a *= 1.0 - 0.35 * grime * low;

	vec3 nm = vec3(d.xy * 2.0 - 1.0, 0.0);
	nm.xy *= normal_depth;
	nm.z = sqrt(max(1.0 - dot(nm.xy, nm.xy), 0.05));
	vec3 n = normalize(TANGENT * nm.x + BINORMAL * nm.y + NORMAL * nm.z);
	vec3 bump = (INV_VIEW_MATRIX * vec4(n - NORMAL, 0.0)).xyz;
	NORMAL = n;

	vec3 light = baked_light(lightmap, nightmap, daymap, UV2);
	if (feast * feasting > 0.0) {
		light += texture(feastmap, UV2).rgb * feast;
	}
	light = mix(light, dusk(vec3(0.34, 0.20, 0.13)) + vec3(0.05, 0.028, 0.012), ajar);
	light *= clamp(1.0 + dot(bump, vec3(0.0, 0.55, 0.0) + sun_direction * 0.45), 0.35, 1.7);
	float open = clamp(dot(light, vec3(0.5)) * 1.6, 0.0, 1.0);
	float rough = clamp(mix(0.35, 1.0, d.b) * roughness_scale, 0.08, 1.0);

	if (rained > 0.0) {
		float soaked = clamp(rained * (0.65 + 0.7 * broad), 0.0, 1.0);
		a *= mix(1.0, 0.60, soaked);
		rough = mix(rough, rough * 0.38, soaked);
	}
	float white = 0.0;
	if (snow > 0.01 && open_above > 0.01) {
		float up = normalize(world_normal).y;
		float drift = smoothstep(0.30, 0.02, world_pos.y - ground_y + broad * 0.22) * smoothstep(-0.2, 0.0, up);     // 벽 밑에 몰린 눈
		white = max(snow_on(up, 0.55 * broad + 0.45 * (1.0 - d.a) + 0.15), drift * snow) * smoothstep(0.2, 0.8, open_above);
		a = mix(a, SNOW, white);
		rough = mix(rough, 0.85, white);
		d.a = mix(d.a, 1.0, white);
		n = normalize(mix(n, normalize((VIEW_MATRIX * vec4(world_normal, 0.0)).xyz), white * 0.7));
		NORMAL = n;
	}
	ALBEDO = a * (1.0 - SNOW_CALM * white) * mix(0.55, 1.0, d.a);
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = 0.18 + metal * 0.4;
	vec3 wn = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	vec3 wv = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
	EMISSION = a * light * d.a * (1.0 - metal) + sky_reflection(wv, wn, rough, open * d.a) * mix(1.0, 3.0, metal);
}
