class_name ResidentErrand
extends PersonErrand
## 도구로 만든 주민의 하루. 글에 적힌 자리(day)를 차례로 돌고, 어두워지면 집으로 간다.
## 자리마다: at 서는 곳, look 보는 곳, stay 머무는 시간, do 하는 몸짓, post 늘 있는 자리, dry 비를 피할 수 있는 자리(없으면 post와 같다),
## when 그 자리에 가는 때(Day.PARTS의 이름), run 뛰어간다, with와 script 찾아가 나눌 이야기
## home과 inn은 저녁을 보내는 곳이다. 들어갈 수 있는 집이면 home.inside에 집 안의 자리가 적혀 있다

const HOME_NIGHT := 0.42         ## 이만큼 어두워지면 집으로 간다
const HURRY := 1.5
const GATE := Vector3(0, 0, 8.2)         ## 광장과 골목이 만나는 문
const BEDTIME := 0.55            ## 밤이 이만큼 지나면 불을 끄고 잔다
const WORK := ["hammer", "hoe", "wipe"]   ## 쉬지 않고 이어서 하는 몸짓
const CHAT_DISTANCE := 3.4
const DIM := 8.0                 ## 해가 진 뒤 이만큼 떨어지면 문가의 사람이 잘 보이지 않는다
const DOORSTEP := Vector3(0.75, 0, -4.55)        ## 여관 문밖. 여관 건물에서 본 자리
const HALLWAY: Array[Vector3] = [Vector3(-0.75, 0, -4.6), Vector3(-1.55, 0, -4.95)]     ## 문에서 난로 쪽으로 드는 길

var day := []
var home := {}
var inn := {}                    ## 저녁에 여관에서 서는 자리와 나눌 이야기. 비어 있으면 가지 않는다
var pace := 1.0                  ## 걷는 빠르기
var work_tool: WorkTool             ## 손에 쥐는 연장. 없으면 비어 있다
var doing := "day"               ## day 일과, home 집에 가는 중, away 집 안, talk 다른 주민과 이야기, inn 여관이나 집 안에서 보내는 저녁, enter와 exit 그 문을 드나드는 중

var lute: Lute                   ## 음유시인의 류트. 없으면 비어 있다
var mug: Mug                     ## 앉은 자리의 술잔. 없으면 비어 있다

var _index := 0
var _hall := "inn"                # 저녁을 보내는 곳: inn, 또는 집의 이름
var _fidget := 4.0
var _chatted := false
var _evening := -1               # 마지막으로 여관에 간 날
var _gossip := []                # 오늘 저녁에 아직 안 한 이야기
var _knocked := false            # 제 집 문 앞에 섰다
var _drenched := 0.0             # 비를 맞고 이만큼 지나면 피한다


func setup(body: PersonBody, talk: PersonTalk) -> void:
	super(body, talk)
	_body.walk.speed = pace
	if _is_bedtime():
		_body.walk.stand_at(_spot(home.at), 0.0)
		_leave()
	else:
		var look := _spot(day[0].look) - _spot(day[0].at)
		_body.walk.stand_at(_spot(day[0].at), atan2(look.x, look.z))
		_settle(0)
	Memory.keep(self, String(owner.who) + "_errand")


func remember() -> Dictionary:
	var at: Vector3 = owner.global_position
	return {doing = doing, x = at.x, z = at.z, yaw = _body.walk.heading(), index = _index, stay = _stay, going = _going, evening = _evening, hall = _hall, gossip = _gossip.size()}


## 하던 일을 있던 자리에서 이어 간다
func recall(kept: Dictionary) -> void:
	if not kept.has("index"):
		return
	_going = false
	_body.walk.stop()
	_index = clampi(int(kept.index), 0, day.size() - 1)
	_evening = int(kept.get("evening", -1))
	_hall = kept.get("hall", "inn")
	if kept.doing in ["inn", "enter"] and not _seat().is_empty():
		_sit_in()
		_gossip = _gossip.slice(_gossip.size() - mini(int(kept.get("gossip", 0)), _gossip.size()))
		return
	if kept.doing == "exit":
		_leave()
		return
	if kept.doing == "away":
		_body.walk.stand_at(_spot(home.at), 0.0)
		_leave()
		_stay = kept.stay
		return
	_set_present(true)
	_body.walk.stand_at(Vector3(kept.x, 0.4, kept.z), kept.yaw)
	if kept.doing == "home":
		_head_home()
	elif kept.going:
		_visit(_index)
	else:
		_settle(_index)
		_stay = kept.stay


func lie_down() -> void:
	if guest == null or not guest is Companion:
		_leave_seat()
	super()


func can_come() -> bool:
	return super() and doing not in ["talk", "enter", "exit", "late"]


func invite(one: Guest) -> void:
	_leave_seat()
	super(one)


func dismiss() -> void:
	if guest != null:
		_leave_seat()
	super()


## 밤이면 집으로, 낮이면 첫 자리로 간다
func go_back() -> void:
	if owner.visible and not _is_bedtime() and not Weather.is_raining():
		_visit(0)
	elif owner.visible:
		_head_home()
	else:
		_leave()


func get_up() -> void:
	super()
	if guest is Companion:
		return
	if Place.is_indoors(owner.global_position):
		_go_out()
		return
	_visit(0)


func is_at_post() -> bool:
	return doing == "day" and not _going and day[_index].get("post", false)


func take_shelter() -> void:
	if guest is Companion:           # 길동무는 혼자 숨지 않는다
		return
	if doing in ["inn", "enter"] or doing == "talk" and Place.is_indoors(owner.global_position):
		if _scared > 0.0 and _hall == "inn":            # 여관 안에서 무서운 일이 났다
			_go_out()
		return
	if doing == "exit":
		return
	if doing not in ["home", "away"]:
		_head_home()
	_body.walk.speed = maxf(HURRY * pace, 1.0)


## 늑대가 우는데 아직 밖에 있다. 누가 들여보내 주거나 늑대가 올 때까지 두리번거린다
func be_late(at: Vector3) -> void:
	doing = "late"
	_set_present(true)
	_body.walk.stand_at(at, 0.0)
	_look_at = at + Vector3(-1.0, 0, -2.0)
	_stay = 9999.0


func start_day() -> void:
	if guest is Companion:
		guest.new_day()
		return
	if _talk.is_busy():
		return
	dismiss()
	if _talk.partner != null:        # 밤에 나누던 이야기를 아침까지 끌지 않는다
		_talk.stop_short()
	_leave()
	_body.walk.stand_at(_spot(home.at), 0.0)
	_stay = randf_range(0.0, 6.0)


func _process(delta: float) -> void:
	super(delta)
	if _is_bedtime() and doing == "day" and _talk.partner == null and not _talk.is_busy():
		_head_home()
	elif doing == "day" and Weather.is_raining() and not _is_dry(_index):
		_drenched += delta
		if _drenched > 6.0 and _talk.partner == null and not _talk.is_busy():
			_drenched = 0.0
			_get_dry()


func _is_bedtime() -> bool:
	return Day.night > HOME_NIGHT and Day.part != 3


## 차양 밑의 제 가판은 비가 와도 괜찮다
func _is_dry(index: int) -> bool:
	return day[index].get("dry", day[index].get("post", false))


## 가판이 있으면 그리로, 없으면 집으로 뛴다
func _get_dry() -> void:
	for i in day.size():
		if _is_dry(i):
			_visit(i)
			_body.walk.speed = maxf(HURRY * pace, 1.0)
			return
	_head_home()
	_body.walk.speed = maxf(HURRY * pace, 1.0)


static func _spot(at: Array) -> Vector3:
	return Vector3(at[0], 0.0, at[1])


## 그 자리에 와 있는 것으로 한다
func _settle(index: int) -> void:
	_index = index
	doing = "day"
	_look_at = _spot(day[index].look)
	_reached()


func _visit(index: int) -> void:
	_index = index
	doing = "day"
	_chatted = false
	_body.walk.speed = pace * 1.9 if day[index].get("run", false) else pace
	_go(_way(_spot(day[index].at)), _spot(day[index].look))


func _way(to: Vector3) -> Array[Vector3]:
	return way_between(owner.global_position, to)


## 이다음에 갈 자리. 때가 맞지 않는 자리는 건너뛴다
func _following(index: int) -> int:
	for i in range(1, day.size() + 1):
		var next := (index + i) % day.size()
		if not day[next].has("when") or Day.PARTS[Day.part][0] in day[next].when:
			return next
	return 0


func _head_home() -> void:
	doing = "home"
	_knocked = false
	_go(_way(_spot(home.at)), _spot(home.look))


func _reached() -> void:
	if doing == "enter":
		doing = "inn"
		_hold_door(false)
	if doing == "inn":
		_take_seat(false)
		_stay = randf_range(8.0, 16.0)
		_fidget = randf_range(4.0, 12.0)
	elif doing == "day":
		_stay = randf_range(day[_index].stay[0], day[_index].stay[1])
		_fidget = randf_range(3.0, 9.0)
	else:
		_stay = 0.0


func _wait(delta: float) -> void:
	if doing not in ["day", "inn"]:
		return
	if doing == "day" and day[_index].has("with") and not _chatted:
		_chat(day[_index])
	_fidget -= delta
	if _fidget <= 0.0:
		_fidget = randf_range(9.0, 20.0)
		if not _body.is_moving() and not _talk.is_busy() and not (_seat() if doing == "inn" else day[_index]).get("tune", false):
			var move: String = (_seat() if doing == "inn" else day[_index]).do.pick_random()
			_body.gesture(move)
			if work_tool != null:
				work_tool.swing(move)
			if move in WORK:
				_fidget = randf_range(3.6, 6.0)


func _next() -> void:
	match doing:
		"day":
			if Weather.is_raining():
				if _is_dry(_index):
					_stay = 20.0
				else:
					_get_dry()
				return
			_visit(_following(_index))
		"inn":
			if not _is_evening():
				if _is_hall_seen() and _is_door_busy():
					_stay = randf_range(1.5, 4.0)
					return
				_go_out()
			else:
				_stay = randf_range(12.0, 26.0)
				if not _gossip.is_empty() and not get_tree().get_first_node_in_group("tavern").is_singing():
					_chat(_gossip[0])
		"exit":
			_hold_door(false)
			if _hall != "inn" and not _is_bedtime():
				_visit(0)
			elif _is_unseen(owner.global_position) or not _is_hall_seen():
				_leave()
			else:                    # 문밖에서도 보이면 집까지 걸어간다
				_head_home()
		"home":
			if _is_unseen(owner.global_position):
				_leave()
			elif home.has("inside") and _is_door_free():      # 보는 앞에서는 문을 열고 들어간다
				_hall = home.inside.house
				_walk_in()
			elif _is_lodger() and _is_door_free():
				_hall = "inn"
				_walk_in()
			elif not _is_lodger() and not home.has("inside") and _is_player_far():      # 들어갈 수 없는 집은 문소리를 내며 사라진다
				if _knocked:
					_shut_door()
					_leave()
				else:
					_knocked = true
					_stay = 1.6
		"away":
			var fine := Day.night < HOME_NIGHT or (Day.part == 3 and Day.night < 0.7)
			if Weather.is_raining() and not _is_dry(0):
				fine = false
			if _is_inn_time() and _evening != Day.count and _scared <= 0.0 and not get_tree().get_first_node_in_group("wolf").is_here():
				_hall = "inn"
				_come_in()
				return
			if home.has("inside") and _is_home_time():
				_hall = home.inside.house
				if _scared <= 0.0 or not _is_hall_seen():      # 겁에 질려 숨은 사람은 보는 앞에 나타나지 않는다
					_come_in()
				return
			if fine and _scared <= 0.0 and _is_unseen(_spot(home.at)) and not get_tree().get_first_node_in_group("wolf").is_here():
				_set_present(true)
				_visit(0)


## 찾아온 자리의 주인이 한가하면 이야기를 나눈다
func _chat(place: Dictionary) -> void:
	if Weather.is_raining() and doing == "day" and not _is_dry(_index):
		return
	var other: PersonTalk = get_tree().get_first_node_in_group(place.with)
	if other == null or other.is_busy() or other.partner != null or not other.owner.visible or other.harm.is_out():
		return
	var errand: PersonErrand = other.owner.get_node("Errand")
	var evening := doing == "inn"
	if errand.get("doing") not in ["inn", "bar", "table", "hearth"] if evening else not errand.is_at_post():
		return
	if other.owner.global_position.distance_to(owner.global_position) > (8.0 if evening else CHAT_DISTANCE) or not _talk._is_floor_free():
		return
	if evening:
		_gossip.pop_front()
	_chatted = true
	doing = "talk"
	_stay = 999.0
	var lines: Array = Ties.quarrel_script() if place.get("quarrel", false) else place.script
	var script := lines.map(func(line: Array) -> Array: return [_talk if line[0] == owner.who else other, line[1]]) as Array
	await _talk.converse(other, script)
	if doing == "talk":
		doing = "inn" if evening else "day"
		_stay = randf_range(12.0, 24.0) if evening else randf_range(2.0, 5.0)


# ---------------------------------------------------------------- 저녁의 여관
func is_at_inn() -> bool:
	return _hall == "inn" and (doing == "inn" or doing == "talk" and Place.is_indoors(owner.global_position))


func is_at_home() -> bool:
	return _hall != "inn" and doing == "inn"


## 저녁을 보내는 곳에서 제가 차지한 자리: at, look, way 문에서 가는 길, do, chats
func _seat() -> Dictionary:
	if guest != null:
		return guest.place
	return inn if _hall == "inn" else home.get("inside", {})


## 아직 자리에 앉아 있을 때인가
func _is_evening() -> bool:
	if _hall != "inn":
		return _is_home_time()
	return _is_inn_time() or _is_lodger() and (_is_bedtime() and _is_hall_seen() or Weather.is_raining() and not _is_dry(0))


## 여관에 묵는 손님. 저녁마다 여관으로 돌아온다
func _is_lodger() -> bool:
	return home.get("house", "") == "inn" and not inn.is_empty()


## 집에서 불을 켜고 있는 때. 비가 오는 낮에도 집 안에 있다
func _is_home_time() -> bool:
	if Day.part == 1 and Day.night > HOME_NIGHT or Day.part == 2 and Day.through() < BEDTIME or _scared > 0.0:
		return true
	return Day.part in [0, 4, 5] and Weather.is_raining() and not _is_dry(0)


## 어두워진 뒤부터 한밤이 되기 전까지
func _is_inn_time() -> bool:
	return not inn.is_empty() and (inn.get("when", 0) == 0 or Day.count % 2 == int(inn.when) % 2) and (Day.part == 1 and Day.night > HOME_NIGHT + 0.1 or Day.part == 2 and Day.through() < 0.6)


func _is_hall_seen() -> bool:
	return get_tree().get_first_node_in_group("inn").is_hall_seen() if _hall == "inn" else get_tree().get_first_node_in_group("lower").is_seen(_hall)


func _door() -> Door:
	return get_tree().get_first_node_in_group("inn").front_door if _hall == "inn" else get_tree().get_first_node_in_group("lower").doors[_hall]


func _is_door_free() -> bool:
	return _door().openness <= 0.0 and not _is_door_busy()


## 다른 사람이 문을 드나드는 중인가. 한 사람씩 지나간다
func _is_door_busy() -> bool:
	return get_tree().get_nodes_in_group("errands").any(func(errand: Node) -> bool: return errand != self and errand.get("doing") in ["enter", "exit"] and errand.get("_hall") == _hall)


## 안이 보이지 않으면 벌써 와 있는 것으로 하고, 보고 있으면 문을 열고 들어온다
func _come_in() -> void:
	if not _is_hall_seen():
		_sit_in()
		return
	if not _is_door_free():
		_stay = randf_range(3.0, 8.0)
		return
	_set_present(true)
	_body.walk.stand_at(_doorstep(), 0.0)
	_walk_in()


## 문을 열고 제자리로 간다
func _walk_in() -> void:
	_settle_evening()
	_body.walk.speed = pace * 0.9
	doing = "enter"
	_hold_door(true)
	_go(_inside(), _hall_spot(_seat().look))


func _settle_evening() -> void:
	if _hall == "inn":
		_evening = Day.count
	_gossip = _seat().get("chats", []).duplicate()


func _sit_in() -> void:
	_settle_evening()
	_going = false
	_set_present(true)
	var at := _hall_spot(_seat().at)
	_look_at = _hall_spot(_seat().look)
	_body.walk.stop()
	_body.walk.speed = pace
	_body.walk.stand_at(at, atan2(_look_at.x - at.x, _look_at.z - at.z))
	_take_seat(true)
	doing = "inn"
	_stay = randf_range(5.0, 20.0)


func is_seated() -> bool:
	return _body.walk.is_seated() and _body.walk.sitting > 0.99


## 의자가 있는 자리면 앉는다. seat는 엉덩이가 놓일 곳, sit은 앉는 판의 높이, mug는 잔이 놓일 곳, table은 손을 얹는 상의 높이
func _take_seat(at_once: bool) -> void:
	var place := _seat()
	_leave_seat()
	if not place.has("seat"):
		return
	var at := _hall_spot(place.seat)
	var way := _hall_spot(place.look) - at
	_body.walk.sit(at, atan2(way.x, way.z), place.sit, at_once, 9.0 if place.has("table") else -2.0)
	_body.rest_hands = _resting(place)
	if place.has("mug"):
		mug = Mug.new()
		owner.add_child(mug)
		mug.setup(_body, _hall_spot([place.mug[0], place.mug[1]]) + Vector3.UP * place.table)


## 상이 있으면 팔을 상에 얹고, 없으면 무릎에 둔다
func _resting(place: Dictionary) -> Dictionary:
	var hands := {}
	for side: String in ["left", "right"]:
		var out := 1.0 if side == "left" else -1.0
		if place.has("table"):
			hands[side] = {at = Vector3((0.15 if side == "left" else 0.19) * out, place.table + 0.035, place.get("reach", 0.40)), along = Vector3(-0.85 * out, 0.30, 0.35).normalized(), fist = 0.30, much = 1.0}
		else:
			hands[side] = {at = Vector3(0.105 * out, place.sit + 0.185, 0.27), along = Vector3(-0.90 * out, 0.25, 0.25).normalized(), fist = 0.25, much = 1.0}
	return hands


## 잔을 두고 일어선다
func _leave_seat() -> void:
	if mug != null:
		mug.let_go()
		mug.queue_free()
		mug = null
		_body.grasp.erase("right")
	_body.rest_hands = {}


## 문에서 제자리까지
func _inside() -> Array[Vector3]:
	var path: Array[Vector3] = []
	if _hall == "inn":
		for point: Vector3 in HALLWAY:
			path.append(Place.INN * point)
	for point: Array in _seat().get("way", []) + [_seat().at]:
		path.append(_hall_spot(point))
	return path


func _doorstep() -> Vector3:
	return Place.INN * DOORSTEP if _hall == "inn" else _spot(home.at)


## 자리에서 일어나 문밖으로 나선다
func _go_out() -> void:
	if not _is_hall_seen():
		_leave()
		return
	doing = "exit"
	_leave_seat()
	var path := _inside()
	path.reverse()
	path.append(_doorstep())
	_go(path.slice(1), Place.INN * (DOORSTEP + Vector3(4.0, 0, 0)) if _hall == "inn" else _doorstep() * 2.0 - _spot(home.look))
	_hold_door(true)


func _is_player_far() -> bool:
	return get_tree().get_first_node_in_group("player").global_position.distance_to(owner.global_position) > DIM


func _shut_door() -> void:
	_steps.global_position = owner.global_position + Vector3.UP
	_steps.stream = load("res://bakery/sounds/door_close.ogg")
	_steps.pitch_scale = randf_range(0.95, 1.05)
	_steps.play()


func _hold_door(on: bool) -> void:
	var door := _door()
	door.held = on
	if on:
		door.open()


## 여관의 자리는 여관 건물에서 본 자리로, 집의 자리는 세상의 자리로 적혀 있다
func _hall_spot(at: Array) -> Vector3:
	return Place.INN * Vector3(at[0], 0.0, at[1]) if _hall == "inn" and guest == null else _spot(at)


## 집에 들어가 있는 동안에는 보이지도 부딪히지도 않는다
func _leave() -> void:
	doing = "away"
	_leave_seat()
	_going = false
	_body.walk.stop()
	_stay = randf_range(4.0, 25.0)
	_set_present(false)


func _set_present(on: bool) -> void:
	owner.visible = on
	owner.get_node("Solid/Shape").set_deferred("disabled", not on)
