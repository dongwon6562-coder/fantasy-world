extends Node3D
## 여관 주인 브루노. 재질, 움직임, 대화, 하루 일을 잇는다.


func _ready() -> void:
	PersonLook.dress($Model, "innkeeper")
	PersonLook.lighten($Model, "innkeeper")
	$Body.setup($Model, $Voice, "innkeeper", true)
	Cape.hang($Body.skeleton, $Body.skeleton.find_child("whole", false, false).skin, "innkeeper", self)
	$Talk.title = "여관 주인 브루노"
	$Talk.moods = InnkeeperTalk.MOODS
	$Talk.setup($Body, $Ui, "res://people/talk/innkeeper/", "innkeeper")
	_begin.call_deferred()


## 여관의 바닥이 놓인 다음에 세운다
func _begin() -> void:
	$Errand.setup($Body, $Talk)
