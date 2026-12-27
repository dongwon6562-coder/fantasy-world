shader_type spatial;
render_mode ambient_light_disabled, depth_draw_never, shadows_disabled;
// 고요한 연못. 정점 색 R은 깊이. 얼음 마법으로 얼린 곳은 player/ice.gd가 그 위에 얼음을 얹는다.
#include "res://forest/shaders/forest.gdshaderinc"
#include "res://weather/shaders/ripples.gdshaderinc"

uniform float open = 0.85;
varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_pos.xz;
	float t = TIME * 0.22;
	float e = 0.12;
	float here = value_noise(p * 1.3 + t) + value_noise(p * 2.9 - t * 1.4) * 0.5;
	vec2 w = vec2(value_noise((p + vec2(e, 0.0)) * 1.3 + t) + value_noise((p + vec2(e, 0.0)) * 2.9 - t * 1.4) * 0.5, value_noise((p + vec2(0.0, e)) * 1.3 + t) + value_noise((p + vec2(0.0, e)) * 2.9 - t * 1.4) * 0.5) - here;
	w = w / e * 0.022;
	if (rain > 0.05) {
		w += ripples(p) * rain * 0.5;
	}
	vec3 wn = normalize(vec3(-w.x, 1.0, -w.y));
	vec3 wv = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
	float f = 0.03 + 0.97 * pow(1.0 - clamp(dot(wv, wn), 0.0, 1.0), 5.0);
	vec3 r = reflect(-wv, wn);
	r.y = abs(r.y);
	float trees = smoothstep(0.80, 0.30, r.y + 0.22 * (value_noise(p * 0.7 + r.xz * 6.0) - 0.5));
	vec3 mirror = mix(sky_color(r), sky_color(vec3(0.0, 1.0, 0.0)) * vec3(0.09, 0.13, 0.07), trees);
	vec3 deep = under_canopy(vec3(0.0, 1.0, 0.0), open) * vec3(0.022, 0.044, 0.030);
	float body = 0.80 * smoothstep(0.0, 0.8, COLOR.r);
	float cover = clamp(max(body, f), 0.0, 1.0);
	ALBEDO = vec3(0.0);
	SPECULAR = 0.0;
	ROUGHNESS = 1.0;
	EMISSION = mix(deep, mirror, f / max(max(body, f), 0.001));
	ALPHA = cover * smoothstep(0.0, 0.05, COLOR.r);
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
}
