class_name WildHoard
extends Node3D
## 벌판과 깊은 숲에 숨은 보물 궤짝 다섯. 한 번 열면 끝이고, 넷에는 유물이 하나씩 들어 있다. 지키는 것들은 lairs.gd가 세운다.

const CHEST := "res://home/models/home.glb"
## 궤짝: 든 것, 열었을 때의 말, 지키는 무리의 자리
const HOARD := {
	"watch": {relic = "ring", coins = 45, stuff = {"blue": 2, "scrap": 6}, site = "wild_watch", text = "망루지기의 궤짝이다. 녹슨 투구 밑에 반지 하나가 천에 싸여 있다."},
	"grove": {relic = "plume", coins = 30, stuff = {"pelt": 3, "antler": 1}, site = "wild_grove", text = "뿌리가 궤짝을 끌어안고 있었다. 뚜껑을 열자 바람 한 줄기가 새어 나온다."},
	"battle": {relic = "seal", coins = 60, stuff = {"blue": 4}, site = "wild_battle", text = "깃발 아래에 묻혀 있던 궤짝이다. 이름을 긁어 낸 인장이 나왔다."},
	"cave": {relic = "core", coins = 120, stuff = {"hide": 3, "blue": 5}, site = "wild_cave", text = "굴의 주인이 모아 둔 것들이다. 맨 밑에서 검은 돌이 천천히 뛰고 있다."},
	"farm": {coins = 40, stuff = {"leather": 6, "scrap": 8, "charm": 2}, site = "wild_farm", text = "고블린이 농가에서 긁어모은 것이다. 아이의 나무 말도 하나 들어 있다."},
}

static var here: WildHoard

var opened := {}                 ## 궤짝: 연 날


func _init() -> void:
	here = self


func _ready() -> void:
	Memory.keep(self, "wild_hoard")
	var all: Node = load(CHEST).instantiate()
	var mesh: Mesh = (all.find_child("chest__treasure_chest", true, false) as MeshInstance3D).mesh
	all.free()
	var tower := Basis(Vector3.UP, WildThings.TOWER_WAY)
	var deck := Vector3(cos(8.75), 0, sin(8.75)) * 2.75
	var cave := Basis(Vector3.UP, WildThings.CAVE_WAY)
	_lay("watch", Transform3D(tower * Basis(Vector3.UP, atan2(-deck.x, -deck.z)), Wilds.on(WildThings.TOWER.x, WildThings.TOWER.y) + tower * (deck + Vector3(0, 9.83, 0))), mesh)
	_lay("grove", _ground(WildThings.GLADE + Vector2(2.3, 1.7), 0.7), mesh)
	_lay("battle", _ground(WildThings.BATTLE + Vector2(-2.2, 0.6), 2.2), mesh)
	_lay("cave", Transform3D(cave, Wilds.on(WildThings.CAVE.x, WildThings.CAVE.y, 0.0) + cave * Vector3(0.3, 0, -0.9)), mesh)
	_lay("farm", _ground(WildThings.FARM + Vector2(5.4, -4.6), 1.3), mesh)


func _ground(at: Vector2, way: float) -> Transform3D:
	var p := Wilds.on(at.x, at.y)
	var up := Vector3(Wilds.height(at.x - 0.6, at.y) - Wilds.height(at.x + 0.6, at.y), 1.2, Wilds.height(at.x, at.y - 0.6) - Wilds.height(at.x, at.y + 0.6)).normalized()
	return Transform3D(Basis(Quaternion(Vector3.UP, up)) * Basis(Vector3.UP, way), p - up * 0.03)


func _lay(key: String, at: Transform3D, mesh: Mesh) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.transform = at
	node.material_override = HouseModel.material("treasure_chest", Decor.INN + "treasure_chest", {})
	node.visibility_range_end = 60.0
	add_child(node)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(0.88, 0.57, 0.48)
	shape.position.y = 0.285
	body.add_child(shape)
	node.add_child(body)
	var spot := Spot.new(Vector3(0, 0.5, 0), 2.3, func() -> String: return "" if opened.has(key) or _is_guarded(key) else "궤짝 열기")
	spot.used.connect(_open.bind(key))
	node.add_child(spot)


## 지키는 것들이 덤비는 동안에는 열 수 없다
func _is_guarded(key: String) -> bool:
	var lairs: Lairs = get_tree().get_first_node_in_group("lairs")
	var band: Lairs.Band = lairs.band_at(HOARD[key].site) if lairs else null
	return band != null and band.is_hunting()


func _open(key: String) -> void:
	if opened.has(key):
		return
	opened[key] = Day.count
	var one: Dictionary = HOARD[key]
	Input.vibrate_handheld(40)
	Purse.gain(one.coins)
	Gear.gain(one.stuff, "궤짝에서 ")
	get_tree().call_group("notice", "tell", "%s 동전 %s 닢." % [one.text, Purse.words(one.coins)])
	if one.has("relic"):
		var first: bool = Gear.worn.relic == ""
		Gear.owned[one.relic] = {fine = 0, wear = 0.0}
		if first:
			Gear.worn.relic = one.relic
		Gear.changed.emit()
		get_tree().call_group("notice", "tell", "유물을 얻었다: %s. %s%s" % [Gear.KINDS[one.relic].name, Gear.KINDS[one.relic].boon, "" if first else " 가방의 장비 보기에서 바꿔 지닐 수 있다."])
		get_tree().call_group("notebook", "learn", "relic")


func remember() -> Dictionary:
	return {opened = opened.duplicate()}


func recall(kept: Dictionary) -> void:
	opened = {}
	for key: String in kept.get("opened", {}):
		if HOARD.has(key):
			opened[key] = int(kept.opened[key])
