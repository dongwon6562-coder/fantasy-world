class_name Arrow
extends Node3D
## 날아가는 화살. 겨눈 상대에게 닿으면 꽂히고, 빗나가면 땅이나 나무에 박힌다.

const FAST := 27.0
const DROP := 4.0
const LAST := 3.0

var _foe: Node3D
var _by: Companion
var _speed := Vector3.ZERO
var _power := 1.0
var _time := 0.0
var _stuck := false
var _sound := AudioStreamPlayer3D.new()


func _init(foe: Node3D, by: Companion, power: float) -> void:
	_foe = foe
	_by = by
	_power = power


## 장면에 넣은 다음에 부른다
func fly(from: Vector3, to: Vector3) -> void:
	var shaft := Arms.make("arrow")
	shaft.position.z = -0.70       # 촉이 원점에 오게
	add_child(shaft)
	_sound.unit_size = 6.0
	_sound.max_distance = 45.0
	add_child(_sound)
	global_position = from
	var time := from.distance_to(to) / FAST
	_speed = (to - from) / time + Vector3(0, DROP * time * 0.5, 0)
	_turn()


func _turn() -> void:
	global_basis = Basis.looking_at(-_speed.normalized(), Vector3.UP if absf(_speed.normalized().y) < 0.98 else Vector3.RIGHT)


func _physics_process(delta: float) -> void:
	_time += delta
	if _stuck:
		if _time > LAST:
			queue_free()
		return
	var from := global_position
	_speed.y -= DROP * delta
	var to := from + _speed * delta
	if is_instance_valid(_foe) and not (_foe.has_method("is_out") and _foe.is_out()):
		var chest: Vector3 = _foe.chest()
		if Geometry3D.get_closest_point_to_segment(chest, from, to).distance_to(chest) < _foe.girth():
			_play()
			_by.land(_foe, from, _power)
			_stuck = true
			visible = false
			_time = LAST - 1.0
			return
	var query := PhysicsRayQueryParameters3D.create(from, to)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit and not (is_instance_valid(_foe) and _foe.is_ancestor_of(hit.collider)):
		global_position = hit.position + _speed.normalized() * 0.05
		_stuck = true
		_time = -8.0                 # 박힌 화살은 한동안 남아 있다
		_play()
		return
	global_position = to
	_turn()
	if _time > 2.5:
		queue_free()


func _play() -> void:
	_sound.stream = load("res://company/sounds/arrow_hit_%d.ogg" % randi_range(1, 2))
	_sound.play()
