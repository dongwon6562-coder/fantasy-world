class_name Den
extends Node3D
## 산적 소굴. 서쪽 전나무 숲 깊은 곳에 뾰족한 통나무를 둘러 박은 자리다. 모형과 자리(plan.json)는 art/guild/den.py가 만든다.
## 사람은 beasts/lairs.gd의 "den"이 세운다. 다 몰아내면 불이 꺼지고, 산길에서 빼앗은 짐을 뒤질 수 있다.

const MODEL := "res://den/models/den.glb"
const CAMP := "res://guild/models/camp.glb"
const PLAN := "res://den/plan.json"
const ALLEY := "res://alley/textures/"
const BAKERY := "res://bakery/textures/"
const INN := "res://inn/textures/"
## 고블린 야영지와 다르게 칠하는 것. 나머지는 GoblinCamp.LOOKS를 쓴다
const LOOKS := {
	"bark": [BAKERY + "bark", {tint = Color(0.60, 0.53, 0.47), saturation = 0.5, moss = 0.22}],
	"hewn": [ALLEY + "timber", {tint = Color(2.0, 1.52, 1.04), saturation = 0.7}],
	"mud": [ALLEY + "mud", {tint = Color(0.62, 0.52, 0.42), saturation = 0.7}],
	"banner": [INN + "linen", {tint = Color(0.34, 0.045, 0.03), moss = 0.0}],
	"sail": [INN + "linen", {tint = Color(0.60, 0.53, 0.42), moss = 0.12}],
	"rug": [INN + "rug", {tint = Color(0.8, 0.7, 0.62)}],
	"fur": [INN + "wool", {tint = Color(0.20, 0.135, 0.085), normal_depth = 2.2}],
}
const FAR := {"yard": 60.0, "hall": 70.0, "goods0": 45.0, "goods1": 45.0, "rack": 45.0}
const NO_SHADE := ["mud", "rug", "sack", "logend", "iron", "linen", "hide", "banner", "wicker_basket_01"]
const COME := 82.0
const FIRE := Vector2(0.4, 0.5)          ## 한가운데에서 잰 모닥불

static var plan := {}
static var here: Den

var _here: Node3D
var _fire: HearthFire
var _light: OmniLight3D
var _searched := -1
var _opened := -1                ## 두목의 궤짝을 연 날
var _key := false                # 두목의 열쇠를 가졌다
var _spared := 0                 # 보내 준 사람
var _slain := 0                  # 손을 든 사람을 벴다
var _note := -1                  # 보내 준 사람이 쪽지를 두고 갈 날. 읽었으면 -2
var _ui: CanvasLayer = load("res://ui/talk_ui.gd").new()
var _look := 0.0
var _time := 0.0
var _ahead: Ahead
var _noise := FastNoiseLite.new()


static func _static_init() -> void:
	plan = JSON.parse_string(FileAccess.get_file_as_string(PLAN))


static func at(key: String) -> Vector3:
	var p: Array = plan[key]
	if p[0] is Array:
		p = p[0]
	return Vector3(p[0], p[1], p[2])


## 울타리 안에 있는가
static func holds(point: Vector3, more := 0.0) -> bool:
	var away := Vector2(point.x - plan.middle[0], point.z - plan.middle[2])
	if away.length() > 10.5:
		return false
	var ring: Array = plan.ring
	var i := int(round(fposmod(away.angle(), TAU) / TAU * ring.size())) % ring.size()
	return away.length() < Vector2(ring[i][0], ring[i][1]).length() + more


func _ready() -> void:
	name = "Den"
	here = self
	add_to_group("den")
	_ui.name = "BanditUi"
	_ui.add_to_group("bandit_ui")
	add_child(_ui)
	_noise.frequency = 1.0
	Memory.keep(self, "den")


func remember() -> Dictionary:
	return {searched = _searched, opened = _opened, key = _key, spared = _spared, slain = _slain, note = _note}


func recall(kept: Dictionary) -> void:
	_searched = int(kept.get("searched", -1))
	_opened = int(kept.get("opened", -1))
	_key = kept.get("key", false)
	_spared = int(kept.get("spared", 0))
	_slain = int(kept.get("slain", 0))
	_note = int(kept.get("note", -1))


## 울타리와 망루가 서 있는가
func is_built() -> bool:
	return _here != null


## 손을 든 사람을 보내 주거나 벴다
func remember_mercy(kind: String, spared: bool) -> void:
	if spared:
		_spared += 1
		if kind == "chief":
			take_key()
		elif _note == -1:
			_note = Day.count + 2
	else:
		_slain += 1
		get_tree().call_group("notice", "tell", "손을 든 사람이었다. 다른 산적들이 비명을 지르며 달아난다." if _slain == 1 else "또 손을 든 사람을 벴다.")


func take_key() -> void:
	if _key:
		return
	_key = true
	Gear.gain({"scrap": 3, "leather": 3})
	get_tree().call_group("notice", "tell", "두목의 허리띠에서 작은 쇠 열쇠를 얻었다. 울타리 안에 잠긴 궤짝이 있었다.")


func is_held() -> bool:
	return (get_tree().get_first_node_in_group("lairs") as Lairs).is_there("den")


func _process(delta: float) -> void:
	_time += delta
	_look -= delta
	if _look <= 0.0:
		_look = 0.6
		var player: Node3D = get_tree().get_first_node_in_group("player")
		if player == null:
			return
		var away := Vector2(player.global_position.x - plan.middle[0], player.global_position.z - plan.middle[2]).length()
		var near := away < COME and Forest.is_outside(player.global_position)
		if near and _here == null:
			if _ahead == null:                # 모형은 뒤에서 읽고, 다 읽히면 짓는다
				_ahead = Ahead.new(_needs())
			elif _ahead.is_ready():
				_build()
				_ahead = null
		elif away > COME + 12.0 and _here != null or _here != null and not Forest.is_outside(player.global_position):
			_here.queue_free()
			_here = null
		if _here != null:
			var lit := is_held()
			_fire.visible = lit
			_fire.listen(lit)
			_light.visible = lit
	if _here != null and _light.visible:
		_light.light_energy = lerpf(3.0, 0.9, Day.light) * (1.0 + _noise.get_noise_1d(_time * 7.0) * 0.24 + _noise.get_noise_1d(_time * 1.3 + 90.0) * 0.16)


func _needs() -> PackedStringArray:
	var files := PackedStringArray([MODEL, CAMP, Arms.MODELS[2]])
	for looks: Dictionary in [LOOKS, GoblinCamp.LOOKS]:
		for stuff: String in looks:
			files.append_array([looks[stuff][0] + ".webp", looks[stuff][0] + "_n.webp"])
	return files


func _build() -> void:
	_here = Node3D.new()
	_here.position = at("middle")
	add_child(_here)
	var all: Node = load(MODEL).instantiate()
	for node: MeshInstance3D in all.find_children("*", "MeshInstance3D", true, false):
		var name := String(node.name).split("__")
		_show(_here, node.mesh, name[1], FAR.get(name[0], 95.0))
	all.free()
	_build_fire()
	_build_solid()
	var pile: Array = plan.goods[1][0]
	var sacks := Spot.new(Vector3(pile[0], pile[1] + 0.45, pile[2]) - _here.position, 2.4, func() -> String: return "" if is_held() or _searched >= 0 and Day.count - _searched < 7 else "빼앗긴 짐 뒤지기")
	sacks.used.connect(_search)
	_here.add_child(sacks)
	pile = plan.goods[0][0]
	var chest := Spot.new(Vector3(pile[0], pile[1] + 0.6, pile[2]) - _here.position, 2.4, func() -> String: return "" if _opened >= 0 else "두목의 궤짝 열기" if _key else "잠긴 궤짝")
	chest.used.connect(_open)
	_here.add_child(chest)
	var note := Spot.new(Vector3(FIRE.x + 0.9, 0.5, FIRE.y + 0.4), 2.2, func() -> String: return "돌로 눌러 둔 쪽지 읽기" if _note >= 0 and Day.count >= _note and not is_held() else "")
	note.used.connect(_read)
	_here.add_child(note)


func _show(root: Node3D, mesh: Mesh, stuff: String, far: float) -> void:
	var look: Array = LOOKS.get(stuff, GoblinCamp.LOOKS.get(stuff, []))
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = HouseModel.material(("den_" if LOOKS.has(stuff) else "camp_") + stuff, look[0], look[1])
	node.visibility_range_end = far
	if stuff in NO_SHADE:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(node)


func _build_fire() -> void:
	var pit := Node3D.new()
	pit.position = _on_ground(_here.position + Vector3(FIRE.x, 0, FIRE.y)) - _here.position
	pit.rotation.y = 1.0
	_here.add_child(pit)
	var all: Node = load(CAMP).instantiate()
	for node: MeshInstance3D in all.find_children("fire__*", "MeshInstance3D", true, false):
		_show(pit, node.mesh, String(node.name).split("__")[1], 60.0)
	for place: Array in [[Vector3(2.0, 0, 0.9), 0.5], [Vector3(-0.9, 0, 2.1), 2.4]]:      # 둘러앉는 그루터기
		var seat := Node3D.new()
		seat.position = _on_ground(_here.position + pit.position + place[0]) - _here.position
		seat.rotation.y = place[1]
		_here.add_child(seat)
		for node: MeshInstance3D in all.find_children("stump__tree*", "MeshInstance3D", true, false):
			_show(seat, node.mesh, String(node.name).split("__")[1], 60.0)
		_block(Vector3(0.7, 0.6, 0.7), seat.position + Vector3(0, 0.3, 0), 0.0)
	for one: Array in plan.tents:
		var tent := Node3D.new()
		tent.transform = Transform3D(Basis(Vector3.UP, one[1]).scaled(Vector3.ONE * 1.12), Vector3(one[0][0], one[0][1], one[0][2]) - _here.position)
		_here.add_child(tent)
		for node: MeshInstance3D in all.find_children("tent__*", "MeshInstance3D", true, false):
			_show(tent, node.mesh, String(node.name).split("__")[1], 80.0)
			if String(node.name) == "tent__hide":
				(tent.get_child(-1) as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		_block(Vector3(1.7, 1.7, 1.9), tent.position + Vector3(0, 0.8, 0), one[1])
	all.free()
	_fire = HearthFire.new()
	_fire.setup(pit.position + Vector3(0, 0.12, 0), 0.8, 13.0)
	_here.add_child(_fire)
	_light = OmniLight3D.new()
	_light.position = pit.position + Vector3(0, 0.7, 0)
	_light.light_color = Color(1.0, 0.45, 0.15)
	_light.omni_range = 9.5
	_light.omni_attenuation = 1.1
	_light.distance_fade_enabled = true
	_light.distance_fade_begin = 45.0
	_here.add_child(_light)
	var spears: Array = plan.rack
	var stand := Node3D.new()
	stand.transform = Transform3D(Basis(Vector3.UP, spears[1]), at("rack") - _here.position)
	_here.add_child(stand)
	for x: float in [-0.55, -0.12, 0.42]:
		var spear := Arms.make("spear")
		stand.add_child(spear)
		spear.basis = Basis.looking_at(Vector3(x * 0.05, -1.0, 0.27), Vector3.RIGHT)       # 앞(+z)이 위로 간다
		spear.position = Vector3(x, 0.84, 0.10)


func _build_solid() -> void:
	var ring: Array = plan.ring
	for i in ring.size():
		var a := Vector2(ring[i][0], ring[i][1])
		var b := Vector2(ring[(i + 1) % ring.size()][0], ring[(i + 1) % ring.size()][1])
		for k in 2:             # 문과 틈의 가장자리에 맞게 반으로 나눠 세운다
			var p := a.lerp(b, k * 0.5)
			var q := a.lerp(b, k * 0.5 + 0.5)
			var mid := (p + q) * 0.5
			if absf(angle_difference(mid.angle(), plan.gate_yaw)) * mid.length() < plan.open + 0.1 or absf(angle_difference(mid.angle(), plan.gap_yaw)) * mid.length() < plan.gap + 0.1:
				continue
			_block(Vector3((q - p).length() + 0.1, 5.0, 0.30), Vector3(mid.x, 0.6, mid.y), -(q - p).angle())
	var tower: Vector3 = at("tower") - _here.position
	for x in [-0.95, 0.95]:
		for z in [-0.95, 0.95]:
			_block(Vector3(0.24, 3.0, 0.24), tower + Basis(Vector3.UP, plan.tower[1]) * Vector3(x, 1.0, z), plan.tower[1])
	_block(Vector3(2.0, 0.12, 2.0), tower + Vector3(0, plan.tower[2] - 0.04, 0), plan.tower[1])
	var hall: Vector3 = at("hall") - _here.position
	var turn := Basis(Vector3.UP, plan.hall[1])
	_block(Vector3(0.95, 1.4, 0.95), hall + turn * Vector3(0, 0.6, -0.5), plan.hall[1])
	_block(Vector3(1.6, 0.9, 0.85), hall + turn * Vector3(1.55, 0.4, 0.36), plan.hall[1])
	_block(Vector3(4.6, 2.4, 0.15), hall + turn * Vector3(0, 0.6, -1.75), plan.hall[1])
	for one: Array in plan.goods:
		_block(Vector3(1.9, 1.1, 1.0), Vector3(one[0][0], one[0][1] + 0.4, one[0][2]) - _here.position + Basis(Vector3.UP, one[1]) * Vector3(0, 0, 0.25), one[1])
	_block(Vector3(2.0, 1.2, 0.5), at("rack") - _here.position + Vector3(0, 0.5, 0), plan.rack[1])


func _block(size: Vector3, where: Vector3, yaw: float) -> void:
	var body := StaticBody3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	var collider := CollisionShape3D.new()
	collider.shape = shape
	body.add_child(collider)
	body.transform = Transform3D(Basis(Vector3.UP, yaw), where)
	_here.add_child(body)


func _on_ground(point: Vector3) -> Vector3:
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(point.x, 8, point.z), Vector3(point.x, -14, point.z)))
	return hit.position if hit else point


func _search() -> void:
	_searched = Day.count
	Input.vibrate_handheld(25)
	Purse.gain(9)
	Gear.gain({"scrap": 6, "leather": 4}, "산적이 빼앗아 둔 ")
	get_tree().call_group("notice", "tell", "궤짝 바닥에서 동전 %s 닢이 나왔다. 임자를 알 수 없는 짐이다." % Purse.words(9))


func _open() -> void:
	if not _key:
		get_tree().call_group("notice", "tell", "자물쇠가 굵다. 열쇠는 두목이 가지고 있을 것이다.")
		return
	_opened = Day.count
	Input.vibrate_handheld(40)
	Purse.gain(36)
	Gear.gain({"scrap": 8, "hide": 1, "fang": 3}, "궤짝에서 ")
	if not Gear.owned.has("great"):
		Gear.receive("great", 1)
		get_tree().call_group("notice", "tell", "궤짝 밑에 양손검 한 자루와 동전 %s 닢이 있었다." % Purse.words(36))
	else:
		get_tree().call_group("notice", "tell", "궤짝 밑에서 동전 %s 닢이 나왔다." % Purse.words(36))


func _read() -> void:
	_note = -2
	Purse.gain(7)
	get_tree().call_group("notice", "tell", "서툰 글씨다. 보내 줘서 고맙다고, 다시 양을 치러 간다고 적혀 있다. 동전 %s 닢이 함께 있다." % Purse.words(7))
