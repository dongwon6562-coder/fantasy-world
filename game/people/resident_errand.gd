class_name ResidentErrand
extends PersonErrand
## 도구로 만든 주민의 하루. 글에 적힌 자리(day)를 차례로 돌고, 어두워지면 집으로 간다.
## 자리마다: at 서는 곳, look 보는 곳, stay 머무는 시간, do 하는 몸짓, post 장사하는 자리, with와 script 찾아가 나눌 이야기

const HOME_NIGHT := 0.42         ## 이만큼 어두워지면 집으로 간다
const HURRY := 1.5
const CHAT_DISTANCE := 3.4

var day := []
var home := {}
var pace := 1.0                  ## 걷는 빠르기
var doing := "day"               ## day 일과, home 집에 가는 중, away 집 안, talk 다른 주민과 이야기

var _index := 0
var _fidget := 4.0
var _chatted := false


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
	return {doing = doing, x = at.x, z = at.z, yaw = _body.walk.heading(), index = _index, stay = _stay, going = _going}


## 하던 일을 있던 자리에서 이어 간다
func recall(kept: Dictionary) -> void:
	if not kept.has("index"):
		return
	_going = false
	_body.walk.stop()
	_index = clampi(int(kept.index), 0, day.size() - 1)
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
	_visit(0)


func is_at_post() -> bool:
	return doing == "day" and not _going and day[_index].get("post", false)


func take_shelter() -> void:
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
	_leave()
	_body.walk.stand_at(_spot(home.at), 0.0)
	_stay = randf_range(0.0, 6.0)


func _process(delta: float) -> void:
	super(delta)
	if _is_bedtime() and doing == "day" and _talk.partner == null and not _talk.is_busy():
		_head_home()


func _is_bedtime() -> bool:
	return Day.night > HOME_NIGHT and Day.part != 3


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
	if doing == "day":
		_stay = randf_range(day[_index].stay[0], day[_index].stay[1])
		_fidget = randf_range(3.0, 9.0)
	else:
		_stay = 0.0


func _wait(delta: float) -> void:
	if doing != "day":
		return
	if day[_index].has("with") and not _chatted:
		_chat(day[_index])
	_fidget -= delta
	if _fidget <= 0.0:
		_fidget = randf_range(9.0, 20.0)
		if not _body.is_moving() and not _talk.is_busy():
			_body.gesture(day[_index].do.pick_random())


func _next() -> void:
	match doing:
		"day":
			_visit((_index + 1) % day.size())
		"home":
			if _is_unseen(owner.global_position):
				_leave()
		"away":
			var fine := Day.night < HOME_NIGHT or (Day.part == 3 and Day.night < 0.7)
			if fine and _scared <= 0.0 and _is_unseen(_spot(home.at)) and not get_tree().get_first_node_in_group("wolf").is_here():
				_set_present(true)
				_visit(0)


## 찾아온 자리의 주인이 한가하면 이야기를 나눈다
func _chat(place: Dictionary) -> void:
	var other: PersonTalk = get_tree().get_first_node_in_group(place.with)
	if other == null or other.is_busy() or other.partner != null or not other.owner.visible or not other.owner.get_node("Errand").is_at_post():
		return
	if other.owner.global_position.distance_to(owner.global_position) > CHAT_DISTANCE or not _talk._is_floor_free():
		return
	_chatted = true
	doing = "talk"
	_stay = 999.0
	var script := place.script.map(func(line: Array) -> Array: return [_talk if line[0] == owner.who else other, line[1]]) as Array
	await _talk.converse(other, script)
	if doing == "talk":
		doing = "day"
		_stay = randf_range(2.0, 5.0)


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
