shader_type spatial;
render_mode ambient_light_disabled, depth_draw_never, shadows_disabled;
// 얕은 개울물. 정점 색: R 깊이, G 물가에서 떨어진 정도. UV는 물길을 따라 잰 미터.
#include "forest.gdshaderinc"
#include "res://country/shaders/water_look.gdshaderinc"
#include "res://weather/shaders/ripples.gdshaderinc"

uniform float open = 0.7;
uniform float broad = 0.0;          // 1이면 들판의 넓은 강. 숲의 개울보다 깊고 바닥이 덜 비친다
varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float t = TIME * 0.75;
	vec3 wave = running_waves(UV, vec2(1.0, 0.0), TIME, 1.25 * mix(1.0, gust_at(world_pos.xz * 1.7, TIME), broad));
	vec2 w = wave.xy;
	float rough = wave.z;
	if (rain > 0.05) {
		w += ripples(world_pos.xz) * rain * 0.5;
	}
	vec3 wn = normalize(vec3(-w.x, 1.0, -w.y));
	vec3 n = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
	vec3 wv = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
	float f = water_fresnel(dot(wv, wn), rough);
	vec3 r = reflect(-wv, wn);
	r.y = abs(r.y);
	// 물에는 하늘과 물가에 선 나무의 어두운 그늘이 함께 비친다
	vec3 mirror = mirrored_land(r, mirrored_sky(r, rough), mix(0.50, 0.16, broad), sky_color(vec3(0.0, 1.0, 0.0)) * vec3(0.11, 0.155, 0.085));
	vec3 sparkle = sun_glint(wv, w, rough) * sunbeams(world_pos, open);
	// 물살이 센 곳과 물가의 흰 거품
	vec2 q = UV * vec2(1.3, 3.4) + w * 2.4 + vec2(-t * 1.2, 0.0);
	float strands = 1.0 - abs(value_noise(q) * 2.0 - 1.0);                  // 물살을 따라 늘어지는 가는 줄
	strands *= 1.0 - abs(value_noise(q * vec2(2.3, 2.9) + 7.0) * 2.0 - 1.0);
	float ice = snow * smoothstep(0.30, 0.16, COLOR.r + 0.22 * (value_noise(world_pos.xz * 1.9) - 0.5));       // 물가에 낀 살얼음
	float shore = smoothstep(0.34, 0.02, COLOR.r);
	float foam = smoothstep(0.70 - 0.32 * shore, 0.96 - 0.2 * shore, strands) * smoothstep(0.0, 0.08, COLOR.r) * (0.22 + 0.5 * shore);
	vec3 deep = under_canopy(vec3(0.0, 1.0, 0.0), open) * vec3(0.030, 0.050, 0.030);
	float body = mix(0.66 * COLOR.r, 0.95 * (1.0 - exp(-3.4 * COLOR.r)), broad);
	ALBEDO = vec3(0.0);
	SPECULAR = 0.0;
	ROUGHNESS = 1.0;
	foam = mix(foam, 0.62 + 0.25 * value_noise(world_pos.xz * 7.0), ice);
	float cover = clamp(max(body, f) + foam, 0.0, 1.0);
	vec3 c = mix(deep, mirror, f / max(max(body, f), 0.001)) + sparkle;
	EMISSION = mix(c, under_canopy(vec3(0.0, 1.0, 0.0), open) * 0.75, foam);
	ALPHA = cover * smoothstep(0.0, 0.07, COLOR.r) + min(sparkle.g, 0.3);
	NORMAL = n;
}
