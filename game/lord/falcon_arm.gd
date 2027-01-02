class_name FalconArm
extends Node3D
## 매잡이의 왼팔. 두꺼운 장갑 위에 매가 앉아 있다.

var falcon: Falcon
var away := false                ## 매를 날려 보낸 동안
var _body: PersonBody


static func hang(body: PersonBody) -> FalconArm:
	var made := FalconArm.new()
	made.name = "FalconArm"
	made._body = body
	body.skeleton.add_child(made)
	return made


func _ready() -> void:
	falcon = Falcon.new()
	add_child(falcon)


func _process(_delta: float) -> void:
	falcon.visible = not away
	if _body == null or _body.walk == null:
		return
	var moving: bool = _body.walk.pace > 0.05
	_body.grasp.left = {at = Vector3(0.25, 1.10, 0.27), along = Vector3(-0.95, 0.12, 0.30), much = 0.55 if away else 1.0, fist = 0.8, light = false, wide = 0.25, held = _body.grasp.get("left", {}).get("held", Transform3D.IDENTITY)}
	var hand: Transform3D = _body.grasp.left.held
	falcon.transform = Transform3D(Basis(Vector3.UP, 0.5), hand.origin + Vector3(0.0, 0.045 + (0.006 if moving else 0.0), 0.0))
