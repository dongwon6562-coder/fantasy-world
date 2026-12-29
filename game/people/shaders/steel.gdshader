shader_type spatial;
render_mode cull_disabled, ambient_light_disabled;
// 갑옷과 사슬. 쇠는 제 빛깔이 거의 없어 둘레의 하늘과 땅을 비추는 식으로 칠한다. UV는 미터 단위, 정점 색 R 가림.
#include "res://alley/shaders/common.gdshaderinc"

uniform sampler2D weave_tex : filter_linear_mipmap_anisotropic, repeat_enable;      // R 밝기, G 거칠기
uniform sampler2D weave_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tint = vec3(0.30, 0.295, 0.285);
uniform vec3 stain = vec3(0.16, 0.10, 0.065);  // 녹과 그을음
uniform float stain_amount = 0.5;
uniform float tiling = 4.0;
uniform float depth = 1.0;
uniform float dull = 0.0;                      // 닦지 않아 흐려진 정도
uniform float gaps = 0.0;                      // 1이면 고리 사이가 비어 어둡다

uniform float over = 0.0;       // 멀리서 보는 사람 쪽으로 당기는 거리(PersonLook.OVER)
uniform float close = 0.0;                     // 가까이에서도 당기는 몫(PersonLook.CLOSE)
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

void fragment() {
	vec3 look = texture(weave_tex, UV * tiling, 0.4).rgb;
	vec2 nxy = (texture(weave_normal, UV * tiling, 0.4).xy * 2.0 - 1.0) * depth;
	vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
	geo_normal = n;
	if (dot(TANGENT, TANGENT) > 0.5 && dot(BINORMAL, BINORMAL) > 0.5) {
		n += TANGENT * nxy.x + BINORMAL * nxy.y;
	}
	n = normalize(n);
	NORMAL = n;
	float o = max(COLOR.r, 0.10);
	float old = value_noise(local_pos.xy * 21.0 + local_pos.z * 17.0) * 0.6 + value_noise(local_pos.zy * 67.0 + local_pos.x * 31.0) * 0.4;
	float rust = smoothstep(0.50, 0.85, old + (1.0 - o) * 0.30) * stain_amount;
	float solid = mix(1.0, smoothstep(0.10, 0.55, look.r), gaps);
	vec3 c = mix(tint * look.r, stain, rust) * mix(0.25, 1.0, solid);
	ALBEDO = c;
	ROUGHNESS = clamp(look.g + rust * 0.4 + dull, 0.2, 1.0);
	LIGHT_VERTEX += geo_normal * 0.008;
	vec3 wn = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	vec3 r = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, n), 0.0)).xyz;
	vec3 mirror = sky_color(normalize(r + vec3(0.0, 0.10, 0.0)));
	// 거친 쇠일수록 비친 모습이 번진다. 눈높이 아래의 담과 집은 하늘보다 어둡다
	mirror *= mix(0.30, 1.0, smoothstep(0.0, 0.7, r.y));
	mirror = mix(mirror, sky_color(normalize(wn + vec3(0.0, 0.3, 0.0))) * 0.6, ROUGHNESS);
	vec3 bounce = dusk(vec3(0.34, 0.20, 0.13)) * clamp(0.5 - wn.y * 0.6, 0.0, 1.0) * 0.8;
	float edge = pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 5.0);
	EMISSION = (mix(c, vec3(0.6), edge * 0.35 * (1.0 - rust) * solid) * mirror * 1.05 + c * bounce) * pow(o, 1.2) * solid;
}

void light() {
	float d = clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * smoothstep(-0.05, 0.15, dot(geo_normal, LIGHT));
	DIFFUSE_LIGHT += d * ATTENUATION * LIGHT_COLOR / PI * 0.35;
	vec3 h = normalize(LIGHT + VIEW);
	float nh = clamp(dot(NORMAL, h), 0.0, 1.0);
	float a = ROUGHNESS * ROUGHNESS;
	float q = nh * nh * (a * a - 1.0) + 1.0;
	SPECULAR_LIGHT += ALBEDO * a * a / (PI * q * q) * d * 0.5 * ATTENUATION * LIGHT_COLOR;
}
