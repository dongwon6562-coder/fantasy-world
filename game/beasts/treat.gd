class_name Treat
extends Food
## 손바닥에 올려 동물에게 내미는 먹이

var _piece: Node3D
var _full := 1.0


static func make(item: String) -> Treat:
	var made := Treat.new()
	if item == "bread":
		made._piece = Bread.new()
	else:
		made._piece = Kit.food(item)
		made._full = 0.62 if item in ["carrot", "trout"] else 1.0
	made._piece.scale = Vector3.ONE * made._full
	made.add_child(made._piece)
	return made


func is_food() -> bool:
	return false


func shrink(left: float) -> void:
	if left <= 0.0:
		visible = false
		return
	create_tween().tween_property(_piece, "scale", Vector3.ONE * _full * lerpf(0.45, 1.0, left), 0.2)
