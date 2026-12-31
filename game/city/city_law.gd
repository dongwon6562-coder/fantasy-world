class_name CityLaw
extends Node
## 큰 도시의 법. 플레이어가 사람을 다치게 하면 둘레가 달아나고 경비병이 쫓아온다. 붙잡히면 벌금을 내고 성문 밖으로 쫓겨나며, 그날은 다시 들어갈 수 없다.
## 마을은 이 일을 모른다. 도시 사람들은 며칠 동안 기억한다.

const FINE := 12                 ## 벌금. 모자라면 가진 만큼 낸다
const MURDER := 30
const FORGET := {"hurt": 2, "kill": 6}   ## 사람들이 무서워하는 날의 수
const OUTSIDE := Vector3(-11.6, -1.0, -147.5)     ## 쫓겨나서 서는 자리
const BIND := 2.6

var worst := ""                  ## 도시가 기억하는 가장 큰 잘못: "", hurt, kill
var last := -99                  ## 그 일이 있었던 날
var barred := -1                 ## 이날은 도시에 들어갈 수 없다
var dead := 0
var wanted := false              ## 지금 쫓기고 있다

var _spot := Spot.new(Vector3.ZERO, 2.2, _label)
var _patient: Crowd.Walker
var _binding := false


func _ready() -> void:
	_spot.top_level = true
	_spot.used.connect(_bind_wound)
	add_child(_spot)
	Memory.keep(self, "city")


func remember() -> Dictionary:
	return {worst = worst, last = last, barred = barred, dead = dead, wanted = wanted}


func recall(kept: Dictionary) -> void:
	worst = kept.get("worst", "")
	last = int(kept.get("last", -99))
	barred = int(kept.get("barred", -1))
	dead = int(kept.get("dead", 0))
	wanted = kept.get("wanted", false)


## 칼이나 불이 도시 사람에게 닿았다. 맞은 자리를, 아무도 없으면 무한한 자리를 돌려준다
static func strike(from: Vector3, way: Vector3, reach: float, much: float) -> Vector3:
	var law := _here()
	return law._strike(from, way, reach, much) if law != null else Vector3.INF


## 지금 둘레의 사람을 맡은 법: 도시 안이면 도시, 아니면 길(RoadLaw)
static func _here() -> CityLaw:
	return City.here.law if City.is_built() else RoadLaw.here if RoadLaw.here != null and RoadLaw.here.is_near() else null


func _crowd() -> Crowd:
	return City.here.crowd


func _life() -> CityLife:
	return City.here.life


func _strike(from: Vector3, way: Vector3, reach: float, much: float) -> Vector3:
	var crowd := _crowd()
	var one := crowd.struck_at(from, way, reach)
	if one == null:
		return Vector3.INF
	Memory.keep_before()
	var at := Vector3(one.at.x, clampf(from.y - 0.2, one.high + 0.2, one.high + 1.4), one.at.y)
	var gone := crowd.strike(one, much, from)
	if gone == "":
		return at
	_life().cry(one, "pain")
	if gone == "dead":
		dead += 1
		_tell("숨이 멎었다. 이 사람에게도 돌아갈 집이 있었을 것이다.")
	elif gone == "down":
		_tell("쓰러졌다. 아직 숨이 붙어 있다.")
	charge(gone == "dead", from)
	return at


## 사람을 다치게 하거나 죽인 일로 쫓기게 되었다
func charge(killed: bool, from: Vector3) -> void:
	var crowd := _crowd()
	worst = "kill" if killed or worst == "kill" and is_feared() else "hurt"
	last = Day.count
	wanted = true
	crowd.hunting = true
	crowd.panic(from, 24.0, true)
	_life().alarm()


## 곁에 쓰러진 도시 사람을 치유 마법으로 일으키는 법. 없으면 빈 사전
static func patient() -> Dictionary:
	var law := _here()
	if law == null:
		return {}
	var one = law._patient
	if one == null or law._binding or one.bleed <= 0.0:
		return {}
	return {at = law._spot.global_position, do = func(_power: float) -> void:
		if _here() == law and one.fallen and one.bleed > 0.0:
			law._crowd().help_up(one), word = "상처가 아물었다. 어리둥절한 얼굴로 일어선다."}


## 도시 사람들이 플레이어를 무서워하는가
func is_feared() -> bool:
	return worst != "" and Day.count - last < int(FORGET[worst])


func is_barred() -> bool:
	return barred == Day.count


## 경비병에게 붙잡혔다
func seize() -> void:
	if Village.locking or not wanted:
		return
	wanted = false
	_crowd().calm()
	Village.settle_city()
	var player := get_tree().get_first_node_in_group("player")
	var fine := mini(MURDER if worst == "kill" else FINE, Purse.coins)
	barred = Day.count
	Village.black_out("벌금으로 동전 %s 닢을 내고 성문 밖으로 쫓겨났다. 오늘은 다시 들어갈 수 없다." % Purse.words(fine) if fine > 0 else "성문 밖으로 쫓겨났다. 오늘은 다시 들어갈 수 없다.", func() -> void:
		Purse.coins -= fine
		get_tree().call_group("blade", "sheathe")
		player.release(OUTSIDE, OUTSIDE + Vector3(0.6, 1.4, 12.0)))


## 들어올 수 없는 날에 성문을 지나려 했다
func turn_back() -> void:
	if Village.locking:
		return
	var player := get_tree().get_first_node_in_group("player")
	Village.black_out("경비병이 창대로 막아섰다. \"내일 다시 오시오.\"", func() -> void: player.release(OUTSIDE, OUTSIDE + Vector3(0.6, 1.4, 12.0)))


## 도시를 빠져나갔다. 놓친 사람은 그날 다시 들이지 않는다
func slip_away() -> void:
	if not wanted:
		return
	wanted = false
	barred = Day.count
	if City.is_built():
		_crowd().calm()
	_tell("경비병을 따돌렸다. 오늘은 성문에 얼씬하지 않는 게 좋겠다.")


func _process(_delta: float) -> void:
	_patient = null
	if not City.is_built():
		return
	var player: Node3D = get_tree().get_first_node_in_group("player")
	if player == null:
		return
	if wanted and not City.inside(player.global_position):
		slip_away()
	elif wanted:
		_crowd().hunting = true
	for one in _crowd().walkers:
		if one.fallen and one.at.distance_to(Vector2(player.global_position.x, player.global_position.z)) < 3.0:
			_patient = one
			_spot.global_position = Vector3(one.at.x, one.high + 0.25, one.at.y)


func _label() -> String:
	if _patient == null or _binding:
		return ""
	return "상처 묶어 주기" if _patient.bleed > 0.0 else ""


func _bind_wound() -> void:
	var one := _patient
	if one == null:
		return
	_binding = true
	_tell("옷자락을 찢어 상처를 묶는다.")
	var player := get_tree().get_first_node_in_group("player")
	player.kneel(_spot.global_position, BIND)
	await get_tree().create_timer(BIND).timeout
	_binding = false
	if _here() != self or not one.fallen or one.bleed <= 0.0:
		return
	_crowd().help_up(one)
	_tell("피가 멎었다. 비틀거리며 일어선다.")


func _tell(words: String) -> void:
	get_tree().call_group("notice", "tell", words)
