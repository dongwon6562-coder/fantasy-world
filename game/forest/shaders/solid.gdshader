shader_type spatial;
render_mode ambient_light_disabled;
// 숲의 줄기, 바위, 쓰러진 나무. 정점 색 R은 가림. INSTANCE_CUSTOM.x는 하늘이 트인 정도.
#include "forest.gdshaderinc"

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D detail_tex : filter_linear_mipmap, repeat_enable;     // 법선 XY, 거칠기, 가림
uniform bool painted = false;       // 그림 없이 정점 색만 쓴다
uniform vec3 tint = vec3(1.0);
uniform float moss = 0.5;           // 위를 보는 면에 끼는 이끼
uniform float grit = 0.0;           // 가까이서 그림이 뭉개지는 큰 바위에 더하는 돌의 결과 금
uniform sampler2D grit_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;      // 바위의 결(mountain/textures/cliff)
uniform sampler2D grit_detail : filter_linear_mipmap, repeat_enable;
uniform float tall = 1000.0;
uniform float bend = 0.0;           // 낚싯대가 휜 정도
uniform float bough = 1.0;           // 눈이 얹히는 정도. 손에 든 것은 0
uniform float water_line = 0.0;     // 물에 잠긴 돌이 젖어 있는 높이

varying vec3 world_pos;
varying vec3 world_normal;
varying float open;
varying float height;

void vertex() {
	VERTEX.y -= bend * VERTEX.z * VERTEX.z;
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	height = world_pos.y - MODEL_MATRIX[3].y;
	open = mix(INSTANCE_CUSTOM.x, 1.0, smoothstep(tall * 0.35, tall, height));
}

void fragment() {
	vec3 a = texture(albedo_tex, UV).rgb * tint;
	vec4 d = texture(detail_tex, UV);
	if (painted) {
		a = COLOR.rgb;
		d = vec4(0.5, 0.5, 0.3, 1.0);
	}
	vec2 side = vec2(world_pos.x + world_pos.z, world_pos.y);
	float patchy = value_noise(side * 1.3) * 0.6 + value_noise(side * 4.1) * 0.4;
	vec3 fine_n = vec3(0.0);
	float hollow = 1.0;
	float fuzz = 0.5;
	float near = grit * smoothstep(24.0, 8.0, length(VERTEX));
	if (near > 0.01) {          // 보는 쪽에 맞춰 세 방향 가운데 둘레가 가장 바른 면에서 결을 얹는다
		vec3 k = pow(abs(world_normal), vec3(6.0));
		k /= k.x + k.y + k.z;
		vec3 q = world_pos * 0.62;
		vec3 gx = texture(grit_tex, q.zy).rgb, gy = texture(grit_tex, q.xz).rgb, gz = texture(grit_tex, q.xy).rgb;
		vec4 dx = texture(grit_detail, q.zy), dy = texture(grit_detail, q.xz), dz = texture(grit_detail, q.xy);
		float g = dot(gx * k.x + gy * k.y + gz * k.z, vec3(0.33));
		hollow = dx.a * k.x + dy.a * k.y + dz.a * k.z;
		dx.xy = dx.xy * 2.0 - 1.0; dy.xy = dy.xy * 2.0 - 1.0; dz.xy = dz.xy * 2.0 - 1.0;
		fine_n = (vec3(0.0, -dx.y, dx.x) * k.x + vec3(dy.x, 0.0, -dy.y) * k.y + vec3(dz.x, -dz.y, 0.0) * k.z) * near;
		a *= mix(1.0, clamp(g * 5.2, 0.35, 2.1) * mix(0.62, 1.0, hollow), near);
		vec2 on = world_pos.xz + world_pos.y * vec2(0.7, 0.4);
		fuzz = mix(0.5, value_noise(on * 47.0) * 0.55 + value_noise(on * 131.0) * 0.45, near);
		patchy = mix(patchy, patchy + (0.55 - hollow) * 0.5, near);          // 이끼는 팬 데부터 낀다
	}
	float green = moss * smoothstep(0.40, 0.75, patchy * 0.6 + max(world_normal.y, 0.0) * 0.45 + 0.25 * exp(-max(height, 0.0) * 1.5));
	a = mix(a, dot(a, vec3(0.33)) * vec3(0.62, 0.86, 0.26) * (0.45 + 1.1 * fuzz) + vec3(0.004, 0.008, 0.0), green);
	vec3 nm = vec3(d.xy * 2.0 - 1.0, 0.0);
	vec3 n = normalize(TANGENT * nm.x + BINORMAL * nm.y + NORMAL);
	n = normalize(n + (VIEW_MATRIX * vec4(fine_n, 0.0)).xyz * mix(1.1, 0.45, green));
	NORMAL = n;
	vec3 wn = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	float damp = max(wet * smoothstep(-0.2, 0.6, world_normal.y + 0.15), smoothstep(water_line, water_line - 0.10, height));
	a *= mix(1.0, 0.55, damp);
	float rough = mix(mix(0.55, 1.0, d.b), 0.30, damp * (1.0 - 0.5 * green));
	float white = 0.0;
	if (snow > 0.01) {
		white = snow_on(world_normal.y, patchy * 0.8 + 0.3 * (1.0 - d.a) + 0.1) * mix(0.5, 0.97, open) * bough * smoothstep(water_line, water_line + 0.05, height);
		a = mix(a, SNOW, white);
		rough = mix(rough, 0.85, white);
	}
	float ao = painted ? 1.0 : d.a * COLOR.r * mix(1.0, 0.45 + 0.55 * hollow, near);
	float sun = sunbeams(world_pos, open);
	ALBEDO = a * (1.0 - SNOW_CALM * white) * sun * mix(0.6, 1.0, ao);
	ROUGHNESS = rough;
	SPECULAR = 0.2 * sun;
	vec3 wv = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
	EMISSION = a * under_canopy(wn, open) * ao * 0.95 + sky_reflection(wv, wn, rough, ao * mix(0.3, 1.0, open));
}
