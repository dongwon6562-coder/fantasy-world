class_name RoadCamps
extends Node3D
## 나그네의 쉼터 넷. 떠돌이 장수 그리젤다, 검객 발레스카, 이야기꾼 안젤름이 나흘에 한 바퀴씩 돌고, 넷째 날에는 셋이 함께 모인다.
## 누가 있는 쉼터에는 해가 기울면 불이 켜진다. 불가에 있으면 상처가 천천히 낫는다. 그리젤다가 있는 낮에는 깔개를 펴 놓는다.
## 자리는 plan.json의 laid(camp_*), 모형은 art/roads/places.py, 하루는 art/roads/folk.py.

const CAMPS := ["camp_a", "camp_b", "camp_c", "camp_d"]
const NAMES := {"camp_a": "왕의 길 쉼터", "camp_b": "호숫가 길 쉼터", "camp_c": "광산 길 쉼터", "camp_d": "포도 언덕 쉼터"}
const ORDER := {"griselda": "abcd", "valeska": "bcad", "anselm": "cabd"}      ## 날마다 있는 곳. art/roads/folk.py의 ORDER와 같다
const NEAR := 95.0
const WARMS := 75.0              ## 불가에서 상처가 다 아무는 시간
const WARES := Vector3(3.5, 0, 2.95)

static var here: RoadCamps

signal changed

var wins := 0                    ## 발레스카를 이긴 수
var dueled := -1                 ## 마지막으로 겨룬 날
var tales := 0                   ## 안젤름에게 들은 이야기의 수
var told := -1                   ## 마지막으로 들은 날
var _bought := {}                # 오늘 산 것
var _fires := {}                 # 쉼터: [불, 빛]
var _wares := {}                 # 쉼터: 펼친 가게
var _look := 0.0
var _time := 0.0
var _rested := -1


func _init() -> void:
	here = self
	name = "Camps"


static func turn() -> int:
	return posmod(Day.count, 4)


static func camp_of(who: String) -> String:
	return "camp_" + ORDER[who][turn()]


static func place(camp: String) -> Transform3D:
	var one: Array = WildPlaces.LAID[camp][1][0]
	return Transform3D(Basis(Vector3.UP, one[2]), Wilds.on(one[1].x, one[1].y))


static func name_at(at: Vector3) -> String:
	for camp: String in CAMPS:
		if place(camp).origin.distance_squared_to(at) < 16.0 * 16.0:
			return NAMES[camp]
	return ""


## 오늘 이 쉼터에 있는 사람
static func guests(camp: String) -> Array:
	return ORDER.keys().filter(func(who: String) -> bool: return camp_of(who) == camp and Village.is_alive(who))


func is_lit(camp: String) -> bool:
	return Day.night > 0.3 and not guests(camp).is_empty()


func remember() -> Dictionary:
	return {wins = wins, dueled = dueled, tales = tales, told = told, bought = _bought.duplicate(), rested = _rested}


func recall(kept: Dictionary) -> void:
	wins = int(kept.get("wins", 0))
	dueled = int(kept.get("dueled", -1))
	tales = int(kept.get("tales", 0))
	told = int(kept.get("told", -1))
	_rested = int(kept.get("rested", -1))
	_bought = {}
	for key: String in kept.get("bought", {}):
		_bought[key] = int(kept.bought[key])


func has_bought(i: int) -> bool:
	return int(_bought.get(str(i), -1)) == Day.count


func note_bought(i: int) -> void:
	_bought[str(i)] = Day.count


func _ready() -> void:
	Memory.keep(self, "camps")
	for camp: String in CAMPS:
		var spot := Spot.new(place(camp) * Vector3(0, 0.3, 0.2), 2.8, func() -> String: return "불가에서 밤 보내기" if is_lit(camp) and _is_quiet() and _rested != Day.count else "")
		spot.used.connect(_sleep.bind(camp))
		add_child(spot)


func _player() -> Node3D:
	return get_tree().get_first_node_in_group("player")


func _is_quiet() -> bool:
	var player := _player()
	return player != null and not Village.locking and not player.riding.is_on() and not get_tree().get_nodes_in_group("beasts").any(func(beast: Node) -> bool: return beast.is_hunting())


func _sleep(_camp: String) -> void:
	_rested = Day.count
	Village.black_out("담요를 빌려 덮었다. 누군가 불에 나무를 하나 더 넣었다. 그 소리를 듣다가 잠이 들었다.", func() -> void:
		var guard := 0
		while Day.night > 0.25 and guard < 400:
			Day.pass_time(6.0)
			guard += 1
		_player().wounds.health = minf(_player().wounds.health + 0.7, 1.0))


func _process(delta: float) -> void:
	_time += delta
	var player := _player()
	if player == null:
		return
	for camp: String in _fires:
		var light: OmniLight3D = _fires[camp][1]
		light.light_energy = lerpf(2.8, 1.1, Day.light) * (1.0 + 0.16 * sin(_time * 9.0) * sin(_time * 5.3) + 0.08 * sin(_time * 23.0))
		if player.global_position.distance_to(_fires[camp][0].global_position) < 4.0:
			player.wounds.heal(delta / WARMS)
	_look -= delta
	if _look > 0.0:
		return
	_look = 0.5
	for camp: String in CAMPS:
		var at := place(camp)
		var near: bool = Vector2(at.origin.x - player.global_position.x, at.origin.z - player.global_position.z).length() < NEAR and Indoors.now() == ""
		if near and is_lit(camp):
			if not _fires.has(camp):
				_light_up(camp, at)
		elif _fires.has(camp):
			for part: Node in _fires[camp]:
				part.queue_free()
			_fires.erase(camp)
		if near and camp_of("griselda") == camp and Village.is_alive("griselda") and Day.night < 0.45:
			if not _wares.has(camp):
				_spread(camp, at)
		elif _wares.has(camp):
			_wares[camp].queue_free()
			_wares.erase(camp)


func _light_up(camp: String, at: Transform3D) -> void:
	var fire := HearthFire.new()
	fire.setup(Vector3(0, 0.12, 0), 0.74, 15.0)
	add_child(fire)
	fire.global_transform = at
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.48, 0.17)
	light.omni_range = 8.5
	light.omni_attenuation = 1.1
	light.distance_fade_enabled = true
	light.distance_fade_begin = 50.0
	add_child(light)
	light.global_position = at * Vector3(0, 0.8, 0)
	_fires[camp] = [fire, light]


func _spread(camp: String, at: Transform3D) -> void:
	var goods := RoadProps.make("wares", true)
	add_child(goods)
	goods.global_transform = at * Transform3D(Basis(), WARES)
	goods.global_position.y = Wilds.height(goods.global_position.x, goods.global_position.z)
	_wares[camp] = goods
