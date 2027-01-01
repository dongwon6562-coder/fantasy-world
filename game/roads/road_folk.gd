class_name RoadFolk
extends Crowd
## 길을 오가는 이름 없는 사람들. 혼자 걷는 나그네, 둘이나 셋이 함께 가는 사람들, 순찰하는 경비병, 말이 끄는 짐수레가 길을 따라 온다.
## 큰 도시의 인파(Crowd)와 같은 모형과 몸을 쓴다. 날마다 다섯 모습만 읽어 들이고, 플레이어가 넓은 땅을 떠나면 내려놓는다.
## 다리 도시(RiverStreets) 안에서는 길 대신 거리를 채운다: 오가는 사람, 둘러서서 이야기하는 사람, 장터의 장사꾼.
## 멀리(100m 밖)에서 나타나 걸어오고, 멀어지면 사라진다. 갑작스러운 일은 RoadEvents가 이 사람들을 데려다 벌인다.

const TOWNSFOLK: Array[String] = ["city13", "city26", "city19", "city22", "city14", "city29", "city20", "city23", "city28", "city11", "city24"]      ## 말이 있는 모습. 이웃한 넷이 같은 날 나온다
const COMMON := 4                ## 하루에 나오는 모습의 수. 여기에 경비병이 하나 더해진다
const BORN := [100.0, 122.0]     ## 이만큼 떨어진 길에서 나타난다
const GONE := 140.0
const FAR := 460.0               ## 한 번에 걷는 길이
const OUT := 25.0                ## 넓은 땅을 떠나고 이만큼 지나면 내려놓는다
const CART_SPEED := 1.25

const TOWN_MORE := 3             ## 도시에서 더 읽는 모습의 수
const TOWN := 36                 ## 낮에 거리를 오가는 사람

static var here: RoadFolk

var life := RoadLife.new()
var law := RoadLaw.new()
var events := RoadEvents.new()
var carts: Array[RoadCart] = []
var parties := 0                 ## 지금 길에 있는 무리의 수

var in_town := false
var _thin := false               # 밤이나 비에 장사꾼이 들어갔는가
var _filled := false             # 장터와 둘러선 사람들을 세웠는가
var _roads: RoadWays
var _streets: RiverStreets
var _loading: Ahead
var _wish: Array[int] = []       # 오늘의 모습
var _wish_day := -1
var _parts := {}                 # 모습: 그리는 노드들
var _next := 0.0
var _away := 0.0
var _ready_looks := false
var _centre := Vector2.INF


func _init() -> void:
	here = self
	name = "RoadFolk"


func _find_ways() -> CityWays:
	return null


func _ready() -> void:
	_roads = RoadWays.new()
	ways = _roads
	super()
	life.crowd = self
	life.law = law
	caught.connect(law.seize)
	add_child(law)
	add_child(life)
	add_child(events)


## 처음에는 아무 모습도 읽지 않는다
func _load_looks() -> void:
	for name_ in LOOKS:
		_books.append(null)
		_firsts.append([])
		_strides.append(1.24)
		_groups.append([])
		_shadows.append([])
		_buffers.append([])


func set_quality(_now: Dictionary) -> void:
	real = [6, 6, 5, 4, 3][clampi(Quality.level, 0, 4)]
	share = [1.0, 1.0, 0.9, 0.8, 0.7][clampi(Quality.level, 0, 4)]


func set_busy(_part: String, _rain: float) -> void:
	pass


func player_at() -> Vector2:
	return Vector2(_player.global_position.x, _player.global_position.z)


## 넓은 땅의 바깥에 있는가
func is_outdoors() -> bool:
	return _player != null and Indoors.now() == "" and Wilds.holds(_player.global_position) and (in_town or _player.global_position.x > 90.0 and not City.is_built()) and not Deep.holds(_player.global_position)


func line() -> RoadWays:
	return ways as RoadWays


# ---------------------------------------------------------------- 오늘의 모습
static func looks_of(day: int) -> Array[int]:
	var out: Array[int] = []
	for i in COMMON:
		out.append(LOOKS.find(TOWNSFOLK[posmod(day * COMMON + i, TOWNSFOLK.size())]))
	out.append(LOOKS.find(GUARD[posmod(day, 2)]))
	return out


## 다리 도시에 들어서거나 떠날 때 거리와 길을 바꾼다
func _mind_town() -> void:
	var at := player_at()
	var now := RiverStreets.holds(at, RiverStreets.LEFT if in_town else RiverStreets.NEAR) and _player.global_position.y > -30.0
	if now == in_town:
		return
	_put_all_away()
	in_town = now
	_wish_day = -1
	_next = 0.0
	if now and _streets == null:
		_streets = RiverStreets.new()
	ways = _streets if now else _roads


func _mind_looks(delta: float) -> void:
	if not is_outdoors():
		_away += delta
		if _away > OUT and _ready_looks:
			_put_all_away()
		return
	_away = 0.0
	if _wish_day != Day.count and walkers.is_empty():
		_put_all_away()
		_wish_day = Day.count
		_wish = looks_of(Day.count)
		if in_town:
			for i in TOWN_MORE:
				_wish.insert(COMMON, LOOKS.find(TOWNSFOLK[posmod(Day.count * COMMON + COMMON + i, TOWNSFOLK.size())]))
	if _ready_looks:
		return
	if _loading == null:
		var files := PackedStringArray()
		for look in _wish:
			files.append(FOLDER + LOOKS[look] + ".res")
		files.append("res://beasts/models/horse.glb")
		_loading = Ahead.new(files)
	elif _loading.is_ready():
		for look in _wish:                # 한 장에 하나씩 연다
			if _books[look] == null:
				var before := _nodes.size()
				_open_look(look)
				_parts[look] = _nodes.slice(before)
				_centre = Vector2.INF
				return
		_loading = null
		_ready_looks = true
		_making = 0
		_next = 0.5


func _put_all_away() -> void:
	clear()
	for body in _bodies:
		body.queue_free()
	_bodies.clear()
	_kept.clear()
	for look: int in _parts:
		for node: Node in _parts[look]:
			node.queue_free()
			_nodes.erase(node)
		_books[look] = null
		_groups[look] = []
		_shadows[look] = []
		_buffers[look] = []
	_parts.clear()
	_loading = null
	_ready_looks = false


func is_open_for_business() -> bool:
	return _ready_looks and _making >= LOOKS.size()


## 길을 비운다
func clear() -> void:
	life.part_now()
	events.stop()
	for one in walkers:
		if one.body != null:
			one.body.rest()
	walkers.clear()
	_filled = false
	_thin = false
	for cart in carts:
		cart.queue_free()
	carts.clear()
	parties = 0


# ---------------------------------------------------------------- 나타나고 사라지기
func _wanted_parties() -> int:
	var many := 3 if Day.night < 0.35 else 2 if Day.night < 0.6 else 1
	if Weather.rain > 0.3:
		many -= 1
	return maxi(many, 1)


func _process(delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
		return
	_mind_town()
	_mind_looks(delta)
	if not _ready_looks:
		return
	var here_ := player_at()
	if _centre.distance_to(here_) > 12.0:       # 그리는 네모를 플레이어에게 맞춘다
		_centre = here_
		for node in _nodes:
			node.custom_aabb = AABB(Vector3(here_.x - 112.0, _player.global_position.y - 45.0, here_.y - 112.0), Vector3(224, 90, 224))
	_next -= delta
	if in_town:
		if _next < 0.0:
			_next = 1.5
			_fill_town(here_)
	elif _next < 0.0:
		_next = randf_range(4.0, 11.0)
		_sweep(here_)
		if is_outdoors() and _making >= LOOKS.size() and parties < _wanted_parties() and not events.is_on():
			spawn(here_)
	for cart in carts:
		cart.drive(delta, here_, _player)
	if walkers.is_empty():               # 아무도 없는 동안에도 몸은 미리 만들어 둔다
		_turn += 1
		_make_bodies()
		for node in _nodes:
			node.multimesh.visible_instance_count = 0
		return
	super(delta)


# ---------------------------------------------------------------- 다리 도시
func _busy() -> float:
	return BUSY.get(Day.PARTS[Day.part][0], 1.0) * (0.45 if Weather.rain > 0.3 else 1.0)


## 거리를 채우거나 비운다. 눈앞에서 나타나거나 사라지지 않는다
func _fill_town(at: Vector2) -> void:
	for one in walkers.filter(func(who: Walker) -> bool: return who.hidden):
		forget(one)
	if _making < LOOKS.size():
		return
	var busy := _busy()
	if _filled and _thin and busy > 0.6 and not _sees(RiverStreets.SQUARE, at):
		for one in walkers.filter(func(who: Walker) -> bool: return who.doing in ["stand", "keep"]):
			forget(one)
		_open_market()
		for group: Array in RiverStreets.GROUPS:
			_gather(group)
		_thin = false
	if not _filled:
		_filled = true
		_open_market()
		for group: Array in RiverStreets.GROUPS:
			_gather(group)
	for one in walkers:
		if one.doing in ["stand", "keep"] and not one.fallen:
			var out := busy > (0.55 if one.stall >= 0 else 0.3)
			if not out and not _sees(one.at, at):
				one.hidden = true
				_thin = true
	var many := walkers.filter(func(who: Walker) -> bool: return who.doing not in ["stand", "keep"]).size()
	var wanted := maxi(roundi(TOWN * busy * share), 6)
	if many > wanted + 3:
		var spare := 4
		for one in walkers:
			if one.doing == "walk" and spare > 0 and not _sees(one.at, at):
				one.hidden = true
				spare -= 1
		return
	for i in mini(wanted - many, 8 if many > 4 else 60):
		for tries in 5:
			var street: String = "square" if _dice.randf() < 0.3 else _streets.lines.keys().pick_random()
			var line: PackedVector2Array = _streets.lines[street]
			var k := _dice.randi() % line.size()
			if line[k].distance_to(at) < 9.0 or _sees(line[k], at):
				continue
			var path := _streets.walk(street, k, [1, -1].pick_random(), _dice.randf_range(70.0, 260.0))
			if path.size() < 6:
				continue
			var guard := _dice.randf() < 0.10
			var one := _new(_wish[-1] if guard else _plain())
			one.lane = _dice.randf_range(-1.5, 1.5) if street != "square" else 0.3
			_tag += 1
			one.place = _tag
			start(one, path)
			break


func _plain() -> int:
	return _wish.slice(0, -1).pick_random()


func _sees(where: Vector2, at: Vector2) -> bool:
	return where.distance_to(at) < 95.0 and Seen.is_seen(Vector3(where.x, _streets.ground(where) + 1.0, where.y), 1.0, self)


## 둘러서서 이야기하는 사람들
func _gather(group: Array) -> void:
	var middle := Vector2(group[0], group[1])
	var turn := _dice.randf() * TAU
	for i: int in group[2]:
		var out := Vector2.from_angle(turn + TAU * i / group[2] + _dice.randf_range(-0.2, 0.2)) * (0.56 if group[2] == 2 else 0.72)
		_post(_plain(), middle + out, middle, LISTEN if i else TALK)


func _post(look: int, at: Vector2, face: Vector2, clip: int) -> Walker:
	var one := _new(look)
	_tag += 1
	one.place = _tag
	one.at = at
	one.high = ways.ground(at)
	one.doing = "stand"
	one.face = atan2(face.x - at.x, face.y - at.y)
	one.yaw = one.face
	one.wait = _dice.randf_range(6.0, 16.0)
	_play(one, clip)
	one.mix = 1.0
	return one


## 장터의 장사꾼과 손님
func _open_market() -> void:
	for i in _streets.plan.stalls.size():
		var stall: Dictionary = _streets.plan.stalls[i]
		var back := Vector2(0, stall.back)
		var keeper := _post(_plain(), stall.at + back * 1.0, stall.at - back * 3.0, STAND)
		keeper.doing = "keep"
		keeper.stall = i
		for side: float in [-0.75, 0.55]:
			if _dice.randf() < 0.7:
				_post(_plain(), stall.at - back * 1.75 + Vector2(side + _dice.randf_range(-0.2, 0.2), 0), stall.at, BROWSE)


## 멀어진 사람과 빈 수레를 치운다
func _sweep(at: Vector2) -> void:
	var gone: Array[Walker] = []
	for one in walkers:
		if one.at.distance_to(at) > GONE or one.hidden:
			gone.append(one)
	for one in gone:
		if one.doing == "event" and one.at.distance_to(at) < 200.0:
			continue
		forget(one)
	for cart in carts.duplicate():
		if cart.held == "" and (cart.is_done() or cart.at.distance_to(at) > GONE):
			carts.erase(cart)
			cart.queue_free()
	var seen := {}
	for one in walkers:
		if one.doing != "event":
			seen[one.place] = true
	parties = seen.size()


func forget(one: Walker) -> void:
	life.let_go(one)
	if one.body != null:
		one.body.rest()
	walkers.erase(one)


var _tag := 0


## 길 저쪽에서 한 무리가 온다. what을 주면 그 무리를, spot을 주면 그 자리에 세운다
func spawn(at: Vector2, what := "", spot := []) -> bool:
	var points: Array = [spot] if spot else line().ring(at, BORN[0], BORN[1])
	if points.is_empty():
		return false
	var pick: Array = points.pick_random()
	var from: PackedVector2Array = line().lines[pick[0]]
	var where := from[pick[1]]
	if not spot and (Seen.is_seen(Vector3(where.x, line().ground(where) + 1.0, where.y), 1.0, self) and at.distance_to(where) < 104.0 or walkers.any(func(other: Walker) -> bool: return other.at.distance_to(where) < 18.0)):
		return false
	var ahead := from[clampi(pick[1] + 6, 0, from.size() - 1)]
	var dir := 1 if ahead.distance_to(at) < where.distance_to(at) else -1
	if spot.size() > 2:
		dir = spot[2]
	if what == "":
		var luck := _dice.randf()
		what = "guards" if luck < 0.16 else "wain" if luck < 0.36 and pick[0] not in RoadWays.NARROW else "three" if luck < 0.46 else "pair" if luck < 0.66 else "one"
		if Day.night > 0.6 and what in ["wain", "three"]:
			what = "guards"
		if carts.size() > 0 and what == "wain":
			what = "one"
	var path := line().walk(pick[0], pick[1], dir, FAR, what == "wain")
	if path.size() < 12:
		return false
	_tag += 1
	parties += 1
	if what == "wain":
		var cart := RoadCart.new()
		add_child(cart)
		carts.append(cart)
		var carter := _new(_common(["city22", "city13"]))
		carter.place = _tag
		cart.setup(path, carter, self)
		return true
	var many: int = {"one": 1, "pair": 2, "three": 3, "guards": 2}[what]
	var pace := _dice.randf_range(1.05, 1.35) if what != "guards" else 1.15
	var before := -1
	for i in many:
		var look := _wish[-1] if what == "guards" else _common([], before)
		before = look
		var one := _new(look)
		one.place = _tag
		one.pace = pace
		one.lane = [0.55, -0.35, 0.1][i] + _dice.randf_range(-0.1, 0.1)
		start(one, path, i * 1 if what == "three" else 0)
		if what == "guards":
			one.mark = 0.0
	return true


## 오늘의 여느 모습 하나. 되도록 want에서 고르고 not_this는 피한다
func _common(want: Array, not_this := -1) -> int:
	var fit := _wish.slice(0, COMMON).filter(func(look: int) -> bool: return LOOKS[look] in want and look != not_this)
	if fit.is_empty():
		fit = _wish.slice(0, COMMON).filter(func(look: int) -> bool: return look != not_this)
	return fit.pick_random()


## 오늘의 모습 가운데 이 이름이 있는가
func has_look(who: String) -> bool:
	return LOOKS.find(who) in _wish


func _mark_for(look: int) -> float:
	return super(look) if LOOKS[look] not in GUARD else 0.0


## 길을 따라 걷기 시작한다. behind는 몇 점 뒤에서 가는가
func start(one: Walker, path: PackedVector2Array, behind := 0) -> void:
	one.path = PackedVector2Array()
	for k in range(0, path.size(), 1):
		var way := (path[mini(k + 1, path.size() - 1)] - path[maxi(k - 1, 0)]).normalized()
		one.path.append(path[k] + Vector2(-way.y, way.x) * one.lane)
	one.at = one.path[0] - (one.path[1] - one.path[0]) * behind * 0.8
	one.step = 1
	one.doing = "walk"
	one.next = "over"
	one.face = NAN
	one.high = ways.ground(one.at)
	var way := one.path[1] - one.path[0]
	one.yaw = atan2(way.x, way.y)
	one.speed = one.pace
	_play(one, WALK)
	one.mix = 1.0


## 길이 끝나거나 다른 데로 갈 때
func _begin(one: Walker) -> void:
	if in_town and one.next == "over":
		_choose(one)
		return
	if one.next == "over":
		if one.at.distance_to(player_at()) > LEVEL_TO[2]:
			one.hidden = true
			one.wait = 1e9
			return
		_choose(one)
	else:
		one.doing = "rest"
		one.speed = 0.0
		one.wait = 1e9
		_play(one, STAND)


## 다시 길을 찾아 플레이어에게서 멀어지는 쪽으로 걷는다
func _choose(one: Walker) -> void:
	one.face = NAN
	var near := line().nearest(one.at)
	if in_town:
		one.path = line().walk(near.road, near.i, [1, -1].pick_random(), _dice.randf_range(70.0, 260.0))
		one.step = 0
		one.doing = "walk"
		one.next = "over"
		_asks += 1
		return
	var points: PackedVector2Array = line().lines[near.road]
	var a := points[clampi(near.i + 6, 0, points.size() - 1)]
	var b := points[clampi(near.i - 6, 0, points.size() - 1)]
	var dir := 1 if a.distance_to(player_at()) > b.distance_to(player_at()) else -1
	var path := line().walk(near.road, near.i, dir, FAR)
	if path.size() < 3:
		path = line().walk(near.road, near.i, -dir, FAR)
	one.path = path
	one.step = 0
	one.doing = "walk"
	one.next = "over"
	_asks += 1


func _live(one: Walker, delta: float, at: Vector2) -> void:
	one.mix = minf(one.mix + delta / BLEND, 1.0)
	if one.hidden:
		return
	if one.fallen:
		one.speed = 0.0
		if one.doing != "event":
			one.bleed -= delta
		return
	if one.chat > 0.0:
		one.chat -= delta
		one.speed = move_toward(one.speed, 0.0, delta * 3.0)
		if one.speed < 0.1:
			if one.clip in [WALK, RUN]:
				_play(one, STAND)
			one.face = atan2(at.x - one.at.x, at.y - one.at.y)
			_turn_to_face(one, delta)
			if one.chat <= 0.0 and one.doing in ["walk", "flee"]:
				one.face = NAN
			elif one.chat <= 0.0 and one.stall >= 0:
				one.face = 0.0 if _streets.plan.stalls[one.stall].back < 0.0 else PI
		_go_on(one, delta)
		return
	match one.doing:
		"walk", "flee": _walk(one, delta, at)
		"chase": _chase(one, delta, at)
		"stand", "keep":
			one.wait -= delta
			if one.wait < 0.0:
				one.wait = _dice.randf_range(6.0, 16.0)
				_play(one, [STAND, TALK, LISTEN, BROWSE if one.stall >= 0 or one.clip == BROWSE else LISTEN][_dice.randi() % 4])
			_give_way(one, delta, at)
			_turn_to_face(one, delta)
		"led": pass                          # 짐수레가 데리고 간다
		_:
			_give_way(one, delta, at)
			_turn_to_face(one, delta)
	_go_on(one, delta)


## 다 달아났으면 다시 제 길을 간다
func _walk(one: Walker, delta: float, at: Vector2) -> void:
	if one.doing == "flee" and one.step >= one.path.size():
		_choose(one)
		return
	super(one, delta, at)
	if in_town and one.at.distance_squared_to(at) < CLOSE * CLOSE:      # 거리에서는 서로 비켜 지나간다
		for other in walkers:
			var gap := one.at - other.at
			if other != one and not other.hidden and gap.length_squared() < 0.6 and gap.length_squared() > 0.0001:
				one.at += gap.normalized() * (0.78 - gap.length()) * minf(delta * 4.0, 1.0)


## 길을 따라, 무서운 것에서 멀어지는 쪽으로 달린다
func _flee(one: Walker, from: Vector2) -> void:
	if LOOKS[one.look] in GUARD:
		return
	events.lost(one)
	for cart in carts:
		cart.lose(one)
	_choose(one)
	one.chat = 0.0
	one.doing = "flee"
	var near := line().nearest(one.at)
	var points: PackedVector2Array = line().lines[near.road]
	var a := points[clampi(near.i + 8, 0, points.size() - 1)]
	var b := points[clampi(near.i - 8, 0, points.size() - 1)]
	one.path = line().walk(near.road, near.i, 1 if a.distance_to(from) > b.distance_to(from) else -1, 70.0)


func panic(at: Vector3, reach: float, hunt: bool) -> void:
	super(at, minf(reach, 24.0), hunt)
	_fear = 0.0


func _send_back(one: Walker) -> void:
	_choose(one)


func _leave(_one: Walker) -> void:
	pass


func _carry_off(one: Walker) -> void:
	one.hidden = true


func _note_places() -> void:             # 넓은 땅에서는 칸을 쓰지 않는다
	pass


func _talk_in_rings(_delta: float) -> void:
	pass


## 그 자리에 세워 둔다. RoadEvents가 부른다
func stand(who: Array, at: Vector2, face: Vector2, clip := STAND) -> Walker:
	var one := _new(_common(who))
	_tag += 1
	one.place = _tag
	one.at = at
	one.high = ways.ground(at)
	one.doing = "event"
	one.clear = true
	one.face = atan2(face.x - at.x, face.y - at.y)
	one.yaw = one.face
	_play(one, clip)
	one.mix = 1.0
	return one


## 하던 일이 끝나 제 길을 간다
func release(one: Walker) -> void:
	one.clear = false
	if not one.fallen and one.doing == "event":
		one.pace = 1.2
		_choose(one)
