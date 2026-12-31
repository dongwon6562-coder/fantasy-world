shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, fog_disabled;
// 동굴 안에 고인 물. 천장의 구멍으로 드는 빛이 잔물결에 부서지고, 가까이서는 바닥이 비친다.
#include "res://alley/shaders/common.gdshaderinc"
global uniform vec3 sunshine;
global uniform vec4 orb;
uniform vec3 hole = vec3(0.0);      // 구멍의 자리
varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec2 slope(vec2 p) {
	vec2 e = vec2(0.08, 0.0);
	float c = value_noise(p);
	return vec2(value_noise(p + e.xy) - c, value_noise(p + e.yx) - c) / e.x;
}

void fragment() {
	float t = TIME;
	vec2 w = slope(at.xz * 0.9 + vec2(t * 0.10, t * 0.07)) * 0.030 + slope(at.xz * 2.7 - vec2(t * 0.16, -t * 0.12)) * 0.016;
	float ring = length(at.xz - hole.xz);          // 떨어지는 물방울의 둥근 물결
	w += normalize(at.xz - hole.xz + 0.001) * sin(ring * 9.0 - t * 5.0) * 0.030 * exp(-ring * 0.55);
	vec3 n = normalize(vec3(-w.x, 1.0, -w.y));
	vec3 v = normalize(CAMERA_POSITION_WORLD - at);
	float f = 0.03 + 0.97 * pow(1.0 - clamp(dot(v, n), 0.0, 1.0), 5.0);
	vec3 r = reflect(-v, n);
	vec3 day = sunshine * 0.5 + grey_sky(1.0) * 0.6 + vec3(0.10, 0.15, 0.30) * night;
	// 되비친 눈길이 구멍 쪽을 향하면 밝다
	vec3 to = hole - at;
	float along = max(dot(normalize(to), r), 0.0);
	float open = smoothstep(0.93, 0.995, along);
	vec3 mirror = day * (0.012 + 0.75 * open);
	float glow = max(orb.w, 0.0) / (1.0 + 3.0 * dot(orb.xyz - at, orb.xyz - at));
	mirror += vec3(0.8, 0.9, 1.0) * glow * pow(max(dot(normalize(orb.xyz - at), r), 0.0), 60.0) * 3.0;
	vec3 deep = vec3(0.010, 0.030, 0.028) * (0.25 + day * 2.2 * exp(-ring * 0.12));
	float cover = clamp(0.46 + f, 0.0, 0.96);
	ALBEDO = mix(deep, mirror, f / cover);
	ALPHA = cover;
}
