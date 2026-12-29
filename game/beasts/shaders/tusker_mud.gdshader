shader_type spatial;
// 이끼엄니가 나무에 문지른 진흙과 뒹군 진흙탕. 가장자리는 잡음을 따라 뜯긴다.
uniform sampler2D mud_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D mud_detail : filter_linear_mipmap, repeat_enable;
uniform bool flat_ = false;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float grain(vec2 p, float wrap) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	float x = mod(i.x, wrap); float X = mod(i.x + 1.0, wrap);
	return mix(mix(hash(vec2(x, i.y)), hash(vec2(X, i.y)), f.x), mix(hash(vec2(x, i.y + 1.0)), hash(vec2(X, i.y + 1.0)), f.x), f.y);
}

void fragment() {
	vec2 uv = flat_ ? UV * 3.4 : UV * vec2(2.0, 1.6);
	vec3 raw = texture(mud_tex, uv).rgb;
	vec3 mud = vec3(0.150, 0.098, 0.058) * mix(0.55, 1.5, dot(raw, vec3(0.333)));
	float rough = grain(UV * 7.0, 7.0) * 0.6 + grain(UV * 21.0, 21.0) * 0.4;
	float keep;
	float wet;
	if (flat_) {
		float r = length(UV * 2.0 - 1.0);
		keep = smoothstep(1.0, 0.72, r + (rough - 0.5) * 0.55);
		wet = smoothstep(0.75, 0.2, r + (rough - 0.5) * 0.8);
		mud *= mix(0.62, 0.30, wet);
		ROUGHNESS = mix(0.85, 0.16, wet);
		SPECULAR = 0.5;
	} else {
		float up = min(UV.y * 2.0, 1.0);
		keep = smoothstep(0.42, 0.60, rough + 0.95 * sin(up * 3.1416) - 0.42);
		mud = mix(mud, vec3(0.26, 0.195, 0.125), smoothstep(0.45, 0.75, rough)) * mix(0.8, 1.15, rough);
		ROUGHNESS = 0.92;
		SPECULAR = 0.2;
	}
	ALBEDO = mud;
	NORMAL_MAP = texture(mud_detail, uv).rgb;
	NORMAL_MAP_DEPTH = flat_ ? 1.0 - 0.7 * wet : 1.6;
	ALPHA = keep;
}
