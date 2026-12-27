shader_type spatial;
render_mode ambient_light_disabled, cull_disabled, shadows_disabled;
// 약초와 꽃. INSTANCE_CUSTOM.x는 살아 있는 정도: 0이면 말라 꺾이고, 1이면 꽃이 핀다. COLOR의 뜻은 garden.gd에 적었다.
#include "res://forest/shaders/forest.gdshaderinc"

varying vec3 world_pos;
varying vec3 part;
uniform vec3 petal = vec3(0.8);
varying float life;

void vertex() {
	life = INSTANCE_CUSTOM.x;
	part = COLOR.rgb;
	vec3 at = MODEL_MATRIX[3].xyz;
	float up = COLOR.g;
	// 시들면 끝이 처지고 오그라든다
	float droop = (1.0 - life) * up * up;
	float turn = INSTANCE_CUSTOM.y * 6.28;
	VERTEX.y *= mix(1.0, 0.42, droop);
	VERTEX.xz += vec2(cos(turn), sin(turn)) * droop * 0.12;
	VERTEX.xz += vec2(sin(TIME * 1.3 + at.x * 3.0), cos(TIME * 1.1 + at.z * 3.0)) * 0.012 * up * life;
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float fresh = smoothstep(0.1, 0.9, life);
	// 잎맥과 끝으로 갈수록 옅어지는 색
	float across = abs(UV.x);
	float vein = 1.0 - smoothstep(0.0, 0.16, across);
	vein = max(vein, 0.5 * smoothstep(0.8, 1.0, sin((UV.y * 6.0 - across * 1.3) * 6.28)));
	float tone = mix(0.62, 1.12, UV.y) * mix(0.9, 1.3, vein) * mix(1.0, 0.8, across);
	vec3 leaf = mix(vec3(0.13, 0.090, 0.048), vec3(0.046, 0.082, 0.030), fresh) * part.b * tone;
	vec3 bloom = mix(vec3(0.15, 0.10, 0.06), petal * 0.42, fresh) * part.b * mix(0.6, 1.1, UV.y);
	bloom = mix(vec3(0.16, 0.085, 0.015) * part.b, bloom, step(0.8, part.r));
	vec3 a = mix(leaf, bloom, step(0.5, part.r));
	vec3 wn = (INV_VIEW_MATRIX * vec4(FRONT_FACING ? NORMAL : -NORMAL, 0.0)).xyz;
	float sun = sunbeams(world_pos, 0.8);
	ALBEDO = a * sun;
	ROUGHNESS = 0.8;
	SPECULAR = 0.1;
	BACKLIGHT = a * 0.35 * sun;
	EMISSION = a * under_canopy(normalize(wn + vec3(0.0, 0.8, 0.0)), 0.8);
}
