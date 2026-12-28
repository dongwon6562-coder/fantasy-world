class_name Mug
extends Node3D
## 앉은 손님의 술잔. 탁자에 놓여 있다가 손잡이를 쥐고 들어 마시고, 건배할 때는 앞으로 내민다. 모형은 art/people/mug.py.
## 잔이 갈 자리를 먼저 정하고 손이 그것을 따라간다. 자리는 모두 사람의 모델 좌표다.

const HIGH := 0.132
const RIM := 0.040
const GRIP := 0.064              ## 잔의 가운데에서 손잡이까지
const HANDLE := Vector3(-0.92, 0, -0.38)      ## 잔에서 손잡이가 놓이는 쪽. 오른손 쪽이다
const LIPS := Vector3(0, -0.0855, 0.0120)     ## 두 눈 사이에서 입술까지
const DRINK := [[0.0, "table", 0.0], [0.55, "table", 0.0], [1.25, "mouth", 12.0], [1.75, "mouth", 46.0], [2.9, "mouth", 58.0], [3.3, "mouth", 14.0], [4.1, "table", 0.0], [4.5, "table", 0.0]]
const TOAST := [[0.0, "table", 0.0], [0.45, "table", 0.0], [1.15, "up", 0.0], [1.75, "up", 0.0], [2.0, "ahead", 9.0], [2.35, "up", 0.0], [2.9, "mouth", 12.0], [3.4, "mouth", 48.0], [5.0, "mouth", 62.0], [5.4, "mouth", 14.0], [6.3, "table", 0.0], [6.7, "table", 0.0]]
## 노래에 맞춰 잔을 좌우로 흔든다
const SWAY_TIME := 1.525

signal clinked
signal set_down

var rest := Vector3.ZERO         ## 탁자에 놓인 자리(세상 좌표)
var singing := false             ## 노래를 따라 부르며 잔을 든다

var _body: PersonBody
var _mesh: Node3D
var _keys := []
var _time := 0.0
var _much := 0.0
var _swing := 0.0
var _said := false
var _touch := 0.0                ## 마시지 않을 때 손잡이에 손을 얹은 정도
var _touch_wait := 0.0
var _touching := true


## yaw는 앉은 사람이 바라보는 쪽. 손잡이가 그 사람의 오른손 쪽에 놓인다
func setup(body: PersonBody, at: Vector3, yaw: float) -> void:
	_body = body
	rest = at
	top_level = true
	_mesh = load("res://people/models/mug.glb").instantiate()
	PersonLook.dress(_mesh, "lute")
	for mesh: GeometryInstance3D in _mesh.find_children("*", "MeshInstance3D", true, false):
		mesh.layers |= 2
		mesh.visibility_range_end = 16.0
	_mesh.rotation.y = atan2(-HANDLE.z, HANDLE.x)
	add_child(_mesh)
	global_transform = Transform3D(Basis(Vector3.UP, yaw), rest)
	_touch_wait = randf_range(4.0, 14.0)


func is_busy() -> bool:
	return not _keys.is_empty() or singing or _much > 0.0


## 마시지 않을 때에도 거의 늘 손잡이에 손을 얹고 있다. 손짓을 하거나 다른 일을 하면 놓는다
func _rest_hand(delta: float, table: Vector3) -> void:
	_touch_wait -= delta
	if _touch_wait <= 0.0:
		_touching = not _touching
		_touch_wait = randf_range(9.0, 26.0) if _touching else randf_range(2.5, 7.0)
	var walk := _body.walk
	var free := not _body.is_acting() and walk != null and walk.sitting > 0.97 and _body.hurt < 0.1 and not _body.fallen
	_touch = move_toward(_touch, float(_touching and free), delta / (0.7 if free else 0.3))
	if _touch > 0.0:
		_hold(Transform3D(Basis.IDENTITY, table), smoothstep(0.0, 1.0, _touch), true)
	elif _body.grasp.get("right", {}).get("light", false):
		_free()


func drink() -> void:
	_start(DRINK)


func toast(wait := 0.0) -> void:
	_start(TOAST)
	_time = -wait


## 노래에 맞춰 잔을 들고 흔들기 시작한다. from은 박자를 맞출 시각
func sing(from := 0.0) -> void:
	_keys = []
	singing = true
	_swing = from


func _start(keys: Array) -> void:
	_keys = keys
	_time = 0.0
	_said = false


## 잔을 내려놓고 손을 뗀다. 일어설 때 부른다
func let_go() -> void:
	_keys = []
	singing = false
	_body.sip = 0.0


func _process(delta: float) -> void:
	if _body == null or not _body.skeleton.is_visible_in_tree():
		return
	var into := _body.skeleton.global_transform.affine_inverse()
	var table := into * rest
	if not _keys.is_empty():
		_time += delta
		_play(table, into)
	elif singing:
		_swing += delta
		_much = move_toward(_much, 1.0, delta / 0.7)
		var beat := sin(_swing * TAU / (SWAY_TIME * 2.0))
		var up := _place("up", table)
		up.origin += Vector3(beat * 0.055, absf(beat) * 0.015 - 0.10, 0)
		up.basis = Basis(Vector3.BACK, deg_to_rad(-beat * 12.0))
		_hold(_place("table", table).interpolate_with(up, smoothstep(0.0, 1.0, _much)), maxf(_much, _touch))
	elif _much > 0.0:
		_much = move_toward(_much, 0.0, delta / 0.7)
		var low := _place("up", table)
		low.origin.y -= 0.10
		_touch = 1.0
		_hold(_place("table", table).interpolate_with(low, smoothstep(0.0, 1.0, _much)), 1.0)
	else:
		_rest_hand(delta, table)


func _play(table: Vector3, _into: Transform3D) -> void:
	if _time < 0.0:
		_rest_hand(0.0, table)
		return
	if _time >= _keys[-1][0]:
		_keys = []
		_body.sip = 0.0
		_touching = true
		_touch_wait = randf_range(5.0, 15.0)
		_rest_hand(0.0, table)
		return
	var k := 0
	while _keys[k + 1][0] < _time:
		k += 1
	var part := smoothstep(0.0, 1.0, inverse_lerp(_keys[k][0], _keys[k + 1][0], _time))
	var at := _place(_keys[k][1], table, _keys[k][2]).interpolate_with(_place(_keys[k + 1][1], table, _keys[k + 1][2]), part)
	if _keys[k][1] == "table" or _keys[k + 1][1] == "table":     # 곧장 끌지 않고 들어 올린다
		at.origin.y += sin(PI * part) * 0.03 * float(_keys[k][1] != _keys[k + 1][1])
	_body.sip = lerpf(_sip(_keys[k]), _sip(_keys[k + 1]), part)
	if not _said and _keys == TOAST and _time > 2.0:
		_said = true
		clinked.emit()
	var last: float = _keys[-1][0]
	if not _said and _keys == DRINK and _time > last - 0.45:
		_said = true
		set_down.emit()
	_touch = maxf(_touch, smoothstep(0.0, _keys[1][0], _time))
	_hold(at, _touch)


## 고개를 젖히고 입을 벌린 정도
func _sip(key: Array) -> float:
	return clampf(0.2 + key[2] / 60.0, 0.0, 1.0) if key[1] == "mouth" else 0.0


## 잔의 바닥이 갈 자리와 기울기
func _place(kind: String, table: Vector3, tilt := 0.0) -> Transform3D:
	match kind:
		"mouth":       # 기운 잔의 가장자리가 입술에 닿는다. 고개가 돌아가 있으면 잔도 따라 돈다
			var head := _body.head_turn()
			var ahead := head.z
			var face := Basis(Vector3.UP, atan2(ahead.x, ahead.z))
			var turn := face * Basis(Vector3.RIGHT, -deg_to_rad(tilt))
			var lips := _body.seen_from() + head * LIPS
			return Transform3D(turn * Basis(Vector3.UP, deg_to_rad(34.0)), lips - turn * Vector3(0, HIGH, -RIM))
		"up":
			return Transform3D(Basis.IDENTITY, _body.seen_from() + Vector3(-0.10, -0.20, 0.34))
		"ahead":
			return Transform3D(Basis(Vector3.RIGHT, -deg_to_rad(tilt)), _body.seen_from() + Vector3(-0.06, -0.15, 0.44))
	return Transform3D(Basis.IDENTITY, table)


## 잔을 그 자리에 두고 오른손이 손잡이를 쥔다. light이면 손짓이 먼저다
func _hold(at: Transform3D, much: float, light := false) -> void:
	_body.grasp.right = {at = at * (Vector3(0, HIGH * 0.52, 0) + HANDLE.normalized() * GRIP), along = at.basis.y, much = much, fist = 0.85, light = light}
	global_transform = _body.skeleton.global_transform * at


func _free() -> void:
	_body.grasp.erase("right")
	_body.sip = 0.0
	global_transform = Transform3D(Basis(Vector3.UP, _body.skeleton.global_rotation.y), rest)
