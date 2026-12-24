extends Control
## 걷기 손잡이 그림. 손가락을 대고 있을 때만 옅게 보인다.

var _center := Vector2.ZERO
var _knob := Vector2.ZERO
var _radius := 64.0


func show_stick(center: Vector2, knob: Vector2, radius: float, active: bool) -> void:
	_center = center
	_knob = knob
	_radius = radius
	visible = active
	queue_redraw()


func _draw() -> void:
	draw_circle(_center, _radius, Color(1, 1, 1, 0.07))
	draw_arc(_center, _radius, 0, TAU, 64, Color(1, 1, 1, 0.28), 1.5, true)
	draw_circle(_center + _knob, _radius * 0.36, Color(1, 1, 1, 0.30))
