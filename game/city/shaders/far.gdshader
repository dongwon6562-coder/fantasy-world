shader_type spatial;
render_mode ambient_light_disabled;
// 멀리서 본 도시와 거리 뒤의 집들. 구운 빛이 없어 하늘과 땅에서 오는 빛을 식으로 어림한다. 정점 색은 빛깔에 곱한다.
#include "res://alley/shaders/common.gdshaderinc"
#include "res://weather/shaders/snow.gdshaderinc"

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tint = vec3(1.0);
uniform float saturation = 1.0;
uniform float shine = 0.0;       // 밤에 창이 빛나는 정도. 그림의 A가 창이다
uniform bool pane = false;       // 그림 없이 성의 높은 창만 그린다

uniform float slated = 0.0;      // surface.gdshader의 것과 같다
uniform float worn = 0.0;        // 비바람을 맞은 돌벽. 같은 돌이 줄지어 되풀이돼 보이지 않게 하고, 물 흐른 자국을 남긴다

varying vec3 world_pos;
varying vec3 world_normal;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec4 t = pane ? vec4(0.055, 0.06, 0.07, 1.0) : texture(albedo_tex, UV);
	vec3 a = mix(vec3(dot(t.rgb, vec3(0.3, 0.59, 0.11))), t.rgb, saturation) * tint * COLOR.rgb;
	if (slated > 0.0) {
		a = mix(a, vec3(0.50, 0.58, 0.70) * (0.35 + 0.65 * dot(a, vec3(0.45, 0.45, 0.25)) / 0.30) * 0.25, smoothstep(1.2, 1.4, COLOR.b / max(COLOR.r, 0.01)) * slated);
	}
	if (worn > 0.0) {
		vec2 along = vec2(world_pos.x + world_pos.z, world_pos.y);
		vec3 wide = texture(albedo_tex, UV.yx * 0.43 + vec2(0.31, 0.77)).rgb;
		wide = mix(vec3(dot(wide, vec3(0.3, 0.59, 0.11))), wide, saturation) * tint * COLOR.rgb;
		a = mix(a, wide, smoothstep(0.35, 0.65, value_noise(along * vec2(0.31, 0.37) + 9.0)) * 0.7);
		float bright = dot(a, vec3(0.3, 0.59, 0.11));
		a *= mix(1.0, 0.30 / max(bright, 0.01), smoothstep(0.26, 0.55, bright) * 0.8);          // 그림에 박힌 허연 돌은 누른다
		float run = value_noise(vec2(along.x * 1.3, world_pos.y * 0.10)) * 0.65 + value_noise(vec2(along.x * 3.7, world_pos.y * 0.22 + 4.0)) * 0.35;
		a *= mix(1.0, 0.62, smoothstep(0.45, 0.80, run));
		a = mix(a, a * vec3(0.62, 0.72, 0.42), smoothstep(0.35, 0.8, value_noise(along * 0.21 + 3.0) + exp(-max(world_pos.y + 4.0, 0.0) * 0.16) * 0.5) * 0.6);          // 밑동과 응달의 이끼
	}
	a *= 0.80 + 0.36 * value_noise(world_pos.xz * 0.23 + world_pos.y * 0.31);
	a = mix(a, SNOW, snow_on(world_normal.y, value_noise(world_pos.xz * 1.3 + world_pos.y) + 0.2) * 0.92 * (1.0 - t.a * shine));
	float up = world_normal.y * 0.5 + 0.5;
	vec3 light = mix(dusk(vec3(0.17, 0.115, 0.085)), sky_color(vec3(0.0, 1.0, 0.0)) * 0.62 + sky_color(normalize(vec3(world_normal.x, 0.35, world_normal.z))) * 0.30, up);
	ALBEDO = a;
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
	// 집마다 다른 때에 불을 켠다
	float who = hash12(floor(world_pos.xz * 0.16) + floor(world_pos.y * 0.36));
	float lit = smoothstep(0.35, 0.85, night) * (1.0 - daylight) * step(0.42, who);
	EMISSION = a * light + vec3(1.0, 0.46, 0.14) * t.a * shine * max(lit, 0.10 * (1.0 - daylight)) * (pane ? 1.0 : 1.3);
}
