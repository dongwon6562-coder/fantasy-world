shader_type spatial;
render_mode ambient_light_disabled, depth_draw_never, shadows_disabled;
// 나라 전체의 강과 호수, 바다. 깊이는 땅의 높이 그림에서 읽고, UV는 물이 흐르는 방향과 세기다(호수와 바다는 0).
#include "res://forest/shaders/forest.gdshaderinc"
#include "country.gdshaderinc"
#include "water_look.gdshaderinc"
#include "res://weather/shaders/ripples.gdshaderinc"

uniform float sea = 0.0;
const vec3 SPRING = vec3(-855.0, 3852.0, 92.0);          // 김 나는 골짜기: 물이 뿌옇고 푸르다
varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float away = length(VERTEX);
	float deep_ = at.y - height_at(at.xz);
	if (deep_ < 0.0) {
		discard;
	}
	float still = smoothstep(90.0, 25.0, away);
	float rush = min(length(UV), 1.0) * (1.0 - sea);
	float t = TIME * 0.22;
	vec3 wave = still_waves(at.xz, TIME, gust_at(at.xz, TIME) * mix(1.0, 1.5, sea)) * (1.0 - rush);
	if (rush > 0.01) {
		wave += running_waves(at.xz, UV, TIME, rush * gust_at(at.xz * 1.7, TIME));
	}
	if (sea > 0.5) {          // 너울
		wave += ripple_at(at.xz / 64.0 + vec2(TIME * 0.011, -TIME * 0.006), 0.060) + ripple_at(at.zx / 230.0 - TIME * 0.004, 0.035);
	}
	vec2 w = wave.xy;
	float rough = wave.z;
	if (rain > 0.05) {
		w += ripples(at.xz) * rain * 0.5 * still;
		rough += 0.004 * rain;
	}
	vec3 wn = normalize(vec3(-w.x, 1.0, -w.y));
	vec3 wv = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
	float f = water_fresnel(dot(wv, wn), rough);
	vec3 r = reflect(-wv, wn);
	r.y = abs(r.y);
	float woods = smoothstep(0.15, 0.5, raw_cover(at.xz).r + 0.35 * rush);          // 물가에 선 나무의 그늘
	vec3 mirror = mirrored_land(r, mirrored_sky(r, rough), mix(0.05, 0.22, woods) * (1.0 - sea), sky_color(vec3(0.0, 1.0, 0.0)) * vec3(0.11, 0.155, 0.085));
	vec3 sparkle = sun_glint(wv, w, rough);
	float depth = clamp(deep_ / mix(1.1, 5.0, sea), 0.0, 1.0);
	float shore = smoothstep(0.34, 0.02, depth);
	vec2 q = at.xz * 1.1 + w * 2.4 - vec2(t * 1.2, 0.0);
	float strands = (1.0 - abs(value_noise(q) * 2.0 - 1.0)) * (1.0 - abs(value_noise(q * vec2(2.3, 2.9) + 7.0) * 2.0 - 1.0));
	float foam = smoothstep(0.70 - 0.32 * shore, 0.96 - 0.2 * shore, strands) * smoothstep(0.0, 0.08, depth) * (0.16 * rush + 0.38 * shore);

	if (sea > 0.5) {          // 뭍으로 밀려와 하얗게 부서지는 물결
		float swell = fract(deep_ * 0.55 + TIME * 0.11 + 0.5 * value_noise(at.xz * 0.03));
		foam = max(foam, smoothstep(0.80, 0.97, swell) * smoothstep(2.4, 0.3, deep_) * (0.35 + 0.65 * strands) * smoothstep(500.0, 200.0, away));
	}
	float ice = snow * smoothstep(0.30, 0.16, depth + 0.22 * (value_noise(at.xz * 1.9) - 0.5)) * (1.0 - sea);
	foam = mix(foam, 0.62 + 0.25 * value_noise(at.xz * 7.0), ice);
	vec3 light = under_canopy(vec3(0.0, 1.0, 0.0), 1.0);
	vec3 deep = light * mix(mix(vec3(0.050, 0.070, 0.036), vec3(0.018, 0.040, 0.032), depth), mix(vec3(0.050, 0.135, 0.130), vec3(0.012, 0.040, 0.062), smoothstep(0.2, 1.0, depth)), sea);
	float milk = smoothstep(SPRING.z, SPRING.z - 8.0, distance(at.xz, SPRING.xy)) * (1.0 - sea);
	deep = mix(deep, light * mix(vec3(0.36, 0.60, 0.54), vec3(0.085, 0.40, 0.43), smoothstep(0.05, 0.75, depth)) * (0.92 + 0.16 * value_noise(at.xz * 0.35)), milk);
	float fen = fen_at(at.xz) * (1.0 - sea);          // 갈대밭의 물: 이탄이 우러나 차처럼 검붉고, 고인 데에는 개구리밥이 뜬다
	deep = mix(deep, light * mix(vec3(0.060, 0.042, 0.018), vec3(0.014, 0.016, 0.010), smoothstep(0.1, 0.9, depth)), fen);
	float body = mix(mix(0.86, 0.96, sea) * sqrt(depth), 0.95, milk);
	body = mix(body, 0.97, smoothstep(1.2, 3.2, deep_));
	body = mix(body, mix(body, 0.96, smoothstep(0.1, 0.7, depth)), fen);
	float cover = clamp(max(body, f) + foam * (1.0 - 0.8 * fen), 0.0, 1.0);
	foam *= 1.0 - 0.8 * fen;
	float weed = 0.0;
	if (fen > 0.02) {
		float field = value_noise(at.xz * 0.055 + 17.0) * 0.55 + value_noise(at.xz * 0.21) * 0.45;
		float leaf = value_noise(at.xz * 17.0) * 0.6 + value_noise(at.zx * 31.0) * 0.4;
		weed = smoothstep(0.50, 0.66, field + 0.16 * shore - 0.30 * smoothstep(1.2, 2.4, deep_)) * (1.0 - smoothstep(0.02, 0.25, rush));
		weed = mix(smoothstep(0.62, 0.66, leaf * 0.6 + weed * 0.5), smoothstep(0.35, 0.75, weed), smoothstep(12.0, 60.0, away)) * step(0.02, weed) * fen * smoothstep(0.01, 0.06, depth) * (1.0 - snow);
	}
	ALBEDO = vec3(0.0);
	SPECULAR = 0.0;
	ROUGHNESS = 1.0;
	vec3 duck = vec3(0.056, 0.078, 0.018) * (0.75 + 0.6 * value_noise(at.xz * 23.0)) * (0.55 + 0.6 * value_noise(at.xz * 0.9)) * light * mix(2.1, 1.1, max(night, overcast));
	EMISSION = mix(mix(deep, mirror, f / max(max(body, f), 0.001)) + sparkle * (1.0 - weed), light * 0.75, foam);
	EMISSION = mix(EMISSION, duck, weed * 0.96);
	cover = max(cover, weed * 0.98);
	ALPHA = cover * smoothstep(0.0, 0.05, depth) + min(sparkle.g, 0.3);
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
}
