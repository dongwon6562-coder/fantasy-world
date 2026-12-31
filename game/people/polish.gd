class_name Polish
extends Node3D
## 일하는 틈에 그릇이나 잔을 왼손에 들고 오른손의 헝겊으로 닦는다. "wipe" 몸짓이 이것을 부른다(PersonBody.gesture).
## 팔은 PersonBody.grasp로 움직이고, 물건은 손이 실제로 닿은 자리를 따라간다.

const LIFT := 0.7                ## 허리춤에서 들어 올리는 시간
const LASTS := [5.0, 8.0]
const TURN := 2.6                ## 헝겊이 한 바퀴 도는 데 걸리는 시간의 바탕
## 물건마다: 닦는 자리의 높이, 도는 반지름, 손바닥에서 바닥까지, 옆을 쥐면 그 반지름
const THINGS := {
	"bowl": {deep = 0.052, round = 0.020, rest = 0.004},
	"mug": {deep = 0.128, round = 0.022, side = 0.044},
}

## 닦을 일이 있는 사람과 그가 닦는 것
const WHO := {"innkeeper": "mug", "rosa": "mug", "guildkeeper": "mug", "gunter": "bowl", "greta": "bowl", "elsa": "bowl", "hilda": "bowl", "helga": "bowl", "ambros": "bowl", "mila": "bowl", "dorothea": "mug", "mathilde": "bowl", "richard": "mug", "johanna": "bowl", "odilia": "bowl"}

static var _rag_mesh: ArrayMesh

var _body: PersonBody
var _thing: Node3D
var _who := ""
var _kind := ""
var _rag: MeshInstance3D
var _time := -1.0
var _until := 0.0
var _counter := false            ## 물건 없이 헝겊만 들고 앞의 상을 닦는 중


func setup(body: PersonBody, who: String) -> void:
	_body = body
	_who = who
	_kind = WHO[who]
	set_process(false)


func is_busy() -> bool:
	return _time >= 0.0


## 앞에 닦을 상이 있는 사람인가. 여관 주인의 몸짓은 술청에 맞춰져 있다
func at_counter() -> bool:
	return _who == "innkeeper"


## 물건을 들고 닦기 시작한다. 손이 비어 있지 않으면 하지 않는다
func start() -> void:
	if is_busy() or not _body.grasp.is_empty() or _body.fallen or _body.hurt > 0.1:
		return
	_make()
	_counter = false
	_time = 0.0
	_until = randf_range(LASTS[0], LASTS[1])
	set_process(true)


## 몸짓은 그대로 두고 오른손 밑에 헝겊만 놓는다
func wipe_counter(time: float) -> void:
	if is_busy():
		return
	_make()
	_counter = true
	_time = 0.0
	_until = time
	set_process(true)


## 말을 걸면 하던 일을 거둔다
func stop() -> void:
	_until = minf(_until, _time)


func _make() -> void:
	if _rag != null:
		return
	if _kind == "mug":
		_thing = load("res://people/models/mug.glb").instantiate()
		_thing.find_child("foam*", true, false).visible = false
		PersonLook.dress(_thing, "lute")
	else:
		_thing = Kit.piece("bowl")
	_rag = MeshInstance3D.new()
	_rag.name = "cloth__rag"
	_rag.mesh = _rag_shape()
	var holder := Node3D.new()
	holder.add_child(_rag)
	PersonLook.dress(holder, "lute")
	for one: Node3D in [_thing, holder]:
		add_child(one)
		one.top_level = true
		one.visible = false
		for mesh: GeometryInstance3D in one.find_children("*", "GeometryInstance3D", true, false):
			mesh.layers |= 2
			mesh.visibility_range_end = 14.0


func _process(delta: float) -> void:
	_time += delta
	if _body == null or _body.fallen or not _body.skeleton.is_visible_in_tree():
		_finish()
		return
	if _body.is_talking() or _body.is_moving():
		stop()
	if _time > _until + (0.0 if _counter else LIFT):
		_finish()
		return
	if _counter:
		_rag.get_parent().visible = _time > 0.35 and _time < _until - 0.35
		_rag.get_parent().global_transform = _body.skeleton.global_transform.orthonormalized() * _body.palm("right").translated_local(Vector3(0, 0.010, 0.02))
		return
	var much := smoothstep(0.0, LIFT, _time) * (1.0 - smoothstep(_until, _until + LIFT, _time))
	var thing: Dictionary = THINGS[_kind]
	var chest := (_body.shoulder("left") + _body.shoulder("right")) * 0.5
	var size := _body.height() / 1.75
	# 물건은 배 앞에서 오른쪽 위를 본다
	var axis := Vector3(-0.34, 0.90, 0.10).normalized() if thing.has("side") else Vector3(-0.42, 0.86, -0.22).normalized()
	var bob := sin(_time * TAU / TURN) * 0.006
	var middle := Vector3(chest.x + 0.055, chest.y - 0.315 * size + bob, maxf(chest.z + 0.275, (_body.waist[0] if _body.waist else 0.0) + 0.17))
	if thing.has("side"):        # 잔은 옆을 감싸 쥔다
		_body.grasp.left = {at = middle + Vector3(thing.side, 0.045, 0.0), along = axis, much = much, fist = 0.42, held = _held("left")}
	else:                        # 그릇은 손바닥에 얹는다
		_body.grasp.left = {at = middle - axis * thing.rest, along = Vector3(0.80, 0.46, 0.38), much = much, fist = 0.22, held = _held("left")}
	var there := _thing_in(thing)
	# 헝겊을 쥔 손이 그 안에서 맴돈다
	var turn := _time * TAU / TURN * 1.7
	var up := there.basis.y
	var spot := there * Vector3(cos(turn) * thing.round, thing.deep + 0.010 * sin(turn * 0.5), sin(turn) * thing.round)
	var ahead := Vector3(0.55, 0.0, 0.83)
	var fingers := (ahead - up * ahead.dot(up)).normalized()
	_body.grasp.right = {at = spot + up * 0.016, along = -fingers.cross(up), much = much, fist = 0.30, held = _held("right")}
	var world := _body.skeleton.global_transform.orthonormalized()
	_thing.global_transform = world * there
	_rag.get_parent().global_transform = world * (_body.grasp.right.held as Transform3D).translated_local(Vector3(0, 0.008, 0.010))
	for one: Node3D in [_thing, _rag.get_parent()]:
		one.visible = much > 0.12
		one.scale = Vector3.ONE * smoothstep(0.10, 0.35, much)
	_body.bowed = much


func _held(side: String) -> Transform3D:
	return _body.grasp.get(side, {}).get("held", _body.palm(side))


## 손에 쥔 물건의 자리. 모델의 좌표
func _thing_in(thing: Dictionary) -> Transform3D:
	var palm := _held("left")
	if thing.has("side"):
		return Transform3D(Basis(palm.basis.y, palm.basis.x, palm.basis.y.cross(palm.basis.x)), palm.origin + palm.basis.y * thing.side - palm.basis.x * 0.060)
	return Transform3D(palm.basis, palm.origin + palm.basis.y * thing.rest)


func _finish() -> void:
	_time = -1.0
	_body.bowed = 0.0
	set_process(false)
	_thing.visible = false
	_rag.get_parent().visible = false
	if not _counter:
		_body.grasp.erase("left")
		_body.grasp.erase("right")


## 손안에서 구겨진 헝겊 한 장. 가운데는 손바닥에 눌려 있고 가장자리는 접히며 늘어진다
static func _rag_shape() -> ArrayMesh:
	if _rag_mesh != null:
		return _rag_mesh
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := 16
	var at := func(i: int, j: int) -> Vector3:
		var u := float(i) / N * 2.0 - 1.0
		var v := float(j) / N * 2.0 - 1.0
		var far := maxf(absf(u), absf(v))
		var turn := atan2(v, u)
		var out := 0.070 * far / maxf(Vector2(u, v).length(), 0.001) * (1.0 + 0.13 * sin(turn * 3.0 + 0.7) * far)
		var fold := (sin(turn * 5.0 + 1.0) * 0.7 + sin(turn * 9.0) * 0.3) * 0.010 * far * far
		return Vector3(u * out, 0.004 * sin(u * 9.0) * cos(v * 7.0) + fold + 0.022 * far * far, v * out)
	for i in N:
		for j in N:
			for corner: Array in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				tool.set_uv(Vector2(i + corner[0], j + corner[1]) / N * 0.14)
				tool.add_vertex(at.call(i + corner[0], j + corner[1]))
	tool.index()
	tool.generate_normals()
	tool.generate_tangents()
	_rag_mesh = tool.commit()
	return _rag_mesh
