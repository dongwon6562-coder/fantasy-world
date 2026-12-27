shader_type spatial;
render_mode ambient_light_disabled;
// 피부. 빛이 살 속에서 번지는 느낌을 색마다 다른 폭의 경계로 흉내 낸다(붉은빛이 가장 멀리 번진다).
#include "res://alley/shaders/common.gdshaderinc"
#include "res://people/shaders/face.gdshaderinc"

uniform sampler2D color_tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D orm_tex : filter_linear_mipmap;   // R 골, G 거칠기, B 붉은 기
uniform sampler2D pore_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float pore_tiling = 52.0;
uniform float pore_depth = 0.55;
uniform float normal_depth = 2.4;
uniform float relief = 0.9;       // 사진에 담긴 잔주름, 잡티, 실핏줄을 얼마나 또렷하게 할지
uniform float ambient = 1.0;
uniform float over = 0.0;         // 멀리서 보는 사람 쪽으로 당기는 거리(PersonLook.OVER)
uniform vec3 tint = vec3(0.86, 0.85, 0.83);

varying vec3 smooth_normal;
varying float thin;
varying float occ;

void vertex() {
	face_move(VERTEX_ID, VERTEX, NORMAL);
	if (over > 0.0) {
		vec3 way = (CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz) * mat3(MODEL_MATRIX) - VERTEX;
		float far = length(way);
		VERTEX += way / far * over * smoothstep(3.5, 6.0, far);
	}
}

void fragment() {
	vec3 c = texture(color_tex, UV).rgb;
	vec3 wide = max(textureLod(color_tex, UV, 5.0).rgb, 0.02);
	vec3 fine = clamp(c / wide, 0.35, 1.8);
	c *= pow(mix(vec3(dot(fine, vec3(0.3, 0.5, 0.2))), fine, 0.55), vec3(relief)) * tint;
	vec3 orm = texture(orm_tex, UV).rgb;
	occ = COLOR.r;
	thin = COLOR.g;
	vec2 n1 = texture(normal_tex, UV).xy * 2.0 - 1.0;
	vec2 n2 = (texture(pore_tex, UV * pore_tiling).xy * 2.0 - 1.0) * pore_depth;
	vec2 nxy = n1 * normal_depth + n2;
	smooth_normal = normalize(NORMAL + (TANGENT * n1.x + BINORMAL * n1.y) * 0.3);
	NORMAL = normalize(NORMAL + TANGENT * nxy.x + BINORMAL * nxy.y);
	LIGHT_VERTEX += smooth_normal * 0.022;   // 굴곡진 얼굴에 얼룩 그림자가 생기지 않게 띄운다
	float root = 1.0 - smoothstep(0.03, 0.09, c.g);   // 머리밑은 번들거리지 않는다
	c = calm_in_sun(c);
	ALBEDO = c;
	ROUGHNESS = mix(orm.g, 0.95, root);
	vec3 wn = (INV_VIEW_MATRIX * vec4(smooth_normal, 0.0)).xyz;
	vec3 wv = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
	vec3 wd = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	// 가려진 곳도 살을 지나온 붉은빛은 남는다
	vec3 o = pow(vec3(occ), vec3(0.75, 1.15, 1.25)) * mix(1.0, orm.r, 0.7);
	vec3 up = sky_color(normalize(wn + vec3(0.0, 0.35, 0.0)));
	vec3 bounce = dusk(vec3(0.34, 0.20, 0.13)) * clamp(0.5 - wn.y * 0.6, 0.0, 1.0);
	EMISSION = c * (up * vec3(0.72, 0.70, 0.60) + bounce * 1.4) * o * ambient + sky_reflection(wv, wd, ROUGHNESS, occ * occ) * 0.7 * (1.0 - root);
}

float ggx(float nh, float r) {
	float a = r * r;
	a *= a;
	float d = nh * nh * (a - 1.0) + 1.0;
	return a / (PI * d * d);
}

void light() {
	float nl = dot(NORMAL, LIGHT);
	float sl = dot(smooth_normal, LIGHT);
	vec3 wrap = vec3(0.24, 0.13, 0.09);
	vec3 l = clamp((mix(vec3(nl), vec3(sl), vec3(0.75, 0.35, 0.2)) + wrap) / (1.0 + wrap), 0.0, 1.0);
	l *= mix(l, vec3(1.0), 0.45);                       // 경계를 부드럽게 눕힌다
	vec3 sh = pow(vec3(ATTENUATION), vec3(0.86, 1.03, 1.08));
	vec3 energy = LIGHT_COLOR / PI;
	DIFFUSE_LIGHT += l * sh * energy;
	// 귀와 콧방울은 뒤에서 온 빛이 비친다
	float back = pow(clamp(dot(-LIGHT, normalize(VIEW - NORMAL * 0.3)), 0.0, 1.0), 2.0) + 0.25 * clamp(-sl, 0.0, 1.0);
	DIFFUSE_LIGHT += thin * back * vec3(1.0, 0.22, 0.09) * energy * 0.6 * ATTENUATION;
	vec3 h = normalize(LIGHT + VIEW);
	float nh = clamp(dot(NORMAL, h), 0.0, 1.0);
	float nv = clamp(dot(NORMAL, VIEW), 0.02, 1.0);
	float f = 0.028 + 0.972 * pow(1.0 - clamp(dot(VIEW, h), 0.0, 1.0), 5.0);
	float n2 = clamp(nl, 0.0, 1.0);
	float k = ROUGHNESS * ROUGHNESS * 0.5;
	float vis = 0.25 / ((n2 * (1.0 - k) + k) * (nv * (1.0 - k) + k));
	float spec = mix(ggx(nh, ROUGHNESS), ggx(nh, ROUGHNESS * 0.62), 0.25) * vis * f * n2;
	SPECULAR_LIGHT += spec * 0.65 * ATTENUATION * LIGHT_COLOR;
}
