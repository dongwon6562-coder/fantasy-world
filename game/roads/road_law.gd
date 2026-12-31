class_name RoadLaw
extends CityLaw
## 길 위의 법. 나그네를 다치게 하면 둘레가 달아나고 곁에 있던 경비병이 쫓아온다. 붙잡히면 벌금을 내고 풀려난다. 소문은 Deeds가 퍼뜨린다.

static var here: RoadLaw


func _init() -> void:
	here = self
	name = "RoadLaw"


func _ready() -> void:
	_spot.top_level = true
	_spot.used.connect(_bind_wound)
	add_child(_spot)
	Memory.keep(self, "roads")


func remember() -> Dictionary:
	return super().merged({purse = RoadFolk.here.events.purse, waits = RoadFolk.here.events.wait})


func recall(kept: Dictionary) -> void:
	super(kept)
	wanted = false
	RoadFolk.here.clear()
	RoadFolk.here.hunting = false
	RoadFolk.here.events.purse = 0
	RoadFolk.here.events.wait = float(kept.get("waits", 90.0))


func _crowd() -> Crowd:
	return RoadFolk.here


func _life() -> CityLife:
	return RoadFolk.here.life


## 길에 사람이 있는가
func is_near() -> bool:
	return not RoadFolk.here.walkers.is_empty()


func charge(killed: bool, from: Vector3) -> void:
	worst = "kill" if killed or worst == "kill" and is_feared() else "hurt"
	last = Day.count
	Deeds.add("road_killed" if killed else "road_hurt")
	var folk := RoadFolk.here
	folk.events.broken()
	folk.hunting = folk.walkers.any(func(one: Crowd.Walker) -> bool: return Crowd.LOOKS[one.look] in Crowd.GUARD and not one.fallen)
	wanted = folk.hunting
	folk.panic(from, 24.0, true)
	folk.life.alarm()


func seize() -> void:
	if Village.locking or not wanted:
		return
	wanted = false
	RoadFolk.here.calm()
	var fine := mini(MURDER if worst == "kill" else FINE, Purse.coins)
	Village.black_out("경비병에게 붙잡혔다. 벌금으로 동전 %s 닢을 내고 풀려났다." % Purse.words(fine) if fine > 0 else "경비병에게 붙잡혔다. 낼 돈이 없어 한나절 길가의 돌을 날랐다.", func() -> void:
		Purse.coins -= fine
		if fine == 0:
			Day.pass_time(180.0)
		get_tree().call_group("blade", "sheathe")
		RoadFolk.here.clear())


func turn_back() -> void:
	pass


func slip_away() -> void:
	wanted = false
	RoadFolk.here.calm()


func _process(_delta: float) -> void:
	_patient = null
	var player: Node3D = get_tree().get_first_node_in_group("player")
	if player == null:
		return
	var at := Vector2(player.global_position.x, player.global_position.z)
	if wanted and not RoadFolk.here.walkers.any(func(one: Crowd.Walker) -> bool: return one.doing == "chase"):
		slip_away()
	for one in RoadFolk.here.walkers:
		if one.fallen and one.at.distance_to(at) < 3.0:
			_patient = one
			_spot.global_position = Vector3(one.at.x, one.high + 0.25, one.at.y)


func _label() -> String:
	return "" if RoadEvents.is_fighting() else RoadFolk.here.events.wound_label(_patient, super())


func _bind_wound() -> void:
	if not RoadFolk.here.events.is_trap(_patient):
		super()
