shader_type spatial;
render_mode ambient_light_disabled, cull_disabled;
// 내 손으로 지은 집과 그 안의 물건. 벽마다 창과 문을 고르므로 빛을 구울 수 없다. 하늘빛은 뚫린 곳마다 따져 더한다.
// 정점 색: R 가림, G 놓이는 차례, B 밝기
#include "res://forest/shaders/forest.gdshaderinc"

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D detail_tex : filter_linear_mipmap, repeat_enable;     // 법선 XY, 거칠기, 가림
uniform vec3 tint = vec3(1.0);
uniform float saturation = 1.0;
uniform float normal_depth = 1.0;
uniform float roughness_scale = 1.0;
uniform float metal = 0.0;
uniform float shine = 1.0;
uniform float moss = 0.0;
uniform bool loose = false;            // 집 안에 놓는 물건. 정점 색을 쓰지 않는다
uniform mat4 to_house;
uniform vec4 openings[7];              // 집에서 본 창과 문의 가운데, 열린 넓이
uniform vec3 facing[7];                // 바깥쪽
uniform float covered = 0.0;           // 벽과 지붕이 둘러싼 정도
uniform float candle = 0.0;            // 집 안에 켠 촛불의 세기
instance uniform float built = 1.0;    // 지어진 정도
instance uniform float mark = 0.0;     // 고르고 있으면 +, 놓을 수 없으면 -

varying vec3 world_pos;
varying vec3 here;
varying vec4 paint;

void vertex() {
	paint = loose ? vec4(1.0) : COLOR;
	if (!loose) {
		float k = clamp((built * 1.04 - COLOR.g) / 0.04, 0.0, 1.0);
		VERTEX = k <= 0.0 ? vec3(0.0, -0.3, 0.0) : VERTEX + (inverse(mat3(MODEL_MATRIX)) * vec3(0.0, 1.0, 0.0)) * (1.0 - k) * (1.0 - k) * 0.30;
	}
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	here = (to_house * vec4(world_pos, 1.0)).xyz;
}

// 방 안의 한 점에 드는 하늘빛
vec3 room_light(vec3 p, vec3 n) {
	vec3 light = vec3(0.0);
	float wide = 0.0;
	for (int i = 0; i < 7; i++) {
		if (openings[i].w <= 0.0) {
			continue;
		}
		vec3 d = openings[i].xyz - p;
		float far = dot(d, d);
		d /= sqrt(far + 0.0001);
		vec3 out_way = (inverse(mat3(to_house)) * d);
		float seen = max(dot(d, facing[i]), 0.0) * (max(dot(n, d), 0.0) * 0.8 + 0.2);
		light += sky_color(normalize(out_way + vec3(0.0, 0.25, 0.0))) * openings[i].w * seen / (3.14 * far + 0.7);
		wide += openings[i].w;
	}
	// 벽과 바닥에서 튕긴 빛은 나무에 물들어 따뜻하다
	vec3 sky = sky_color(vec3(0.0, 0.6, 0.0));
	float low = 0.75 + 0.25 * n.y;
	return light * 5.0 + mix(sky, vec3(dot(sky, vec3(0.33))), 0.5) * vec3(1.12, 0.96, 0.78) * wide * 0.105 * low;
}

void fragment() {
	vec3 a = texture(albedo_tex, UV).rgb;
	vec4 d = texture(detail_tex, UV);
	a = mix(vec3(dot(a, vec3(0.3, 0.59, 0.11))), a, saturation) * tint * paint.b;
	vec3 nm = vec3((d.xy * 2.0 - 1.0) * normal_depth, 0.0);
	vec3 flat_n = FRONT_FACING ? NORMAL : -NORMAL;
	vec3 n = normalize(TANGENT * nm.x + BINORMAL * nm.y + flat_n);
	NORMAL = n;
	vec3 wn = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	vec3 wf = (INV_VIEW_MATRIX * vec4(flat_n, 0.0)).xyz;
	// 면이 바라보는 쪽으로 조금 나간 점이 집 안인가
	vec3 q = here + mat3(to_house) * wf * 0.13;
	float roof = 2.40 + (2.4 - abs(q.z)) * 0.93;
	float inner = covered * step(abs(q.x), 3.22) * step(abs(q.z), 2.42) * step(-0.06, q.y) * step(q.y, roof + (wf.y < 0.4 ? 0.14 : -0.02));       // 서까래의 옆면은 지붕 널 바로 밑까지 집 안이다
	float ao = d.a * paint.r;
	float rough = mix(0.45, 1.0, d.b) * roughness_scale;
	float up = max(wf.y, 0.0);
	float patchy = value_noise(here.xz * 1.7 + here.y) * 0.6 + value_noise(here.xz * 5.3 - here.y * 2.0) * 0.4;
	float green = moss * (1.0 - inner) * smoothstep(0.45, 0.75, patchy * 0.7 + up * 0.25);
	a = mix(a, dot(a, vec3(0.33)) * vec3(0.66, 0.86, 0.30), green);
	float damp = wet * (1.0 - inner) * smoothstep(-0.2, 0.5, up + 0.1);
	a *= mix(1.0, 0.58, damp);
	rough = mix(rough, 0.32, damp);
	if (snow > 0.01 && !loose) {
		float white = snow_on(up, patchy + 0.15) * (1.0 - inner);
		a = mix(a, SNOW, white);
		rough = mix(rough, 0.85, white);
	}
	float open = 0.92;
	vec3 light = mix(under_canopy(wn, open) * mix(0.45, 1.0, clamp(here.y * 0.9 + 0.75, 0.0, 1.0)), vec3(0.0), inner);
	vec3 wv = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
	vec3 gloss = sky_reflection(wv, wn, rough, ao * (1.0 - inner)) * shine;
	if (inner > 0.0) {
		// 구석은 어둡다
		vec3 wall = vec3(3.12, roof, 2.32) - vec3(abs(q.x), q.y, abs(q.z));
		float nook = 1.0;
		vec3 ln = mat3(to_house) * wn;
		nook *= mix(1.0, 0.55 + 0.45 * smoothstep(0.0, 0.8, wall.x), 1.0 - abs(ln.x));
		nook *= mix(1.0, 0.55 + 0.45 * smoothstep(0.0, 0.8, wall.z), 1.0 - abs(ln.z));
		nook *= mix(1.0, 0.60 + 0.40 * smoothstep(0.0, 0.7, q.y), 1.0 - abs(ln.y));
		light += (room_light(q, ln) + vec3(1.0, 0.66, 0.38) * candle * 0.05) * nook * inner;
	}
	ALBEDO = a * mix(0.65, 1.0, ao) * (1.0 - metal * 0.6) * (1.0 - inner * smoothstep(1.9, 2.1, q.y));
	ROUGHNESS = rough;
	METALLIC = metal * 0.6;
	SPECULAR = 0.25 * shine * (1.0 - inner * smoothstep(1.9, 2.1, q.y));
	vec3 c = a * light * ao + gloss;
	c = c * (1.0 + 0.45 * max(mark, 0.0)) + vec3(0.050, 0.032, 0.012) * max(mark, 0.0);
	EMISSION = mix(c, dot(c, vec3(0.4)) * vec3(1.9, 0.38, 0.28) + vec3(0.06, 0.0, 0.0), max(-mark, 0.0) * 0.75);
}
