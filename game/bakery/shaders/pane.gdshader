shader_type spatial;
render_mode unshaded;
// 안에서 본 납선 유리창. 바깥의 노을과 골목이 울퉁불퉁한 유리 너머로 번져 보인다.
#include "res://alley/shaders/common.gdshaderinc"

uniform float facing = 0.0;      // 창이 보는 쪽이 +x에서 돌아간 각도
uniform float base = 0.0;        // 방바닥의 높이
uniform vec3 beyond = vec3(0.30, 0.33, 0.20);     // 낮에 창 너머 아래쪽에 비치는 것의 색
varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_pos.y -= base;
	world_pos.xz = mat2(vec2(cos(facing), -sin(facing)), vec2(sin(facing), cos(facing))) * world_pos.xz;
}

void fragment() {
	vec2 p = UV * vec2(4.6, 3.4);
	vec2 q = vec2(p.x + p.y, p.x - p.y);
	vec2 cell = floor(q);
	vec2 f = abs(fract(q) - 0.5);
	float edge = 0.5 - max(f.x, f.y);
	float w = fwidth(edge) + 0.0001;
	float lead = 1.0 - smoothstep(0.045 - w, 0.045 + w, edge);
	vec2 tilt = vec2(hash12(cell + floor(world_pos.zx)), hash12(cell * 1.7 + 9.0)) - 0.5;
	vec3 wv = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec2 wave = vec2(value_noise(world_pos.zy * 9.0), value_noise(world_pos.yz * 11.0 + 4.0)) - 0.5;
	wv.xz = mat2(vec2(cos(facing), -sin(facing)), vec2(sin(facing), cos(facing))) * wv.xz;
	// 유리 너머 2m쯤의 바깥: 아래는 어두운 담, 위로 갈수록 노을
	vec2 far = world_pos.zy - wv.zy * 2.2 / max(abs(wv.x), 0.25) + tilt * 0.30 + wave * 0.16;
	float sky = smoothstep(1.2, 2.3, far.y + (value_noise(far * 1.7) - 0.5) * 0.9);
	vec3 low = vec3(0.42, 0.20, 0.09) * (0.5 + value_noise(far * 2.6));
	vec3 high = mix(vec3(2.6, 1.05, 0.36), vec3(2.1, 1.15, 0.72), clamp(far.y - 2.0, 0.0, 1.0));
	vec3 glass = mix(low, high, sky) * (0.86 + 0.28 * tilt.x) * (0.9 + 0.35 * wave.x);
	glass = mix(glass, mix(vec3(0.006, 0.007, 0.012), vec3(0.085, 0.115, 0.20), sky) * (0.86 + 0.28 * tilt.x), night);
	glass = mix(glass, mix(beyond * (0.5 + value_noise(far * 2.6)), vec3(1.75, 1.95, 2.25), sky) * (0.86 + 0.28 * tilt.x) * (0.9 + 0.35 * wave.x) * day_tint, daylight);
	float grime = value_noise(world_pos.zy * 5.0) * 0.5 + value_noise(world_pos.zy * 21.0) * 0.3;
	glass *= 1.0 - 0.45 * grime;
	ALBEDO = mix(glass, vec3(0.035, 0.022, 0.016), lead);
}
