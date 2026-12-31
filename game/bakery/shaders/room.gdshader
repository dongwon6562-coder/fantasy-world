shader_type spatial;
render_mode unshaded;
// 빵집 안의 물체. 구운 빛 두 장(변하지 않는 빛, 일렁이는 화덕 빛)으로만 밝힌다.
// 실시간 빛은 받지 않는 대신, 빛이 오는 쪽을 알고 있어 표면의 굴곡과 윤기가 살아난다.
#include "res://bakery/shaders/room_surface.gdshaderinc"
