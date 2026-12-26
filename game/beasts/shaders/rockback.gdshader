shader_type spatial;
render_mode ambient_light_disabled;
// 바위등. 돌판(plate)은 이끼 낀 바위의 그림을, 살갗은 정점 색을 쓴다. 살갗의 A는 돌판 틈에서 열이 새어 나오는 정도다.
#include "res://alley/shaders/common.gdshaderinc"
global uniform vec4 orb;

uniform bool plate = false;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D detail_tex : filter_linear_mipmap_anisotropic, repeat_enable;
instance uniform float heat = 0.0;       // 성이 난 정도
instance uniform float scorch = 0.0;     // 방금 불에 덴 정도

varying vec3 at;
varying vec3 world_pos;

void vertex() {
	at = VERTEX;
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec4 d = texture(detail_tex, plate ? UV : UV * 1.3);
	vec3 nm = vec3(d.xy * 2.0 - 1.0, 0.0) * (plate ? 1.0 : 0.9);
	vec3 n = normalize(TANGENT * nm.x + BINORMAL * nm.y + NORMAL);
	NORMAL = n;
	vec3 wn = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	vec3 wv = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
	vec3 a;
	float ao;
	float rough;
	if (plate) {
		a = texture(albedo_tex, UV).rgb;
		a = mix(vec3(dot(a, vec3(0.33))), a, 0.60) * vec3(0.94, 0.92, 0.88) * COLOR.r;
		ao = d.a * COLOR.g;
		rough = mix(0.6, 1.0, d.b);
	} else {
		float skin = dot(texture(albedo_tex, UV * 1.3).rgb, vec3(0.33));
		a = COLOR.rgb * (0.7 + 3.2 * skin);
		ao = mix(0.55, 1.0, d.a);
		rough = 0.62;
	}
	a = mix(a, vec3(0.012), scorch * 0.5);
	ALBEDO = a * mix(0.6, 1.0, ao);
	ROUGHNESS = rough;
	SPECULAR = 0.3;
	vec3 light = sky_color(normalize(wn + vec3(0.0, 0.4, 0.0))) * 0.7;
	vec3 near = orb.xyz - world_pos;
	light += cave * vec3(1.0, 0.90, 0.74) * orb.w * 0.16 / (1.6 + dot(near, near) * 0.16) * (0.75 + 0.25 * wn.y);
	EMISSION = a * light * ao;
	if (!plate) {
		// 돌판 틈에서 화덕의 숯처럼 붉은 열이 숨 쉬듯 새어 나온다. 살갗이 갈라진 금을 따라 가늘게 비친다
		vec3 q = at * 15.0 + 0.8 * vec3(value_noise(at.yz * 9.0), value_noise(at.zx * 9.0), value_noise(at.xy * 9.0));
		float first = abs(value_noise(q.xz + q.y * 0.7) - 0.5);
		float second = abs(value_noise(q.zy * 2.1 - q.x * 0.9 + 17.0) - 0.5);
		float vein = smoothstep(0.055, 0.0, first) + 0.45 * smoothstep(0.050, 0.0, second);
		float glow = smoothstep(0.24, 0.0, first) * 0.10;
		float breath = 0.72 + 0.28 * sin(TIME * 2.6 + at.z * 4.0);
		float k = COLOR.a * breath * (0.04 + heat);
		EMISSION += (vec3(1.0, 0.20, 0.030) * (vein * 1.5 + glow) + vec3(1.0, 0.55, 0.18) * vein * vein * 0.5) * k;
	}
}
