class_name CockatriceBody
extends BladeBody
## 돌닭의 몸. 칼깃새의 몸놀림에 뱀의 꼬리와 노려보는 눈을 더한다.

var glare := 0.0                 ## 눈이 타오르는 정도


func _model() -> Node3D:
	_tilted = load("res://beasts/models/cockatrice.glb").instantiate()
	_hides = PlumeLook.dress(_tilted, "cockatrice", 220.0)
	for node in _hides:
		node.custom_aabb = AABB(Vector3(-1.6, -0.6, -2.8), Vector3(3.2, 3.6, 4.4))
	return _tilted


func _pose(gait: Dictionary) -> void:
	super(gait)


## 뱀의 꼬리는 늘 저 혼자 꿈틀거린다
func _bend(bone: String, x: float, y: float, z: float) -> void:
	if bone.begins_with("tail_"):
		var i := int(bone.get_slice("_", 1))
		var lash := 0.10 + 0.10 * flare + 0.10 * glare
		x = (x if i < 2 else 0.0) + 0.05 * sin(_time * 1.3 - i * 0.7) + (0.42 if i < 4 else -0.30) * maxf(flare, 0.45) * (1.0 - fallen)
		y = (y if i < 2 else 0.0) + lash * sin(_time * (1.7 + 1.2 * flare) - i * 0.85) * (1.0 - 0.9 * fallen) - 0.10 * turn
	super(bone, x, y, z)
