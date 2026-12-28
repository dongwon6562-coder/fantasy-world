shader_type spatial;
render_mode ambient_light_disabled;
// 자갈길. 정점 색 R이 클수록 돌이 흙과 풀에 묻히고, G는 돌의 밝기다.
#include "common.gdshaderinc"
#include "res://weather/shaders/wet.gdshaderinc"
#include "res://weather/shaders/snow.gdshaderinc"

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D detail_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mud_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mud_detail : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D lightmap : filter_linear, repeat_disable;
uniform sampler2D nightmap : filter_linear, repeat_disable;
uniform sampler2D daymap : filter_linear, repeat_disable;
uniform sampler2D feastmap : filter_linear, repeat_disable;   // 축제의 등불과 모닥불에서 오는 빛
uniform float feasting = 0.0;    // 축제의 빛을 받는 곳이면 1

global uniform vec4 beast;     // 늑대의 자리(x, z), 향한 각도, 땅에 붙은 정도
varying vec3 world_pos;

// 늑대의 배와 발이 가리는 하늘빛. 그늘에서도 땅에 붙어 보이게 한다
float under_beast(vec2 at) {
	vec2 d = at - beast.xy;
	float s = sin(beast.z);
	float c = cos(beast.z);
	vec2 q = vec2(d.x * c - d.y * s, d.x * s + d.y * c);   // x 옆, y 머리 쪽
	float belly = exp(-dot(q * vec2(3.6, 1.75), q * vec2(3.6, 1.75)));
	vec2 paw = vec2(abs(q.x) - 0.10, abs(q.y - 0.02) - 0.40) * 9.0;
	return 1.0 - beast.w * clamp(belly * 0.55 + exp(-dot(paw, paw)) * 0.45, 0.0, 0.85);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec4 d = texture(detail_tex, UV);
	vec4 md = texture(mud_detail, UV * 1.31);
	vec3 stone = texture(albedo_tex, UV).rgb;
	vec3 mud = texture(mud_tex, UV * 1.31).rgb * vec3(0.78, 0.74, 0.62);
	float broad = value_noise(world_pos.xz * 0.8) * 0.6 + value_noise(world_pos.xz * 2.7) * 0.4;
	// 돌 사이 낮은 틈부터 흙이 차오른다
	float m = smoothstep(0.30, 0.62, COLOR.r + (0.62 - d.a) * 0.55 + (broad - 0.5) * 0.35);
	stone *= mix(vec3(0.60, 0.57, 0.54), vec3(0.98, 0.93, 0.86), broad) * COLOR.g;
	vec3 a = mix(stone, mud, m);

	vec2 nxy = mix(d.xy, md.xy, m) * 2.0 - 1.0;
	vec3 nm = vec3(nxy, sqrt(max(1.0 - dot(nxy, nxy), 0.05)));
	vec3 n = normalize(TANGENT * nm.x + BINORMAL * nm.y + NORMAL * nm.z);
	vec3 flat_normal = NORMAL;
	vec3 bump = (INV_VIEW_MATRIX * vec4(n - NORMAL, 0.0)).xyz;
	NORMAL = n;

	float ao = mix(d.a, md.a, m);
	// 발길에 닳은 돌 윗면은 살짝 반들거리고, 군데군데 축축하다
	float damp = smoothstep(0.52, 0.74, value_noise(world_pos.xz * 0.55 + 4.0) * 0.7 + value_noise(world_pos.xz * 1.7) * 0.3);
	float rough = mix(clamp(d.b * 0.82, 0.0, 1.0), 0.95, m);
	rough = mix(rough, rough * 0.55, damp * (1.0 - m));
	a *= 1.0 - 0.32 * damp;
	float soaked = 0.0;
	float pool = 0.0;
	if (wet > 0.01) {
		soaked = wet * (1.0 - shelter(world_pos.xz));
		// 낮은 틈과 움푹한 자리부터 물이 고인다
		float hollow = value_noise(world_pos.xz * 0.42 + 11.0) * 0.62 + value_noise(world_pos.xz * 1.3 + 3.0) * 0.38 + (0.5 - d.a) * 0.34 * (1.0 - m);
		pool = smoothstep(0.50, 0.60, hollow + (soaked - 1.0) * 0.35) * smoothstep(0.2, 0.7, soaked);
		a *= mix(1.0, mix(0.58, 0.46, m), soaked);
		rough = mix(rough, mix(0.20 + 0.16 * d.b, 0.50, m), soaked);
		rough = mix(rough, 0.05, pool);
		n = normalize(mix(n, flat_normal, pool * 0.97));
		if (pool > 0.05 && rain > 0.02) {
			vec2 ring = ripples(world_pos.xz) * rain * pool;
			n = normalize(n + (VIEW_MATRIX * vec4(ring.x, 0.0, ring.y, 0.0)).xyz);
		}
		a *= 1.0 - 0.35 * pool;
		ao = mix(ao, 1.0, pool);
		NORMAL = n;
	}

	float white = 0.0;
	if (snow > 0.01) {
		// 길 가운데는 발길에 다져져 돌머리가 드러나고, 가장자리와 틈에는 눈이 남는다
		float trodden = smoothstep(0.55, 0.10, COLOR.r) * trodden_at(world_pos.xz, broad);
		white = snow_ground(0.5 * broad + 0.5 * (1.0 - d.a) + 0.18, trodden) * (1.0 - smoothstep(0.25, 0.75, shelter(world_pos.xz) + (broad - 0.5) * 0.4));
		vec3 relief = snow_relief(world_pos.xz);
		a = mix(a, SNOW * relief.y * mix(1.0, 0.70, trodden * (1.0 - 0.5 * broad)), white);
		rough = mix(rough, mix(0.85, 0.55, trodden), white);
		ao = mix(ao, 1.0, white * 0.8);
		n = normalize(mix(n, flat_normal + (VIEW_MATRIX * vec4(relief.x, 0.0, relief.z, 0.0)).xyz, white * 0.85));
		NORMAL = n;
		soaked *= 1.0 - white;
		pool *= 1.0 - white;
	}

	vec3 light = baked_light(lightmap, nightmap, daymap, UV2);
	if (feast * feasting > 0.0) {
		light += texture(feastmap, UV2).rgb * feast;
	}
	if (beast.w > 0.01) {
		light *= under_beast(world_pos.xz);
	}
	light *= clamp(1.0 + dot(bump, vec3(0.0, 0.4, 0.0) + sun_direction * 0.6), 0.35, 1.7);
	float open = clamp(dot(light, vec3(0.5)) * 1.6, 0.0, 1.0);

	ALBEDO = a * (1.0 - SNOW_CALM * white) * mix(0.5, 1.0, ao);
	ROUGHNESS = rough;
	SPECULAR = 0.45;
	vec3 wn = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	vec3 wv = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
	if (white > 0.1) {
		ALBEDO += white * snow_glitter(world_pos, wv, length(VERTEX)) * 6.0;
	}
	EMISSION = a * light * ao + sky_reflection(wv, wn, rough, open * ao) * (1.0 + 0.9 * soaked);
	if (soaked > 0.05 && glint_a.w > 0.01) {
		EMISSION += lamp_glints(world_pos, wv, normalize(mix(wn, vec3(0.0, 1.0, 0.0), 0.6)), mix(14.0, 260.0, pool)) * soaked * mix(0.16 * d.a, 0.9, pool);
	}
}
