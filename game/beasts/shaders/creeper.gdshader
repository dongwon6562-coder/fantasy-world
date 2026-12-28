shader_type spatial;
render_mode ambient_light_disabled, fog_disabled;
// 서리지네의 껍질과 살. 정점 색: R 가림, G 마디 사이의 무른 살, B 서리가 앉을 만한 정도, A 껍질의 밝기
// 마디마다의 값(INSTANCE_CUSTOM): x 방금 맞은 정도, y 불에 달아 무른 정도, z 마디마다 다른 빛깔
#include "res://icecave/shaders/ice.gdshaderinc"

uniform float lit = 0.4;               // 그 자리에 드는 낮빛
uniform float pulse = 0.0;             // 살 속의 빛이 밝아진 정도
uniform float pale = 0.0;              // 다리처럼 옅은 조각
uniform bool single = false;           // 낱개로 그리는 조각은 마디마다의 값이 없다
uniform vec4 state = vec4(0.0);

varying vec4 mine;
varying vec3 body_up;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	mine = single ? state : INSTANCE_CUSTOM;
	body_up = normalize((MODEL_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
}

void fragment() {
	vec4 d = texture(ice_detail, UV * 1.9 + mine.z * 7.0);
	vec4 fine = texture(ice_detail, UV * 6.5 + 0.3);
	vec2 bump = (d.xy * 2.0 - 1.0) * 0.55 + (fine.xy * 2.0 - 1.0) * 0.45;
	float soft = COLOR.g;
	vec3 n = normalize(NORMAL + (TANGENT * bump.x + BINORMAL * bump.y) * mix(0.55, 0.9, soft));
	NORMAL = n;
	vec3 wn = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	vec3 wv = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
	float ao = COLOR.r;
	float tone = COLOR.a;
	// 껍질: 검푸른 바탕에 가장자리로 갈수록 뿔빛
	vec3 dark = mix(vec3(0.010, 0.016, 0.026), vec3(0.036, 0.034, 0.036), tone) * (0.75 + 0.5 * d.b);
	vec3 horn = vec3(0.190, 0.105, 0.052) * (0.65 + 0.6 * d.b);
	float worn = smoothstep(0.40, 0.62, abs(UV.x) * 0.86 + (d.b - 0.5) * 0.25);
	vec3 a = mix(dark, horn * 0.8, mix(worn * 0.55, 0.85, pale));
	vec3 flesh = vec3(0.085, 0.105, 0.120) * (0.6 + 0.6 * d.b);
	a = mix(a, flesh, soft);
	float frost = smoothstep(0.74, 1.02, COLOR.b * 0.80 + (d.a - 0.5) * 0.9 + (value_noise(UV * 5.0 + mine.z * 30.0) - 0.5) * 0.75) * smoothstep(-0.1, 0.7, wn.y) * (1.0 - soft) * (1.0 - mine.y);
	a = mix(a, vec3(0.56, 0.68, 0.76), frost * 0.85);
	float rough = mix(mix(0.22, 0.42, fine.b), 0.85, frost);
	rough = mix(rough, 0.35, soft);

	vec3 light = 0.75 * through_ice(lit * (0.15 + 0.75 * max(wn.y, 0.0))) + vec3(0.0012, 0.0034, 0.0080);
	vec3 near = orb.xyz - at;
	light += orb.w * vec3(0.80, 0.92, 0.95) * 0.15 / (1.8 + dot(near, near) * 0.10);
	vec3 r = reflect(-wv, n);
	float fres = 0.05 + 0.50 * pow(1.0 - clamp(dot(wv, n), 0.0, 1.0), 4.0);
	vec3 mirror = through_ice(lit * (0.15 + 2.6 * smoothstep(0.1, 0.95, r.y))) * fres * (1.0 - rough) * (1.0 - frost);
	float beat = 0.72 + 0.28 * sin(TIME * 2.4 + mine.z * 40.0);
	vec3 inside = vec3(0.10, 0.62, 0.90) * soft * (0.035 + 0.55 * pulse) * beat * (0.5 + 0.9 * ao);
	vec3 ember = vec3(1.0, 0.26, 0.05) * mine.y * smoothstep(0.35, 0.75, d.b * 0.6 + fine.b * 0.5) * 0.9;
	ALBEDO = mix(a, vec3(0.75), mine.x * 0.6) * mix(0.6, 1.0, ao);
	ROUGHNESS = rough;
	SPECULAR = 0.5;
	EMISSION = a * light * ao + mirror * ao + inside + ember + vec3(0.30, 0.36, 0.40) * mine.x;
}

void light() {
	float l = max(dot(NORMAL, LIGHT), 0.0);
	vec3 c = LIGHT_COLOR * ATTENUATION * (LIGHT_IS_DIRECTIONAL ? 0.0 : 1.0);
	DIFFUSE_LIGHT += c * l / PI;
	vec3 h = normalize(VIEW + LIGHT);
	float sharp = mix(320.0, 8.0, sqrt(ROUGHNESS));
	SPECULAR_LIGHT += c * pow(max(dot(NORMAL, h), 0.0), sharp) * (sharp + 8.0) / 25.0 * l * 0.075 * (1.0 - ROUGHNESS * 0.8);
}
