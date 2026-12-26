class_name Mug
extends Node3D
## 앉은 손님의 술잔. 탁자에 놓여 있다가 손잡이를 쥐고 들어 마시고, 건배할 때는 앞으로 내민다. 모형은 art/people/mug.py.
## 잔이 갈 자리를 먼저 정하고 손이 그것을 따라간다. 자리는 모두 사람의 모델 좌표다.

const HIGH := 0.132
const RIM := 0.040
const GRIP := 0.064              ## 잔의 가운데에서 손잡이까지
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


func setup(body: PersonBody, at: Vector3) -> void:
	_body = body
	rest = at
	top_level = true
	_mesh = load("res://people/models/mug.glb").instantiate()
	PersonLook.dress(_mesh, "lute")
	for mesh: GeometryInstance3D in _mesh.find_children("*", "MeshInstance3D", true, false):
		mesh.layers |= 2
		mesh.visibility_range_end = 16.0
	add_child(_mesh)
	global_transform = Transform3D(Basis(Vector3.UP, randf() * TAU), rest)


func is_busy() -> bool:
	return not _keys.is_empty() or singing or _much > 0.0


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
		var up := _place("up", table) + Vector3(beat * 0.055, absf(beat) * 0.015 - 0.10, 0)
		_hold(table.lerp(up, smoothstep(0.0, 1.0, _much)), -beat * 12.0 * _much, 0.0, 1.0)
	elif _much > 0.0:
		_much = move_toward(_much, 0.0, delta / 0.7)
		_hold(table.lerp(_place("up", table) - Vector3(0, 0.10, 0), smoothstep(0.0, 1.0, _much)), 0.0, 0.0, _much)
		if _much <= 0.0:
			_free()


func _play(table: Vector3, _into: Transform3D) -> void:
	if _time < 0.0:
		return
	if _time >= _keys[-1][0]:
		_keys = []
		_free()
		return
	var k := 0
	while _keys[k + 1][0] < _time:
		k += 1
	var part := smoothstep(0.0, 1.0, inverse_lerp(_keys[k][0], _keys[k + 1][0], _time))
	var tilt := lerpf(_keys[k][2], _keys[k + 1][2], part)
	var at := _place(_keys[k][1], table, _keys[k][2]).lerp(_place(_keys[k + 1][1], table, _keys[k + 1][2]), part)
	if _keys[k][1] == "table" or _keys[k + 1][1] == "table":     # 곧장 끌지 않고 들어 올린다
		at.y += sin(PI * part) * 0.03 * float(_keys[k][1] != _keys[k + 1][1])
	if not _said and _keys == TOAST and _time > 2.0:
		_said = true
		clinked.emit()
	var last: float = _keys[-1][0]
	if not _said and _keys == DRINK and _time > last - 0.45:
		_said = true
		set_down.emit()
	_hold(at, 0.0, tilt, minf(smoothstep(0.0, _keys[1][0], _time), smoothstep(last, last - 0.4, _time)))


## 잔의 바닥이 갈 자리
func _place(kind: String, table: Vector3, tilt := 0.0) -> Vector3:
	var eyes := _body.seen_from()
	match kind:
		"mouth":       # 기운 잔의 가장자리가 입술에 닿는다
			var axis := Vector3(0, cos(deg_to_rad(tilt)), -sin(deg_to_rad(tilt)))
			var back := Vector3(0, -sin(deg_to_rad(tilt)), -cos(deg_to_rad(tilt)))
			return eyes + Vector3(-0.004, -0.064, 0.030) - axis * HIGH - back * RIM
		"up":
			return eyes + Vector3(-0.10, -0.20, 0.34)
		"ahead":
			return eyes + Vector3(-0.06, -0.15, 0.44)
	return table


## 잔을 그 자리에 두고 오른손이 손잡이를 쥔다. 손을 떼는 동안에는 잔만 남는다
func _hold(at: Vector3, lean: float, tilt: float, much: float) -> void:
	var turn := Basis(Vector3.BACK, deg_to_rad(lean)) * Basis(Vector3.RIGHT, -deg_to_rad(tilt))
	var side := Vector3(-0.92, 0, -0.38).normalized()
	_body.grasp.right = {at = at + turn * (Vector3(0, HIGH * 0.52, 0) + side * GRIP), along = turn * Vector3.UP, much = much, fist = 0.85}
	global_transform = _body.skeleton.global_transform * Transform3D(turn * Basis(Vector3.UP, atan2(-side.z, side.x)), at)


func _free() -> void:
	_body.grasp.erase("right")
	global_position = rest
