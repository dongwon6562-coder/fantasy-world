class_name EnvoyCamp
extends Node3D
## 말하는 고블린이 머무는 강가의 천막터. 아우렌 다리에서 북쪽으로 조금 올라간 서쪽 물가다. 천막과 모닥불의 모형은 숲의 고블린과 나눠 쓴다(art/guild/camp.py).
## 함께 살기로 하면 등불이 걸리고, 떠나고 나면 식은 재와 천막 자국만 남는다.

const MIDDLE := Vector2(1213.0, -322.0)
const COME := 150.0
const GONE := 180.0
## [조각, 가운데에서 잰 자리, 도는 각, 크기]
const LAID := [
	["fire", Vector2(0, 0), 0.4, 1.0], ["tent", Vector2(-5.2, -2.6), 1.05, 1.05], ["tent", Vector2(-1.4, -6.4), 0.18, 1.15], ["tent", Vector2(3.9, -5.6), -0.62, 1.0], ["tent", Vector2(-6.4, 3.0), 1.75, 0.95],
	["stump", Vector2(2.5, 1.5), 0.8, 1.0], ["stump", Vector2(-2.2, 1.9), 2.3, 0.85], ["loot", Vector2(5.6, -1.2), -1.7, 0.95],
]
## 떠나고 난 자리: 식은 재와 그루터기만 남는다
const LEFT := [["fire", Vector2(0, 0), 0.4, 1.0], ["stump", Vector2(2.5, 1.5), 0.8, 1.0], ["stump", Vector2(-2.2, 1.9), 2.3, 0.85]]
const HOUSE := [Vector2(-13.5, -6.0), 1.25]      ## 함께 살면 며칠 뒤 도르그가 짓는 돌집
const SOLID := {"tent": Vector3(1.5, 1.6, 1.7), "loot": Vector3(1.4, 1.0, 1.0), "stump": Vector3(0.7, 0.6, 0.7)}
const FAR := {"tent": 150.0, "fire": 60.0, "stump": 60.0, "loot": 70.0}

static var here: EnvoyCamp

var fire: HearthFire
var _set: Node3D                 # 세워 둔 것
var _light: OmniLight3D
var _hearth := 0.0               # 불자리의 높이
var _alarm := 0.0
var _look := 0.0
var _time := 0.0
var _noise := FastNoiseLite.new()
var _now := ""                   # 지금 세워 둔 모습


func _enter_tree() -> void:
	here = self


func _ready() -> void:
	_noise.frequency = 1.0


static func middle() -> Vector3:
	return Wilds.on(MIDDLE.x, MIDDLE.y)


## 천막터에서 잰 자리를 세상의 자리로
static func spot(x: float, y: float) -> Vector3:
	return Wilds.on(MIDDLE.x + x, MIDDLE.y + y)


func is_up() -> bool:
	return _set != null


## 천막과 모닥불을 비켜 가는 길
static func path(from: Vector3, to: Vector3) -> Array[Vector3]:
	var way: Array[Vector3] = []
	var a := Vector2(from.x, from.z) - MIDDLE
	var b := Vector2(to.x, to.z) - MIDDLE
	for turn in 4:
		var hit := INF
		var round := Vector2.ZERO
		for one: Array in LAID:
			var wide: float = {"tent": 2.15, "fire": 1.5, "loot": 1.3}.get(one[0], 0.8) * one[3]
			if one[1].distance_to(b) < wide or one[1].distance_to(a) < wide * 0.9:
				continue
			var near := Geometry2D.get_closest_point_to_segment(one[1], a, b)
			if near.distance_to(one[1]) < wide * 0.92 and a.distance_to(near) < hit:
				hit = a.distance_to(near)
				var side: Vector2 = near - one[1]
				if side.length() < 0.05:
					side = (b - a).orthogonal()
				round = one[1] + side.normalized() * wide * 1.12
		if hit == INF:
			break
		way.append(spot(round.x, round.y))
		a = round
	way.append(to)
	return way


## 이야기에 맞는 모습
func _shape() -> String:
	return ("house" if Envoys.has_house() else "camp") if Envoys.has_camp() else "left" if Envoys.end == "away" else ""


func clear() -> void:
	if _set != null:
		_set.queue_free()
		_set = null
		fire = null


func _process(delta: float) -> void:
	_time += delta
	_look -= delta
	if _look <= 0.0:
		_look = 0.7
		var player: Node3D = get_tree().get_first_node_in_group("player")
		if player == null:
			return
		var away := Vector2(player.global_position.x, player.global_position.z).distance_to(MIDDLE) if Wilds.here != null else INF
		var shape := _shape()
		if _set != null and shape != _now and not Village.locking:
			clear()
		if away < COME and _set == null and shape != "":
			_now = shape
			_build()
		elif away > GONE and _set != null:
			clear()
	if fire != null and fire.visible:
		_alarm = move_toward(_alarm, float(get_tree().has_group("camp_raid")), delta * 0.8)      # 습격이 오면 불을 크게 지핀다
		_light.omni_range = lerpf(8.0, 19.0, _alarm)
		_light.position.y = _hearth + lerpf(0.6, 1.9, _alarm)
		_light.light_energy = lerpf(2.6, 0.8, Day.light) * lerpf(1.0, 2.0, _alarm) * (1.0 + _noise.get_noise_1d(_time * 7.0) * 0.24 + _noise.get_noise_1d(_time * 1.3 + 90.0) * 0.16)


func _build() -> void:
	_set = Node3D.new()
	add_child(_set)
	var all: Node = load(GoblinCamp.MODEL).instantiate()
	var pieces := {}
	for node: MeshInstance3D in all.find_children("*", "MeshInstance3D", true, false):
		var name := String(node.name).split("__")
		pieces.get_or_add(name[0], {})[name[1]] = node.mesh
	all.free()
	for one: Array in (LEFT if _now == "left" else LAID):
		_put(pieces[one[0]], one[0], spot(one[1].x, one[1].y), one[2], one[3])
	if _now == "house":
		_put_house()
	if _now == "left":
		return
	var at := middle()
	fire = HearthFire.new()
	fire.setup(at + Vector3(0, 0.12, 0), 0.72, 11.0)
	_set.add_child(fire)
	fire.listen(true)
	_light = OmniLight3D.new()
	_light.position = at + Vector3(0, 0.6, 0)
	_light.light_color = Color(1.0, 0.54, 0.26)
	_hearth = at.y
	_light.omni_range = 8.0
	_light.omni_attenuation = 1.1
	_light.distance_fade_enabled = true
	_light.distance_fade_begin = 40.0
	_set.add_child(_light)


func _put(piece: Dictionary, name: String, at: Vector3, yaw: float, size: float) -> void:
	var root := Node3D.new()
	root.transform = Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * size), at)
	_set.add_child(root)
	for stuff: String in piece:
		var node := MeshInstance3D.new()
		node.mesh = piece[stuff]
		node.material_override = HouseModel.material("camp_" + stuff, GoblinCamp.LOOKS[stuff][0], GoblinCamp.LOOKS[stuff][1])
		node.visibility_range_end = FAR[name]
		if stuff not in ["hide", "bark", "plank", "sack", "tree_stump_01"]:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(node)
	if SOLID.has(name):
		var body := StaticBody3D.new()
		var shape := BoxShape3D.new()
		shape.size = SOLID[name]
		var collider := CollisionShape3D.new()
		collider.shape = shape
		collider.position.y = shape.size.y / 2.0
		body.add_child(collider)
		root.add_child(body)


## 도르그가 쌓은 돌집
func _put_house() -> void:
	WildPlaces.gather()
	var at: Vector2 = HOUSE[0]
	var root := Node3D.new()
	root.transform = Transform3D(Basis(Vector3.UP, HOUSE[1]), spot(at.x, at.y))
	_set.add_child(root)
	for stuff: String in WildPlaces.pieces.hut:
		var node := MeshInstance3D.new()
		node.mesh = WildPlaces.pieces.hut[stuff]
		node.material_override = WildPlaces.look(stuff)
		node.visibility_range_end = 320.0
		root.add_child(node)
	if WildPlaces.solids.has("hut"):
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		shape.shape = WildPlaces.solids.hut
		body.add_child(shape)
		root.add_child(body)
