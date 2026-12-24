extends Node3D
## 빵집 주인. 재질, 움직임, 대화를 잇는다.


func _ready() -> void:
	PersonLook.dress($Model)
	$Body.setup($Model, $Voice)
	$Talk.setup($Body, $Ui)
