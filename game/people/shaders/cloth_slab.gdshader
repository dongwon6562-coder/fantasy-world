shader_type spatial;
render_mode cull_back, ambient_light_disabled;
// 앞뒤 두 겹으로 닫힌 천(긴 앞치마). 안쪽 겹은 그리지 않는다. 멀리서 모형이 간단해지면 안쪽 겹이 바깥 겹을 뚫고 나와 구멍처럼 보인다.
#include "res://people/shaders/cloth.gdshaderinc"
