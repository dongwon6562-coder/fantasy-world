class_name SettlerErrand
extends PersonErrand
## 넓은 땅에 사는 이름 있는 사람의 하루. 플레이어가 그 고장에 와 있는 동안에만 있고, 때와 날씨와 철에 맞는 자리를 돈다.
## 자리(day)마다: when 가는 때(Day.PARTS의 이름), at 서는 곳, look 보는 곳, stay 머무는 시간, do 하는 몸짓. 바깥은 세상의 (x, z), inn이면 길가 여관, room이면 그 방(VillageRoom)의 도면 (x, y)다.
## seat, sit, table, mug 앉는 자리, y 땅이 아닌 데 설 때의 높이(나루), way 거기까지 가는 길목, wet 비가 와도 한다, only 그럴 때만 가는 자리(Settlers.is_so), post 손님을 맞는 자리.
## home은 밤에 들어가는 문 앞이다.

const SETTLERS := ["adelheid", "lorenz", "anni", "gustav", "luise", "joachim", "viola", "dorothea", "vinzenz", "marco", "clemens", "heinrich", "katharina", "emil", "izrik", "pelka", "dorg", "bernhard", "mathilde", "ruben", "richard", "frida", "johanna", "wolfram", "odilia", "florian", "griselda", "valeska", "anselm", "brunhild", "alban", "tamina", "oswald", "hartwig", "benno", "gudrun", "walburga", "roswitha", "eckhart", "alrune", "ignaz", "velten", "bartolo", "hedwig", "runhild", "leopold", "erika", "nadira", "bruno", "agnes", "roderik", "petra", "barbara", "hauke", "jork", "wiebke", "gesa"]
## 한마을 사람들. 소문은 이 안에서 먼저 돈다
const LANDS := {"kornau": ["adelheid", "lorenz", "anni", "gustav", "luise", "joachim", "viola"], "inn": ["dorothea", "vinzenz", "marco", "clemens"], "river": ["heinrich"], "gate": ["katharina", "emil"], "camp": ["izrik", "pelka", "dorg"], "order": ["bernhard"], "lake": ["mathilde", "ruben"], "vine": ["richard", "frida"], "mine": ["johanna", "wolfram"], "alp": ["odilia", "florian"], "road": ["griselda", "valeska", "anselm"], "naru": ["oswald", "tamina", "brunhild"], "heath": ["alban"], "iron": ["hartwig", "gudrun"], "graves": ["benno"], "blackcamp": ["walburga"], "high": ["roswitha"], "logging": ["eckhart"], "witch": ["alrune"], "bell": ["ignaz"], "wool": ["velten"], "wing": ["bartolo"], "steam": ["hedwig"], "tomb": ["runhild"], "bridge": ["leopold", "nadira"], "lampbank": ["erika"], "rafters": ["bruno"], "lordcastle": ["agnes"], "joust": ["roderik"], "hawktower": ["petra"], "pumpkinfield": ["barbara"], "fenvillage": ["hauke", "jork", "wiebke"], "herbhut": ["gesa"]}
const LIVES := {"adelheid": "kornau", "lorenz": "kornau", "anni": "kornau", "gustav": "kornau", "luise": "kornau", "joachim": "windmill", "viola": "shepherd", "dorothea": "wayinn", "vinzenz": "wayinn", "marco": "wayinn", "clemens": "wayinn", "heinrich": "fisher", "katharina": "eastgate", "emil": "eastgate", "izrik": "envoycamp", "pelka": "envoycamp", "dorg": "envoycamp", "bernhard": "burntrick", "mathilde": "lakeside", "ruben": "lakeside", "richard": "vinehill", "frida": "vinehill", "johanna": "minetown", "wolfram": "minetown", "odilia": "cloudfarm", "florian": "cloudfarm", "brunhild": "lighthouse", "alban": "beeyard", "tamina": "naru", "oswald": "naru", "hartwig": "irontown", "gudrun": "irontown", "benno": "nameless", "walburga": "blackcamp", "roswitha": "hightown", "eckhart": "loggers", "alrune": "witchhut", "ignaz": "drowned", "velten": "wooltown", "bartolo": "wingcliff", "hedwig": "steamvale", "runhild": "gianttomb", "leopold": "housebridge", "erika": "lampbank", "nadira": "floatmarket", "bruno": "rafters", "agnes": "lordcastle", "roderik": "joust", "petra": "hawktower", "barbara": "pumpkinfield", "hauke": "fenvillage", "jork": "fenvillage", "wiebke": "fenvillage", "gesa": "herbhut"}
const COME := 92.0               ## 플레이어가 이만큼 다가오면 나와 있다
const GONE := 116.0
const FAR := 44.0                ## 이보다 멀면 보이지 않는 것으로 친다

var doing := "away"              ## away 나와 있지 않음, day 일과, home 집에 가는 중, hide 달아나는 중
var day := []
var home := []

var fighter: Fighter             ## 칼을 찬 사람(발레스카). 없으면 null
var work_tool: WorkTool          ## 손에 쥐는 연장. 없으면 비어 있다

var _index := 0
var _fidget := 4.0
var _here := false
var _perch := -INF                ## 집이 나무 위에 있으면 그 마루의 높이
var _frames := 0
var _model: Node3D


static func is_settler(who: String) -> bool:
	return who in SETTLERS


static func land_of(who: String) -> String:
	for land: String in LANDS:
		if who in LANDS[land]:
			return land
	return ""


func setup(body: PersonBody, talk: PersonTalk) -> void:
	super(body, talk)
	var me := Resident.spec(owner.who)
	day = me.day
	home = me.home.at
	_perch = me.home.get("y", -INF)
	_usual = me.get("speed", 1.0)
	_body.walk.speed = _usual
	_model = owner.get_node("Model")
	Regalia.dress(body, owner.who)
	CourtDress.hang(body, owner.who)
	if owner.who == "petra":
		FalconArm.hang(body)
	if owner.who == "valeska":
		fighter = Fighter.new()
		owner.add_child(fighter)
		fighter.setup(body, "sword")
		fighter.idle_hands = true
	_vanish()


func is_set() -> bool:
	return super() and _here


func can_come() -> bool:
	return false


func can_join() -> bool:
	return false


func is_at_post() -> bool:
	return doing == "day" and not _going and day[_index].get("post", false)


func start_day() -> void:
	_talk.stop_short()
	_scared = 0.0
	_vanish()
	_here = false
	_frames = 0


func take_shelter() -> void:
	if _scared <= 0.0 or not is_set() or doing == "away" or _room_of(owner.global_position) != "":
		return
	_head_home("hide")


func get_up() -> void:
	super()
	_visit(_index)


func _process(delta: float) -> void:
	if _body == null or Wilds.here == null:
		return
	var player: Node3D = get_tree().get_first_node_in_group("player")
	if player == null:
		return
	var goal: Vector3 = _spot_in(day[_index], day[_index].at) if not owner.visible else owner.global_position
	var away := Vector2(player.global_position.x - goal.x, player.global_position.z - goal.z).length()
	if _room_of(goal) != "" and _room_of(goal) != Indoors.now():
		away = INF
	if away > (GONE if _here else COME):
		if _here:
			_here = false
			_frames = 0
			if not _talk.harm.is_out():
				_vanish()
		var next := _fitting()       # 멀리 있는 동안에도 어디에 있을 때인지는 따라간다
		if next >= 0:
			_index = next
		return
	if not _here:
		_frames += 1
		if _frames < 8:              # 땅과 집이 놓인 다음에 선다
			return
		_frames = 0
		_here = true
		_stay = 0.0
		if _talk.harm.is_out():
			owner.visible = not Village.graves.has(owner.who)
			return
		var now := _fitting()        # 다가가면 벌써 하던 일을 하고 있다
		if now >= 0:
			_stand(now)
	super(delta)
	_model.visible = Indoors.now() == _room_of(owner.global_position)


# ---------------------------------------------------------------- 자리
func _room_of(at: Vector3) -> String:
	return Indoors.of(at)


func _spot(at: Array) -> Vector3:
	return _spot_in(day[_index], at)


func _spot_in(place: Dictionary, at: Array) -> Vector3:
	var room := Indoors.key(place)
	return Indoors.spot(room, at[0], at[1]) if room else Vector3(at[0], place.y, at[1]) if place.has("y") else Wilds.on(at[0], at[1])


func _fits(index: int) -> bool:
	var place: Dictionary = day[index]
	if Day.PARTS[Day.part][0] not in place.when or not _is_so(place.get("only", "")):
		return false
	if Envoys.is_so("moot") and place.get("only", "") != "moot" and _is_called():      # 우물가의 모임이 있는 낮에는 모두 거기 모인다
		return false
	return Indoors.key(place) != "" or place.get("wet", false) or not Weather.is_raining()


func _is_so(what: String) -> bool:
	return Envoys.is_so(what) if what == "moot" else Settlers.is_so(what)


func _is_called() -> bool:
	return day.any(func(place: Dictionary) -> bool: return place.get("only", "") == "moot")


## 지금 맞는 자리 가운데 하나. 없으면 -1
func _fitting() -> int:
	if _fits(_index):
		return _index
	return _following()


func _following() -> int:
	for i in range(1, day.size() + 1):
		var next := (_index + i) % day.size()
		if _fits(next):
			return next
	return -1


func _is_unwatched(point: Vector3) -> bool:
	if _room_of(point) != Indoors.now():
		return true
	var player: Node3D = get_tree().get_first_node_in_group("player")
	var away := player.global_position.distance_to(point)
	return away > FAR or Indoors.now() == "" and away > 9.0 and player.facing(point + Vector3.UP) < 0.3


# ---------------------------------------------------------------- 다니기
## 안에서는 가구를, 바깥에서는 집을 피해 간다. 안팎을 오갈 때는 문 앞까지만 걷는다
func _route(place: Dictionary, goal: Vector3) -> Array[Vector3]:
	var here: Vector3 = owner.global_position
	var room := Indoors.key(place)
	if room == "":
		var path: Array[Vector3] = []
		if day[_index].has("way") and here.distance_to(_spot_in(day[_index], day[_index].at)) < 2.0:      # 나루에서는 들어온 길을 되짚어 나온다
			for at: Array in day[_index].way:
				path.push_front(_spot_in(day[_index], at))
		var from := path[-1] if not path.is_empty() else here
		var gates: Array = place.get("way", []).map(func(at: Array) -> Vector3: return _spot_in(place, at))
		path.append_array(LandWays.path(from, gates[0] if not gates.is_empty() else goal))
		path.append_array(gates.slice(1))
		if not gates.is_empty():
			path.append(goal)
		return path
	var way: Array[Vector3] = []
	for point in LandWays.path_inside(room, Indoors.flat(room, here), Indoors.flat(room, goal)):
		way.append(Indoors.spot(room, point.x, point.y))
	return way


func _visit(index: int) -> void:
	var way := _route(day[index], _spot_in(day[index], day[index].at))
	_index = index
	doing = "day"
	_leave_seat()
	_body.walk.speed = _usual
	_go(way, _spot(day[index].look))


func _wait_for_floor(index: int) -> void:
	_set_present(false)
	await get_tree().create_timer(0.5).timeout
	if _index == index and doing == "day" and not _going:
		_stand(index)


## 그 자리에 벌써 와 있는 것으로 한다
func _stand(index: int) -> void:
	_index = index
	doing = "day"
	_going = false
	_leave_seat()
	_set_present(true)
	var at := _spot(day[index].at)
	_look_at = _spot(day[index].look)
	_body.walk.stop()
	_body.walk.speed = _usual
	_body.walk.stand_at(at + Vector3.UP * 0.4, atan2(_look_at.x - at.x, _look_at.z - at.z))
	if day[index].has("y") and owner.global_position.y < at.y - 0.6:      # 나루가 아직 서지 않아 물 밑을 디뎠다. 선 다음에 다시 올라선다
		_wait_for_floor(index)
	_sit_down(day[index], _spot, true)
	_stay = randf_range(day[index].stay[0], day[index].stay[1]) * randf_range(0.2, 1.0)


func _vanish() -> void:
	doing = "away"
	_leave_seat()
	_going = false
	_paused = false
	_body.walk.stop()
	_stay = randf_range(0.5, 3.0)
	_set_present(false)


func _set_present(on: bool) -> void:
	owner.visible = on
	owner.get_node("Solid/Shape").set_deferred("disabled", not on)


func _door() -> Vector3:
	return Vector3(home[0], _perch, home[1]) if _perch > -INF else Wilds.on(home[0], home[1])


## 집으로 들어간다. 여관 안에 있으면 바깥문으로 나간다
func _head_home(why: String) -> void:
	doing = why
	_leave_seat()
	var room := _room_of(owner.global_position)
	var goal: Vector3 = Indoors.spot(room, 0, 0.5) if room else _door()
	_go(_route({room = room}, goal), goal * 2.0 - owner.global_position)


# ---------------------------------------------------------------- 하루
func _reached() -> void:
	if doing != "day":
		_stay = 0.0
		return
	_sit_down(day[_index], _spot, false)
	_stay = randf_range(day[_index].stay[0], day[_index].stay[1])
	_fidget = randf_range(2.0, 6.0)


func _wait(delta: float) -> void:
	if doing != "day":
		return
	if not _fits(_index) and _stay > 6.0:            # 때가 바뀌면 하던 일을 곧 접는다
		_stay = randf_range(0.5, 6.0)
	_fidget -= delta
	if _fidget <= 0.0:
		var move: String = day[_index].do.pick_random()
		_fidget = randf_range(3.6, 5.2) if move in ResidentErrand.WORK else randf_range(8.0, 18.0)
		if not _body.is_moving() and not _talk.is_busy():
			_body.gesture(move)
			if work_tool != null:
				work_tool.swing(move)


func _next() -> void:
	match doing:
		"day":
			var next := _following()
			if next < 0:
				if _is_unwatched(owner.global_position):
					_vanish()
				else:
					_head_home("home")
			elif next == _index:
				_stay = randf_range(day[_index].stay[0], day[_index].stay[1])
			elif _is_unwatched(owner.global_position) and _is_unwatched(_spot_in(day[next], day[next].at)):
				_stand(next)
			elif Indoors.key(day[next]) == _room_of(owner.global_position):
				_visit(next)
			else:                    # 여관 문으로 걸어가 드나든다
				_head_home("home")
		"home", "hide":
			_vanish()                # 문 앞에 닿으면 들어간 것이다
		"away":
			_stay = 2.0
			var next := _fitting()
			if next < 0 or _scared > 0.0:
				return
			if _is_unwatched(_spot_in(day[next], day[next].at)):
				_stand(next)
				return
			var room := Indoors.key(day[next])
			var door := Indoors.spot(room, 0, 0.6) if room else _door()
			_index = next
			_set_present(true)
			_body.walk.stand_at(door + Vector3.UP * 0.3, 0.0)
			_visit(next)
