class_name Fighter
extends Node3D
## 무기를 다룰 줄 아는 사람의 손. 여느 때에는 무기를 몸에 차고 있다가, 싸울 때 뽑아 들고 휘두르거나 쏜다.
## 몸(PersonBody)의 grasp에 손이 갈 자리를 적어 주면 팔이 따라온다. 주민의 뿌리에 붙이고, 자리는 모두 모형의 좌표다(x 왼손 쪽, z 앞).

signal struck                      ## 휘두른 것이 닿을 순간
signal loosed                      ## 화살을 놓은 순간

const DRAW_TIME := 0.7
## 휘두르기: [시각, 오른손의 자리, 무기가 뻗는 쪽]
const CUTS := {
	"chop": [[0.0, Vector3(-0.25, 1.04, 0.32), Vector3(-0.12, 0.80, 0.58)], [0.36, Vector3(-0.25, 1.58, 0.06), Vector3(-0.05, 0.62, -0.78)], [0.48, Vector3(-0.24, 1.62, 0.02), Vector3(-0.05, 0.50, -0.86)],
		[0.61, Vector3(-0.08, 1.06, 0.55), Vector3(0.08, -0.26, 0.95)], [0.78, Vector3(0.00, 0.80, 0.48), Vector3(0.20, -0.70, 0.66)], [1.20, Vector3(-0.25, 1.04, 0.32), Vector3(-0.12, 0.80, 0.58)]],
	"sweep": [[0.0, Vector3(-0.25, 1.04, 0.32), Vector3(-0.12, 0.80, 0.58)], [0.34, Vector3(-0.52, 1.24, 0.04), Vector3(-0.72, 0.30, -0.62)], [0.46, Vector3(-0.54, 1.24, -0.01), Vector3(-0.70, 0.22, -0.68)],
		[0.59, Vector3(-0.12, 1.12, 0.56), Vector3(0.05, 0.02, 1.0)], [0.73, Vector3(0.22, 1.04, 0.38), Vector3(0.86, -0.05, 0.50)], [1.15, Vector3(-0.25, 1.04, 0.32), Vector3(-0.12, 0.80, 0.58)]],
	"thrust": [[0.0, Vector3(-0.25, 1.04, 0.32), Vector3(-0.12, 0.80, 0.58)], [0.30, Vector3(-0.36, 1.18, 0.05), Vector3(0.08, 0.02, 1.0)], [0.42, Vector3(-0.37, 1.18, 0.00), Vector3(0.08, 0.02, 1.0)],
		[0.54, Vector3(-0.10, 1.22, 0.60), Vector3(0.03, 0.00, 1.0)], [0.70, Vector3(-0.10, 1.21, 0.58), Vector3(0.03, -0.02, 1.0)], [1.10, Vector3(-0.25, 1.04, 0.32), Vector3(-0.12, 0.80, 0.58)]],
}
## 두 손으로 쥔 도끼는 더 크고 느리다
const HEWS := {
	"chop": [[0.0, Vector3(-0.12, 1.10, 0.36), Vector3(-0.42, 0.74, 0.52)], [0.50, Vector3(-0.16, 1.66, 0.10), Vector3(-0.12, 0.52, -0.84)], [0.68, Vector3(-0.15, 1.69, 0.06), Vector3(-0.12, 0.42, -0.90)],
		[0.84, Vector3(-0.04, 1.02, 0.56), Vector3(0.04, -0.34, 0.94)], [1.04, Vector3(-0.02, 0.76, 0.50), Vector3(0.10, -0.76, 0.62)], [1.60, Vector3(-0.12, 1.10, 0.36), Vector3(-0.42, 0.74, 0.52)]],
	"sweep": [[0.0, Vector3(-0.12, 1.10, 0.36), Vector3(-0.42, 0.74, 0.52)], [0.46, Vector3(-0.42, 1.26, 0.16), Vector3(-0.80, 0.26, -0.52)], [0.62, Vector3(-0.43, 1.26, 0.12), Vector3(-0.78, 0.20, -0.58)],
		[0.79, Vector3(-0.06, 1.08, 0.54), Vector3(0.02, -0.06, 1.0)], [0.96, Vector3(0.18, 1.00, 0.40), Vector3(0.84, -0.12, 0.50)], [1.50, Vector3(-0.12, 1.10, 0.36), Vector3(-0.42, 0.74, 0.52)]],
}
const HITS := {"chop": 0.60, "sweep": 0.58, "thrust": 0.53}
const HEW_HITS := {"chop": 0.82, "sweep": 0.77}
const TWIST := {"chop": Vector3(16, 14, 0), "sweep": Vector3(5, 32, 0), "thrust": Vector3(8, 24, 0)}
## 무기를 들고 걸을 때의 손
const LOOSE := {"sword": [Vector3(-0.27, 0.86, 0.14), Vector3(-0.10, -0.30, 0.95)], "axe": [Vector3(-0.16, 0.98, 0.30), Vector3(-0.60, 0.62, 0.50)]}
const SHIELD_LOOSE := [Vector3(0.29, 0.94, 0.17), Vector3(0.80, 0.0, 0.60)]       ## 방패의 자리와 향하는 쪽
const SHIELD_GUARD := [Vector3(0.15, 1.14, 0.36), Vector3(0.24, 0.02, 0.97)]
const SHIELD_BLOCK := [Vector3(0.04, 1.26, 0.42), Vector3(0.00, 0.10, 1.0)]
const BOW_LOOSE := [Vector3(0.28, 0.80, 0.14), Vector3(0.06, 0.22, 0.97), Vector3(0.10, -0.97, 0.22)]      ## 활의 자리, 윗날개가 뻗는 쪽, 앞쪽
## 쏘기: 화살을 뽑음, 시위에 먹임, 다 당김, 놓음, 손을 거둠
const SHOT := [0.42, 0.85, 1.45, 1.75, 2.25]
const QUIVER := Vector3(-0.27, 1.02, 0.02)
const BRACE := 0.165             ## 시위가 활에서 떨어진 거리
const PULL := 0.47               ## 다 당겼을 때 손과 활 사이
const CHIN := Vector3(-0.05, 1.43, 0.17)      ## 다 당긴 손이 닿는 턱 앞

var kind := "sword"              ## sword 칼과 방패, axe 도끼, bow 활
var drawn := false               ## 뽑아 들어라
var guard := 0.0                 ## 싸울 자세 0~1
var shaken := 0.0
var shaken_from := Vector3.BACK
var aim := Vector3.INF           ## 활을 겨눌 곳(세상 좌표)
var idle_hands := false          ## 앉아 쉬거나 악기를 타느라 두 손을 비운다

var _body: PersonBody
var _rest := {}                  # 무기를 들기 전의 쉬는 자세
var _held: Node3D                # 오른손에 쥔 것
var _shield: Node3D
var _bow: Node3D
var _limbs: Array[Node3D] = []
var _string: Array[MeshInstance3D] = []
var _arrow: Node3D
var _worn: Array[Node3D] = []    # 몸에 찬 것. 그만둘 때 떼어 낸다
var _stowed: Array[Node3D] = []  # 뽑으면 보이지 않는 것
var _hilt: Array[Node3D] = []    # 칼집 위로 나온 자루
var _out := 0.0                  # 뽑은 정도
var _swing := ""
var _time := 0.0
var _hit := false
var _block := 0.0
var _size := 1.0                 # 어른 키 1.70에 견준 몸집
var _grips := {}
var _sound := AudioStreamPlayer3D.new()
var _laid := false               # 활을 곁에 내려놓았다


func setup(body: PersonBody, what: String) -> void:
	_body = body
	kind = what
	_size = body.height() / 1.70
	_rest = body._rest_pose
	body._rest_pose = _rest.duplicate()
	for bone: String in ["spine_1", "spine_2", "spine_3", "neck", "left_arm", "left_elbow"]:
		if not body._rest_pose.has(bone):
			body._rest_pose[bone] = Vector3.ZERO
	body.slack = 0.15
	_sound.unit_size = 5.0
	_sound.max_distance = 40.0
	_sound.position.y = 1.2
	add_child(_sound)
	match kind:
		"sword":
			_held = _take("sword")
			_shield = _take("shield")
			_hang_sword()
			_stow("shield", "spine_3", Vector3(0.0, -0.16, -0.20), Vector3(0.10, PI, 0.0))
			_wear("m_hide", "hips", Vector3(0.0, 0.10, -0.155), Vector3(PI / 2.0, 0, 0))
		"axe":
			_held = _take("felling")
			_stow("felling", "spine_3", Vector3(-0.03, -0.10, -0.155), Vector3(-PI / 2.0 - 0.08, 0.55, 0.0))
			_wear("m_hide", "hips", Vector3(0.0, 0.10, -0.150), Vector3(PI / 2.0, 0, 0))
		"bow":
			_build_bow()
			_wear("quiver", "hips", Vector3(-0.205, 0.085, 0.03), Vector3(-PI / 2.0 + 0.42, 0.0, 0.14))


## 몸을 떠난다. 찼던 것을 모두 거두고 자세를 되돌린다
func take_off() -> void:
	for thing in _worn:
		thing.queue_free()
	for part in _hilt:
		part.visible = true
	_body._rest_pose = _rest
	_body.slack = 1.0
	_body.bare = 0.0
	_body.walk.low = 0.0
	_body.grasp.erase("left")
	_body.grasp.erase("right")
	queue_free()


func _take(what: String) -> Node3D:
	var thing := Arms.make(what)
	_show_all(thing)
	thing.visible = false
	add_child(thing)
	return thing


func _show_all(thing: Node3D) -> void:
	for mesh: GeometryInstance3D in thing.find_children("*", "MeshInstance3D", true, false):
		mesh.layers |= 2
		mesh.visibility_range_end = Resident.FAR


func _wear(what: String, bone: String, at: Vector3, turn: Vector3) -> Node3D:
	var hold := _body.add_holder(bone, at * _size)
	var thing := Arms.make(what)
	_show_all(thing)
	hold.add_child(thing)
	thing.rotation = turn
	_worn.append(hold.get_parent())
	return thing


func _stow(what: String, bone: String, at: Vector3, turn: Vector3) -> void:
	_stowed.append(_wear(what, bone, at, turn))


## 허리 왼쪽의 칼집. 뽑으면 자루만 사라진다
func _hang_sword() -> void:
	var hold := _body.add_holder("hips", Vector3(0.205, 0.055, 0.035) * _size)
	var sword: Node3D = load("res://people/models/sword.glb").instantiate()
	PersonLook.dress(sword, "sword")
	hold.add_child(sword)
	sword.rotation = Vector3(0.42, 0.10, 0.10)
	_show_all(sword)
	_worn.append(hold.get_parent())
	for mesh: Node3D in sword.find_children("*", "MeshInstance3D", true, false):
		if mesh.name.ends_with("grip") or mesh.name.ends_with("guard"):
			_hilt.append(mesh)
	_stowed.append_array(_hilt)


# ---------------------------------------------------------------- 활
func _build_bow() -> void:
	_bow = _take("bow")
	_bow.visible = true
	for i in 2:
		var root := Node3D.new()
		root.position = Vector3(0, 0.16 * (1 - 2 * i), 0)
		var limb := Arms.make("limb")
		_show_all(limb)
		limb.rotation.z = PI * i
		root.add_child(limb)
		_bow.add_child(root)
		_limbs.append(root)
		var cord := MeshInstance3D.new()
		var tube := CylinderMesh.new()
		tube.top_radius = 0.0013
		tube.bottom_radius = 0.0013
		tube.height = 1.0
		tube.radial_segments = 5
		tube.rings = 0
		cord.mesh = tube
		var flax := StandardMaterial3D.new()
		flax.albedo_color = Color(0.55, 0.48, 0.36)
		flax.roughness = 0.9
		cord.material_override = flax
		cord.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cord.visibility_range_end = 18.0
		cord.layers |= 2
		_bow.add_child(cord)
		_string.append(cord)
	_arrow = _take("arrow")
	_bend(Vector3(0, 0, -BRACE))


## 시위를 그 자리까지 당긴다. 날개는 당긴 만큼 안으로 휜다
func _bend(nock: Vector3) -> void:
	var much := clampf((-nock.z - BRACE) / (PULL - BRACE), 0.0, 1.0)
	for i in 2:
		var up := 1.0 - 2.0 * i
		_limbs[i].rotation.x = -0.27 * much * up
		var tip: Vector3 = _limbs[i].position + _limbs[i].basis * Vector3(0, 0.492 * up, -0.083)
		var way := nock - tip
		_string[i].transform = Transform3D(Basis(Quaternion(Vector3.UP, way.normalized())).scaled_local(Vector3(1, way.length(), 1)), (tip + nock) * 0.5)


## 활을 곁의 땅에 내려놓는다
func lay_down(at: Vector3, yaw: float) -> void:
	if _bow == null:
		return
	_laid = true
	_bow.top_level = true
	_bow.global_transform = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, PI / 2.0) * Basis(Vector3.UP, PI / 2.0 - 0.1), at + Vector3(0, 0.03, 0))
	_body.grasp.erase("left")


func pick_up() -> void:
	if _bow != null and _laid:
		_laid = false
		_bow.top_level = false


## 화살을 뽑아 겨누고 쏜다
func shoot() -> void:
	_swing = "shot"
	_time = 0.0
	_hit = false


func _hold_bow(delta: float) -> void:
	if _laid:
		return
	var inward := global_transform.affine_inverse()
	var way := Vector3.BACK
	if aim.is_finite():
		way = (inward * aim - CHIN * _size).normalized()
	var ready := smoothstep(0.0, 1.0, _out)
	var at: Vector3 = BOW_LOOSE[0] * _size
	var up: Vector3 = BOW_LOOSE[1]
	var front: Vector3 = BOW_LOOSE[2]
	if ready > 0.0:
		var out: Vector3 = (CHIN + way * (PULL + 0.01)) * _size
		at = at.lerp(out, ready)
		var tall := (Vector3.UP + way.cross(Vector3.UP) * 0.20).normalized()
		up = up.normalized().slerp((tall - way * tall.dot(way)).normalized(), ready)
		front = front.normalized().slerp(way, ready)
	_body.grasp.left = _kept("left", {at = at, along = up, much = 1.0 - 0.6 * shaken, fist = 0.85})
	var palm: Vector3 = _body.grasp.left.held_at
	var high := (_body.grasp.left.held_along as Vector3).normalized()
	front = (front - high * front.dot(high)).normalized()
	_bow.transform = Transform3D(Basis(high.cross(front), high, front), palm)
	var nock := Vector3(0, 0, -BRACE)
	if _swing != "shot":
		_arrow.visible = false
		_free_right(delta)
		_bend(nock)
		return
	_time += delta
	var rest := _bow.transform * nock
	var far := _bow.transform * Vector3(0, 0, -PULL)
	var hand: Vector3
	var much := 1.0
	if _time < SHOT[0]:
		hand = QUIVER * _size
		much = smoothstep(0.0, SHOT[0] * 0.8, _time)
	elif _time < SHOT[1]:
		var part := smoothstep(SHOT[0], SHOT[1], _time)
		hand = (QUIVER * _size).lerp(rest, part) + Vector3(-0.10, 0.10, 0.05) * sin(PI * part)
	elif _time < SHOT[3]:
		hand = rest.lerp(far, smoothstep(SHOT[1], SHOT[2], _time))
	else:
		hand = far + (_bow.basis.z * -0.09 + Vector3(-0.05, 0.02, 0)) * smoothstep(SHOT[3], SHOT[3] + 0.12, _time)
		much = 1.0 - smoothstep(SHOT[3] + 0.2, SHOT[4], _time)
	_body.grasp.right = _kept("right", {at = hand, much = much, fist = 0.55})
	hand = _body.grasp.right.held_at
	if _time > SHOT[1] and _time < SHOT[3]:
		nock = _bow.transform.affine_inverse() * hand
		nock = Vector3(0, 0, clampf(nock.z, -PULL - 0.05, -BRACE))
	_bend(nock)
	_arrow.visible = _time > SHOT[0] * 0.85 and _time < SHOT[3]
	if _time < SHOT[1]:
		var part := smoothstep(SHOT[0], SHOT[1], _time)
		var along := Vector3(0.25, -0.95, 0.15).normalized().slerp(_bow.basis.z.normalized(), part)
		_arrow.transform = Transform3D(Basis.looking_at(-along, Vector3.RIGHT), hand)
	else:
		_arrow.transform = _bow.transform * Transform3D(Basis.IDENTITY, nock + Vector3(0.018, 0.012, 0))
	if _time >= SHOT[1] and _time - delta < SHOT[1]:
		play("res://company/sounds/bow_draw.ogg", -9.0)
	if not _hit and _time >= SHOT[3]:
		_hit = true
		play("res://company/sounds/bow_shot.ogg", 0.0)
		loosed.emit()
	if _time >= SHOT[4]:
		_swing = ""


## 다 쏘았으면 오른손을 풀어 준다
func _free_right(_delta: float) -> void:
	_body.grasp.erase("right")


# ---------------------------------------------------------------- 칼과 도끼
func swing(what: String) -> void:
	_swing = what
	_time = 0.0
	_hit = false


func is_swinging() -> bool:
	return _swing != ""


func is_ready() -> bool:
	return _out >= 1.0


## 방패를 치켜든다
func block() -> void:
	_block = 1.0


## 맞아서 비틀거린다. from은 맞은 자리에서 본 세상 좌표
func stagger(from: Vector3, much := 1.0) -> void:
	_swing = ""
	shaken = much
	shaken_from = (global_basis.inverse() * (from - global_position) * Vector3(1, 0, 1)).normalized()


func play(file: String, louder := 0.0, pitch := 1.0) -> void:
	_sound.stream = load(file)
	_sound.volume_db = louder
	_sound.pitch_scale = pitch * randf_range(0.95, 1.05)
	_sound.play()


## 손이 실제로 닿은 자리를 이어 받는다
func _kept(side: String, hold: Dictionary) -> Dictionary:
	var last: Dictionary = _body.grasp.get(side, {})
	hold.held_at = last.get("held_at", hold.at)
	hold.held_along = last.get("held_along", hold.get("along", Vector3.UP))
	return hold


func _process(delta: float) -> void:
	if _body == null or not is_visible_in_tree():
		return
	var before := _out
	_out = move_toward(_out, float(drawn and not idle_hands), delta / DRAW_TIME)
	if kind == "sword" and before < 0.5 and _out >= 0.5:
		play("res://guild/sounds/draw.ogg", -6.0)
	elif kind == "sword" and before >= 0.5 and _out < 0.5:
		play("res://guild/sounds/sheathe.ogg", -8.0)
	guard = move_toward(guard, float(drawn and _out > 0.6), delta * 3.0)
	shaken = move_toward(shaken, 0.0, delta / 0.55)
	_block = move_toward(_block, 0.0, delta / 0.6)
	_body.bare = move_toward(_body.bare, 0.55 * float(_swing in ["chop", "sweep", "thrust"]), delta * 5.0)
	_lean()
	if _body.fallen or _body.is_lying():
		_cling()
		return
	_grips.clear()
	if idle_hands and _out <= 0.0:
		if kind == "bow" and not _laid:
			_bow.visible = false
			_arrow.visible = false
		return
	if kind == "bow":
		_bow.visible = true
		_hold_bow(delta)
	else:
		_hold_blade(delta)


func _hold_blade(delta: float) -> void:
	var swapped := _out >= 0.5
	_held.visible = swapped
	for thing in _stowed:
		thing.visible = not swapped
	if _shield != null:
		_shield.visible = swapped
	if _out <= 0.0:
		_body.grasp.erase("right")
		_body.grasp.erase("left")
		return
	var cuts: Dictionary = HEWS if kind == "axe" else CUTS
	var ready: Array = cuts.chop[0].slice(1)
	var loose: Array = LOOSE[kind]
	var spot := [(loose[0] as Vector3).lerp(ready[0], guard), (loose[1] as Vector3).normalized().slerp((ready[1] as Vector3).normalized(), guard)]
	if _swing:
		_time += delta
		spot = _along(cuts[_swing])
		if not _hit and _time >= _hit_at():
			_hit = true
			struck.emit()
		if _time >= cuts[_swing][-1][0]:
			_swing = ""
	# 뽑을 때는 칼집이나 등 뒤로 손이 갔다가 나온다
	var from: Array = [Vector3(0.12, 0.98, 0.20), Vector3(-0.55, 0.62, 0.55)] if kind == "sword" else [Vector3(-0.22, 1.42, -0.06), Vector3(0.10, 0.90, -0.42)]
	var much := smoothstep(0.0, 0.42, _out)
	if _out < 1.0:
		var part := smoothstep(0.5, 1.0, _out)
		spot = [(from[0] as Vector3).lerp(spot[0], part), (from[1] as Vector3).normalized().slerp(spot[1], part)]
	_body.grasp.right = _kept("right", {at = spot[0] * _size, along = spot[1], much = much * (1.0 - 0.6 * shaken)})
	var ahead := (_body.grasp.right.held_along as Vector3).normalized()
	_held.transform = Transform3D(_facing(ahead), _body.grasp.right.held_at)
	if kind == "axe":
		var under: Vector3 = _held.transform * Vector3(0, 0, -0.17)
		_body.grasp.left = _kept("left", {at = under, along = ahead, much = smoothstep(0.55, 1.0, _out) * (1.0 - 0.6 * shaken)})
		return
	var hold := [(SHIELD_LOOSE[0] as Vector3).lerp(SHIELD_GUARD[0], guard).lerp(SHIELD_BLOCK[0], _block), (SHIELD_LOOSE[1] as Vector3).lerp(SHIELD_GUARD[1], guard).lerp(SHIELD_BLOCK[1], _block).normalized()]
	if _swing and _time > _hit_at() * 0.7:        # 벨 때는 방패를 옆으로 연다
		hold[0] += Vector3(0.10, -0.06, -0.12) * sin(PI * clampf((_time - _hit_at() * 0.7) / 0.6, 0.0, 1.0))
	_body.grasp.left = _kept("left", {at = hold[0] * _size, along = Vector3(0.10, 0.98, 0.10), much = much * (1.0 - 0.5 * shaken)})
	var face: Vector3 = hold[1]
	_shield.transform = Transform3D(Basis.looking_at(-face, Vector3.UP), (_body.grasp.left.held_at as Vector3) + face * 0.036)


## 무기가 뻗는 쪽을 앞(+z)으로 두고 날을 아래로 돌린다
func _facing(ahead: Vector3) -> Basis:
	return Basis.looking_at(-ahead, Vector3.UP if absf(ahead.y) < 0.95 else Vector3.BACK)


func _hit_at() -> float:
	return (HEW_HITS if kind == "axe" else HITS)[_swing]


func _along(path: Array) -> Array:
	var k := 0
	while k < path.size() - 2 and path[k + 1][0] < _time:
		k += 1
	var part := clampf(inverse_lerp(path[k][0], path[k + 1][0], _time), 0.0, 1.0)
	part = part * part if k == 2 else smoothstep(0.0, 1.0, part)
	return [path[k][1].lerp(path[k + 1][1], part), path[k][2].normalized().slerp(path[k + 1][2].normalized(), part)]


## 휘두르며 허리를 돌리고, 맞으면 꺾인다
func _lean() -> void:
	var rest := _body._rest_pose
	var turn := Vector3(7.0 * guard, 0, 0) if kind != "bow" else Vector3.ZERO
	if _swing == "shot":             # 시위를 당기며 오른쪽 어깨를 뒤로 뺀다
		turn += Vector3(0, -34.0, 0) * smoothstep(SHOT[1], SHOT[2], _time) * (1.0 - smoothstep(SHOT[3], SHOT[4], _time))
	elif _swing:
		var beat := _hit_at()
		var end: float = (HEWS if kind == "axe" else CUTS)[_swing][-1][0]
		var back := smoothstep(0.0, beat * 0.7, _time) * (1.0 - smoothstep(beat * 0.80, beat, _time))
		var through := smoothstep(beat * 0.80, beat * 1.05, _time) * (1.0 - smoothstep(beat * 1.2, end, _time))
		var twist: Vector3 = TWIST[_swing]
		turn += Vector3(-0.5 * twist.x, -twist.y, 0) * back + twist * through
	var push := shaken * shaken
	_body.walk.low = 0.045 * guard * float(kind != "bow") + 0.05 * push
	var base := func(bone: String) -> Vector3: return _rest.get(bone, Vector3.ZERO)
	rest.spine_1 = base.call("spine_1") + turn * 0.40 + Vector3(-15.0 * shaken_from.z, 0, 14.0 * shaken_from.x) * push
	rest.spine_2 = base.call("spine_2") + turn * 0.35 + Vector3(-10.0 * shaken_from.z, 0, 9.0 * shaken_from.x) * push
	rest.spine_3 = base.call("spine_3") + turn * 0.25
	rest.neck = base.call("neck") - turn * Vector3(0.35, 0.45, 0) + Vector3(-12.0 * shaken_from.z, 0, 0) * push


## 쓰러져도 무기는 손에 쥐고 있다
func _cling() -> void:
	_swing = ""
	for side: String in ["right", "left"]:
		_body.grasp.erase(side)
		var thing := _held if side == "right" else _bow if _bow != null else _shield
		if thing == null or not thing.visible or _laid:
			continue
		var bone := _body.skeleton.find_bone(side + "_hand")
		var hand := _body.skeleton.global_transform * _body.skeleton.get_bone_global_pose(bone)
		if not _grips.has(side):
			_grips[side] = hand.affine_inverse() * thing.global_transform
		thing.global_transform = hand * (_grips[side] as Transform3D)
	if _arrow != null:
		_arrow.visible = false
