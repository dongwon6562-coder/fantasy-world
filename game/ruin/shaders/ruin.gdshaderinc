// 옛 유적의 돌, 흙, 뿌리. 땅 위에서는 숲의 빛을 받고, 지하에서는 계단과 무너진 천장으로 드는 빛만 받는다.
// 정점 색: R 가림, G 돌마다 다른 밝기, B 이끼가 낄 만한 정도
#include "res://forest/shaders/forest.gdshaderinc"
global uniform vec3 sunshine;
global uniform vec4 orb;               // 빛 마법: 자리와 세기

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D detail_tex : filter_linear_mipmap_anisotropic, repeat_enable;     // 법선 XY, 거칠기, 가림
uniform sampler2D carving_tex : filter_linear_mipmap;                   // 법선 XY, 깊이, 둘레의 번짐
uniform vec3 tint = vec3(1.0);
uniform float saturation = 1.0;
uniform float metal = 0.0;
uniform float gloss = 0.0;             // 매끈한 정도
uniform bool carved = false;           // 새긴 무늬가 있다
uniform float carve_size = 1.0;        // 무늬 한 장이 덮는 길이
uniform float awake = 0.0;             // 새긴 무늬가 빛나는 정도
uniform vec3 ember = vec3(0.0);        // 달아오른 빛
uniform float under = 0.0;             // 지하의 조각이면 1

const vec4 WELL = vec4(-33.0, -31.0, -127.0, -121.0);    // 계단이 뚫린 네모: x 둘, z 둘
const vec4 CRACK = vec4(-38.0, -37.0, -113.0, -112.0);   // 홀의 천장이 무너진 틈
const float WELL_TOP = -4.6;
const float CRACK_TOP = -5.75;

#ifdef RELIEF
uniform sampler2D relief_tex : filter_linear_mipmap_anisotropic;       // 세 폭의 돋을새김: 법선 XY, 높이, 가림
uniform float scene = 0.0;             // 위에서 몇째 폭인가
const float DEEP = 0.105;              // 가장 도드라진 높이. art/lore/relief.py와 같게

vec2 on_relief(vec2 uv) {
	return vec2(uv.x, (clamp(uv.y, 0.002, 0.998) + scene) / 3.0);
}
#endif

varying vec3 world_pos;
varying float well;                    // 계단 구덩이 안인 정도
varying float hall;                    // 무너진 틈의 빛이 드는 홀인가

void vertex() {
#ifdef RELIEF
	float rim = step(UV.x, 0.0001) + step(0.9999, UV.x) + step(UV.y, 0.0001) + step(0.9999, UV.y);
	VERTEX += NORMAL * (rim > 0.5 ? -0.16 : (textureLod(relief_tex, on_relief(UV), 1.0).b * 1.37 - 0.12) * DEEP);
	COLOR = vec4(rim > 0.5 ? 0.0 : 1.0, 0.92, 0.12, 1.0);        // 벽에 박힌 옆면은 어둡다
#endif
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	well = step(-127.35, world_pos.z) * step(-34.0, world_pos.x) * step(world_pos.x, -30.0) * step(world_pos.z, -120.5);
	hall = step(-119.2, world_pos.z) * step(world_pos.y, -5.3) * step(world_pos.x, -26.1);      // 동쪽 문 뒤로는 빛이 들지 않는다
}

// 해나 달의 빛줄기가 네모난 구멍을 지나 그 자리에 닿는 정도
float beam(vec3 p, vec4 hole, float top, float soft) {
	vec3 s = sun_direction;
	vec2 q = p.xz + s.xz * ((top - p.y) / max(s.y, 0.05));
	vec2 low = smoothstep(vec2(-soft), vec2(soft), q - hole.xz);
	vec2 high = smoothstep(vec2(-soft), vec2(soft), hole.yw - q);
	return low.x * low.y * high.x * high.y;
}

vec3 moon_or_sun() {
	return sunshine + vec3(0.14, 0.21, 0.42) * smoothstep(0.6, 1.0, night) * (1.0 - overcast);
}

// 구멍 하나로 드는 하늘빛. at은 구멍의 가운데, wide는 넓이
vec3 from_hole(vec3 p, vec3 n, vec3 at, float wide) {
	vec3 d = at - p;
	float far = dot(d, d);
	d /= sqrt(far + 0.0001);
	return open_sky(normalize(d + vec3(0.0, 0.3, 0.0))) * wide * max(d.y, 0.0) * (max(dot(n, d), 0.0) * 0.85 + 0.15) / (3.14 * far + wide * 0.8);
}

void fragment() {
	vec3 a = texture(albedo_tex, UV).rgb;
	vec4 d = texture(detail_tex, UV);
	a = mix(vec3(dot(a, vec3(0.3, 0.59, 0.11))), a, saturation) * tint * COLOR.g * mix(vec3(1.0), vec3(0.88, 0.96, 1.08), under);
	vec3 nm = vec3(d.xy * 2.0 - 1.0, 0.0) * 1.25;
	float groove = 0.0;
	float halo = 0.0;
	if (carved) {
		vec4 c = texture(carving_tex, UV);
		vec2 wide = UV * vec2(1.0, 1.5) * carve_size / 1.7;
		a = texture(albedo_tex, wide).rgb * tint;
		d = texture(detail_tex, wide);
		nm = vec3(d.xy * 2.0 - 1.0 + (c.xy * 2.0 - 1.0) * 2.4, 0.0);
		groove = c.b;
		halo = c.a;
		a *= 1.0 - 0.80 * groove;
	}
#ifdef RELIEF
	vec4 c = texture(relief_tex, on_relief(UV));
	vec2 wide = UV * vec2(2.7, 1.8) / 1.7;
	a = texture(albedo_tex, wide).rgb;
	vec3 plain = textureLod(albedo_tex, wide, 9.0).rgb;
	a = mix(mix(vec3(dot(plain, vec3(0.33))), plain, 0.55) * 1.12, a, 0.50) * tint * mix(0.42, 1.06, smoothstep(0.08, 0.62, c.b));      // 오목한 데에는 때가 앉았다
	d = texture(detail_tex, wide);
	vec2 bump = c.xy * 2.0 - 1.0;
	nm = vec3((d.xy * 2.0 - 1.0) * 0.40 + 1.25 * bump / sqrt(max(1.0 - dot(bump, bump), 0.05)), 0.0);
	d.a = mix(1.0, d.a, 0.5) * c.a;
	d.b = max(d.b, 0.8);                    // 마른 돌
#endif
	vec3 n = normalize(TANGENT * nm.x + BINORMAL * nm.y + NORMAL);
	NORMAL = n;
	vec3 wn = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	vec3 wf = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	vec3 wv = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
	vec2 side = vec2(world_pos.x + world_pos.z, world_pos.y);
	float patchy = value_noise(side * 0.9) * 0.55 + value_noise(side * 3.3 + world_pos.xz) * 0.45;
	float ao = d.a * COLOR.r;
	float rough = mix(mix(0.62, 1.0, d.b), 0.25, gloss);
	// 볕이 닿는 곳에는 이끼, 지하의 벽에는 물이 스며 번들거린다
	float lit = mix(1.0, max(well * smoothstep(-9.6, -5.0, world_pos.y), hall * smoothstep(3.2, 0.6, length(world_pos.xz - vec2(-37.5, -112.5)))), under);
	float green = lit * COLOR.b * smoothstep(0.50, 0.82, patchy * 0.80 + max(wn.y, 0.0) * 0.24 + (1.0 - d.a) * 0.30);
	a = mix(a, dot(a, vec3(0.33)) * vec3(0.42, 0.52, 0.17) + vec3(0.002, 0.004, 0.0), green);
	float seep = under * (1.0 - well) * smoothstep(0.50, 0.72, value_noise(vec2(side.x * 0.8, side.y * 0.22) + 7.0) * 0.8 + patchy * 0.25) * (1.0 - gloss);
#ifdef RELIEF
	seep = 0.0;
#endif
	float damp = max(wet * (1.0 - under * (1.0 - well)) * smoothstep(-0.2, 0.6, wn.y + 0.15), seep * 0.85);
	a *= mix(1.0, 0.55, damp);
	rough = mix(rough, 0.24, damp * (1.0 - 0.6 * green));

	vec3 light;
	vec3 shine = vec3(0.0);
	float sun = 0.0;
	if (under < 0.5) {
		float open = 0.72;
		sun = sunbeams(world_pos, open);
		light = under_canopy(wn, open) * 0.95;
		shine = sky_reflection(wv, wn, rough, ao);
	} else {
		light = vec3(0.0010, 0.0013, 0.0018) * (1.0 + 2.0 * daylight);        // 눈이 겨우 알아보는 어둠
		light += vec3(0.0016, 0.0038, 0.0085) * smoothstep(-11.0, -15.0, world_pos.y) * (0.7 + 0.3 * wn.y);        // 깊은 곳에는 푸른 돌의 빛이 어렴풋이 배어 있다
		vec3 first = from_hole(world_pos, wn, vec3(-32.0, WELL_TOP, -124.6), 9.0) * (0.75 + 0.25 * wn.y);
		if (well > 0.5) {
			light += first * 1.25 + open_sky(vec3(0.0, 0.8, 0.2)) * 0.16 * smoothstep(-10.5, -4.6, world_pos.y);
			light += open_sky(vec3(0.0, 0.9, 0.1)) * 0.30 * smoothstep(-4.75, -4.5, world_pos.y);        // 땅 위로 기어 나온 뿌리
			sun = beam(world_pos, WELL, WELL_TOP + 0.15, 0.08);
		} else if (world_pos.z < -126.0 && world_pos.y > -11.0) {      // 문으로 새어 드는 빛
			vec3 to = vec3(-32.0, -8.1, -127.2) - world_pos;
			float far = dot(to, to);
			to /= sqrt(far + 0.0001);
			light += open_sky(vec3(0.0, 0.7, 0.3)) * 1.05 * max(to.z, 0.0) * (max(dot(wn, to), 0.0) * 0.8 + 0.2) / (3.14 * far + 1.5) * step(-34.3, world_pos.x);
		}
		if (hall > 0.5) {
			light += from_hole(world_pos, wn, vec3(-37.5, CRACK_TOP + 0.3, -112.5), 1.0) * 2.4;
			float s = beam(world_pos, CRACK, CRACK_TOP, 0.10);
			vec3 star = moon_or_sun();
			light += star * s * max(dot(wn, sun_direction), 0.0) * 0.32;
			// 빛이 떨어진 자리에서 둘레로 되비치는 빛
			vec2 foot = vec2(-37.5, -112.5) - sun_direction.xz * (4.6 / max(sun_direction.y, 0.35));
			vec3 to = vec3(foot.x, -10.1, foot.y) - world_pos;
			float far = dot(to, to);
			light += star * vec3(1.0, 0.92, 0.80) * 0.075 * (max(dot(wn, to / sqrt(far + 0.001)), 0.0) * 0.8 + 0.2) / (far + 0.8) * max(sun_direction.y, 0.0);
		}
		// 빛 마법이 벽과 바닥에서 되비쳐 그늘까지 번진다
		vec3 near = orb.xyz - world_pos;
		light += vec3(1.0, 0.90, 0.74) * orb.w * 0.16 / (1.6 + dot(near, near) * 0.16) * (0.8 + 0.2 * wn.y);
		shine = light * (0.04 + 0.5 * pow(1.0 - clamp(dot(wv, wn), 0.0, 1.0), 5.0)) * (1.0 - rough);
	}
	ALBEDO = a * mix(1.0, sun, 1.0 - under) * mix(0.6, 1.0, ao) * (1.0 - 0.6 * metal);
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = mix(0.22, 0.5, max(damp, gloss));
	// 새긴 홈을 따라 흐르는 빛
	float flow = 0.65 + 0.35 * sin(length(UV - vec2(0.5, 0.42)) * 26.0 - TIME * 2.2);
	vec3 rune = vec3(0.16, 0.95, 0.80) * awake * (groove * flow * 1.5 + halo * 0.10);
	EMISSION = a * light * ao + shine * ao + rune + ember;
}

void light() {
	float l = max(dot(NORMAL, LIGHT), 0.0);
	float k = LIGHT_IS_DIRECTIONAL && under > 0.5 ? (well > 0.5 ? beam(world_pos, WELL, WELL_TOP + 0.15, 0.08) : 0.0) : 1.0;
	vec3 c = LIGHT_COLOR * ATTENUATION * k;
	DIFFUSE_LIGHT += c * l / PI;
	vec3 h = normalize(VIEW + LIGHT);
	float sharp = mix(260.0, 6.0, sqrt(ROUGHNESS));
	SPECULAR_LIGHT += c * pow(max(dot(NORMAL, h), 0.0), sharp) * (sharp + 8.0) / 25.0 * l * 0.045 * (1.0 - ROUGHNESS * 0.8);
}
