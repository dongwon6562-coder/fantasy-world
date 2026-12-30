shader_type spatial;
render_mode cull_disabled, ambient_light_disabled;
// 왕과 귀족의 옷: 무늬를 짜 넣은 비단, 금실로 수놓은 띠, 이삭과 왕관을 흩뿌린 망토. UV는 미터 단위, 정점 색 R 가림.
// 무늬 그림(gilt)은 art/castle/robe_art.py가 그린다.
#include "res://alley/shaders/common.gdshaderinc"

uniform sampler2D weave_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D weave_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D gilt_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform int mode = 0;                          // 0 짜 넣은 무늬, 1 수놓은 띠(UV.x 길이, UV.y 폭 0~1), 2 흩뿌린 무늬
uniform vec3 tint = vec3(0.02, 0.035, 0.13);
uniform vec3 gilt = vec3(0.035, 0.06, 0.20);   // 무늬의 빛깔
uniform vec3 lining = vec3(0.0);               // 안감. 0이면 겉감과 같다
uniform vec2 repeat = vec2(0.16, 0.22);        // 무늬 하나의 크기(미터)
uniform float gold = 0.0;                      // 무늬가 금실인 정도
uniform float sheen = 1.0;                     // 벨벳의 결에 걸리는 빛
uniform float tiling = 22.0;
uniform float over = 0.0;
uniform float close = 0.0;

varying vec3 geo_normal;
varying float metal;

void vertex() {
	if (over > 0.0) {
		vec3 way = (CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz) * mat3(MODEL_MATRIX) - VERTEX;
		float far = length(way);
		VERTEX += way / far * over * max(close, smoothstep(3.5, 6.0, far));
	}
}

float mark(vec2 uv) {
	if (mode == 1) {
		return texture(gilt_tex, uv, -0.5).r;
	}
	if (mode == 0) {
		return texture(gilt_tex, uv / repeat, -0.5).b;
	}
	vec2 cell = uv / repeat;
	cell.x += 0.5 * mod(floor(cell.y), 2.0);
	vec2 inside = fract(cell);
	return textureGrad(gilt_tex, clamp((inside - 0.5) * 1.75 + 0.5, 0.0, 1.0), dFdx(uv / repeat) * 1.2, dFdy(uv / repeat) * 1.2).g;
}

void fragment() {
	vec2 meters = mode == 1 ? UV * vec2(0.07) : UV;
	float w = texture(weave_tex, meters * tiling, 0.6).r;
	vec2 nxy = (texture(weave_normal, meters * tiling, 0.6).xy * 2.0 - 1.0) * 0.5;
	float g = mark(UV);
	float step_ = mode == 1 ? 0.012 : 0.0011;
	vec2 rise = vec2(mark(UV + vec2(step_, 0.0)) - mark(UV - vec2(step_, 0.0)), mark(UV + vec2(0.0, step_)) - mark(UV - vec2(0.0, step_)));
	float near = 1.0 - smoothstep(0.0009, 0.0035, length(fwidth(meters)));
	nxy -= rise * vec2(1.0, -1.0) * (gold > 0.0 ? 0.55 : 0.22) * near;
	vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
	geo_normal = n;
	if (dot(TANGENT, TANGENT) > 0.5 && dot(BINORMAL, BINORMAL) > 0.5) {
		n += TANGENT * nxy.x + BINORMAL * nxy.y;
	}
	n = normalize(n);
	NORMAL = n;
	float o = max(COLOR.r, 0.12);
	bool inner = !FRONT_FACING && dot(lining, vec3(1.0)) > 0.0;
	metal = inner ? 0.0 : g * gold;
	// 금실은 가는 올이 나란히 누워 결이 보인다
	float thread = 0.72 + 0.5 * mix(0.5, texture(weave_tex, meters * tiling * vec2(2.2, 0.6)).r, near);
	vec3 c = inner ? lining : mix(tint, gilt * mix(1.0, thread, gold), g);
	c *= 0.62 + 0.70 * w;
	ALBEDO = calm_in_sun(c);
	ROUGHNESS = mix(0.85, 0.36, metal);
	LIGHT_VERTEX += geo_normal * 0.008;
	vec3 wn = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	vec3 oo = pow(vec3(o), vec3(1.05, 1.2, 1.3));
	vec3 bounce = dusk(vec3(0.34, 0.20, 0.13)) * clamp(0.5 - wn.y * 0.6, 0.0, 1.0);
	vec3 sky = sky_color(normalize(wn + vec3(0.0, 0.35, 0.0)));
	// 벨벳은 비스듬히 볼수록 밝다
	float graze = pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 2.5) * sheen * (1.0 - metal);
	EMISSION = c * (sky * vec3(0.52, 0.54, 0.50) + bounce) * oo * (1.0 + graze * 2.2);
	if (metal > 0.02) {
		vec3 r = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, n), 0.0)).xyz;
		EMISSION += gilt * sky_color(normalize(r + vec3(0.0, 0.25, 0.0))) * mix(0.35, 1.0, smoothstep(-0.1, 0.6, r.y)) * 1.1 * metal * o;
	}
}

void light() {
	float nl = dot(NORMAL, LIGHT);
	float d = clamp(nl, 0.0, 1.0) * smoothstep(-0.05, 0.15, dot(geo_normal, LIGHT));
	vec3 e = LIGHT_COLOR / PI;
	float nv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	DIFFUSE_LIGHT += d * ATTENUATION * e * (1.0 + sheen * (1.0 - metal) * pow(1.0 - nv, 3.0) * 2.0);
	float nh = clamp(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0, 1.0);
	float a = ROUGHNESS * ROUGHNESS;
	float q = nh * nh * (a * a - 1.0) + 1.0;
	SPECULAR_LIGHT += mix(vec3(0.04), ALBEDO, metal) * a * a / (PI * q * q) * d * mix(0.25, 0.8, metal) * ATTENUATION * LIGHT_COLOR;
}
