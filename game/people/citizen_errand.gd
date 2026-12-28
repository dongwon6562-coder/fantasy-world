class_name CitizenErrand
extends PersonErrand
## 큰 도시에 사는 이름 있는 사람의 하루. 때에 맞는 자리(city)를 차례로 돌고, 밤이 깊으면 쉬러 간다. 도시를 불러온 동안에만 있다.
## 자리마다: when 가는 때(Day.PARTS의 이름), house 들어가 있을 집(tv 주점, ap 약방, cd 초 가게. 비었으면 바깥), at 서는 곳, look 보는 곳, way 문에서 가는 길,
## seat, sit, table, mug 앉는 자리, stay 머무는 시간, do 하는 몸짓, post 손님을 맞는 자리, odd 하루 걸러 가는 자리.
## 자리는 그 집의 도면으로 적는다. 집 앞은 from에 집을 적고, world면 세상의 (x, z)다. rest는 쉬러 가는 때(밤의 어디쯤)와 곳

const CITIZENS := ["rosa", "ambros", "mila", "egon", "oskar"]
const HURRY := 1.5
const FAR := 40.0                ## 거리에서 이보다 멀면 보이지 않는 것으로 친다
const HIDING := Vector2(-24.9, -207.5)           ## 무서운 일이 났을 때 달아나는 뒷골목
## 저녁의 주점에서 나누는 이야기: [먼저 말하는 사람, 말, 대답하는 사람, 말]
const CHATS := [["rosa", "tell_oskar", "oskar", "feet_rosa"], ["ambros", "ask_rosa", "rosa", "tell_ambros"], ["oskar", "help_mila", "mila", "tell_oskar"], ["rosa", "tell_mila", "mila", "thank_rosa"], ["egon", "dice_oskar", "oskar", "dice_egon"], ["ambros", "tell_egon", "egon", "yes_ambros"]]
const EVENING := ["nightfall", "night"]

static var _chatted := {}        # 오늘 저녁에 나눈 이야기: 번호 -> 날
static var _next_chat := 0       # 주점에서 다음 이야기가 나올 때(밀리초)
static var _crossing := {}       # 집마다 지금 문을 지나는 사람

var doing := "away"              ## away 어딘가에서 쉬는 중, day 일과, talk 다른 사람과 이야기, rest 쉬러 가는 중, hide 달아나는 중
var slots := []
var rest := {}

var _index := -1
var _town: Node3D                # 자리를 잡은 도시. 도시를 다시 불러오면 다시 자리를 잡는다
var _frames := 0
var _fidget := 4.0
var _model: Node3D


static func is_citizen(who: String) -> bool:
	return who in CITIZENS


func setup(body: PersonBody, talk: PersonTalk) -> void:
	super(body, talk)
	_crossing.clear()                # 지난번에 불러온 도시의 것은 잊는다
	_chatted.clear()
	var me := Resident.spec(owner.who)
	slots = me.city
	rest = me.rest
	_body.walk.speed = me.get("speed", 1.0)
	_usual = _body.walk.speed
	_model = owner.get_node("Model")
	_vanish()


## 디딜 땅이 있어야 몸을 다룰 수 있다
func is_set() -> bool:
	return super() and City.is_built() and _town == City.here.town


func can_come() -> bool:
	return false


func can_join() -> bool:
	return false


func is_at_post() -> bool:
	return doing == "day" and not _going and slots[_index].get("post", false)


## 저녁을 보내러 주점에 와 있는가
func is_at_table() -> bool:
	return doing == "day" and not _going and _place().house == "tv" and _is_evening()


func start_day() -> void:
	if not is_set():
		return
	_talk.stop_short()
	_scared = 0.0
	_vanish()
	_index = -1                      # 눈을 떴을 때는 저마다 벌써 제자리에 있다
	_stay = 0.0


func take_shelter() -> void:
	if _scared <= 0.0 or not is_set() or doing == "away":     # 숲 너머 마을의 늑대 소리는 여기까지 오지 않는다
		return
	var goal := _ground(HIDING)
	var route := _route_to("", goal, [])
	doing = "hide"
	_leave_seat()
	_go(route, goal + Vector3(3.0, 0, 0))


func get_up() -> void:
	super()
	_visit(maxi(_index, 0))


func _process(delta: float) -> void:
	if _body == null:
		return
	if not City.is_built() or not City.here.town.visible:
		if _town != null:
			_town = null
			_crossing.clear()
			if not _talk.harm.is_out():
				_vanish()
		owner.visible = false
		return
	if _town != City.here.town:
		_frames += 1
		if _frames < 5:              # 땅이 놓인 다음에 선다
			return
		_frames = 0
		_town = City.here.town
		_stay = 0.0
		if _talk.harm.is_out():
			owner.visible = not Village.graves.has(owner.who)
			return
	super(delta)
	_mind_door()
	var house := CityRooms.of(owner.global_position)
	var rooms := City.here.rooms
	_model.visible = rooms.is_seen(house) if house else not rooms.is_shut_in()


# ---------------------------------------------------------------- 자리
func _place() -> Dictionary:
	return slots[maxi(_index, 0)]


## 자리에 적힌 두 수를 세상의 자리로
func _spot(at: Array) -> Vector3:
	return _spot_in(_place(), at)


func _spot_in(place: Dictionary, at: Array) -> Vector3:
	if place.get("world", false):
		return _ground(Vector2(at[0], at[1]))
	var house: String = place.house if place.house else place.from
	var point := CityRooms.at(house, at[0], at[1])
	return point if place.house else _ground(Vector2(point.x, point.z))


static func _ground(at: Vector2) -> Vector3:
	return Vector3(at.x, City.here.crowd.ways.ground(at), at.y)


static func _is_evening() -> bool:
	return Day.PARTS[Day.part][0] in EVENING


func _is_bedtime() -> bool:
	return Day.PARTS[Day.part][0] == "dawn" or Day.PARTS[Day.part][0] == "night" and Day.through() >= rest.from


func _fits(index: int) -> bool:
	var place: Dictionary = slots[index]
	if Day.PARTS[Day.part][0] not in place.when or place.has("odd") and Day.count % 2 != int(place.odd):
		return false
	return place.house != "" or not Weather.is_raining()


## 이다음에 갈 자리. 갈 데가 없으면 -1
func _following() -> int:
	if _is_bedtime():
		return -1
	for i in range(1, slots.size() + 1):
		var next := (_index + i + slots.size()) % slots.size()
		if _fits(next):
			return next
	return -1


## 플레이어의 눈에 띄지 않는 자리인가
func _is_unwatched(point: Vector3) -> bool:
	var rooms := City.here.rooms
	var house := CityRooms.of(point)
	if house:
		return not rooms.is_seen(house)
	if rooms.is_shut_in():
		return true
	var player: Node3D = get_tree().get_first_node_in_group("player")
	var away := player.global_position.distance_to(point)
	return away > FAR or away > 9.0 and player.facing(point + Vector3.UP) < 0.35


# ---------------------------------------------------------------- 다니기
func _visit(index: int) -> void:
	var goal := _spot_in(slots[index], slots[index].at)
	var route := _route_to(slots[index].house, goal, slots[index].get("way", []).map(func(at: Array) -> Vector3: return _spot_in(slots[index], at)))
	_index = index
	doing = "day"
	_leave_seat()
	_body.walk.speed = _usual
	_go(route, _spot(slots[index].look))


## 그 자리에 벌써 와 있는 것으로 한다
func _stand(index: int) -> void:
	_index = index
	doing = "day"
	_going = false
	_leave_seat()
	_set_present(true)
	var at := _spot(slots[index].at)
	_look_at = _spot(slots[index].look)
	_body.walk.stop()
	_body.walk.speed = _usual
	_body.walk.stand_at(at + Vector3.UP * 0.3, atan2(_look_at.x - at.x, _look_at.z - at.z))
	_sit_down(_place(), _spot, true)
	_stay = randf_range(_place().stay[0], _place().stay[1]) * randf_range(0.2, 1.0)


## 집 안에서는 적힌 길로, 거리에서는 다닐 수 있는 곳으로 간다. 집을 드나들 때는 문을 지난다
func _route_to(house: String, goal: Vector3, way: Array) -> Array[Vector3]:
	var path: Array[Vector3] = []
	var here: Vector3 = owner.global_position
	var now := CityRooms.of(here)
	var back := []
	if now:                          # 들어온 길을 가까운 데서부터 되짚는다
		if _index >= 0 and _place().house == now:
			back = _place().get("way", []).map(_spot)
		var near := 0
		for i in back.size():
			if back[i].distance_to(here) < back[near].distance_to(here):
				near = i
		back = back.slice(0, near + 1)
		back.reverse()
	if now and now == house:
		if back.is_empty() or way.is_empty() or back[0].distance_to(way[-1]) > 0.4:       # 같은 길목에 있으면 곧장 간다
			path.assign(back + way)
	else:
		if now:
			path.assign(back + [CityRooms.doorway(now, -1.0), CityRooms.doorway(now, 1.0)])
			here = path[-1]
		var stop := CityRooms.doorway(house, 1.0) if house else goal
		for point in City.here.crowd.ways.path(Vector2(here.x, here.z), Vector2(stop.x, stop.z)):
			path.append(_ground(point))
		if house:
			path.append(CityRooms.doorway(house, -1.0))
			path.append_array(way)
	path.append(goal)
	return path


## 문 앞을 지나는 동안에는 문을 열어 둔다
func _mind_door() -> void:
	for house: String in CityRooms.all:
		var home: Dictionary = CityRooms.all[house]
		var middle := CityRooms.at(house, -0.1, home.door[0] + home.door[1] / 2.0)
		var near := _going and not _paused and Vector2(owner.global_position.x - middle.x, owner.global_position.z - middle.z).length() < 1.5 and _crosses(house)
		var door: Door = City.here.rooms.doors[house]
		if not _crossing.has(house):
			_crossing[house] = {}
		if near and not _crossing[house].has(self):
			_crossing[house][self] = true
			door.held = true
			door.open()
		elif not near and _crossing[house].has(self):
			_crossing[house].erase(self)
			door.held = not _crossing[house].is_empty()


## 가는 길이 그 집의 문을 지나는가. 문 앞을 그냥 지나칠 때는 열지 않는다
func _crosses(house: String) -> bool:
	var inside := CityRooms.of(owner.global_position) == house
	return _body.walk.rest_of_path().any(func(point: Vector3) -> bool: return (CityRooms.of(point) == house) != inside)


func _vanish() -> void:
	doing = "away"
	_leave_seat()
	_going = false
	_paused = false
	for house: String in _crossing:
		_crossing[house].erase(self)
	_body.walk.stop()
	_stay = randf_range(1.0, 6.0)
	_set_present(false)


func _set_present(on: bool) -> void:
	owner.visible = on
	owner.get_node("Solid/Shape").set_deferred("disabled", not on)


# ---------------------------------------------------------------- 하루
func _reached() -> void:
	if doing != "day":
		_stay = 0.0
		return
	_sit_down(_place(), _spot, false)
	_stay = randf_range(_place().stay[0], _place().stay[1])
	_fidget = randf_range(3.0, 8.0)


func _wait(delta: float) -> void:
	if doing != "day":
		return
	if (_is_bedtime() or not _fits(_index)) and _stay > 6.0:       # 때가 바뀌면 하던 일을 곧 접는다
		_stay = randf_range(0.5, 6.0)
	if _place().house == "tv" and _is_evening():
		_gossip()
	_fidget -= delta
	if _fidget <= 0.0:
		_fidget = randf_range(8.0, 18.0)
		if not _body.is_moving() and not _talk.is_busy():
			var move: String = _place().do.pick_random()
			_body.gesture(move)
			if move == "wipe":
				_fidget = randf_range(3.6, 6.0)


func _next() -> void:
	match doing:
		"day":
			var next := _following()
			if next == _index:
				_stay = randf_range(_place().stay[0], _place().stay[1])
			elif next >= 0:
				_move_on(next)
			elif _is_unwatched(owner.global_position):
				_vanish()
			elif rest.house and _place().house == rest.house:       # 제 집에 손님이 있는 동안에는 쉬러 가지 않는다
				_stay = randf_range(6.0, 12.0)
			else:
				_retire()
		"rest", "hide":
			if _is_unwatched(owner.global_position):
				_vanish()
			else:
				_stay = 2.0
		"away":
			_stay = 3.0
			var next := _following()
			if next < 0 or _scared > 0.0:
				return
			if _is_unwatched(_spot_in(slots[next], slots[next].at)) or _index < 0:
				_stand(next)
				return
			var door := _rest_spot()
			if _is_unwatched(door):
				_set_present(true)
				_body.walk.stand_at(door + Vector3.UP * 0.3, 0.0)
				_visit(next)


## 떠나는 곳도 닿는 곳도 보이지 않으면 걷는 것을 셈하지 않는다
func _move_on(next: int) -> void:
	if _is_unwatched(owner.global_position) and _is_unwatched(_spot_in(slots[next], slots[next].at)):
		_stand(next)
	else:
		_visit(next)


## 쉬는 곳의 문 앞
func _rest_spot() -> Vector3:
	return _ground(Vector2(rest.at[0], rest.at[1])) if rest.has("at") else CityRooms.doorway(rest.house, 1.0)


func _retire() -> void:
	var goal := _rest_spot()
	var route := _route_to("", goal, [])
	doing = "rest"
	_leave_seat()
	_go(route, goal * 2.0 - owner.global_position)


# ---------------------------------------------------------------- 저녁의 주점
## 한 번에 한 쌍씩, 저녁마다 한 번 하는 이야기
func _gossip() -> void:
	if Time.get_ticks_msec() < _next_chat or _talk.partner != null or _talk.is_busy() or not City.here.rooms.is_seen("tv") or not _talk._is_floor_free():
		return
	for i in CHATS.size():
		var chat: Array = CHATS[i]
		if chat[0] != owner.who or _chatted.get(i, -1) == Day.count:
			continue
		var other: PersonTalk = get_tree().get_first_node_in_group(chat[2])
		if other == null or other.is_busy() or other.partner != null or other.harm.is_out() or not other.owner.get_node("Errand").is_at_table():
			continue
		_chatted[i] = Day.count
		_next_chat = Time.get_ticks_msec() + randi_range(14000, 32000)
		_tell(other, chat)
		return


func _tell(other: PersonTalk, chat: Array) -> void:
	doing = "talk"
	_stay = 999.0
	var whole := await _talk.converse(other, [[_talk, chat[1] + "_0"], [other, chat[3] + "_0"]])
	if not is_inside_tree():
		return
	if whole and randf() < 0.6:
		(other if randf() < 0.5 else _talk).murmur("tav_laugh_0")
	if doing == "talk":
		doing = "day"
		_stay = randf_range(8.0, 16.0)
