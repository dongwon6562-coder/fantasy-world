class_name Flock
extends Node3D
## 양털 마을과 여름 목장의 양 떼. 낮에는 풀밭에 흩어져 풀을 뜯고, 밤이면 돌담 우리로 들어간다.
## 사람이 다가가면 천천히 비켜 걷고, 뛰어들면 놀라 흩어진다. 그래서 뒤에서 천천히 밀면 우리로 몰 수 있다(벨텐의 품삯 일).

## fold 우리의 가운데, yaw 어귀가 보는 쪽, field 풀밭의 가운데, wide 풀밭의 반지름, sheep [짐승, 여느 것에 견준 크기]
const BANDS := {
	"wool": {fold = Vector2(-470, 2640), yaw = 1.3, field = Vector2(-441, 2652), wide = 17.0,
		sheep = [["ram", 1.0], ["ewe", 1.0], ["ewe", 0.96], ["ewe", 1.04], ["ewe", 0.98], ["ewe", 1.0], ["ewe", 0.60], ["ewe", 0.55]]},
	"summer": {fold = Vector2(-1330, 2572), yaw = 0.6, field = Vector2(-1312, 2598), wide = 20.0,
		sheep = [["ram", 1.02], ["ewe", 1.0], ["ewe", 0.97], ["ewe", 1.03], ["ewe", 1.0], ["ewe", 0.58]]},
}
const COME := 78.0               ## 이 안에 오면 한 마리씩 꺼낸다
const GO := 96.0
const NEAR := 6.0                ## 걸어오는 사람을 이만큼 앞에서 비킨다
const ALARM := 11.0              ## 뛰어오는 사람에게는 이만큼 앞에서 달아난다
const GATE := 7.4                ## 우리의 가운데에서 어귀 바깥까지
const PAY := 6

static var here: Flock

var job := -1                    ## 벨텐과 양을 몰기로 한 날
var paid := -1                   ## 품삯을 받은 날
var petted := 0

var _live := {}                  # "무리 번호": Creature
var _in := {}                    # 우리에 들어간 것
var _leaving := {}               # 우리에서 나오는 것
var _wait := 0.0
var _busy := false
var _asked := false
var _told := {}
var _player: Node3D
var _was := Vector3.ZERO
var _laid := false               # 온천가에 몸 담글 자리를 놓았다
var _pace := 0.0                 # 플레이어의 빠르기


func _ready() -> void:
	here = self
	name = "Flock"
	add_to_group("flock")
	Memory.keep(self, "flock")


func remember() -> Dictionary:
	return {job = job, paid = paid, petted = petted, penned = _in.keys()}


func recall(kept: Dictionary) -> void:
	job = int(kept.get("job", -1))
	paid = int(kept.get("paid", -1))
	petted = int(kept.get("petted", 0))
	_in.clear()
	_leaving.clear()
	for key: String in kept.get("penned", []):
		_in[key] = true
	for key: String in _live:
		_live[key].queue_free()
	_live.clear()


## 우리에 들어가 있을 때인가
static func is_late() -> bool:
	return Day.PARTS[Day.part][0] in ["nightfall", "night", "dawn"]


## 지금 양을 몰 수 있는가
static func can_herd() -> bool:
	return Day.PARTS[Day.part][0] in ["day", "dusk"]


## 아직 밖에 있는 양의 수
func left(which := "wool") -> int:
	var n := 0
	for i: int in BANDS[which].sheep.size():
		if not _in.has(which + str(i)):
			n += 1
	return n


func take_job() -> void:
	job = Day.count
	_told.erase("all")
	_say("양 떼 뒤에서 천천히 걸어 우리로 몰아넣자. 우리는 돌담을 둥글게 두른 곳이다.")


func finish() -> void:
	paid = Day.count


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	_player = get_tree().get_first_node_in_group("player")
	if _player == null:
		return
	var eye: Vector3 = _player.global_position
	var step := eye - _was
	_was = eye
	if step.length() < 3.0:
		_pace = lerpf(_pace, Vector2(step.x, step.z).length() / maxf(delta, 0.001), 1.0 - exp(-6.0 * delta))
	for key: String in _live:
		_live[key].live(delta, eye)
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 0.3
	var late := is_late()
	if Day.PARTS[Day.part][0] == "morning" and not _in.is_empty():
		for key: String in _in:
			_leaving[key] = true
			if _live.has(key):
				_live[key].stay("stand", randf_range(0.5, 9.0))
		_in.clear()                  # 아침마다 내보낸다
	for which: String in BANDS:
		_mind(which, eye, late)
	if not _laid and Vector2(eye.x + 855.0, eye.z - 3852.0).length() < 130.0:
		_laid = HotSpring.lay(self) > 0


func _mind(which: String, eye: Vector3, late: bool) -> void:
	var band: Dictionary = BANDS[which]
	var away := Vector2(eye.x, eye.z).distance_to(band.field)
	if away > GO or Indoors.now() != "":
		for i: int in band.sheep.size():
			if _live.has(which + str(i)):
				_live[which + str(i)].queue_free()
				_live.erase(which + str(i))
		return
	if away < COME:
		for i: int in band.sheep.size():
			if not _live.has(which + str(i)):
				if _is_loaded():
					_bring(which, i, late)
				return
	for i: int in band.sheep.size():
		var key := which + str(i)
		if _live.has(key):
			_push(which, key, _live[key], eye)


func _is_loaded() -> bool:
	var file := "res://beasts/models/sheep.glb"
	if not _asked:
		_asked = true
		ResourceLoader.load_threaded_request(file)
	return ResourceLoader.load_threaded_get_status(file) != ResourceLoader.THREAD_LOAD_IN_PROGRESS


func _bring(which: String, i: int, late: bool) -> void:
	var band: Dictionary = BANDS[which]
	var row: Array = band.sheep[i]
	var key := which + str(i)
	var one := Creature.make(row[0], key)
	one.body.grown = row[1]
	add_child(one)
	_live[key] = one
	if late:
		_in[key] = true
	var at := _inside(band) if _in.has(key) else _meadow(band, i)
	one.put(at, randf() * TAU)
	one.plan = _next.bind(which, key, one)
	one.stay("graze" if not late else "lie", randf_range(3.0, 12.0))
	var spot := Spot.new(Vector3(0, 0.72 * row[1], 0.3), 2.2, _label.bind(one))
	spot.used.connect(_pet.bind(one))
	one.add_child(spot)


## 우리 안의 한 자리
func _inside(band: Dictionary) -> Vector3:
	var at: Vector2 = band.fold + Vector2.from_angle(randf() * TAU) * randf_range(0.6, 3.1)
	return Wilds.on(at.x, at.y)


## 풀밭의 한 자리. 물과 가파른 데는 피한다
func _meadow(band: Dictionary, i := -1) -> Vector3:
	for n in 8:
		var turn := i * 2.4 + n * 0.9 if i >= 0 else randf() * TAU
		var at: Vector2 = band.field + Vector2.from_angle(turn) * band.wide * (0.25 + 0.7 * (fmod(i * 0.618 + n * 0.31, 1.0) if i >= 0 else randf()))
		if _can_stand(at):
			return Wilds.on(at.x, at.y)
	return Wilds.on(band.field.x, band.field.y)


func _can_stand(at: Vector2) -> bool:
	return Wilds.water_at(Wilds.on(at.x, at.y)) < -100.0 and absf(Wilds.height(at.x + 1.0, at.y) - Wilds.height(at.x - 1.0, at.y)) < 1.3 and absf(Wilds.height(at.x, at.y + 1.0) - Wilds.height(at.x, at.y - 1.0)) < 1.3


static func _gate(band: Dictionary, far := GATE) -> Vector2:
	return band.fold + Vector2(sin(band.yaw), cos(band.yaw)) * far


static func _flat(at: Vector3) -> Vector2:
	return Vector2(at.x, at.z)


## 사람에게 밀려 비켜난다. 우리의 어귀가 가까우면 그리로 들어간다
func _push(which: String, key: String, one: Creature, eye: Vector3) -> void:
	if _in.has(key) or one.held:
		return
	var band: Dictionary = BANDS[which]
	var at := _flat(one.global_position)
	if _leaving.has(key):            # 아침에 나오는 길에는 어귀를 지나도 도로 들어가지 않는다
		if at.distance_to(band.fold) < 11.0:
			return
		_leaving.erase(key)
	if at.distance_to(_gate(band)) < 2.6 or at.distance_to(band.fold) < 4.0:
		_enter(which, key, one)
		return
	var gap := at - _flat(eye)
	var far := gap.length()
	var quick := _pace > 3.6 and far < ALARM
	if not quick and (far > NEAR or _pace < 0.5):
		return
	var way := gap.normalized() if far > 0.1 else Vector2.RIGHT
	var middle := Vector2.ZERO
	var n := 0
	for other: String in _live:
		if other != key and other.begins_with(which) and not _in.has(other):
			middle += _flat(_live[other].global_position)
			n += 1
	if n > 0 and not quick:          # 천천히 밀면 한데 뭉쳐 걷는다
		var to := middle / n - at
		if to.length() > 2.0:
			way = (way + to.normalized() * 0.45).normalized()
	var gate := _gate(band) - at
	if gate.length() < 15.0 and way.dot(gate.normalized()) > 0.1 and not quick:
		way = (way * 0.4 + gate.normalized()).normalized()
	if quick:
		way = way.rotated(randf_range(-0.7, 0.7))
		one.scared = 1.4
		if randf() < 0.25:
			bleat(one)
	elif randf() < 0.05:
		bleat(one)
	for turn: float in [0.0, 0.6, -0.6, 1.2, -1.2]:
		var to := at + way.rotated(turn) * (7.0 if quick else 3.2)
		if _can_stand(to):
			one.go([Wilds.on(to.x, to.y)], randf_range(0.7, 1.0) if quick else clampf(_pace / 9.0, 0.05, 0.4))
			return


func _enter(which: String, key: String, one: Creature) -> void:
	_in[key] = true
	var band: Dictionary = BANDS[which]
	var gate := _gate(band, 4.6)
	one.go([Wilds.on(gate.x, gate.y), _inside(band)], 0.12)
	if which == "wool" and job == Day.count and paid != Day.count:
		var out := left()
		if out > 0:
			_say("우리에 들어갔다. 남은 양은 %d마리." % out)
		elif not _told.has("all"):
			_told["all"] = true
			_say("양이 모두 들어갔다. 벨텐에게 알려 주자.")
			get_tree().call_group("notebook", "learn", "herd")


## 할 일이 끝난 양의 다음 일
func _next(from: Vector3, which: String, key: String, one: Creature) -> void:
	var band: Dictionary = BANDS[which]
	if from != Vector3.INF and not _in.has(key):
		var away := (_flat(one.global_position) - _flat(from)).normalized() * 9.0 + _flat(one.global_position)
		one.go([Wilds.on(away.x, away.y)], 1.0)
		return
	var at := _flat(one.global_position)
	if _in.has(key):
		if at.distance_to(band.fold) > 4.4:          # 아직 어귀를 지나지 않았다
			var gate := _gate(band, 4.6)
			one.go([Wilds.on(gate.x, gate.y), _inside(band)], 0.1)
		elif randf() < 0.25:
			one.go([_inside(band)], 0.0)
		else:
			one.stay("lie" if is_late() or randf() < 0.4 else "stand", randf_range(8.0, 24.0))
		return
	if at.distance_to(band.fold) < 5.5:              # 아침에 우리에서 나온다
		var out := _gate(band)
		one.go([Wilds.on(out.x, out.y), _meadow(band)], 0.05)
		return
	if is_late():                                    # 해가 지면 스스로 돌아간다
		var gate := _gate(band)
		one.go([Wilds.on(gate.x, gate.y)], 0.1)
		return
	var dice := randf()
	if dice < 0.56:
		one.stay("graze", randf_range(6.0, 17.0))
	elif dice < 0.64:
		one.stay("lie", randf_range(14.0, 34.0))
	elif dice < 0.72:
		one.stay("stand", randf_range(2.0, 5.0))
		if one.global_position.distance_to(_player.global_position) < 14.0:
			one.watch(_player, 4.0)
		if randf() < 0.6:
			bleat(one)
	else:
		var to := at + Vector2.from_angle(randf() * TAU) * randf_range(1.5, 4.5)
		if at.distance_to(band.field) > band.wide:
			to = at + (band.field - at).normalized() * 5.0
		if _can_stand(to):
			one.go([Wilds.on(to.x, to.y)], 0.0)
		else:
			one.stay("graze", 5.0)


func bleat(one: Creature) -> void:
	if not one.is_saying():
		one.say("bleat_%d" % randi_range(1, 4), -1.0, 1.0 if one.body.grown > 0.8 else 1.42)


func _label(one: Creature) -> String:
	return "" if _busy or one.scared > 0.0 or _player.is_working() or _player.is_holding() or Village.locking else "양 쓰다듬기"


func _pet(one: Creature) -> void:
	if _busy:
		return
	_busy = true
	one.held = true
	one.stay("stand", 99.0)
	_player.face(one.head())
	_player.kneel(one.head(), 3.4, 1.05)
	await get_tree().create_timer(0.5).timeout
	if is_instance_valid(one):
		one.watch(_player, 4.0)
		_player.stroke(func() -> Vector3: return one.body.spot("chest") + Vector3(0, 0.20 * one.body.grown, 0), 2.2, 0.15, 30.0)
		await get_tree().create_timer(2.6).timeout
	if is_instance_valid(one):
		bleat(one)
		one.held = false
		one.stay("stand", 1.5)
	petted += 1
	_busy = false
	if petted == 1:
		_say("양털 속으로 손이 손목까지 들어간다. 안쪽은 아주 따뜻하다.")


func _say(words: String) -> void:
	get_tree().call_group("notice", "tell", words)
