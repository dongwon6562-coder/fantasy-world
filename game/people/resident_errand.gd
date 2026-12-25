class_name ResidentErrand
extends PersonErrand
## 도구로 만든 주민의 하루. 글에 적힌 자리(day)를 차례로 돌고, 어두워지면 집으로 간다.
## 자리마다: at 서는 곳, look 보는 곳, stay 머무는 시간, do 하는 몸짓, post 장사하는 자리, with와 script 찾아가 나눌 이야기

const HOME_NIGHT := 0.42         ## 이만큼 어두워지면 집으로 간다
const HURRY := 1.5
const CHAT_DISTANCE := 3.4
const DOORSTEP := Vector3(0.75, 0, -4.55)        ## 여관 문밖. 여관 건물에서 본 자리
const HALLWAY: Array[Vector3] = [Vector3(-0.75, 0, -4.6), Vector3(-1.55, 0, -4.95)]     ## 문에서 난로 쪽으로 드는 길

var day := []
var home := {}
var inn := {}                    ## 저녁에 여관에서 서는 자리와 나눌 이야기. 비어 있으면 가지 않는다
var pace := 1.0                  ## 걷는 빠르기
var doing := "day"               ## day 일과, home 집에 가는 중, away 집 안, talk 다른 주민과 이야기, inn 저녁의 여관, enter와 exit 여관에 드나드는 중

var _index := 0
var _fidget := 4.0
var _chatted := false
var _evening := -1               # 마지막으로 여관에 간 날
var _gossip := []                # 오늘 저녁에 아직 안 한 이야기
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
	return {doing = doing, x = at.x, z = at.z, yaw = _body.walk.heading(), index = _index, stay = _stay, going = _going, evening = _evening, gossip = _gossip.size()}


## 하던 일을 있던 자리에서 이어 간다
func recall(kept: Dictionary) -> void:
	if not kept.has("index"):
		return
	_going = false
	_body.walk.stop()
	_index = clampi(int(kept.index), 0, day.size() - 1)
	_evening = int(kept.get("evening", -1))
	if kept.doing in ["inn", "enter"] and not inn.is_empty():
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


func get_up() -> void:
	super()
	if Place.is_indoors(owner.global_position):
		_go_out()
		return
	_visit(0)


func is_at_post() -> bool:
	return doing == "day" and not _going and day[_index].get("post", false)


func take_shelter() -> void:
	if doing in ["inn", "enter"] or doing == "talk" and Place.is_indoors(owner.global_position):
		if _scared > 0.0:            # 여관 안에서 무서운 일이 났다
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
	if _talk.is_busy():
		return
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
	return day[index].get("post", false)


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
	_body.walk.speed = pace
	_go(_way(_spot(day[index].at)), _spot(day[index].look))


func _way(to: Vector3) -> Array[Vector3]:
	return SquareRoute.along(owner.global_position, to)


func _head_home() -> void:
	doing = "home"
	_go(_way(_spot(home.at)), _spot(home.look))


func _reached() -> void:
	if doing == "enter":
		doing = "inn"
		_inn_door(false)
	if doing == "inn":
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
		if not _body.is_moving() and not _talk.is_busy():
			_body.gesture((inn if doing == "inn" else day[_index]).do.pick_random())


func _next() -> void:
	match doing:
		"day":
			if Weather.is_raining():
				if _is_dry(_index):
					_stay = 20.0
				else:
					_get_dry()
				return
			_visit((_index + 1) % day.size())
		"inn":
			if not _is_inn_time():
				if _is_hall_seen() and _is_door_busy():
					_stay = randf_range(1.5, 4.0)
					return
				_go_out()
			else:
				_stay = randf_range(12.0, 26.0)
				if not _gossip.is_empty():
					_chat(_gossip[0])
		"exit":
			if _is_unseen(owner.global_position) or not _is_hall_seen():
				_inn_door(false)
				_leave()
			else:                    # 문밖에서도 보이면 집까지 걸어간다
				_inn_door(false)
				_head_home()
		"home":
			if _is_unseen(owner.global_position):
				_leave()
		"away":
			var fine := Day.night < HOME_NIGHT or (Day.part == 3 and Day.night < 0.7)
			if Weather.is_raining() and not _is_dry(0):
				fine = false
			if _is_inn_time() and _evening != Day.count and _scared <= 0.0 and not get_tree().get_first_node_in_group("wolf").is_here():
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
	var script := place.script.map(func(line: Array) -> Array: return [_talk if line[0] == owner.who else other, line[1]]) as Array
	await _talk.converse(other, script)
	if doing == "talk":
		doing = "inn" if evening else "day"
		_stay = randf_range(12.0, 24.0) if evening else randf_range(2.0, 5.0)


# ---------------------------------------------------------------- 저녁의 여관
func is_at_inn() -> bool:
	return doing == "inn" or doing == "talk" and Place.is_indoors(owner.global_position)


## 어두워진 뒤부터 한밤이 되기 전까지
func _is_inn_time() -> bool:
	return not inn.is_empty() and (Day.part == 1 and Day.night > HOME_NIGHT + 0.1 or Day.part == 2 and Day.through() < 0.6)


func _is_hall_seen() -> bool:
	return get_tree().get_first_node_in_group("inn").is_hall_seen()


## 다른 사람이 문을 드나드는 중인가. 한 사람씩 지나간다
func _is_door_busy() -> bool:
	return get_tree().get_nodes_in_group("errands").any(func(errand: Node) -> bool: return errand != self and errand.get("doing") in ["enter", "exit"])


## 주점이 보이지 않으면 벌써 와 있는 것으로 하고, 보고 있으면 문을 열고 들어온다
func _come_in() -> void:
	if not _is_hall_seen():
		_sit_in()
		return
	var door: Door = get_tree().get_first_node_in_group("inn").front_door
	if door.openness > 0.0 or _is_door_busy():
		_stay = randf_range(3.0, 8.0)
		return
	_evening = Day.count
	_gossip = inn.get("chats", []).duplicate()
	_set_present(true)
	_body.walk.stand_at(Place.INN * DOORSTEP, 0.0)
	_body.walk.speed = pace * 0.9
	doing = "enter"
	_inn_door(true)
	_go(_inside([]), _inn_spot(inn.look))


func _sit_in() -> void:
	_evening = Day.count
	_gossip = inn.get("chats", []).duplicate()
	_going = false
	_set_present(true)
	var at := _inn_spot(inn.at)
	_look_at = _inn_spot(inn.look)
	_body.walk.stop()
	_body.walk.speed = pace
	_body.walk.stand_at(at, atan2(_look_at.x - at.x, _look_at.z - at.z))
	doing = "inn"
	_stay = randf_range(5.0, 20.0)


## 문에서 제자리까지
func _inside(before: Array[Vector3]) -> Array[Vector3]:
	var path := before.duplicate()
	for point: Vector3 in HALLWAY:
		path.append(Place.INN * point)
	for point: Array in inn.get("way", []) + [inn.at]:
		path.append(_inn_spot(point))
	return path


## 자리에서 일어나 문밖으로 나선다
func _go_out() -> void:
	if not _is_hall_seen():
		_leave()
		return
	doing = "exit"
	var path := _inside([])
	path.reverse()
	path.append(Place.INN * DOORSTEP)
	_go(path.slice(1), Place.INN * (DOORSTEP + Vector3(4.0, 0, 0)))
	_inn_door(true)


func _inn_door(on: bool) -> void:
	var door: Door = get_tree().get_first_node_in_group("inn").front_door
	door.held = on
	if on:
		door.open()


static func _inn_spot(at: Array) -> Vector3:
	return Place.INN * Vector3(at[0], 0.0, at[1])


## 집에 들어가 있는 동안에는 보이지도 부딪히지도 않는다
func _leave() -> void:
	doing = "away"
	_going = false
	_body.walk.stop()
	_stay = randf_range(4.0, 25.0)
	_set_present(false)


func _set_present(on: bool) -> void:
	owner.visible = on
	owner.get_node("Solid/Shape").set_deferred("disabled", not on)
