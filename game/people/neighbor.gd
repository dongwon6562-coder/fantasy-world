extends Node3D
## 골목에 사는 이웃 여인. 재질, 움직임, 하루 일과와 대화를 잇는다.


func _ready() -> void:
	PersonLook.dress($Model, "neighbor")
	$Body.setup($Model, $Voice, "neighbor", true)
