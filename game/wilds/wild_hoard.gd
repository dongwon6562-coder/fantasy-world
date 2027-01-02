class_name WildHoard
extends Node3D
## 벌판과 깊은 숲에 숨은 보물 궤짝들. 한 번 열면 끝이고, 옛 벌판의 넷에는 유물이 하나씩 들어 있다. 지키는 것들은 lairs.gd가 세운다.

const CHEST := "res://home/models/home.glb"
## 궤짝: 든 것, 열었을 때의 말, 지키는 무리의 자리
const HOARD := {
	"watch": {relic = "ring", coins = 45, stuff = {"blue": 2, "scrap": 6}, site = "wild_watch", text = "망루지기의 궤짝이다. 녹슨 투구 밑에 반지 하나가 천에 싸여 있다."},
	"grove": {relic = "plume", coins = 30, stuff = {"pelt": 3, "antler": 1}, site = "wild_grove", text = "뿌리가 궤짝을 끌어안고 있었다. 뚜껑을 열자 바람 한 줄기가 새어 나온다."},
	"battle": {relic = "seal", coins = 60, stuff = {"blue": 4}, site = "wild_battle", text = "깃발 아래에 묻혀 있던 궤짝이다. 이름을 긁어 낸 인장이 나왔다."},
	"cave": {relic = "core", coins = 120, stuff = {"hide": 3, "blue": 5}, site = "wild_cave", text = "굴의 주인이 모아 둔 것들이다. 맨 밑에서 검은 돌이 천천히 뛰고 있다."},
	"farm": {coins = 40, stuff = {"leather": 6, "scrap": 8, "charm": 2}, site = "wild_farm", text = "고블린이 농가에서 긁어모은 것이다. 아이의 나무 말도 하나 들어 있다."},
	"orchard": {coins = 35, stuff = {"leather": 4, "scrap": 6, "charm": 2}, site = "wild_orchard", text = "사과 상자 밑에 궤짝이 있다. 고블린이 마을에서 하나씩 훔쳐 모은 것이다."},
	"road": {coins = 95, stuff = {"scrap": 10, "leather": 5, "blue": 3}, site = "wild_road", text = "통행세를 모아 둔 궤짝이다. 이름과 액수를 적은 종이가 들어 있다. 왕의 도장은 가짜다."},
	"abbey": {coins = 80, stuff = {"blue": 6, "scrap": 6}, site = "wild_abbey", text = "제단 뒤에 숨겨 둔 궤짝이다. 맨 위의 쪽지에 \"돌아오면 다시 종을 치자\"고 적혀 있다."},
	"quarry": {coins = 110, stuff = {"hide": 4, "scale": 4, "blue": 4}, site = "wild_quarry", text = "석공들이 두고 간 품삯이다. 망치 자국이 난 뚜껑을 트롤은 끝내 열지 못했다."},
	"lookout": {coins = 120, stuff = {"scrap": 10, "leather": 6, "blue": 4}, site = "wild_lookout", text = "망대 밑에 묻은 궤짝이다. 벨마레 은화와 아우렌펠트 동전이 섞여 있다. 고개를 넘는 사람마다 한 닢씩."},
	"tomb": {coins = 140, stuff = {"blue": 8, "scale": 3}, site = "wild_tomb", text = "돌관 발치의 궤짝이다. 왕의 이름은 지워졌고, 누가 남긴 글만 읽힌다. \"지키던 이들도 이제 쉬게 해 주시오.\""},
	"grotto": {coins = 90, stuff = {"leather": 6, "charm": 4, "blue": 3}, site = "wild_grotto", text = "섬 위의 궤짝이다. 물고기 뼈와 단추와 은수저. 고블린이 예쁘다고 여긴 것은 다 들어 있다."},
	"chapel": {coins = 60, stuff = {"blue": 5}, site = "", text = "제단 밑의 궤짝이다. 종을 치던 줄이 곱게 감겨 있다. 언젠가 다시 매달 생각이었나 보다."},
	"kilns": {coins = 22, stuff = {"scrap": 6, "leather": 2}, site = "", text = "숯장이의 궤짝이다. 뚜껑에 손자국이 까맣게 찍혀 있다."},
	"fisher": {coins = 24, stuff = {"fang": 2, "leather": 3}, site = "", text = "그물 더미 밑에 작은 궤짝이 있다. 안에 \"큰 물고기를 잡으면 배를 새로 산다\"고 적혀 있다."},
	"silver": {coins = 150, stuff = {"blue": 7, "scrap": 14, "charm": 3}, site = "wild_silver", text = "마지막 날 올라오지 못한 궤짝이다. 은 덩이는 광부들의 이름을 새긴 자루에 하나씩 나뉘어 있다. 자루가 하나 남는다."},
	"fort": {coins = 170, stuff = {"scrap": 16, "leather": 8, "blue": 6}, site = "wild_fort", text = "산성의 군량 궤짝에 훔친 쇳덩이가 들어 있다. 볼프람의 도장이 찍혀 있다."},
	"riverfort": {coins = 185, stuff = {"blue": 9, "scrap": 12}, site = "wild_riverfort", text = "무너진 본채의 궤짝이다. 물길을 지나간 배의 이름이 삼백 년 치 적혀 있다. 마지막 줄은 이름이 아니라 \"아직 지키고 있음\"이다."},
	"wreck": {coins = 140, stuff = {"leather": 8, "scrap": 10, "blue": 3}, site = "wild_wreck", text = "뱃바닥 밑에 숨긴 궤짝이다. 물세를 안 낸 은화와 벨마레 말로 쓴 장부. 받는 사람의 이름은 칼로 긁어 냈다."},
	"moss": {coins = 40, stuff = {"charm": 5, "blue": 4}, site = "", text = "이끼 밑의 돌상자다. 문을 지나간 이들이 하나씩 두고 간 것이라고, 뚜껑 안쪽에 적혀 있다."},
	"lighthouse": {coins = 26, stuff = {"scrap": 5}, site = "", text = "등대 창고의 기름통 뒤에 있던 궤짝이다. 떠내려온 단추를 색깔대로 모아 두었다. 서른 해 치는 되겠다."},
	"ogre": {coins = 160, stuff = {"scrap": 18, "hide": 4, "blue": 4}, site = "wild_ogre", text = "오우거의 솥 뒤에 있던 군량 궤짝이다. 깨물어 본 자국이 있다. 동전은 맛이 없었나 보다."},
	"engine": {coins = 130, stuff = {"scrap": 12, "leather": 8, "blue": 4}, site = "wild_engine", text = "투석기 기술자의 연장 궤짝이다. 뚜껑 안쪽에 성벽까지의 거리를 백 번 넘게 고쳐 적었다. 마지막 줄은 \"내일은 맞힌다\"."},
	"lost": {coins = 75, stuff = {"charm": 4, "leather": 5, "blue": 3}, site = "wild_lost", text = "마당에 묻은 궤짝이다. 숟가락 여섯과 결혼 반지, 집 열쇠. 돌아올 생각이었던 사람들이다."},
	"keep": {coins = 190, stuff = {"blue": 10, "scrap": 14}, site = "", text = "무너진 돌 사이에 남은 궤짝이다. 병사들이 받지 못한 품삯이 이름표를 단 주머니로 들어 있다. 주머니 셋은 이름이 같다."},
	"crows": {coins = 31, stuff = {"charm": 3}, site = "", text = "까마귀 나무의 뿌리 사이에 작은 궤짝이 끼어 있다. 단추, 반지, 투구 못. 까마귀가 채워 넣었는지 반짝이는 것뿐이다."},
	"den": {coins = 35, stuff = {"leather": 3, "fang": 5}, site = "wild_den", text = "뼈 무더기 밑에서 여행자의 가방이 나왔다. 카르둔 글씨로 쓴 편지는 젖어서 읽을 수 없다."},
	"crypt": {coins = 175, stuff = {"blue": 7, "scrap": 10, "charm": 3}, site = "", text = "제단 뒤의 궤짝이다. 마을이 가라앉던 밤에 사람들이 맡긴 것들이다. 이름표는 다 젖었고, 뚜껑 안쪽에 \"종이 울리면 찾으러 오시오\"라고 새겨 있다."},
	"henge": {coins = 55, stuff = {"blue": 6}, site = "", text = "선돌 밑에 묻힌 작은 돌상자다. 푸른 쇠 조각을 누가 별자리 모양으로 늘어놓았다."},
	"shepherd": {coins = 18, stuff = {"pelt": 4, "leather": 2}, site = "", text = "양털 사이에 묻어 둔 궤짝이다. 양치기는 겨울을 날 돈을 남겨 두고 떠났다."},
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
	_lay("orchard", _ground(Vector2(950.0, -509.0), 0.5), mesh)
	_lay("road", _ground(Vector2(1340.6, -170.4), 2.3), mesh)
	_lay("abbey", _ground(Vector2(1616.2, 81.6), -PI / 2 - 0.25), mesh)
	_lay("quarry", _ground(Vector2(1498.8, -561.8), -1.3), mesh)
	_lay("lookout", _ground(Vector2(1301.5, 1118.5), 0.9), mesh)
	_lay("tomb", Transform3D(Basis(), Indoors.spot("tomb", 0.0, 23.55)), mesh)
	_lay("grotto", Transform3D(Basis(Vector3.UP, 0.5), Indoors.spot("cave", -7.5, 32.6, -1.23)), mesh)
	_lay("chapel", _ground(Vector2(1006.5, 626.5), 0.35), mesh)
	_lay("kilns", _ground(Vector2(569.5, 806.0), 2.0), mesh)
	_lay("fisher", _ground(Vector2(1080.5, 180.5), -0.8), mesh)
	_lay("shepherd", _ground(Vector2(649.0, -566.0), 1.0), mesh)
	_lay("silver", Transform3D(Basis(), Indoors.spot("silvermine", 1.9, 45.6, -2.62)), mesh)
	_lay("fort", _ground(Vector2(851.5, -1314.0), -2.2), mesh)
	_lay("riverfort", Transform3D(Basis(Vector3.UP, 0.3), Wilds.on(909.0, 2463.5, 0.17)), mesh)
	_lay("wreck", _ground(Vector2(1099.4, 2280.8), 0.8), mesh)
	_lay("moss", _ground(Vector2(249.2, 1602.6), -0.7), mesh)
	_lay("lighthouse", _ground(Vector2(1451.6, 1963.6), 2.5), mesh)
	_lay("ogre", _ground(Vector2(1884.0, 3842.6), -0.9), mesh)
	_lay("engine", _ground(Vector2(1455.4, 3493.4), 1.1), mesh)
	_lay("lost", _ground(Vector2(1513.0, 3030.4), 2.6), mesh)
	_lay("keep", _ground(Vector2(1681.4, 3388.0), 1.2), mesh)
	_lay("crows", _ground(Vector2(987.2, 3214.4), 0.9), mesh)
	_lay("den", _ground(Vector2(985.6, -919.6), 3.05), mesh)
	_lay("crypt", Transform3D(Basis(Vector3.UP, -PI / 2), FenCrypt.AT + Vector3(13.6, 0.96, 0.0)), mesh)
	_lay("henge", _ground(Vector2(1953.6, -1449.4), 0.4), mesh)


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
	if key == "crypt":
		return is_instance_valid(FenFoes.fen) and FenFoes.fen.is_hunting()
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
