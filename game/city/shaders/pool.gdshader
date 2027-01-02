shader_type spatial;
render_mode ambient_light_disabled, shadows_disabled;
// 해자와 분수의 물. 해자의 물은 깊고 잔잔하고, 분수의 물은 떨어지는 물줄기에 늘 일렁인다.
#include "res://alley/shaders/common.gdshaderinc"
#include "res://weather/shaders/ripples.gdshaderinc"

const vec2 FOUNTAIN = vec2(-13.5, -221.0);
global uniform float rain;
varying vec3 world_pos;
varying vec3 world_normal;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = MODEL_NORMAL_MATRIX * NORMAL;
}

vec2 waves(vec2 p) {
	vec2 e = vec2(0.10, 0.0);
	float here = value_noise(p);
	return vec2(value_noise(p + e.xy) - here, value_noise(p + e.yx) - here) / e.x;
}

void fragment() {
	vec2 at = world_pos.xz;
	float t = TIME;
	vec2 from = at - FOUNTAIN;
	float near = smoothstep(7.0, 5.0, length(from));        // 분수에 담긴 물인가
	vec2 w = waves(at * 0.9 + vec2(t * 0.10, t * 0.06)) * 0.035 + waves(at * 2.7 - vec2(t * 0.21, -t * 0.16)) * 0.022;
	float still = value_noise(at * vec2(0.06, 0.22) + vec2(t * 0.02, 0.0));          // 바람이 닿은 곳과 잔잔한 곳
	w = mix(w * mix(0.6, 2.6, smoothstep(0.35, 0.75, still)), w, near);
	float r = length(from);
	w += near * (waves(at * 5.0 + vec2(-t * 1.3, t * 1.1)) * 0.09 + from / max(r, 0.01) * sin(r * 13.0 - t * 7.0) * 0.07 * smoothstep(0.0, 0.8, r));
	if (rain > 0.05) {
		w += ripples(at) * rain * 0.5;
	}
	vec3 wn = normalize(vec3(-w.x, 1.0, -w.y));
	vec3 wv = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
	float f = 0.03 + 0.97 * pow(1.0 - clamp(dot(wv, wn), 0.0, 1.0), 5.0);
	vec3 ray = reflect(-wv, wn);
	ray.y = abs(ray.y);
	// 해자에는 성벽이, 분수에는 둘레의 집들이 어둡게 비친다
	float wall = smoothstep(mix(0.50, 0.75, near), mix(0.38, 0.35, near), ray.y + 0.12 * (value_noise(at * 0.7) - 0.5) + 0.05 * (value_noise(vec2(at.x * 0.55, 3.0)) - 0.5) * (1.0 - near));
	vec3 lit = dusk(vec3(0.5));          // 둘레의 밝기. dusk()는 낮에 빛깔을 지우므로 물의 빛깔은 따로 곱한다
	vec3 walls = mix(lit * vec3(0.21, 0.19, 0.11) * (0.55 + 0.9 * value_noise(vec2(at.x * 0.8 + w.x * 9.0, 5.0))), dusk(vec3(0.17, 0.13, 0.11)), near);
	vec3 mirror = mix(sky_color(ray), walls, wall * 0.8);
	vec3 deep = mix(lit * vec3(0.050, 0.078, 0.034), dusk(vec3(0.075, 0.095, 0.085)), near);
	f = mix(min(f * 1.5 + 0.06, 1.0), f, near);
	float duck = (1.0 - near) * smoothstep(0.50, 0.60, value_noise(at * vec2(0.20, 0.34) + 11.0) * 0.6 + value_noise(at * 1.3) * 0.28 + value_noise(at * 6.0) * 0.12);          // 고인 물에 뜬 개구리밥
	float sparkle = pow(max(dot(ray, sun_direction), 0.0), 260.0) * 6.0 * near * (1.0 - overcast) * (1.0 - night);
	ALBEDO = vec3(0.0);
	SPECULAR = 0.0;
	ROUGHNESS = 1.0;
	EMISSION = mix(mix(deep, mirror, f), lit * vec3(0.20, 0.30, 0.055) * (0.55 + 0.9 * value_noise(at * 23.0)), duck * 0.85) + sparkle;
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
}
