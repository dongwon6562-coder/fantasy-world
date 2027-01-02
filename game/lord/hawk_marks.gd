class_name HawkMarks
extends Control
## 매사냥 동안 매(흰 고리)와 자고새(금빛 고리)가 어디 있는지 알려 준다. 화면 밖이면 가장자리의 세모로 가리킨다.
## 매가 새의 위에 가까워질수록 흰 고리가 금빛으로 물든다.

const PALE := Color(1.0, 0.98, 0.92)
const GOLD := Color(1.0, 0.78, 0.30)
const EDGE := 46.0

var hunt: Hawking


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if hunt == null or not hunt.running or hunt.falcon == null or hunt.phase not in ["climb", "stoop"]:
		return
	var near := hunt.nearness()
	_mark(hunt.falcon.global_position, PALE.lerp(GOLD, near), 15.0)
	if hunt.quarry.visible:
		_mark(hunt.quarry.global_position, GOLD, 12.0)


func _mark(at: Vector3, color: Color, wide: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var inner := Rect2(Vector2.ONE * EDGE, size - Vector2.ONE * EDGE * 2.0)
	var shown := camera.unproject_position(at) * size / get_viewport_rect().size
	var behind := camera.is_position_behind(at)
	if not behind and inner.has_point(shown):
		draw_arc(shown, wide, 0.0, TAU, 32, Color(0, 0, 0, 0.35), 4.0, true)
		draw_arc(shown, wide, 0.0, TAU, 32, Color(color, 0.85), 2.0, true)
		return
	var way := shown - size * 0.5
	if behind:
		way = -way
		if absf(way.y) > absf(way.x):
			way.y = -absf(way.y)
	way = way.normalized()
	var reach := minf(inner.size.x * 0.5 / maxf(absf(way.x), 0.001), inner.size.y * 0.5 / maxf(absf(way.y), 0.001))
	var tip := size * 0.5 + way * reach
	var side := Vector2(-way.y, way.x)
	draw_colored_polygon(PackedVector2Array([tip + way * 13.0, tip - way * 7.0 + side * 10.0, tip - way * 7.0 - side * 10.0]), Color(color, 0.9))
