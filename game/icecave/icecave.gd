class_name IceCave
extends Node3D
## 산속의 얼음 동굴. 산길의 벼랑턱 곁에서 산속으로 굽이쳐 내려가 언 호수의 방에 닿는다. 모형과 빛은 art/icecave/cave.py가 만든다.

const FOLDER := "res://icecave/"
const LAKE := 47.0               ## 언 호수의 높이
const HALL := Vector3(-272, 47, -51)
const MOUTH := Vector3(-212, 76.1, -118)
## 그 방에서 보이는 방들
const SEEN := {
	"out": ["mouth", "portal", "blue"], "mouth": ["mouth", "portal", "blue", "wind"], "blue": ["mouth", "portal", "blue", "wind"], "wind": ["blue", "wind", "spear"],
	"spear": ["wind", "spear", "cell", "drop"], "cell": ["spear", "cell"], "drop": ["spear", "drop", "lake"], "lake": ["drop", "lake", "nest"], "nest": ["lake", "nest"],
}

static var here: IceCave

var plan: Dictionary = load(FOLDER + "plan.json").data

var life: CaveLife

var _rooms := {}                 # 방: [모형들]
var _looks := {}
var _room := "?"
var _deep := false               # 바깥이 보이지 않는 데까지 들어왔다
var _line: Array[Vector3] = []   # 어귀에서 둥지까지 이어지는 가운데 길
var _air := AudioStreamPlayer.new()


func _ready() -> void:
	here = self
	name = "IceCave"
	for node: MeshInstance3D in load(FOLDER + "models/cave.glb").instantiate().find_children("*", "MeshInstance3D", true, false):
		var parts := String(node.name).split("__")
		var one := MeshInstance3D.new()
		one.mesh = node.mesh
		one.material_override = look(parts[1], parts[0])
		one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(one)
		_rooms.get_or_add(parts[0], []).append(one)
	var solid: Node = load(FOLDER + "models/solid.glb").instantiate()
	var body := StaticBody3D.new()
	for node: MeshInstance3D in solid.find_children("*", "MeshInstance3D", true, false):
		var shape := CollisionShape3D.new()
		shape.shape = node.mesh.create_trimesh_shape()
		body.add_child(shape)
	solid.free()
	add_child(body)
	for room: String in ["mouth", "blue", "wind", "spear", "drop"]:
		for one: Array in plan.tunnels[room].slice(0 if _line.is_empty() else 1):
			_line.append(Vector3(one[0], one[1], one[2]))
	_line.append_array([HALL + Vector3(4, 0, -6), HALL + Vector3(-9, 0, 7), Vector3(-286.4, 47.4, -38.0)] as Array[Vector3])
	_air.stream = load(FOLDER + "sounds/air.ogg")
	(_air.stream as AudioStreamOggVorbis).loop = true
	add_child(_air)
	life = CaveLife.new(self)
	add_child(life)


func look(key: String, room: String) -> ShaderMaterial:
	var kind := "out" if room == "portal" else "lake" if room == "lake" else ""
	var id := key + kind
	if not _looks.has(id):
		var material := ShaderMaterial.new()
		material.shader = load(FOLDER + "shaders/%s.gdshader" % key)
		if key == "ice":
			material.set_shader_parameter("ice_tex", load(FOLDER + "textures/ice.webp"))
			material.set_shader_parameter("ice_detail", load(FOLDER + "textures/ice_n.webp"))
			material.set_shader_parameter("lake", float(kind == "lake"))
		material.set_shader_parameter("outside", float(kind == "out"))
		_looks[id] = material
	return _looks[id]


## 굴 안에 있는가
static func holds(at: Vector3) -> bool:
	return room_of(at) != ""


## 어느 방인가. 굴 밖이면 빈 글
static func room_of(at: Vector3) -> String:
	if at.x > -210.0 or at.x < -297.0 or at.z < -125.0 or at.z > -29.0 or at.y < 44.0 or at.y > 84.0 or not is_instance_valid(here):
		return ""
	var best := 1.45
	var found := ""
	for room: String in here.plan.tunnels:
		var line: Array = here.plan.tunnels[room]
		for i in maxi(line.size() - 1, 1):
			var a: Array = line[i]
			var b: Array = line[mini(i + 1, line.size() - 1)]
			var way := Vector2(b[0] - a[0], b[2] - a[2])
			var t := clampf(Vector2(at.x - a[0], at.z - a[2]).dot(way) / maxf(way.length_squared(), 0.001), 0.0, 1.0)
			var high := lerpf(a[1], b[1], t)
			if at.y < high - 1.5 or at.y > high + lerpf(a[4], b[4], t) + 1.5:
				continue
			var off := Vector2(at.x - lerpf(a[0], b[0], t), at.z - lerpf(a[2], b[2], t)).length() / lerpf(a[3], b[3], t)
			if off < best:
				best = off
				found = room
	var hall := (at - HALL) / Vector3(18.2, 15.5, 16.4)
	if at.y > LAKE - 1.5 and hall.length() < 1.12 and not (found == "nest" and best < 0.9):
		return "lake"
	return found


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var eye := camera.global_position
	var room := room_of(eye)
	_air.volume_db = lerpf(_air.volume_db, {"": -60.0, "mouth": -16.0, "blue": -11.0, "lake": -4.0}.get(room, -7.0), 0.03)
	if room != "" and not _air.playing:
		_air.play()
	elif room == "" and _air.playing and _air.volume_db < -45.0:
		_air.stop()
	if room == "" and _deep and holds(_player_at()):      # 벽에 눈이 스쳐도 바깥을 깨우지 않는다
		return
	if room == "":
		room = "out" if eye.distance_to(MOUTH) < 160.0 else "away"
	if room != _room:
		_room = room
		var seen: Array = SEEN.get(room, [])
		for one: String in _rooms:
			for part: MeshInstance3D in _rooms[one]:
				part.visible = one in seen
		_shut_out(room not in ["out", "away", "mouth", "blue"])


func _player_at() -> Vector3:
	var player: Node3D = get_tree().get_first_node_in_group("player")
	return player.global_position if player != null else Vector3.INF


## 바깥이 보이지 않는 데서는 산과 마을을 쉬게 한다
func _shut_out(deep: bool) -> void:
	if deep == _deep:
		return
	_deep = deep
	get_tree().call_group("outside", "tell", "icecave", deep, 0.95 if deep else 0.0)
	if deep:
		RenderingServer.global_shader_parameter_set("indoors", 2.0)
	for part: Node in get_parent().get_children():
		if part is Node3D and part != self and not part is Wyvern and not part is Gale:
			part.visible = not deep
	(get_parent().get_parent().get_node("Environment") as WorldEnvironment).environment.fog_enabled = not deep


# ---------------------------------------------------------------- 몬스터가 길을 찾을 때

## 가운데 길을 따라 그쪽으로 조금 나아간 자리
func along(from: Vector3, to: Vector3) -> Vector3:
	if room_of(to) == "cell":
		to = Vector3(-247.6, 61.6, -96.8)
	var a := _spot_on(from)
	var b := _spot_on(to)
	if absf(a - b) < 0.35:
		return to
	var step := signf(b - a)
	var next := floorf(a + 0.35) + 1.0 if step > 0.0 else ceilf(a - 0.35) - 1.0
	return _line[clampi(int(next), 0, _line.size() - 1)]


## 가운데 길의 몇째 자리인가
func _spot_on(at: Vector3) -> float:
	var best := INF
	var found := 0.0
	for i in _line.size() - 1:
		var close := Geometry3D.get_closest_point_to_segment(at, _line[i], _line[i + 1])
		var away := close.distance_squared_to(at)
		if away < best:
			best = away
			found = i + _line[i].distance_to(close) / _line[i].distance_to(_line[i + 1])
	return found
