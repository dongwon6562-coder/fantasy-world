class_name BoarBody
extends TuskerBody
## 여느 멧돼지의 몸짓. 이끼엄니와 뼈와 털은 같고, 몸이 작아 걸음이 잦다. 등의 이끼와 바위와 박힌 창은 없다.

const OLD := ["moss", "fern", "rock", "spear"]
const SMALL := {fur_near = 7.0, mane_near = 9.0}

var sow := false                 ## 암컷은 엄니가 짧다


func _init(big := 0.9, is_sow := false) -> void:
	size = big
	sow = is_sow


func _model() -> Node3D:
	super()
	for node in _meshes.duplicate():
		var key := String(node.name)
		if key in OLD:
			_meshes.erase(node)
			node.free()
			continue
		node.visibility_range_end = SMALL.get(key, 70.0)
		if key == "mane_far":
			node.visibility_range_begin = SMALL.mane_near
		if key == "fur_far":
			node.visibility_range_begin = SMALL.fur_near
	if sow:
		snap("l")
		snap("r")
	return _tilted


func _gait() -> Dictionary:
	var k := clampf(speed / 7.0, 0.0, 1.0)
	return {time = lerpf(0.95, 0.36, sqrt(k)), duty = lerpf(0.66, 0.32, k), lift = lerpf(0.06, 0.14, k),
		order = [0.0, lerpf(0.25, 0.52, k), lerpf(0.5, 0.12, k), lerpf(0.75, 0.64, k)], bound = smoothstep(0.4, 1.0, k)}
