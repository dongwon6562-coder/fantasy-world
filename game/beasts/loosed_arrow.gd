class_name LoosedArrow
extends Node3D
## 산적 궁수가 쏜 화살. 막거나 비킬 수 있고, 빗나가면 땅과 나무에 한동안 박혀 있다.

const FAST := 25.0
const DROP := 5.0
const LONG := 0.70

var _speed := Vector3.ZERO
var _hurt := 0.0
var _by: Brute
var at_foe: Node3D               ## 맞은편 병사를 노리고 쏘았으면 그 병사
var called := "archer"
var _player: Node3D
var _time := 0.0
var _stuck := false
var _sound := AudioStreamPlayer3D.new()


## 장면에 넣은 다음에 부른다
func fly(from: Vector3, goal: Vector3, much: float, by: Brute, player: Node3D) -> void:
	var shaft := Arms.make("arrow")
	shaft.position.z = -LONG
	add_child(shaft)
	_sound.unit_size = 6.0
	_sound.max_distance = 45.0
	add_child(_sound)
	global_position = from
	_hurt = much
	_by = by
	_player = player
	var time := from.distance_to(goal) / FAST
	_speed = (goal - from) / time + Vector3(0, DROP * time * 0.5, 0)
	_turn()


func _turn() -> void:
	var way := _speed.normalized()
	global_basis = Basis.looking_at(-way, Vector3.UP if absf(way.y) < 0.98 else Vector3.RIGHT)


func _physics_process(delta: float) -> void:
	_time += delta
	if _stuck:
		if _time > 20.0:
			queue_free()
		return
	var from := global_position
	_speed.y -= DROP * delta
	var to := from + _speed * delta
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [_player.get_rid()] + ([_by._solid.get_rid()] if is_instance_valid(_by) else [])
	var wall := get_world_3d().direct_space_state.intersect_ray(query)
	var near := Geometry3D.get_closest_point_to_segment(_player.global_position + Vector3(0, 1.15, 0), from, to)
	var off := near - _player.global_position
	if Vector2(off.x, off.z).length() < 0.30 and off.y > 0.0 and off.y < 1.8 and not (wall and from.distance_to(wall.position) < from.distance_to(near)):
		if _player.sidestep._since > _player.sidestep.SAFE:
			_player.wounds.hurt(_hurt, from, called, null)
			_play()
			_done()
			return
	if at_foe != null and is_instance_valid(at_foe) and at_foe.can_be_hit():
		var mark: Vector3 = at_foe.chest()
		if Geometry3D.get_closest_point_to_segment(mark, from, to).distance_to(mark) < 0.55:
			at_foe.pierced(from, _hurt)
			_play()
			_done()
			return
	if wall and not wall.collider is AnimatableBody3D:
		global_position = wall.position + _speed.normalized() * 0.06
		_stuck = true
		_time = 0.0
		_play()
		return
	global_position = to
	_turn()
	if _time > 4.0:
		queue_free()


func _done() -> void:
	_stuck = true
	visible = false
	_time = 18.5


func _play() -> void:
	_sound.stream = load("res://company/sounds/arrow_hit_%d.ogg" % randi_range(1, 2))
	_sound.play()
