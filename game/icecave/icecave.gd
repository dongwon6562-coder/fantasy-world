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

var _rooms := {}                 # 방: [모형들]
var _looks := {}
var _room := "?"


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
	if room == "":
		room = "out" if eye.distance_to(MOUTH) < 160.0 else "away"
	if room != _room:
		_room = room
		var seen: Array = SEEN.get(room, [])
		for one: String in _rooms:
			for part: MeshInstance3D in _rooms[one]:
				part.visible = one in seen
