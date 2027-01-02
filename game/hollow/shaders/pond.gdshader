shader_type spatial;
render_mode ambient_light_disabled, depth_draw_never, shadows_disabled;
// 고요한 연못. 정점 색 R은 깊이. 얼음 마법으로 얼린 곳은 player/ice.gd가 그 위에 얼음을 얹는다.
#include "res://forest/shaders/forest.gdshaderinc"
#include "res://country/shaders/water_look.gdshaderinc"
#include "res://weather/shaders/ripples.gdshaderinc"

uniform float open = 0.85;
varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_pos.xz;
	vec3 wave = still_waves(p * 1.6, TIME, 0.55);
	vec2 w = wave.xy;
	if (rain > 0.05) {
		w += ripples(p) * rain * 0.5;
	}
	vec3 wn = normalize(vec3(-w.x, 1.0, -w.y));
	vec3 wv = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
	float f = water_fresnel(dot(wv, wn), wave.z);
	vec3 r = reflect(-wv, wn);
	r.y = abs(r.y);
	vec3 mirror = mirrored_land(r, mirrored_sky(r, wave.z), 0.62, sky_color(vec3(0.0, 1.0, 0.0)) * vec3(0.10, 0.14, 0.075));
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
