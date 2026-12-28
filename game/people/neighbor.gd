extends Node3D
## 골목에 사는 이웃 마르타. 재질, 움직임, 대화, 하루 일과를 잇는다.


func _ready() -> void:
	PersonLook.dress($Model, "neighbor")
	PersonLook.lighten($Model, "neighbor")
	$Body.setup($Model, $Voice, "neighbor", true)
	Cape.hang($Body.skeleton, $Body.skeleton.find_child("whole", false, false).skin, "neighbor", self)
	$Talk.title = "이웃 마르타"
	$Talk.moods = NeighborTalk.MOODS
	$Talk.setup($Body, $Ui, "res://people/talk/neighbor/", "neighbor")
	_begin.call_deferred()


## 플레이어의 자리를 알아야 어디서 나타날지 정한다
func _begin() -> void:
	$Errand.setup($Body, $Talk)
