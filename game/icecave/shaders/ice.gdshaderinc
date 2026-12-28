// 얼음 동굴의 벽과 바닥. 속이 들여다보이는 얼음 위에 서리와 눈이 앉아 있다.
// 정점 색: R 가림, G 틈으로 든 낮빛(제곱근, 3이 1), B 얼음 너머로 비쳐 드는 빛(3.5가 1), A 눈이 쌓인 정도
#include "res://forest/shaders/forest.gdshaderinc"
global uniform vec4 orb;

uniform sampler2D ice_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ice_detail : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float outside = 0.0;           // 어귀의 바깥 얼음
uniform float lake = 0.0;              // 언 호수가 있는 방
uniform float shiver = 0.0;            // 얼음 밑에서 무엇이 지나가는 떨림

const float LAKE_Y = 47.0;

varying vec3 at;

// 두꺼운 얼음을 지나온 바깥빛. 많이 들수록 희고, 어두울수록 깊은 파랑만 남는다
vec3 through_ice(float l) {
	float day = daylight * mix(1.0, 0.55, overcast) + (1.0 - daylight) * mix(0.30, 0.045, night);
	l = pow(l, 0.84) * 1.75 * day;
	vec3 deep = vec3(0.040, 0.200, 0.44) * l;
	vec3 clear = vec3(0.46, 0.80, 0.95) * l;
	return mix(deep, clear, clamp(sqrt(l) * 0.72, 0.06, 1.0));
}

struct Side { vec2 uv; vec3 u; vec3 v; float w; };

void sides(vec3 n, out Side a, out Side b) {
	vec3 w = pow(abs(n), vec3(4.0));
	Side x = Side(vec2(at.z, -at.y), vec3(0.0, 0.0, 1.0), vec3(0.0, 1.0, 0.0), w.x);
	Side y = Side(at.xz, vec3(1.0, 0.0, 0.0), vec3(0.0, 0.0, -1.0), w.y);
	Side z = Side(vec2(at.x + 13.7, -at.y + 5.1), vec3(1.0, 0.0, 0.0), vec3(0.0, 1.0, 0.0), w.z);
	if (w.x >= w.y && w.x >= w.z) {
		a = x; b = w.y > w.z ? y : z;
	} else if (w.y >= w.z) {
		a = y; b = w.x > w.z ? x : z;
	} else {
		a = z; b = w.x > w.y ? x : y;
	}
	float low = min(w.x, min(w.y, w.z));
	a.w = max(a.w - low, 0.0001); b.w = max(b.w - low, 0.0);
	float all = a.w + b.w;
	a.w /= all; b.w /= all;
}
