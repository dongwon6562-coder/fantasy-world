shader_type spatial;
render_mode ambient_light_disabled, depth_draw_never, shadows_disabled;
// 호수. 물살 없이 바람에 잔물결이 인다. 정점 색: R 깊이, G 물가에서 떨어진 정도. UV는 물길을 따라 잰 미터.
#include "res://forest/shaders/forest.gdshaderinc"
#include "res://weather/shaders/ripples.gdshaderinc"

uniform float open = 1.0;
varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec2 waves(vec2 p, float t) {
	vec2 e = vec2(0.09, 0.0);
	float here = value_noise(p + vec2(-t, 0.0)) + 0.5 * value_noise(p * vec2(1.7, 2.6) + vec2(-t * 1.9, 3.0));
	float right = value_noise(p + e.xy + vec2(-t, 0.0)) + 0.5 * value_noise((p + e.xy) * vec2(1.7, 2.6) + vec2(-t * 1.9, 3.0));
	float down = value_noise(p + e.yx + vec2(-t, 0.0)) + 0.5 * value_noise((p + e.yx) * vec2(1.7, 2.6) + vec2(-t * 1.9, 3.0));
	return (vec2(right, down) - here) / e.x;
}

void fragment() {
	float t = TIME * 0.22;
	vec2 w = waves(UV * vec2(0.45, 0.62), t) * 0.050 + waves(UV.yx * vec2(1.9, 2.3), t * 2.6) * 0.030 + waves(UV * vec2(5.1, 4.7), -t * 4.0) * 0.012;
	if (rain > 0.05) {
		w += ripples(world_pos.xz) * rain * 0.5;
	}
	vec3 wn = normalize(vec3(-w.x, 1.0, -w.y));
	vec3 n = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
	vec3 wv = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
	float f = 0.03 + 0.97 * pow(1.0 - clamp(dot(wv, wn), 0.0, 1.0), 5.0);
	vec3 r = reflect(-wv, wn);
	r.y = abs(r.y);
	// 물에는 하늘과 개울가에 선 나무의 어두운 그늘이 함께 비친다
	float trees = smoothstep(0.20, 0.06, r.y + 0.16 * (value_noise(world_pos.xz * 0.6 + r.xz * 5.0) - 0.5));
	vec3 mirror = mix(sky_color(r) * mix(vec3(0.34, 0.42, 0.52), vec3(0.8), smoothstep(0.05, 0.6, r.y)), sky_color(vec3(0.0, 1.0, 0.0)) * vec3(0.12, 0.17, 0.10), trees);
	float sparkle = pow(max(dot(r, sun_direction), 0.0), 220.0) * 14.0 * sunbeams(world_pos, open) * pow(1.0 - overcast, 3.0) * mix(1.0, 0.06, night);
	// 물살이 센 곳과 물가의 흰 거품
	vec2 q = UV * vec2(1.3, 3.4) + w * 2.4 + vec2(-t * 1.2, 0.0);
	float strands = 1.0 - abs(value_noise(q) * 2.0 - 1.0);                  // 물살을 따라 늘어지는 가는 줄
	strands *= 1.0 - abs(value_noise(q * vec2(2.3, 2.9) + 7.0) * 2.0 - 1.0);
	float ice = snow * smoothstep(0.30, 0.16, COLOR.r + 0.22 * (value_noise(world_pos.xz * 1.9) - 0.5));       // 물가에 낀 살얼음
	float shore = smoothstep(0.34, 0.02, COLOR.r);
	float foam = smoothstep(0.70 - 0.32 * shore, 0.96 - 0.2 * shore, strands) * smoothstep(0.0, 0.08, COLOR.r) * (0.0 + 0.35 * shore);
	vec3 deep = under_canopy(vec3(0.0, 1.0, 0.0), open) * vec3(0.026, 0.050, 0.044);
	float body = 0.90 * sqrt(COLOR.r);
	ALBEDO = vec3(0.0);
	SPECULAR = 0.0;
	ROUGHNESS = 1.0;
	foam = mix(foam, 0.62 + 0.25 * value_noise(world_pos.xz * 7.0), ice);
	float cover = clamp(max(body, f) + foam, 0.0, 1.0);
	vec3 c = mix(deep, mirror, f / max(max(body, f), 0.001)) + sparkle;
	EMISSION = mix(c, under_canopy(vec3(0.0, 1.0, 0.0), open) * 0.75, foam);
	ALPHA = cover * smoothstep(0.0, 0.07, COLOR.r) + min(sparkle, 0.3);
	NORMAL = n;
}
