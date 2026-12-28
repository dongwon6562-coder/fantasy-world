shader_type spatial;
render_mode ambient_light_disabled, fog_disabled, cull_disabled;
// 서리귀의 살갗, 귀, 발톱. 정점 색: RGB 살빛, A 몸이 스스로 가린 정도. 얼음 동굴의 빛만 받는다.
#include "res://icecave/shaders/ice.gdshaderinc"

uniform float part = 0.0;              // 0 살갗, 1 얇은 귀, 2 발톱과 이
instance uniform float lit = 0.4;      // 그 자리에 드는 낮빛
instance uniform float scorch = 0.0;
instance uniform float struck = 0.0;   // 방금 맞은 정도

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec4 d = texture(ice_detail, UV * 1.4);
	vec4 fine = texture(ice_detail, UV * 5.5 + 0.3);
	vec2 bump = (d.xy * 2.0 - 1.0) * 0.30 + (fine.xy * 2.0 - 1.0) * 0.55;
	vec3 face = FRONT_FACING ? NORMAL : -NORMAL;
	vec3 n = part > 1.5 ? face : normalize(face + TANGENT * bump.x + BINORMAL * bump.y);
	NORMAL = n;
	vec3 wn = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	vec3 wv = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
	float ao = COLOR.a;
	vec3 a = COLOR.rgb * (part > 1.5 ? 1.0 : 0.62 + 0.70 * fine.b);
	float rime = part > 1.5 ? 0.0 : smoothstep(0.74, 1.0, wn.y * 0.55 + d.b * 0.55 + (fine.a - 0.5) * 0.4);
	a = mix(a, vec3(0.50, 0.60, 0.66), rime * 0.6);
	a = mix(a, vec3(0.012), scorch * 0.6);
	float rough = part > 1.5 ? 0.30 : mix(0.46, 0.75, rime);
	vec3 light = through_ice(lit * (0.35 + 0.75 * max(wn.y, 0.0))) + vec3(0.0012, 0.0034, 0.0080);
	vec3 near = orb.xyz - at;
	light += orb.w * vec3(0.80, 0.92, 0.95) * 0.15 / (1.8 + dot(near, near) * 0.10);
	vec3 r = reflect(-wv, n);
	float fres = 0.04 + 0.45 * pow(1.0 - clamp(dot(wv, n), 0.0, 1.0), 4.0);
	vec3 mirror = through_ice(lit * (0.15 + 1.8 * smoothstep(0.1, 0.95, r.y))) * fres * (1.0 - rough);
	// 뒤에서 드는 빛 마법에 귀가 붉게 비친다
	vec3 through = vec3(0.0);
	if (part > 0.5 && part < 1.5) {
		vec3 to = normalize(near);
		through = vec3(0.85, 0.20, 0.10) * orb.w * max(dot(-wn, to), 0.0) * 0.30 / (1.0 + dot(near, near) * 0.25);
	}
	ALBEDO = mix(a, vec3(0.8), struck * 0.5) * mix(0.6, 1.0, ao);
	ROUGHNESS = rough;
	SPECULAR = 0.5;
	EMISSION = a * light * ao + mirror * ao + through + vec3(0.25) * struck;
}

void light() {
	float l = dot(NORMAL, LIGHT);
	vec3 c = LIGHT_COLOR * ATTENUATION * (LIGHT_IS_DIRECTIONAL ? 0.0 : 1.0);
	// 얇은 살은 빛이 도는 가장자리가 붉다
	vec3 wrap = clamp(vec3(l) + vec3(0.30, 0.10, 0.06) * (1.0 - abs(l)), 0.0, 1.0);
	DIFFUSE_LIGHT += c * wrap / PI;
	vec3 h = normalize(VIEW + LIGHT);
	float sharp = mix(320.0, 8.0, sqrt(ROUGHNESS));
	SPECULAR_LIGHT += c * pow(max(dot(NORMAL, h), 0.0), sharp) * (sharp + 8.0) / 25.0 * max(l, 0.0) * 0.045 * (1.0 - ROUGHNESS * 0.8);
}
