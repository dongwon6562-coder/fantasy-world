shader_type spatial;
render_mode cull_disabled, ambient_light_disabled;
// 천과 가죽. UV는 미터 단위라 올의 굵기가 어디서나 같다. 정점 색 R 가림.
#include "res://alley/shaders/common.gdshaderinc"

uniform sampler2D weave_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D weave_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tint = vec3(0.60, 0.53, 0.42);
uniform vec3 stain = vec3(0.40, 0.31, 0.20);   // 때가 탄 색
uniform float stain_amount = 0.4;
uniform float flour = 0.0;                     // 밀가루 자국
uniform float tiling = 25.0;
uniform float depth = 0.8;
uniform float rough = 0.9;
uniform float sheen = 0.25;                    // 잔털에 걸리는 빛
uniform float through = 0.0;                   // 얇은 천을 뚫고 오는 빛

uniform float over = 0.0;                      // 멀리서 보는 사람 쪽으로 당기는 거리(PersonLook.OVER)
uniform float close = 0.0;                     // 가까이에서도 당기는 몫(PersonLook.CLOSE)
uniform float mud = 0.0;                       // 땅에 가까운 자락에 묻은 흙
uniform float faded = 0.0;                     // 볕과 빨래에 바랜 정도

varying vec3 local_pos;
varying vec3 geo_normal;

void vertex() {
	local_pos = VERTEX;
	if (over > 0.0) {
		vec3 way = (CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz) * mat3(MODEL_MATRIX) - VERTEX;
		float far = length(way);
		VERTEX += way / far * over * max(close, smoothstep(3.5, 6.0, far));
	}
}

float blotch(vec3 p) {
	return value_noise(p.xy + p.z * 0.7) * 0.6 + value_noise(p.zy * 2.3 + 7.0 + p.x) * 0.4;
}

void fragment() {
	float w = texture(weave_tex, UV * tiling, 0.6).r;
	vec2 nxy = (texture(weave_normal, UV * tiling, 0.6).xy * 2.0 - 1.0) * depth;
	// 올이 화소만큼 가늘어지면 물결무늬가 생기므로 그 전에 고르게 지운다
	float span = max(length(dFdx(UV)), length(dFdy(UV))) * tiling;
	float fine = 1.0 - smoothstep(0.004, 0.016, span);
	float mean = textureLod(weave_tex, UV * tiling, 7.0).r;
	w = mix(mean, w, fine);
	nxy *= fine;
	// 올이 화소보다 가늘어지는 거리에서도 천으로 보이게, 굵은 실마디와 잔구김을 한 겹 더 얹는다
	float slub = texture(weave_tex, UV * tiling * vec2(0.23, 0.17) + 0.37, 0.8).r;
	slub = mix(mean, slub, 1.0 - smoothstep(0.018, 0.070, span));
	float worn = texture(weave_tex, UV * tiling * 0.041 + 0.11, 1.0).r;
	vec2 crease = texture(weave_normal, UV * tiling * vec2(0.13, 0.11), 3.5).xy * 2.0 - 1.0;
	nxy += crease * depth * 0.28;
	w = mix(w, slub, 0.45);
	vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
	geo_normal = n;
	if (dot(TANGENT, TANGENT) > 0.5 && dot(BINORMAL, BINORMAL) > 0.5) {   // UV가 뭉개진 곳은 접선이 없다
		n += TANGENT * nxy.x + BINORMAL * nxy.y;
	}
	NORMAL = normalize(n);
	float o = max(COLOR.r, 0.12);
	float grime = smoothstep(0.42, 0.80, blotch(local_pos * 9.0) * 0.55 + blotch(local_pos * 34.0) * 0.45 + (1.0 - o) * 0.18);
	vec3 c = mix(tint, stain, grime * stain_amount) * (0.52 + 0.9 * w) * (0.78 + 0.44 * worn);
	float dust = smoothstep(0.45, 0.85, blotch(local_pos * 11.0 + 3.0) * 0.45 + blotch(local_pos * 47.0) * 0.30 + blotch(local_pos * 190.0) * 0.25) * flour;
	c = mix(c, vec3(0.80, 0.76, 0.69), dust * 0.75);
	if (faded > 0.0) {
		float light = dot(c, vec3(0.3, 0.59, 0.11));
		c = mix(c, mix(vec3(light), c, 0.62) * vec3(1.45, 1.36, 1.22) + 0.010, faded * smoothstep(0.25, 0.85, blotch(local_pos * 3.1 + 5.0) * 0.6 + blotch(local_pos * 14.0) * 0.25 + clamp((INV_VIEW_MATRIX * vec4(geo_normal, 0.0)).y, 0.0, 1.0) * 0.3));
	}
	if (mud > 0.0) {
		float low = local_pos.y + (blotch(local_pos * 7.0) - 0.5) * 0.30 + (blotch(local_pos * 31.0) - 0.5) * 0.12;
		c = mix(c, vec3(0.105, 0.078, 0.052) * (0.75 + 0.5 * w), mud * (1.0 - smoothstep(0.02, 0.42, low)));
	}
	c = calm_in_sun(c);
	ALBEDO = c;
	ROUGHNESS = rough;
	LIGHT_VERTEX += n * 0.008;
	vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	vec3 oo = pow(vec3(o), vec3(1.05, 1.2, 1.3));   // 접힌 곳은 천의 색으로 물든다
	vec3 bounce = dusk(vec3(0.34, 0.20, 0.13)) * clamp(0.5 - wn.y * 0.6, 0.0, 1.0);
	EMISSION = c * (sky_color(normalize(wn + vec3(0.0, 0.35, 0.0))) * vec3(0.52, 0.54, 0.50) + bounce) * oo;
}

void light() {
	float nl = dot(NORMAL, LIGHT);
	float gl = dot(geo_normal, LIGHT);
	float d = clamp(nl, 0.0, 1.0) * smoothstep(-0.05, 0.15, gl);
	vec3 e = LIGHT_COLOR / PI;
	DIFFUSE_LIGHT += d * ATTENUATION * e;
	DIFFUSE_LIGHT += through * clamp(-gl, 0.0, 1.0) * vec3(1.0, 0.75, 0.5) * e * ATTENUATION;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	SPECULAR_LIGHT += sheen * rim * d * ATTENUATION * e * ALBEDO * 2.0;
	float nh = clamp(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0, 1.0);
	float a = ROUGHNESS * ROUGHNESS;
	float q = nh * nh * (a * a - 1.0) + 1.0;
	SPECULAR_LIGHT += 0.04 * a * a / (PI * q * q) * d * 0.25 * ATTENUATION * LIGHT_COLOR;
}
