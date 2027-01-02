class_name MudBody
extends DrownedBody
## 진흙 사람의 몸. 물에 빠진 이의 몸놀림(맨손으로 덮치기)을 빌리고, 진흙 덩어리로 갈아입힌다. 모형은 art/fen/mudman.py

const SPREAD := [[Vector3(0.36, 0.86, 0.20), Vector3(0.05, -0.55, 0.83)], [Vector3(0.33, 1.22, 0.50), Vector3(0.02, 0.05, 0.99)], [Vector3(0.14, 1.20, 0.62), Vector3(-0.30, 0.02, 0.95)]]
static var _mine := {}


func _reach() -> Array:
	return SPREAD


func _book() -> Dictionary:
	if _mine.is_empty():
		var way: Dictionary = (super()["bandit"] as Dictionary).duplicate(true)
		var ready := [Vector3(-0.35, 1.28, 0.48), Vector3(-0.02, 0.12, 0.98)]
		way.merge({relaxed = [Vector3(-0.37, 0.84, 0.18), Vector3(-0.04, -0.60, 0.80)], ready = ready, quick = 0.62}, true)
		for swing: String in way.swings:
			for end: int in [0, -1]:
				way.swings[swing][end] = [way.swings[swing][end][0], ready[0], ready[1]]
		_mine["bandit"] = way
	return _mine


func _shape_of(_look: float) -> String:
	shape = "mudman"
	_tilt = 0.0
	return shape


func _poses(_shape: String) -> String:
	return "bandit1"


func _dress(model: Node3D, of: String) -> void:
	super(model, of)
	_skin.set_shader_parameter("dye", Vector3(0.050, 0.036, 0.022))
	_skin.set_shader_parameter("fire", Vector3(0.50, 0.95, 0.25))
	_skin.set_shader_parameter("wet", 0.8)
	_skin.set_shader_parameter("oozing", 1.0)
