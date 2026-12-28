extends Node3D
## 빵집 주인. 재질, 움직임, 대화, 하루 일을 잇는다.


func _ready() -> void:
	PersonLook.dress($Model)
	PersonLook.lighten($Model, "baker")
	$Body.setup($Model, $Voice, "baker", true)
	Cape.hang($Body.skeleton, $Body.skeleton.find_child("whole", false, false).skin, "baker", self)
	$Talk.title = "빵집 주인"
	$Talk.moods = BakerTalk.MOODS
	$Talk.setup($Body, $Ui, "res://people/talk/", "baker")
	$Errand.setup($Body, $Talk)
