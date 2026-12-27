class_name NeighborErrand
extends PersonErrand
## 이웃 마르타의 하루. 해 질 녘에 골목을 내려와 빵을 사고, 담 너머를 보며 쉬고, 어두워지면 아치 너머 집으로 간다.

const HOME := Vector3(-4.0, 0, -39.0)
const START := Vector3(0.2, 0, -17.5)         ## 처음 만나는 사람이 볼 수 있는 자리
const CUSTOMER := Vector3(0.12, 0, -7.70)     ## 빵집 주인의 앞
const RESTS := [[Vector3(1.05, 0, -3.6), Vector3(4.0, 0, -5.0), 26.0], [Vector3(0.55, 0, 2.2), Vector3(-1.5, 0, 5.0), 20.0], [Vector3(0.75, 0, -13.2), Vector3(3.0, 0, -15.5), 24.0]]
const HOME_NIGHT := 0.42                      ## 이만큼 어두워지면 집으로 간다
const BASKET := Vector3(0.105, -0.135, 0.085)  ## 왼쪽 팔꿈치에서 본 바구니 속
const HURRY := 1.45                           ## 늑대 소리를 듣고 걷는 빠르기
const PATIENCE := 40.0                        ## 빵집 주인을 기다리는 시간

var doing := "arrive"
var _rests := 0                   # 이번 나들이에서 쉰 횟수
var _basket: Node3D
var _baker: BakerTalk
var _waited := 0.0


func setup(body: PersonBody, talk: PersonTalk) -> void:
	super(body, talk)
	_basket = _body.add_holder("left_elbow", BASKET)
	if Day.night > HOME_NIGHT:
		_body.walk.stand_at(HOME, 0.0)
		_leave()
	else:
		var player: Node3D = get_tree().get_first_node_in_group("player")
		var at := HOME if player != null and player.global_position.distance_to(START) < 9.0 else START
		_body.walk.stand_at(at, 0.0)
		_visit()
	Memory.keep(self, "neighbor_errand")


func remember() -> Dictionary:
	var at: Vector3 = owner.global_position
	return {doing = doing, x = at.x, z = at.z, yaw = _body.walk.heading(), rests = _rests, stay = _stay, going = _going, loaf = _basket.get_child_count() > 0}


## 하던 일을 있던 자리에서 이어 간다
func recall(kept: Dictionary) -> void:
	var doing_then: String = kept.get("doing", "")
	if doing_then in ["", "arrive"]:
		return
	_going = false
	_body.walk.stop()
	if doing_then == "away":
		_body.walk.stand_at(HOME, 0.0)
		_leave()
		_stay = kept.get("stay", 45.0)
		return
	_set_present(true)
	_body.walk.stand_at(Vector3(kept.x, _height_at(kept.z), kept.z), kept.get("yaw", 0.0))
	if kept.get("loaf", false):
		_fill_basket()
	_rests = clampi(int(kept.get("rests", 0)), 0, RESTS.size())
	if doing_then == "home":
		_head_home()
	elif doing_then == "rest" and _rests > 0 and not kept.get("going", true):
		doing = "rest"
		_stay = kept.get("stay", 0.0)
		_look_at = RESTS[_rests - 1][1]
	elif doing_then == "rest" or kept.get("loaf", false):
		_rests = maxi(_rests - 1, 0) if doing_then == "rest" else 0
		_rest()
	else:
		_visit()


## 아치 너머로 내려가는 길의 높이. 정확한 높이는 발이 땅에서 다시 찾는다
func _height_at(z: float) -> float:
	return lerpf(0.0, -2.0, clampf((-z - 14.0) / 25.0, 0.0, 1.0))


func _process(delta: float) -> void:
	super(delta)
	# 어두워지면 하던 일을 접는다
	if Day.night > HOME_NIGHT and Day.part != 3 and doing not in ["home", "away", "talk", "late", "event"] and _talk.partner == null and not _talk.is_busy():
		_head_home()
	elif Weather.is_raining() and doing in ["buy", "rest"] and _talk.partner == null and not _talk.is_busy():
		take_shelter()


func _visit() -> void:
	doing = "buy"
	_rests = 0
	_waited = 0.0
	_go(PersonRoute.along(owner.global_position, CUSTOMER), Vector3(-0.58, 0, -9.05))


func _head_home() -> void:
	doing = "home"
	_go(way_between(owner.global_position, HOME), HOME + Vector3(0, 0, -5))


## 늑대가 우는데 아직 밖에 있다. 누가 들여보내 주거나 늑대가 올 때까지 두리번거린다
func be_late(at: Vector3) -> void:
	doing = "late"
	_set_present(true)
	_body.walk.stand_at(at, PI)
	_look_at = at + Vector3(1.0, 0, 2.0)
	_stay = 9999.0


func can_come() -> bool:
	return super() and doing not in ["talk", "late"]


func go_back() -> void:
	_head_home()


func get_up() -> void:
	super()
	_visit()


## 서둘러 집으로 간다
func take_shelter() -> void:
	if doing not in ["home", "away"]:
		_head_home()
	_body.walk.speed = HURRY


func start_day() -> void:
	if doing == "talk" or _talk.is_busy():
		return
	dismiss()
	_leave()
	_body.walk.stand_at(HOME, 0.0)
	_stay = 0.0


func _reached() -> void:
	match doing:
		"rest": _stay = RESTS[_rests - 1][2] * randf_range(0.8, 1.3)
		_: _stay = 0.0


func _next() -> void:
	match doing:
		"buy": _buy()
		"rest":
			if _rests < RESTS.size():
				_rest()
			else:
				_head_home()
		"home":
			if _is_unseen(owner.global_position) or not _in_sight():
				_leave()
		"away":
			var fine := Day.night < HOME_NIGHT or (Day.part == 3 and Day.night < 0.7)
			if fine and not Weather.is_raining() and _scared <= 0.0 and _is_unseen(HOME) and not get_tree().get_first_node_in_group("wolf").is_here():
				_set_present(true)
				_visit()


func _in_sight() -> bool:
	return get_tree().get_first_node_in_group("player").global_position.distance_to(owner.global_position) < 26.0


func _rest() -> void:
	doing = "rest"
	var place: Array = RESTS[_rests]
	_rests += 1
	_go(PersonRoute.along(owner.global_position, place[0]), place[1])


## 집에 들어가 있는 동안에는 보이지도 부딪히지도 않는다
func _leave() -> void:
	doing = "away"
	_body.walk.speed = 1.0
	_going = false
	_body.walk.stop()
	_stay = randf_range(45.0, 80.0)
	for loaf in _basket.get_children():
		loaf.queue_free()
	_set_present(false)


func _set_present(on: bool) -> void:
	owner.visible = on
	owner.get_node("Solid/Shape").set_deferred("disabled", not on)


## 빵집 주인이 자리에 있고 한가하면 이야기를 나누고 빵을 산다
func _buy() -> void:
	if _baker == null:
		_baker = get_tree().get_first_node_in_group("baker")
	_waited += get_process_delta_time()
	var work: BakerErrand = _baker.owner.get_node("Errand")
	if not work.is_at_post() or _baker.is_busy() or _baker.partner != null:
		if _waited > PATIENCE:
			_rest()
		return
	doing = "talk"
	var script := (_talk as NeighborTalk).gossip(_baker)
	if await _talk.converse(_baker, [[_talk, "buy_0"], [_baker, "sell_0"]]):
		await _take_bread()
		if _talk.partner == null and not _talk.is_busy() and not _baker.is_busy() and await _talk.converse(_baker, script):
			(_talk as NeighborTalk).learn(script)
			await _talk.converse(_baker, [[_talk, "thanks_0"]])
	if doing == "talk":   # 늑대 울음에 놀라 집으로 가는 중이 아니면
		_rest.call_deferred()


func _take_bread() -> void:
	_body.gesture("take")
	await get_tree().create_timer(1.0).timeout
	get_tree().call_group("bread_stand", "take_loaf")
	await get_tree().create_timer(1.1).timeout
	_fill_basket()
	await get_tree().create_timer(1.2).timeout


func _fill_basket() -> void:
	var loaf := Bread.new()
	loaf.rotation = Vector3(0.2, randf() * TAU, 0.1)
	loaf.scale = Vector3.ONE * 0.92
	_basket.add_child(loaf)
	for node: VisualInstance3D in loaf.find_children("*", "MeshInstance3D", true, false):
		node.layers |= 2
