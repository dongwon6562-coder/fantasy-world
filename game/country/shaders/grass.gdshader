shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
// 나라 전체의 밑땅에 나는 풀. 벌판의 풀과 같은 식으로 그리고, 읽는 그림만 다르다.
#define COUNTRY
#include "res://wilds/shaders/wilds.gdshaderinc"
#include "res://wilds/shaders/grass.gdshaderinc"
