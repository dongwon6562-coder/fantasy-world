class_name Hollow
extends Node3D
## 숲 깊은 곳의 안개 낀 빈터와, 천 년 묵은 고목 속에 숨어 사는 마법사 이르마의 집. 모형과 자리(plan.json)는 art/hollow가 만든다.
## 처음에는 안개에 싸여 들어갈 수 없다. 나무에 새겨진 표식을 빛 마법으로 모두 깨우면 안개가 걷힌다.

const MODELS := "res://hollow/models/"
const ALLEY := "res://alley/textures/"
const BAKERY := "res://bakery/textures/"
const INN := "res://inn/textures/"
const SEEN := 70.0
const WAKES := 3.6               ## 빛이 이만큼 가까우면 표식이 깨어난다
const HIDDEN := 11.2             ## 안개에 싸인 둘레
const FLOOR := 0.10
const DOOR := 0.50
const CELL := 0.42               ## 연못을 막는 칸의 크기
const ISLE := 0.75               ## 섬의 반지름
const WATER_LAYER := 1 << 7      ## 플레이어만 부딪히는 물가
## 재질 이름: [그림, 셰이더 값]
const LOOKS := {
	"bark": [BAKERY + "bark", {tint = Color(1.50, 1.32, 1.12), saturation = 0.55, moss = 1.0, normal_depth = 1.4}],
	"heart": [ALLEY + "timber", {tint = Color(1.95, 1.62, 1.24), saturation = 0.42}],
	"earth": [ALLEY + "mud", {tint = Color(0.62, 0.54, 0.46), saturation = 0.5, moss = 0.6}],
	"timber": [ALLEY + "timber", {tint = Color(1.35, 1.02, 0.72), saturation = 0.65, moss = 0.10}],
	"log": [ALLEY + "timber", {tint = Color(1.65, 1.40, 1.08), saturation = 0.45}],
	"rock": [ALLEY + "rock", {tint = Color(0.66, 0.63, 0.58), saturation = 0.55, moss = 0.35}],
	"shingle": [ALLEY + "plank", {tint = Color(0.62, 0.56, 0.48), saturation = 0.35, moss = 0.7}],
	"plank": [ALLEY + "plank", {tint = Color(1.15, 1.0, 0.84), saturation = 0.45}],
	"fungus": [ALLEY + "plaster", {tint = Color(0.92, 0.72, 0.48)}],
	"char": [BAKERY + "bark", {tint = Color(0.10, 0.09, 0.085), saturation = 0.2}],
	"ash": [ALLEY + "mud", {tint = Color(0.62, 0.60, 0.58), saturation = 0.1}],
	"iron": [ALLEY + "rock", {tint = Color(0.16, 0.15, 0.145), metal = 0.5, roughness_scale = 0.75, saturation = 0.15, normal_depth = 0.6}],
	"linen": [INN + "linen", {tint = Color(1.0, 0.95, 0.84)}],
	"wool": [INN + "wool", {tint = Color(0.52, 0.66, 0.50)}],
	"logend": ["res://house/textures/logend", {}],
	"book": [INN + "wool", {tint = Color(0.40, 0.24, 0.18), saturation = 1.0}],
	"glass_jar": [ALLEY + "plaster", {tint = Color(0.20, 0.34, 0.24), roughness_scale = 0.16, normal_depth = 0.1, shine = 2.0}],
	"sack": [BAKERY + "sack", {tint = Color(0.70, 0.60, 0.46)}],
	"herb": [INN + "wool", {tint = Color(0.40, 0.50, 0.22)}],
	"dried": [INN + "wool", {tint = Color(0.62, 0.42, 0.42)}],
}

static var here: Hollow

var plan: Dictionary = load("res://hollow/plan.json").data
var home: Transform3D            ## 고목 집의 자리. 문은 +z를 본다
var pond: Vector3
var isle: Vector3
var middle: Vector3
var opened := false              ## 안개가 걷혔다
var lesson := 0                  ## 이르마에게 배운 데까지. IrmaTalk에 적혀 있다
var lesson_day := -1
var flower := false              ## 섬의 흰 꽃을 꺾어 지니고 있다
var tea := 0                     ## 옛 동무 사이의 심부름: 1 이르마의 안부를 들음, 2 베르타의 향초차를 받음, 3 전해 줌, 4 베르타에게 알림
var asked := false               ## 베르타에게 옛 동무 이야기를 들었다
var met := false                 ## 안개 속에서 길을 잃어 보았다
var door: Door
var hearth: HollowHearth
var garden: HollowGarden

var _pieces := {}
var _body := StaticBody3D.new()
var _water := StaticBody3D.new()
var _thaw := 0.0
var _marks: Array[HollowMark] = []
var _mist: HollowMist
var _lamp := OmniLight3D.new()
var _glass: ShaderMaterial
var _lost := false               # 안개 속에서 길을 잃는 중이다
var _inside := false


static func is_built() -> bool:
	return is_instance_valid(here)


## 고목 집 안에 있는가
static func holds(at: Vector3) -> bool:
	if not is_built():
		return false
	var own: Vector3 = here.home.affine_inverse() * at
	return Vector2(own.x, own.z).length() < 2.25 and own.y > -0.6 and own.y < 2.7


func _ready() -> void:
	here = self
	add_to_group("hollow")
	home = Transform3D(Basis(Vector3.UP, plan.house[3]), Vector3(plan.house[0], plan.house[1], plan.house[2]))
	pond = Vector3(plan.pond[0], plan.pond[1], plan.pond[2])
	isle = Vector3(plan.isle[0], plan.isle[1], plan.isle[2])
	middle = Vector3(plan.middle[0], plan.middle[1], plan.middle[2])
	add_child(_body)
	_lay_ground()
	var made: Node = load(MODELS + "house.glb").instantiate()
	for node: MeshInstance3D in made.find_children("*", "MeshInstance3D", true, false):
		var name := String(node.name).split("__")
		_pieces.get_or_add(name[0], {})[name[1]] = node.mesh
	made.free()
	_build_house()
	for spot: Array in [["bench", Vector3(20.6, pond.y + 0.19, -123.6), 1.05], ["beds", Vector3(25.6, middle.y + 0.0, -115.4), 0.5], ["beds", Vector3(27.4, middle.y - 0.02, -117.6), 1.25]]:
		put(spot[0], Transform3D(Basis(Vector3.UP, spot[2]), spot[1]), SEEN)
	for post: Array in [[Vector3(20.6, pond.y + 0.3, -123.6), Vector3(0.45, 0.5, 1.7), 1.05], [Vector3(25.6, middle.y, -115.4), Vector3(2.7, 0.28, 1.5), 0.5], [Vector3(27.4, middle.y, -117.6), Vector3(2.7, 0.28, 1.5), 1.25]]:
		_box(Transform3D(Basis(Vector3.UP, post[2]), post[0]), post[1])
	for i in plan.marks.size():
		var mark := HollowMark.new(plan.marks[i], Vector3(plan.walk[0], 0, plan.walk[1]))
		mark.woke.connect(_on_woken)
		_marks.append(mark)
		add_child(mark)
	_mist = HollowMist.new(plan.ring, middle)
	add_child(_mist)
	_guard_water()
	garden = HollowGarden.new(self)
	add_child(garden)
	var pick := Spot.new(isle + Vector3(0, 0.25, 0), 1.6, func() -> String: return "흰 꽃 꺾기" if lesson == 1 and not flower else "")
	pick.used.connect(_pick_flower)
	add_child(pick)
	Memory.keep(self, "hollow")


func remember() -> Dictionary:
	return {marks = _marks.map(func(mark: HollowMark) -> bool: return mark.awake), opened = opened, met = met, lesson = lesson, lesson_day = lesson_day, flower = flower, tea = tea, asked = asked}


func recall(kept: Dictionary) -> void:
	var awake: Array = kept.get("marks", [])
	for i in mini(awake.size(), _marks.size()):
		_marks[i].wake(awake[i], true)
	opened = kept.get("opened", false)
	met = kept.get("met", opened)
	lesson = int(kept.get("lesson", 0))
	lesson_day = int(kept.get("lesson_day", -1))
	flower = kept.get("flower", false)
	tea = int(kept.get("tea", 0))
	asked = kept.get("asked", false)
	_mist.clear(opened, true)


func _pick_flower() -> void:
	flower = true
	var player: Node3D = get_tree().get_first_node_in_group("player")
	player.kneel(isle + Vector3(0, 0.2, 0), 1.0)
	get_tree().call_group("notice", "tell", "흰 꽃을 한 송이 꺾었다. 손바닥이 서늘하다.")


## 베르타에게 물어볼 말
func topics_for_berta() -> Array:
	if tea == 1:
		return [["irma_news", "이르마 할머니를 만났어요."]]
	if tea == 3:
		return [["irma_glad", "이르마 할머니가 찾아오시겠대요."]]
	if not opened and Magic.used.light > 0:
		return [["irma_ask", "빛 마법을 전에도 보셨어요?"]]
	return []


func hear(topic: String) -> void:
	match topic:
		"irma_ask":
			asked = true
		"irma_news":
			tea = 2
			get_tree().call_group("notice", "tell", "말린 향초차 한 봉지를 받았다.")
		"irma_glad":
			tea = 4
			Bonds.add("berta", "work")


func awake_count() -> int:
	return _marks.filter(func(mark: HollowMark) -> bool: return mark.awake).size()


func _on_woken() -> void:
	var left := _marks.size() - awake_count()
	if left > 0:
		get_tree().call_group("notice", "tell", "나무에 새겨진 표식이 빛을 머금었다." if left == _marks.size() - 1 else "표식이 하나 더 깨어났다. 빛이 숲 안쪽을 가리킨다.")
	elif not opened:
		opened = true
		_mist.clear(true)
		get_tree().call_group("notice", "tell", "마지막 표식이 깨어나자 안개가 길을 내준다.")


func _lay_ground() -> void:
	var land: Node = load(MODELS + "ground.glb").instantiate()
	add_child(land)
	for node: MeshInstance3D in land.find_children("*", "MeshInstance3D", true, false):
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if node.name == "water":
			var look := ShaderMaterial.new()
			look.shader = load("res://hollow/shaders/pond.gdshader")
			node.material_override = look
			node.visibility_range_end = 60.0
			continue
		node.material_override = (get_parent() as Forest).earth
		_shape(node.mesh.create_trimesh_shape(), Transform3D.IDENTITY)


static func look(stuff: String) -> ShaderMaterial:
	return HouseModel.material("hollow_" + stuff, LOOKS[stuff][0], LOOKS[stuff][1])


## 조각 하나를 놓는다
func put(piece: String, at: Transform3D, upto: float, parent: Node3D = self) -> Node3D:
	var root := Node3D.new()
	root.transform = at
	parent.add_child(root)
	for stuff: String in _pieces[piece]:
		var node := MeshInstance3D.new()
		node.mesh = _pieces[piece][stuff]
		if stuff == "glass":
			_glass = ShaderMaterial.new()
			_glass.shader = load("res://hollow/shaders/pane.gdshader")
			node.material_override = _glass
		else:
			node.material_override = look(stuff)
		node.visibility_range_end = upto
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if piece in ["tree", "bench"] and stuff not in ["glass", "fungus", "heart"] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(node)
	return root


func _build_house() -> void:
	put("tree", home, SEEN + 20.0)
	put("room", home, 16.0)
	door = Door.new(Vector3(-DOOR + 0.015, FLOOR - 0.03, 2.24), Vector3(2.0 * DOOR - 0.03, 0, 0), deg_to_rad(100.0))
	var hold := Node3D.new()
	hold.transform = home
	add_child(hold)
	hold.add_child(door)
	put("leaf", Transform3D.IDENTITY, SEEN, door)
	hearth = HollowHearth.new()
	hold.add_child(hearth)
	var lantern := put("lamp", Transform3D(Basis(), Vector3(0.62, 2.20, 3.36)), 40.0, hold)
	_lamp.light_color = Color(1.0, 0.66, 0.34)
	_lamp.omni_range = 5.5
	_lamp.omni_attenuation = 1.3
	_lamp.position = Vector3(0, -0.24, 0)
	_lamp.distance_fade_enabled = true
	_lamp.distance_fade_begin = 28.0
	lantern.add_child(_lamp)
	var flame := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.05, 0.10)
	quad.center_offset = Vector3(0, 0.03, 0)
	flame.mesh = quad
	var fire := ShaderMaterial.new()
	fire.shader = load("res://bakery/shaders/flame.gdshader")
	flame.material_override = fire
	flame.position = Vector3(0, -0.28, 0)
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flame.visibility_range_end = 30.0
	lantern.add_child(flame)
	# 부딪히는 벽: 둥근 방을 여러 토막으로 두른다
	for i in 18:
		var a := TAU * (i + 0.5) / 18.0
		if absf(angle_difference(a, 0.0)) < 0.30:
			continue
		var turned := home * Transform3D(Basis(Vector3.UP, a), Vector3.ZERO)
		_box(turned.translated_local(Vector3(0, 1.4, 2.42)), Vector3(0.98, 3.4, 0.62))
	for s: float in [-1.0, 1.0]:
		_box(home.translated_local(Vector3(s * 0.80, 1.4, 2.36)), Vector3(0.50, 3.4, 0.7))
	_box(home.translated_local(Vector3(0, FLOOR - 0.15, 0)), Vector3(3.4, 0.30, 4.7))
	_box(home.translated_local(Vector3(0, FLOOR - 0.15, 0)), Vector3(4.3, 0.30, 2.6))
	_box(home * Transform3D(Basis(Vector3.RIGHT, 0.16), Vector3(0, FLOOR - 0.24, 2.75)), Vector3(1.1, 0.30, 1.1))
	_box(home.translated_local(Vector3(0, 2.32, 2.45)), Vector3(1.1, 0.40, 0.7))
	_box(home * Transform3D(Basis(Vector3.UP, -2.35), Vector3.ZERO).translated_local(Vector3(0, 1.2, 1.68)), Vector3(1.35, 2.4, 0.9))
	_box(home * Transform3D(Basis(Vector3.UP, 2.35), Vector3.ZERO).translated_local(Vector3(0, 0.4, 1.38)), Vector3(1.85, 0.7, 0.78))
	_box(home.translated_local(Vector3(1.20, 0.45, 0.52)), Vector3(0.75, 0.75, 0.75))
	_box(home.translated_local(Vector3(0.55, 0.30, 0.95)), Vector3(0.30, 0.45, 0.30))


## 연못의 물 위인가. 섬은 물이 아니다
func is_water(at: Vector3) -> bool:
	return Vector2(at.x - pond.x, at.z - pond.z).length() < plan.pond[3] and Vector2(at.x - isle.x, at.z - isle.z).length() > ISLE


## 깊은 물에는 들어갈 수 없게 칸마다 막아 두고, 언 칸만 연다
func _guard_water() -> void:
	var wide: float = plan.pond[3]
	var many := ceili(wide / CELL)
	for i in range(-many, many + 1):
		for k in range(-many, many + 1):
			var at := pond + Vector3(i, 0, k) * CELL
			if Vector2(at.x - pond.x, at.z - pond.z).length() > wide - 0.25 or Vector2(at.x - isle.x, at.z - isle.z).length() < ISLE + 0.10:
				continue
			var shape := BoxShape3D.new()
			shape.size = Vector3(CELL, 2.4, CELL)
			var node := CollisionShape3D.new()
			node.shape = shape
			node.position = at + Vector3(0, 1.0, 0)
			_water.add_child(node)
	_water.collision_layer = WATER_LAYER
	_water.collision_mask = 0
	add_child(_water)


func _open_ice() -> void:
	for node: CollisionShape3D in _water.get_children():
		var firm := IcePatch.covers(Vector3(node.position.x, pond.y, node.position.z))
		if node.disabled != firm:
			node.disabled = firm


func _box(at: Transform3D, size: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	_shape(shape, at)


func _shape(shape: Shape3D, at: Transform3D) -> void:
	var node := CollisionShape3D.new()
	node.shape = shape
	node.transform = at
	_body.add_child(node)


func _process(delta: float) -> void:
	var player: Node3D = get_tree().get_first_node_in_group("player")
	if player == null:
		return
	player.collision_mask |= WATER_LAYER
	_thaw -= delta
	if _thaw < 0.0:
		_thaw = 0.15
		_open_ice()
	var at := player.global_position
	var away := Vector2(at.x - middle.x, at.z - middle.z).length()
	var inside := holds(at)
	if inside != _inside:
		_inside = inside
		get_tree().call_group("outside", "tell", "hollow", false, 0.55 if inside else 0.0)
	var evening := smoothstep(0.15, 0.6, Day.night)
	_lamp.visible = evening > 0.0 and away < 40.0
	_lamp.light_energy = 1.1 * evening
	_glass.set_shader_parameter("glow", maxf(evening, 0.25))
	if not opened and away < HIDDEN and not _lost and absf(at.y - middle.y) < 6.0:
		_lose_way(player)


## 안개 속에서 헤매다 들어온 자리로 되돌아 나온다
func _lose_way(player: Node3D) -> void:
	_lost = true
	await _mist.swallow(func() -> void:
		var from := Vector2(player.global_position.x - middle.x, player.global_position.z - middle.z).normalized()
		var to := Vector3(plan.walk[0], middle.y + 0.5, plan.walk[1]) if from.dot(Vector2(plan.walk[0] - middle.x, plan.walk[1] - middle.z).normalized()) > 0.2 else Vector3(middle.x + from.x * 13.4, middle.y + 1.2, middle.z + from.y * 13.4)
		to.x = minf(to.x, 28.6)
		to.z = maxf(to.z, -129.4)
		player.global_position = to
		player.velocity = Vector3.ZERO
		player.face(to + Vector3(from.x, 0, from.y) * 6.0 + Vector3(0, 1.4, 0)))
	get_tree().call_group("notice", "tell", "분명 앞으로 걸었는데 들어온 자리로 돌아와 있다." if awake_count() == 0 else "안개가 아직 길을 숨긴다. 깨우지 않은 표식이 남았다.")
	met = true
	_lost = false
