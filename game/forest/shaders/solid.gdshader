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
	float rough_ = 0.0;
	if (grit > 0.0 && length(VERTEX) < 22.0) {
		vec3 q = world_pos * vec3(1.0, 1.35, 1.0);
		vec3 k = abs(world_normal);
		vec2 on = k.y > max(k.x, k.z) ? q.xz : (k.x > k.z ? q.zy : q.xy);
		float grain = value_noise(on * 11.0) * 0.45 + value_noise(on * 29.0) * 0.35 + value_noise(on * 71.0) * 0.20;
		float crack = smoothstep(0.06, 0.0, abs(value_noise(on * 2.1 + 7.0 + grain * 0.25) - 0.5)) * smoothstep(0.35, 0.65, value_noise(on * 1.1 + 3.0));
		rough_ = grit * smoothstep(22.0, 9.0, length(VERTEX));
		a *= mix(1.0, (0.52 + 0.96 * grain) * (1.0 - 0.55 * crack), rough_);
	}
	float green = moss * smoothstep(0.40, 0.75, patchy * 0.6 + max(world_normal.y, 0.0) * 0.45 + 0.25 * exp(-max(height, 0.0) * 1.5));
	a = mix(a, dot(a, vec3(0.33)) * vec3(0.62, 0.86, 0.26) + vec3(0.004, 0.008, 0.0), green);
	vec3 nm = vec3(d.xy * 2.0 - 1.0, 0.0);
	vec3 n = normalize(TANGENT * nm.x + BINORMAL * nm.y + NORMAL);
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
	float ao = painted ? 1.0 : d.a * COLOR.r;
	float sun = sunbeams(world_pos, open);
	ALBEDO = a * (1.0 - SNOW_CALM * white) * sun * mix(0.6, 1.0, ao);
	ROUGHNESS = rough;
	SPECULAR = 0.2 * sun;
	vec3 wv = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
	EMISSION = a * under_canopy(wn, open) * ao * 0.95 + sky_reflection(wv, wn, rough, ao * mix(0.3, 1.0, open));
}
