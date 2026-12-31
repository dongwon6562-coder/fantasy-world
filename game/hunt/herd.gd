class_name Herd
extends Node3D
## 숲에 사는 야생 사슴 두 무리. 날마다 자는 곳에서 풀 뜯는 곳으로 옮겨 가며 발자국을 남긴다.
## 소리를 듣고, 움직이는 것을 보고, 바람에 실린 냄새를 맡는다. 놀라면 무리가 함께 멀리 달아나고, 다친 사슴은 피를 흘리며 뒤처진다.
## 풀밭에서 먹이를 받아먹는 세 마리(Animals)와는 다른 사슴이다.

const SHOW := 54.0               ## 이 안에 있으면 몸을 꺼낸다
const HIDE := 64.0
const SPOTS: Array[Vector3] = [Vector3(-37, 0, -118), Vector3(-31, 0, -92), Vector3(-28, 0, -69), Vector3(-42, 0, -81), Vector3(21, 0, -77), Vector3(6, 0, -91), Vector3(-4, 0, -103)]
const BANDS := [["stag", "doe", "doe"], ["doe", "doe", "doe"]]
const RETURNS := 4               ## 잡힌 자리에 새 사슴이 들어오기까지의 날수
const CELL := 1.5                ## 길을 찾는 칸의 크기
const WARY := 0.42               ## 이만큼 수상하면 고개를 들고 살핀다
const DRIFT := Vector2(130.0, 260.0)      ## 놀라지 않아도 이만큼 지나면 자리를 옮긴다
const MEAT := {"doe": 3, "stag": 4, "nanny": 2, "ibex": 3}

static var here: Herd

var spots := SPOTS               ## 풀을 뜯고 자는 자리들
var memory := "herd"            ## 저장에 적는 이름
var named := "사슴"              ## 무엇의 무리인가
var kinds := BANDS               ## 무리마다의 짐승
var tracks := Tracks.new()
var deer: Array[Deer] = []
var bands: Array[Dictionary] = []      ## 무리마다: {spot, worry 수상한 정도, still 다음에 옮길 때까지, going}
var killed := {}                 ## 사슴: 잡힌 날
var taken := 0                   ## 지금까지 잡은 수
var breeze := Vector3.FORWARD    ## 오늘 숲에 부는 바람이 가는 쪽

var _grid := AStarGrid2D.new()
var _day := -1
var _look := 0.0
var _player: Node3D
var _last: Deer                  # 방금 맞은 사슴
var _ready_models := {}
var _voice := AudioStreamPlayer3D.new()
var _hooves := AudioStreamPlayer3D.new()
var _warned := false


func _ready() -> void:
	here = self
	add_to_group("herd")
	add_to_group("quarry")
	add_child(tracks)
	_voice.unit_size = 6.0
	_voice.max_distance = 60.0
	_voice.bus = "Outside"
	add_child(_voice)
	_hooves.unit_size = 4.0
	_hooves.max_distance = 45.0
	_hooves.max_polyphony = 6
	_hooves.bus = "Outside"
	var beats := AudioStreamRandomizer.new()
	beats.random_pitch = 1.15
	for i in range(1, 5):
		beats.add_stream(-1, load("res://beasts/sounds/hoof_earth_%d.ogg" % i))
	_hooves.stream = beats
	add_child(_hooves)
	_lay_grid()
	Memory.keep(self, memory)


func remember() -> Dictionary:
	return {killed = killed.duplicate(), taken = taken}


func recall(kept: Dictionary) -> void:
	killed = {}
	for id: String in kept.get("killed", {}):
		killed[id] = int(kept.killed[id])
	taken = int(kept.get("taken", 0))
	_day = -1


# ---------------------------------------------------------------- 길 찾기

## 나무와 바위, 사람과 고블린이 있는 곳을 피해 다닐 칸을 만든다
func _lay_grid() -> void:
	var forest: Forest = get_parent()
	_grid.region = Rect2i(floori(-45.0 / CELL), floori(-129.0 / CELL), ceili(74.0 / CELL), ceili(66.0 / CELL))
	_grid.cell_size = Vector2(CELL, CELL)
	_grid.offset = Vector2(CELL, CELL) * 0.5
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()
	for kind: Array in [["fir_a", 0.30, 0.45], ["fir_b", 0.30, 0.45], ["boulder", 1.1, 0.5], ["stump", 0.5, 0.4], ["log", 1.0, 0.4]]:
		for row: Array in forest.rows(forest.plan.plants[kind[0]]):
			_shut(row[0].origin, kind[1] * row[0].basis.get_scale().x + kind[2])
	for place: Array in [[Vector3(-14, 0, -125), 15.0], [Vector3(3.5, 0, -119.8), 9.0], [Vector3(16, 0, -61), 10.0], [Vector3(24, 0, -117), 14.0]]:
		_shut(place[0], place[1])


func _shut(at: Vector3, wide: float) -> void:
	var low := _cell(at - Vector3(wide, 0, wide))
	var high := _cell(at + Vector3(wide, 0, wide))
	for x in range(low.x, high.x + 1):
		for y in range(low.y, high.y + 1):
			var cell := Vector2i(x, y)
			if _grid.is_in_boundsv(cell) and _grid.get_point_position(cell).distance_to(Vector2(at.x, at.z)) < wide + 0.3:
				_grid.set_point_solid(cell)


func _cell(at: Vector3) -> Vector2i:
	return Vector2i(floori(at.x / CELL), floori(at.z / CELL))


## 막히지 않은 가장 가까운 칸
func _open(at: Vector3) -> Vector2i:
	var middle := _cell(at).clamp(_grid.region.position, _grid.region.end - Vector2i.ONE)
	for ring in 6:
		for x in range(-ring, ring + 1):
			for y in range(-ring, ring + 1):
				var cell := middle + Vector2i(x, y)
				if maxi(absi(x), absi(y)) == ring and _grid.is_in_boundsv(cell) and not _grid.is_point_solid(cell):
					return cell
	return middle


func way(from: Vector3, to: Vector3) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var points := _grid.get_point_path(_open(from), _open(to), true)
	var i := 0
	while i < points.size() - 1:     # 칸칸이 꺾지 않고 멀리 보이는 데까지 곧장 간다
		var far := i + 1
		while far + 1 < points.size() and far - i < 9 and _is_bare(points[i], points[far + 1]):
			far += 1
		out.append(Vector3(points[far].x, from.y, points[far].y))
		i = far
	return out


func _is_bare(from: Vector2, to: Vector2) -> bool:
	var long := from.distance_to(to)
	for i in range(1, ceili(long / 0.5)):
		var at := from.lerp(to, i * 0.5 / long)
		if _grid.is_point_solid(_cell(Vector3(at.x, 0, at.y))):
			return false
	return true


func _drop(at: Vector3) -> Vector3:
	var query := PhysicsRayQueryParameters3D.create(Vector3(at.x, 8.0, at.z), Vector3(at.x, -14.0, at.z), 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return Vector3(at.x, hit.position.y if hit else -5.0, at.z)


# ---------------------------------------------------------------- 하루의 시작

## 오늘의 무리를 풀어놓고, 간밤에 걸어온 길에 발자국을 남긴다
func _settle() -> void:
	_day = Day.count
	for one in deer:
		one.hide()
	deer.clear()
	bands.clear()
	tracks.clear()
	var dice := RandomNumberGenerator.new()
	dice.seed = hash("%s %d" % [memory, Day.count])
	breeze = Vector3.FORWARD.rotated(Vector3.UP, dice.randf() * TAU)
	var order := range(spots.size())
	for i in range(order.size() - 1, 0, -1):
		var j := dice.randi_range(0, i)
		var kept: int = order[i]
		order[i] = order[j]
		order[j] = kept
	for band in kinds.size():
		var spot: int = order[band]
		var slept: int = order[band + 2]
		if spots[spot].distance_to(spots[slept]) < 24.0:
			slept = order[band + 4]
		bands.append({spot = spot, worry = 0.0, still = dice.randf_range(DRIFT.x, DRIFT.y), going = false})
		for i in kinds[band].size():
			var id := "%d_%d" % [band, i]
			if killed.has(id) and Day.count - killed[id] < RETURNS:
				continue
			var one := Deer.new()
			one.id = id
			one.kind = kinds[band][i]
			one.herd = self
			one.band = band
			deer.append(one)
			_walked(one, spots[slept], _place_in(spot, i), 420.0 + 40.0 * band)


## 자는 곳에서 여기까지 이미 걸어왔다
func _walked(one: Deer, from: Vector3, to: Vector3, ago: float) -> void:
	one.at = from
	var road := way(from, to)
	var long := 0.0
	for i in road.size():
		long += road[i].distance_to(from if i == 0 else road[i - 1])
	var gone := 0.0
	for point in road:
		while true:
			var gap := Vector3(point.x - one.at.x, 0, point.z - one.at.z)
			var step := minf(gap.length(), 0.26)
			if step < 0.02:
				break
			one.yaw = atan2(gap.x, gap.z)
			one.at += gap.normalized() * step
			one.at.y = 0.0
			gone += step
			_step_down(one, step, lerpf(ago, 45.0, clampf(gone / maxf(long, 1.0), 0.0, 1.0)))
	one.at = _drop(one.at)


## 몸이 없는 동안에는 땅의 높이를 몰라 위에서 내려 찍는다
func _step_down(one: Deer, step: float, ago: float) -> void:
	one.at = _drop(one.at) if one._strode + step > 0.5 else one.at
	one.tread(step, ago)


func _place_in(spot: int, i: int) -> Vector3:
	return spots[spot] + Vector3(2.4, 0, 0).rotated(Vector3.UP, i * TAU / 3.0 + spot) * (0.5 + 0.5 * float(i > 0))


# ---------------------------------------------------------------- 날마다 사는 일

func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
		return
	var near := _is_near()
	if near:
		here = self
	if not near and deer.all(func(one: Deer) -> bool: return one.body == null):
		return
	if _day != Day.count and Engine.get_physics_frames() > 3:
		_settle()
	var eye := _player.global_position
	for one in deer:
		if one.body != null:
			one.body.live(delta, eye)
			if not one.dead:
				if one.body.is_going():
					one.body._fast = one.speed()
				one.follow()
		elif not one.dead and not one.path.is_empty():
			one.drift(delta)
		_ail(one, delta)
	_look -= delta
	if _look > 0.0:
		return
	_look = 0.2
	_gather(eye)
	for band in bands.size():
		_mind(band, 0.2)


## 플레이어가 이 무리의 숲에 있는가
func _is_near() -> bool:
	return _player.global_position.z < Forest.GATE + 6.0 and _player.global_position.x > Mountain.WEST and not Wilds.holds(_player.global_position)


## 발자국이 남는 흙인가. 유적의 돌바닥과 물속에는 남지 않는다
func is_soil(at: Vector3, ground: Object) -> bool:
	return ground.get_parent() == get_parent() and not is_wet(at)


func is_wet(at: Vector3) -> bool:
	var water: Vector3 = get_parent().on_stream(at)
	return Vector2(water.x - at.x, water.z - at.z).length() < 0.6 and at.y < water.y + 0.02


## 가까운 사슴은 꺼내고 먼 사슴은 거둔다. 모형은 뒤에서 읽어 둔다
func _gather(eye: Vector3) -> void:
	for one in deer:
		var away := eye.distance_to(one.at)
		if one.body == null and away < SHOW and _is_loaded(one.kind):
			one.at = _drop(one.at)
			one.show(_plan.bind(one))
			return
		elif one.body != null and away > HIDE and not one.dead:
			one.hide()


func _is_loaded(kind: String) -> bool:
	var file := "res://beasts/models/%s.glb" % ("ibex" if kind == "nanny" else kind)
	if not _ready_models.has(kind):
		_ready_models[kind] = false
		ResourceLoader.load_threaded_request(file)
	if not _ready_models[kind]:
		_ready_models[kind] = ResourceLoader.load_threaded_get_status(file) != ResourceLoader.THREAD_LOAD_IN_PROGRESS
		return false
	return true


## 하던 일이 끝난 사슴이 다음에 할 일
func _plan(_from: Vector3, one: Deer) -> void:
	if one.dead or one.body == null:
		return
	if not one.path.is_empty():      # 막혔으면 돌아서 다시 간다
		one.go(way(one.at, one.path[-1]), one.fast)
		return
	if one.resting:
		one.body.stay("lie", 9.0)
		return
	var worry: float = bands[one.band].worry
	if worry > WARY:
		one.body.stay("stand", 1.2)
		one.body.watch(_player, 2.0)
		return
	var dice := randf()
	if dice < 0.62:
		one.body.stay("graze", randf_range(4.0, 10.0))
	elif dice < 0.80:
		one.body.stay("stand", randf_range(2.0, 4.5))
	else:
		var to := spots[bands[one.band].spot] + Vector3(randf_range(-4.0, 4.0), 0, randf_range(-4.0, 4.0))
		if one.body.is_clear(one.at, Vector3(to.x, one.at.y, to.z)):
			one.go([Vector3(to.x, one.at.y, to.z)], 0.0)


## 다친 사슴: 피를 흘리고, 지치면 눕고, 끝내 숨이 멎는다
func _ail(one: Deer, delta: float) -> void:
	if one.dead or one.hurt <= 0.0:
		return
	if one.dying >= 0.0:
		one.dying -= delta
		if one.dying < 0.0:
			one.drop()
			_offer(one)
		return
	one.hurt += Deer.BLEED * one.bleeding * delta
	if not one.path.is_empty():
		one.fled += one.speed() * delta
	elif not one.resting and one.fled > 28.0:      # 더는 못 가고 눕는다
		one.resting = true
		if one.body != null:
			one.body.stay("lie", 9.0)
		tracks.leave(Tracks.BED, one.at, one.yaw, one)
		tracks.leave(Tracks.BLOOD, one.at, one.yaw, one)
	if one.hurt >= 1.0:
		one.hurt = 1.0
		one.dying = 0.1


# ---------------------------------------------------------------- 눈치채고 달아나기

## 이 사슴이 플레이어를 얼마나 느끼는가. 0이면 모른다
func sense(one: Deer) -> float:
	var gap := _player.global_position - one.at
	var far := gap.length()
	if far > 60.0:
		return 0.0
	var way_there := gap / maxf(far, 0.1)
	var hush := 0.62 if Skill.has("quiet") else 1.0
	var noise: float = maxf(_player.noise(), 0.9 if _player.riding.is_on() else 0.0)
	if Company.fighting() != null:
		noise = maxf(noise, 0.30)
	var ears := (3.0 + 34.0 * noise) * hush * (1.0 - 0.35 * Weather.rain)
	var felt := maxf(1.0 - far / ears, 0.0) * 1.7 * minf(noise * 4.0, 1.0)
	# 눈: 고개를 들었을 때 앞과 옆을 넓게 본다. 가만히 있거나 숙이면 잘 알아보지 못한다
	var ahead := Vector3(sin(one.yaw), 0, cos(one.yaw)).dot(way_there)
	if ahead > -0.55:
		var sight := (17.0 if _player.low else 30.0) * (0.55 if one.body != null and one.body.doing == "graze" else 1.0) * (0.5 if Day.part in [1, 2] else 1.0)
		var moving: float = clampf(Vector2(_player.velocity.x, _player.velocity.z).length() / 1.4, 0.0, 1.0)
		var much := maxf(1.0 - far / sight, 0.0) * (0.22 + 0.9 * moving) * hush
		if much > 0.02 and _is_open(one):
			felt += much
	# 코: 바람이 이쪽에서 저쪽으로 불면 냄새가 간다
	if breeze.dot(-way_there) > 0.62:
		felt += maxf(1.0 - far / 24.0, 0.0) * 0.55 * (1.0 - 0.7 * Weather.rain)
	return felt


func _is_open(one: Deer) -> bool:
	var query := PhysicsRayQueryParameters3D.create(one.at + Vector3(0, 1.25, 0), _player.eye_position())
	query.exclude = [_player.get_rid()] + (one.body._mine() if one.body != null else [] as Array[RID])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty() or hit.collider is AnimatableBody3D


func _mind(band: int, delta: float) -> void:
	var mine := _living(band).filter(func(one: Deer) -> bool: return not one.is_hurt())
	var pack: Dictionary = bands[band]
	if pack.going and mine.all(func(one: Deer) -> bool: return one.path.is_empty()):
		pack.going = false
		pack.still = randf_range(DRIFT.x, DRIFT.y)
	var most := 0.0
	for one: Deer in mine:
		most = maxf(most, sense(one))
	var before: float = pack.worry
	pack.worry = clampf(pack.worry + (most * 0.9 if most > 0.03 else -0.10) * delta, 0.0, 1.2)
	if before <= WARY and pack.worry > WARY:
		for one: Deer in mine:
			if one.body != null and one.path.is_empty():
				one.body.stay("stand", 1.6)
				one.body.watch(_player, 3.0)
		if mine and not pack.going:
			_say(mine[0], "snort_%d" % randi_range(1, 3), -7.0)
			if not _warned and _player.bow.out:
				_warned = true
				_tell(named + "이 고개를 들었다. 가만히 있으면 다시 풀을 뜯을 것이다.")
	if pack.worry >= 1.0 and not mine.is_empty():
		flee(band, _player.global_position)
	elif not pack.going and pack.worry < 0.1:
		pack.still -= delta
		if pack.still <= 0.0:
			_move(band, _next_spot(band, Vector3.INF), 0.0)
	for one: Deer in _living(band):    # 누워 있던 다친 사슴이 다시 일어나 달아난다
		if one.is_hurt() and one.dying < 0.0 and one.path.is_empty() and sense(one) > 0.38 and one.at.distance_to(_player.global_position) < 13.0:
			run_hurt(one, _player.global_position)


func _living(band: int) -> Array:
	return deer.filter(func(one: Deer) -> bool: return one.band == band and not one.dead)


## 다음에 갈 자리. 무서운 것이 있으면 거기서 멀고 그쪽을 지나지 않는 곳
func _next_spot(band: int, from: Vector3) -> int:
	var now: Vector3 = _living(band)[0].at if _living(band) else spots[bands[band].spot]
	var best := -1
	var most := -INF
	for i in spots.size():
		if i == bands[band].spot or bands.any(func(other: Dictionary) -> bool: return other != bands[band] and other.spot == i):
			continue
		var worth := randf() * 8.0
		if from.is_finite():
			var there := (spots[i] - now).normalized()
			worth += minf(spots[i].distance_to(from), 60.0) + 22.0 * there.dot((now - from).normalized())
		else:
			worth -= spots[i].distance_to(now) * 0.4
			worth += minf(spots[i].distance_to(_player.global_position), 40.0) * 0.5
		if worth > most:
			most = worth
			best = i
	return best


func _move(band: int, spot: int, quick: float) -> void:
	bands[band].spot = spot
	bands[band].going = true
	var i := 0
	for one: Deer in _living(band):
		if not one.is_hurt():
			if one.body != null:
				one.body.scared = 6.0 if quick > 0.5 else 0.0
			one.go(way(one.at, _place_in(spot, i)), quick)
		i += 1


## 무리가 함께 달아난다
func flee(band: int, from: Vector3) -> void:
	bands[band].worry = 0.30
	if bands[band].going and _living(band).any(func(one: Deer) -> bool: return one.fast > 0.5 and not one.path.is_empty()):
		return
	var first: Array = _living(band)
	if first.is_empty():
		return
	_say(first[0], "snort_%d" % randi_range(1, 3), 0.0)
	_move(band, _next_spot(band, from), 1.0)


## 다친 사슴은 무리와 떨어져 얼마쯤만 간다
func run_hurt(one: Deer, from: Vector3) -> void:
	var off := one.at - from
	off.y = 0.0
	var best: Array[Vector3] = []
	for turn: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.7, -1.7]:
		var road := way(one.at, one.at + off.normalized().rotated(Vector3.UP, turn) * lerpf(42.0, 14.0, one.hurt))
		if road.size() > best.size():
			best = road
		if road.size() > 8:
			break
	one.fled = maxf(one.fled - 18.0, 0.0) if one.resting else one.fled
	one.go(best, 1.0)


func hear_shot(at: Vector3) -> void:
	for band in bands.size():
		if _living(band).any(func(one: Deer) -> bool: return one.at.distance_to(at) < 14.0):
			bands[band].worry = maxf(bands[band].worry, 0.75)


## 화살이 곁에 박혔다
func hear_arrow(at: Vector3) -> void:
	for band in bands.size():
		if _living(band).any(func(one: Deer) -> bool: return one.at.distance_to(at) < 9.0):
			flee(band, at.lerp(_player.global_position, 0.5))


## 총총 뛰는 발굽 소리
func hoof(at: Vector3) -> void:
	_hooves.global_position = at
	_hooves.volume_db = -9.0
	_hooves.play()


func thud(at: Vector3) -> void:
	_voice.global_position = at
	_voice.stream = load("res://player/collapse.ogg")
	_voice.volume_db = -4.0
	_voice.play()


func _say(one: Deer, sound: String, louder: float) -> void:
	_voice.global_position = one.at + Vector3(0, 1.2, 0)
	_voice.stream = load("res://beasts/sounds/%s.ogg" % sound)
	_voice.pitch_scale = randf_range(1.05, 1.2)
	_voice.volume_db = louder
	_voice.play()


# ---------------------------------------------------------------- 맞히고 거두기

## 화살이 지나간 자리에 사슴이 있으면 맞은 곳을 돌려준다
func pierced(from: Vector3, to: Vector3, power: float) -> Vector3:
	for one in deer:
		var hit := one.touched(from, to)
		if hit.is_empty():
			continue
		_last = one
		var far := _player.global_position.distance_to(one.at)
		one.wound(hit[1] * power * Settings.might())
		Skill.practise("bow", 2.0 + clampf(far / 15.0, 0.0, 2.0), null)
		_player.punch(0.4)
		tracks.leave(Tracks.BLOOD, one.at, one.yaw, one)
		if one.dying < 0.0 or one.dying > 0.5:
			run_hurt(one, _player.global_position)
		bands[one.band].worry = 1.0
		flee(one.band, _player.global_position)
		return hit[0]
	return Vector3.INF


## 맞은 화살은 몸에 박힌 채 따라간다
func carry_arrow(shaft: Shaft) -> void:
	if _last == null or _last.body == null:
		shaft.queue_free()
		return
	var at := shaft.global_transform
	shaft.get_parent().remove_child(shaft)
	_last.body.body.add_child(shaft)
	shaft.global_transform = at
	_last.arrows.append(shaft)


## 쓰러진 사슴을 거둘 수 있게 한다
func _offer(one: Deer) -> void:
	if one.body == null:             # 먼 데서 숨이 멎었다. 다가가면 누워 있다
		one.at = _drop(one.at)
		one.show(Callable())
		one.drop()
	var spot := Spot.new(Vector3(0, 0.35, 0), 2.6, func() -> String: return "" if Village.locking else "손질하기")
	spot.used.connect(_dress.bind(one, spot))
	one.body.add_child(spot)


## 고기와 가죽을 거둔다. 화살을 여러 대 맞은 가죽은 못 쓴다
func _dress(one: Deer, spot: Spot) -> void:
	spot.queue_free()
	var whole := one.arrows.filter(func(_shaft: Shaft) -> bool: return randf() < Shaft.WHOLE).size()
	var torn := one.arrows.size() > 2
	_player.bow.put_away()
	_player.kneel(one.at, 2.4, 0.9)
	Village.black_out("고맙다고 작게 말하고, 칼로 조심스럽게 손질했다.", func() -> void:
		killed[one.id] = Day.count
		taken += 1
		deer.erase(one)
		one.hide()
		Gear.add_arrows(whole)
		var meat: int = mini(MEAT[one.kind], Bag.ROOM - Bag.count("venison"))
		Bag.put("venison", meat)
		var found := {} if torn else {"pelt": 1}
		if one.kind == "stag":
			found["antler"] = 2
		elif one.kind == "ibex":
			found["ibexhorn"] = 2
		Gear.gain(found)
		_tell("%s고기 %%d개를 얻었다.%%s%%s" % named % [meat, " 가죽은 구멍이 많아 못 쓴다." if torn else "", " 화살 %d대를 되찾았다." % whole if whole else ""])
		Requests.count_deed("hunt", "deer" if named == "사슴" else "ibex")
		get_tree().call_group("notebook", "learn", "hunt"))


func _tell(text: String) -> void:
	get_tree().call_group("notice", "tell", text)
