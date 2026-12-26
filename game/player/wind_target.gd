class_name WindTarget
extends Node3D
## 바람을 맞으면 무언가 일어나는 자리.

var _blown: Callable             # (from, power)


func _init(blown: Callable) -> void:
	_blown = blown


func _ready() -> void:
	add_to_group("windblown")


func wind_at() -> Vector3:
	return global_position


func blow(from: Vector3, power: float) -> void:
	_blown.call(from, power)
