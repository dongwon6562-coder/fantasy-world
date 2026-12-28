shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, depth_draw_always, alpha_to_coverage_and_one, specular_disabled;
// 산의 풀과 헤더. 숲의 needles와 같고, 산의 그늘과 바람을 따른다.
#include "mountain.gdshaderinc"
global uniform float gale;           // 산바람의 세기

global uniform vec4 camp;            // 모닥불의 자리와 풀이 눕는 둘레

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D detail_tex : filter_linear_mipmap, repeat_disable;
uniform vec3 tint = vec3(1.0);
uniform float translucency = 0.35;
uniform float sway = 0.05;
uniform float normal_depth = 0.6;
uniform float alpha_boost = 1.0;
uniform float card_fade = 0.25;
uniform float tall = 12.0;          // 이 높이부터는 볕을 다 받는다
uniform float ambient = 1.0;
uniform float calm = 0.35;          // 풋빛을 이만큼 가라앉힌다

varying float ao;
varying float open;
varying float kind;
varying float high;
varying vec3 world_pos;
varying flat float time;

void vertex() {
	VERTEX *= smoothstep(camp.w * 0.72, camp.w + 0.001, distance(MODEL_MATRIX[3].xz, camp.xz));      // 모닥불 자리의 풀은 밟혀 눕는다
	VERTEX *= (1.0 - 0.35 * snow) * (1.0 - smoothstep(0.35, 0.75, snow) * step(0.42, INSTANCE_CUSTOM.y));      // 눈에 묻힌다
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float height = world_pos.y - MODEL_MATRIX[3].y;
	float gust = 0.45 + 0.7 * rain + 0.45 * sin(TIME * 0.4 + world_pos.x * 0.10 + world_pos.z * 0.08);
	vec2 wave = vec2(sin(TIME * 1.3 + world_pos.x * 0.9 + COLOR.b * 6.0), cos(TIME * 1.1 + world_pos.z * 0.8 + COLOR.b * 5.0));
	vec3 lean = vec3(0.10, 0.0, 0.04) + vec3(0.85, 0.0, 0.35) * gale * (0.55 + 0.45 * sin(TIME * 9.0 + world_pos.x * 0.6 - world_pos.z * 0.3));
	mat3 back = inverse(mat3(MODEL_MATRIX));
	VERTEX += back * (lean * 0.30 * COLOR.g + vec3(wave.x, 0.0, wave.y) * gust * sway * COLOR.g);
	time = sun_time();
	ao = COLOR.r;
	high = COLOR.g;
	open = mix(INSTANCE_CUSTOM.x, 1.0, smoothstep(tall * 0.35, tall, height));
	kind = fract(INSTANCE_CUSTOM.y + COLOR.b * 0.35);
}

void fragment() {
	vec4 t = texture(albedo_tex, UV, -0.6);
	vec2 texel = UV * vec2(textureSize(albedo_tex, 0));
	float lod = max(0.0, 0.5 * log2(max(dot(dFdx(texel), dFdx(texel)), dot(dFdy(texel), dFdy(texel)))));
	float alpha = t.a * (1.0 + max(lod - 0.6, 0.0) * 0.14 * alpha_boost);
	if (snow > 0.01) {
		alpha *= smoothstep(0.02, 0.10, high + 0.02 - snow * (0.10 + 0.30 * value_noise(world_pos.xz * 4.3)));
	}
	vec3 face = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	alpha *= smoothstep(card_fade * 0.5, card_fade + 0.001, abs(dot(face, VIEW)));
	alpha = clamp((alpha - 0.45) / max(fwidth(alpha), 0.001) + 0.5, 0.0, 1.0);
	if (alpha < 0.05) {
		discard;
	}
	ALPHA = alpha;
	vec3 a = t.rgb * tint * mix(vec3(0.86, 0.94, 0.90), vec3(1.16, 1.06, 0.82), kind);
	a = mix(a, vec3(dot(a, vec3(0.3, 0.59, 0.11))) * vec3(0.80, 0.98, 0.72), calm);
	a = mix(a, dot(a, vec3(0.3, 0.59, 0.11)) * vec3(1.35, 1.08, 0.62), season.w * 0.8);
	a *= 1.0 - 0.25 * wet;
	vec2 nxy = texture(detail_tex, UV).xy * 2.0 - 1.0;
	vec3 base = FRONT_FACING ? NORMAL : -NORMAL;
	vec3 n = normalize(base + (TANGENT * nxy.x + BINORMAL * nxy.y) * normal_depth);
	NORMAL = n;
	vec3 wn = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	if (snow > 0.01) {
		a = mix(a, SNOW, snow_on(clamp(wn.y * 0.45 + 0.42, 0.0, 1.0), value_noise(world_pos.xz * 4.1) + 0.1) * 0.28);
	}
	float sun = in_sun(area_uv(world_pos.xz), time) * mix(0.55, 1.0, ao);
	ALBEDO = a * sun;
	ROUGHNESS = 1.0;
	BACKLIGHT = a * vec3(0.95, 1.0, 0.40) * translucency * sun;
	EMISSION = a * under_canopy(wn, mix(open, 1.0, 0.25)) * ao * ambient;
}
