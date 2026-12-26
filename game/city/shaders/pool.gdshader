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
	float wall = smoothstep(0.75, 0.35, ray.y + 0.12 * (value_noise(at * 0.7) - 0.5));
	vec3 mirror = mix(sky_color(ray), dusk(vec3(0.17, 0.13, 0.11)), wall * 0.8);
	vec3 deep = dusk(mix(vec3(0.030, 0.040, 0.026), vec3(0.075, 0.095, 0.085), near));
	float sparkle = pow(max(dot(ray, sun_direction), 0.0), 260.0) * 6.0 * near * (1.0 - overcast) * (1.0 - night);
	ALBEDO = vec3(0.0);
	SPECULAR = 0.0;
	ROUGHNESS = 1.0;
	EMISSION = mix(deep, mirror, f) + sparkle;
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
}
