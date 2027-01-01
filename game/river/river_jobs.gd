class_name RiverJobs
extends Node3D
## 큰 강에서 맡는 일 둘. 에리카의 등불을 물가에서 띄우기, 나디라의 상자를 배에 싣고 강을 거슬러 브루노에게 가져다주기.
## 등불을 띄운 밤에는 물에 빠져 죽은 이들이 등불 강가로 올라오지 않는다.

const PAY := 16
const RAFT := 2
const LANDING := Vector2(-1786, -640)          ## 뗏목꾼의 나루에 배를 대는 곳
const BANK := Vector2(-1880, 196)
const BOAT := "market"

static var here: RiverJobs

var holding := false             ## 에리카가 준 등불을 들고 있다
var floated := -1                ## 마지막으로 등불을 띄운 날
var lamps := 0                   ## 지금까지 띄운 등불
var cargo := ""                  ## carry 상자가 배에 있다, done 전했다(나디라에게 알리기 전)
var carried := -1                ## 마지막으로 상자를 맡은 날
var trips := 0

var _spot: Spot
var _crates: Node3D
var _mine: Node3D                # 내가 띄운 등불
var _gone := 0.0
var _look := 0.0
var _player: Node3D


func _ready() -> void:
	here = self
	name = "RiverJobs"
	Memory.keep(self, "riverjobs")
	_spot = Spot.new(Vector3.ZERO, 3.4, func() -> String: return "등불을 물에 내려놓기" if holding and _spot.visible else "")
	_spot.visible = false
	_spot.used.connect(_let_go)
	add_child(_spot)


func remember() -> Dictionary:
	return {holding = holding, floated = floated, lamps = lamps, cargo = cargo, carried = carried, trips = trips}


func recall(kept: Dictionary) -> void:
	holding = kept.get("holding", false)
	floated = int(kept.get("floated", -1))
	lamps = int(kept.get("lamps", 0))
	cargo = kept.get("cargo", "")
	carried = int(kept.get("carried", -1))
	trips = int(kept.get("trips", 0))


## 오늘 밤 강가가 조용한가
static func is_calm() -> bool:
	return is_instance_valid(here) and here.floated == Day.count


static func can_float() -> bool:
	return Day.PARTS[Day.part][0] in ["dusk", "nightfall", "night"] and Weather.rain < 0.3


## 상자를 실은 배가 뗏목꾼의 나루에 닿았는가
func is_landed() -> bool:
	var boat: Rowboat = RiverLand.here.boats.get(BOAT) if is_instance_valid(RiverLand.here) else null
	return cargo == "carry" and boat != null and Vector2(boat.global_position.x, boat.global_position.z).distance_to(LANDING) < 42.0


func load_boat() -> void:
	cargo = "carry"
	carried = Day.count
	get_tree().call_group("notebook", "learn", "row")
	_tell("시장에 매어 둔 배에 상자를 실었다. 강을 거슬러 북쪽 뗏목꾼의 나루까지 저어 가자.")


func deliver() -> void:
	cargo = "done"
	trips += 1
	Purse.gain(PAY)


func take_lamp() -> void:
	holding = true
	get_tree().call_group("notebook", "learn", "lamp")
	_tell("종이 등불을 받았다. 물가로 가서 내려놓자.")


func _process(delta: float) -> void:
	if _mine != null:
		_sail(delta)
	_look -= delta
	if _look > 0.0:
		return
	_look = 0.25
	_player = get_tree().get_first_node_in_group("player")
	if _player == null or not is_instance_valid(RiverLand.here):
		return
	_load_crates()
	_spot.visible = false
	if holding and Indoors.now() == "":
		var eye := _player.global_position
		for r: float in [1.2, 2.2, 3.0]:          # 곁에서 가장 가까운 물
			for i in 12:
				var at := eye + Vector3(sin(i * TAU / 12.0), 0, cos(i * TAU / 12.0)) * r
				var level := Wilds.water_at(at)
				if level > -INF and level > Wilds.height(at.x, at.z) + 0.12 and absf(level - eye.y) < 1.9:
					_spot.global_position = Vector3(at.x, level + 0.2, at.z)
					_spot.visible = true
					return


func _let_go() -> void:
	if not holding:
		return
	holding = false
	floated = Day.count
	lamps += 1
	if _mine != null:
		_mine.queue_free()
	_mine = Node3D.new()
	Rowboat._fill(_mine, "floatlamp", 400.0)
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.60, 0.24)
	glow.omni_range = 5.5
	glow.light_energy = 1.6
	glow.position.y = 0.4
	_mine.add_child(glow)
	add_child(_mine)
	_mine.global_position = _spot.global_position - Vector3(0, 0.2, 0)
	_gone = 0.0
	_player.wounds.health = minf(_player.wounds.health + 0.1, 1.0)
	get_tree().call_group("player_sound", "splash")
	_tell("등불이 한 바퀴 돌더니 물살을 찾아 천천히 내려갔다. 오늘 밤은 강가가 조용할 것 같다.")


## 물살을 따라 내려가다 멀리서 꺼진다
func _sail(delta: float) -> void:
	_gone += delta
	var at := _mine.global_position
	var flow := Country.flow_at(at)
	var level := Wilds.water_at(at)
	if _gone > 240.0 or level == -INF:
		_mine.queue_free()
		_mine = null
		return
	var next := at + Vector3(flow.x, 0, flow.y) * delta * minf(_gone * 0.12, 0.75)
	if Wilds.water_at(next) == -INF or Wilds.water_at(next) < Wilds.height(next.x, next.z) + 0.05:
		next = at + Vector3(BANK.x - 30.0 - at.x, 0, 6.0).normalized() * delta * 0.25          # 물가에 걸리면 강 쪽으로
	next.y = level + 0.02 * sin(_gone * 1.4)
	_mine.global_position = next
	_mine.rotation.y += delta * 0.12


## 배에 실은 상자를 보여 준다
func _load_crates() -> void:
	var boat: Rowboat = RiverLand.here.boats.get(BOAT)
	if cargo != "carry" or boat == null:
		if is_instance_valid(_crates):
			_crates.queue_free()
		_crates = null
		return
	if is_instance_valid(_crates) and _crates.get_parent() == boat._hull:
		return
	_crates = Node3D.new()
	Rowboat._fill(_crates, "crates", 120.0)
	_crates.scale = Vector3.ONE * 0.36
	_crates.position = Vector3(0, 0.16, 1.15)
	boat._hull.add_child(_crates)


func _tell(words: String) -> void:
	get_tree().call_group("notice", "tell", words)
