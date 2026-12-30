class_name Shaft
extends Node3D
## 플레이어가 쏜 화살. 짐승, 사람, 몬스터에게 맞거나 땅과 나무에 박힌다. 부러지지 않았으면 뽑아서 다시 쓴다.
## 사냥감은 "quarry" 그룹의 pierced(from, to, power)로 응한다: 맞았으면 맞은 자리를, 아니면 INF를 돌려준다.

const DROP := 7.0                ## 1초에 떨어지는 빠르기가 느는 만큼
const LONG := 0.76
const MOST := 14                 ## 세상에 남겨 두는 화살
const WHOLE := 0.72              ## 부러지지 않고 박힐 가능성
const BITE := 1.9                ## 다 당긴 화살이 몬스터에게 주는 아픔
const PERSON := 0.85

static var _lying: Array[Shaft] = []

var spare := false               ## 곁들여 쏜 화살. 박히면 부러진다

var _through := []               # 뚫고 지나간 것
var _speed := Vector3.ZERO
var _power := 1.0
var _from := Vector3.ZERO        # 쏜 사람의 자리
var _owner: CharacterBody3D
var _time := 0.0
var _stuck := false
var _sound := AudioStreamPlayer3D.new()
var _wood := Arms.make("arrow")


func fly(from: Vector3, speed: Vector3, power: float, by: CharacterBody3D) -> void:
	_wood.position.z = -LONG       # 촉이 원점에 오게
	add_child(_wood)
	_sound.unit_size = 7.0
	_sound.max_distance = 60.0
	add_child(_sound)
	global_position = from
	_from = by.eye_position()
	_speed = speed
	_power = power
	_owner = by
	_turn()


func _turn() -> void:
	var way := _speed.normalized()
	global_basis = Basis.looking_at(-way, Vector3.UP if absf(way.y) < 0.98 else Vector3.RIGHT)


func _physics_process(delta: float) -> void:
	if _stuck:
		return
	_time += delta
	var from := global_position
	_speed.y -= DROP * delta
	var to := from + _speed * delta
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [_owner.get_rid()]
	var wall := get_world_3d().direct_space_state.intersect_ray(query)
	if wall and not wall.collider is AnimatableBody3D and not wall.collider is CharacterBody3D:
		to = wall.position
	if _pierce(from, to):
		return
	if wall and to == wall.position:
		_stick(wall)
		return
	global_position = to
	_turn()
	if _time > 4.0 or global_position.y < -80.0:
		queue_free()


## 날아온 만큼의 사이에 있는 것을 맞힌다
func _pierce(from: Vector3, to: Vector3) -> bool:
	var away := _from.distance_to(to)
	for one: Node in get_tree().get_nodes_in_group("quarry"):
		var at: Vector3 = one.pierced(from, to, _power)
		if at.is_finite():
			_hit(at)
			if one is Node3D and one.has_method("carry_arrow"):
				global_position = at + _speed.normalized() * 0.16
				_stuck = true
				one.carry_arrow(self)
			else:
				_leave()
			return true
	for beast: Node3D in get_tree().get_nodes_in_group("beasts"):
		if not beast.visible or not beast.has_method("cut") or beast.has_method("is_out") and beast.is_out() or beast in _through:
			continue
		var chest: Vector3 = beast.chest()
		var near := Geometry3D.get_closest_point_to_segment(chest, from, to)
		if near.distance_to(chest) > beast.girth() * 1.05:
			continue
		var soft: bool = beast.cut(_from, _power * BITE * Settings.might() * Chill.crack(beast) * Blade.hunted(beast, _from) * Foe.dealt(beast, Skill.level("bow")), _power > 1.1)
		_hit(near, not soft)
		if soft:
			Arts.fill(0.15)
			Skill.practise("bow", 1.0 + clampf(away / 25.0, 0.0, 1.0), beast)
			_owner.punch(0.35)
			if Skill.can("bow", 4) and _through.is_empty():      # 뚫고 뒤의 것까지 간다
				_through.append(beast)
				_power *= 0.8
				return false
		_leave()
		return true
	for person: PersonTalk in get_tree().get_nodes_in_group("talkers"):
		if not person.owner.visible or person.harm.state == "down" or Company.is_shielded(person):
			continue
		var chest: Vector3 = person.eyes() - Vector3(0, 0.40, 0)
		var pair := Geometry3D.get_closest_points_between_segments(chest - Vector3(0, 0.75, 0), chest + Vector3(0, 0.5, 0), from, to)
		if pair[0].distance_to(pair[1]) < 0.24:
			Memory.keep_before()
			person.harm.hit(PERSON * minf(_power, 1.2), "player", _from)
			_hit(pair[1])
			_leave()
			return true
	var gone := from.distance_to(to)
	for i in ceili(gone / 0.5):      # 큰 도시의 사람
		var at := CityLaw.strike(from.lerp(to, i / ceilf(gone / 0.5)), Vector3.ZERO, 0.42, PERSON * minf(_power, 1.2))
		if at.is_finite():
			_hit(at)
			_leave()
			return true
	return false


func _hit(at: Vector3, hard := false) -> void:
	global_position = at
	_sound.stream = load("res://company/sounds/arrow_hit_%d.ogg" % randi_range(1, 2)) if not hard else load("res://guild/sounds/clang_%d.ogg" % randi_range(1, 2))
	_sound.play()
	Input.vibrate_handheld(35)


## 소리가 끝나면 사라진다
func _leave() -> void:
	_stuck = true
	_wood.visible = false
	get_tree().create_timer(1.5).timeout.connect(queue_free)


func _stick(wall: Dictionary) -> void:
	_stuck = true
	var way := _speed.normalized()
	global_position = wall.position + way * randf_range(0.05, 0.09)
	_sound.stream = load("res://company/sounds/arrow_hit_%d.ogg" % randi_range(1, 2))
	_sound.play()
	get_tree().call_group("listeners", "hear", wall.position, 8.0)
	get_tree().call_group("herd", "hear_arrow", wall.position)
	get_tree().call_group("animals", "dread", wall.position)
	_quiver_in_place()
	if spare or randf() > WHOLE:              # 대가 부러져 못 쓴다
		_break()
	else:
		var spot := Spot.new(Vector3(0, 0, -LONG * 0.55), 2.4, func(_who = null) -> String: return "화살 뽑기")
		spot.used.connect(_pick)
		add_child(spot)
	_lying.append(self)
	_lying = _lying.filter(func(one: Shaft) -> bool: return is_instance_valid(one))
	if _lying.size() > MOST:
		_lying.pop_front().queue_free()


## 박힌 화살이 부르르 떤다
func _quiver_in_place() -> void:
	var rest := _wood.transform
	var shake := create_tween()
	shake.tween_method(func(t: float) -> void:
		_wood.transform = Transform3D(Basis(Vector3.RIGHT, sin(t * 60.0) * 0.045 * (1.0 - t) * (1.0 - t)), Vector3.ZERO) * rest, 0.0, 1.0, 0.7)


## 깃이 달린 쪽이 꺾여 매달린다
func _break() -> void:
	var rest := _wood.transform
	_wood.transform = Transform3D(Basis(Vector3.RIGHT, 0.0), Vector3.ZERO) * rest
	for part: MeshInstance3D in _wood.find_children("*", "MeshInstance3D", true, false):
		if part.name.ends_with("feather"):
			part.visible = false
	_wood.scale.z = 0.45
	_wood.position.z = -LONG * 0.45


func _pick() -> void:
	if Gear.arrows >= Gear.QUIVER:
		get_tree().call_group("notice", "tell", "화살통이 가득 찼다.")
		return
	Gear.add_arrows(1)
	get_tree().call_group("notice", "tell", "화살을 뽑았다. (%d)" % Gear.arrows)
	_lying.erase(self)
	queue_free()
