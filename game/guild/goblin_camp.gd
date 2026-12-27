class_name GoblinCamp
extends Node3D
## 고블린이 자리 잡은 천막 셋과 모닥불, 훔쳐 온 것 더미. 길가에는 트롤이 부순 콘라트의 수레가 있다.
## 모형은 art/guild/camp.py가 만든다. 길드에 이름을 올린 뒤부터 보이고, 다 몰아내면 불이 꺼지고 더미를 뒤질 수 있다.

const MODEL := "res://guild/models/camp.glb"
const INN := "res://inn/textures/"
const BAKERY := "res://bakery/textures/"
const ALLEY := "res://alley/textures/"
## 재질 이름: [그림, 셰이더 값]
const LOOKS := {
	"hide": [BAKERY + "sack", {tint = Color(0.40, 0.27, 0.17), saturation = 0.8, normal_depth = 1.3, moss = 0.15}],
	"sack": [BAKERY + "sack", {tint = Color(0.86, 0.72, 0.52)}],
	"linen": [INN + "linen", {tint = Color(0.72, 0.64, 0.50)}],
	"wool": [INN + "wool", {tint = Color(0.62, 0.48, 0.42)}],
	"straw": ["res://lower/textures/straw", {tint = Color(0.80, 0.70, 0.46)}],
	"bark": [BAKERY + "bark", {tint = Color(0.72, 0.63, 0.54), saturation = 0.55}],
	"log": [ALLEY + "timber", {tint = Color(1.35, 1.05, 0.75), saturation = 0.7}],
	"timber": [ALLEY + "timber", {tint = Color(1.05, 0.80, 0.58), saturation = 0.75}],
	"plank": [ALLEY + "plank", {tint = Color(0.92, 0.74, 0.56), saturation = 0.8}],
	"logend": ["res://house/textures/logend", {}],
	"char": [BAKERY + "bark", {tint = Color(0.10, 0.09, 0.085), saturation = 0.2}],
	"ash": [ALLEY + "mud", {tint = Color(0.62, 0.60, 0.58), saturation = 0.1}],
	"rock": [ALLEY + "rock", {tint = Color(0.70, 0.65, 0.60), saturation = 0.6}],
	"iron": [ALLEY + "rock", {tint = Color(0.20, 0.17, 0.15), metal = 0.5, roughness_scale = 0.75, saturation = 0.3}],
	"pot": [BAKERY + "brass_pot_01", {tint = Color(0.50, 0.44, 0.38), metal = 0.35, saturation = 0.6}],
	"turnip": [ALLEY + "plaster", {tint = Color(0.95, 0.80, 0.86)}],
	"wooden_crate_01": [ALLEY + "wooden_crate_01", {saturation = 0.7}],
	"wicker_basket_01": [ALLEY + "wicker_basket_01", {tint = Color(1.2, 1.1, 0.95)}],
	"tree_stump_01": [BAKERY + "tree_stump_01", {}],
}
const MIDDLE := Vector3(-14.0, 0, -125.0)
## 조각: [가운데에서 잰 자리, 도는 각도, 크기]
const LAID := [
	["fire", Vector2(0, 0), 0.4, 1.0], ["tent", Vector2(-4.3, -1.9), 1.15, 1.0], ["tent", Vector2(0.4, -5.1), -0.08, 1.12], ["tent", Vector2(5.0, -2.9), -1.05, 0.92],
	["loot", Vector2(-3.6, 3.0), 2.2, 1.0], ["stump", Vector2(3.2, 0.4), 0.8, 1.0], ["scare", Vector2(6.3, 4.6), 0.75, 1.0]]
const WRECK := [["cart", Vector3(1.9, 0, -118.5), 0.9], ["wheel", Vector3(4.9, 0, -116.4), 1.2]]
const SOLID := {"tent": Vector3(1.5, 1.6, 1.7), "loot": Vector3(1.4, 1.0, 1.0), "stump": Vector3(0.7, 0.6, 0.7), "cart": Vector3(1.6, 1.4, 2.4)}
const COME := 75.0
const PRIZE := 4                 ## 더미 속에 숨겨 둔 동전

var _here: Node3D
var _fire: HearthFire
var _light := OmniLight3D.new()
var _searched := -1              # 더미를 뒤진 날
var _look := 0.0
var _time := 0.0
var _noise := FastNoiseLite.new()


func _ready() -> void:
	_noise.frequency = 1.0
	Memory.keep(self, "goblin_camp")


func remember() -> Dictionary:
	return {searched = _searched}


func recall(kept: Dictionary) -> void:
	_searched = int(kept.get("searched", -1))


func _process(delta: float) -> void:
	_time += delta
	_look -= delta
	if _look <= 0.0:
		_look = 0.7
		var player: Node3D = get_tree().get_first_node_in_group("player")
		if player == null:
			return
		var near := Vector2(player.global_position.x - MIDDLE.x, player.global_position.z - MIDDLE.z).length() < COME and Forest.is_outside(player.global_position) and Requests.joined
		if near and _here == null:
			_build()
		elif not near and _here != null:
			_here.queue_free()
			_here = null
		if _here != null:
			var lit := _is_held()
			_fire.visible = lit
			_fire.listen(lit)
			_light.visible = lit
	if _here != null and _light.visible:
		_light.light_energy = lerpf(2.6, 0.9, Day.light) * (1.0 + _noise.get_noise_1d(_time * 7.0) * 0.24 + _noise.get_noise_1d(_time * 1.3 + 90.0) * 0.16)


## 고블린이 아직 남아 있는가
func _is_held() -> bool:
	return (get_tree().get_first_node_in_group("lairs") as Lairs).is_there("camp")


func _build() -> void:
	_here = Node3D.new()
	add_child(_here)
	var all: Node = load(MODEL).instantiate()
	var pieces := {}
	for node: MeshInstance3D in all.find_children("*", "MeshInstance3D", true, false):
		var name := String(node.name).split("__")
		pieces.get_or_add(name[0], {})[name[1]] = node.mesh
	all.free()
	for one: Array in LAID:
		_put(pieces, one[0], MIDDLE + Vector3(one[1].x, 0, one[1].y), one[2], one[3])
	for one: Array in WRECK:
		_put(pieces, one[0], one[1], one[2], 1.0)
	var at := _on_ground(MIDDLE)
	_fire = HearthFire.new()
	_fire.setup(at + Vector3(0, 0.12, 0), 0.72, 11.0)
	_here.add_child(_fire)
	_light = OmniLight3D.new()
	_light.position = at + Vector3(0, 0.6, 0)
	_light.light_color = Color(1.0, 0.45, 0.15)
	_light.omni_range = 7.5
	_light.omni_attenuation = 1.1
	_light.distance_fade_enabled = true
	_light.distance_fade_begin = 40.0
	_here.add_child(_light)
	var heap: Array = LAID[4]
	var spot := Spot.new(_on_ground(MIDDLE + Vector3(heap[1].x, 0, heap[1].y)) + Vector3(0, 0.45, 0), 2.4, func() -> String: return "" if _is_held() or _searched >= 0 and Day.count - _searched < 5 else "훔친 짐 뒤지기")
	spot.used.connect(_search)
	_here.add_child(spot)


func _put(pieces: Dictionary, name: String, point: Vector3, yaw: float, size: float) -> void:
	var root := Node3D.new()
	root.transform = Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * size), _on_ground(point))
	_here.add_child(root)
	for stuff: String in pieces[name]:
		var node := MeshInstance3D.new()
		node.mesh = pieces[name][stuff]
		node.material_override = HouseModel.material("camp_" + stuff, LOOKS[stuff][0], LOOKS[stuff][1])
		node.visibility_range_end = 70.0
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


func _on_ground(at: Vector3) -> Vector3:
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(at.x, 6, at.z), Vector3(at.x, -14, at.z)))
	return hit.position if hit else Vector3(at.x, -4.0, at.z)


func _search() -> void:
	_searched = Day.count
	Input.vibrate_handheld(25)
	Purse.gain(PRIZE)
	Gear.gain({"scrap": 4, "leather": 2}, "고블린이 모아 둔 ")
	get_tree().call_group("notice", "tell", "자루 밑에서 동전 %s 닢이 나왔다. 발터의 순무도 여기 있다." % Purse.words(PRIZE))
