shader_type canvas_item;
// 지도의 가장자리를 종이에 스미게 하고, 두 쪽이 만나는 가운데는 어둡게 접는다.

uniform vec2 size = vec2(560.0, 330.0);
varying vec2 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	vec2 near = min(at, size - at);
	COLOR.a *= smoothstep(0.0, 16.0, near.x) * smoothstep(0.0, 16.0, near.y);
	float fold = abs(at.x - size.x * 0.5);
	COLOR.rgb *= 1.0 - 0.58 * exp(-fold / 6.5) - 0.18 * exp(-fold / 28.0);
}
