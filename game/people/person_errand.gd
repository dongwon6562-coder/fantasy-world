class_name PersonErrand
extends Node
## 하루 일과의 바탕. 정한 곳으로 걸어가 머물다가 다음 일을 한다. 플레이어가 말을 걸면 멈춰 서서 듣고, 끝나면 가던 길을 간다.

const NEAR := 1.7                ## 이 안의 사람은 비켜 간다
const RUN_AWAY := 2.3            ## 겁에 질려 달아나는 빠르기

var guest: Guest                 ## 큰 사건에 나왔거나 플레이어와 함께 다니는 동안 할 일을 대신 정해 준다. 여느 날에는 비어 있다

var mug: Mug                     ## 앉은 자리의 술잔. 없으면 비어 있다

var _body: PersonBody
var _talk: PersonTalk
var _path: Array[Vector3] = []   # 지금 가는 길
var _going := false
var _paused := false
var _stay := 0.0
var _look_at := Vector3.ZERO     # 도착해서 볼 곳
var _steps := AudioStreamPlayer3D.new()
var _stuck := 0.0
var _scared := 0.0               # 이만큼 더 숨어 있는다
var _usual := 1.0                # 겁먹기 전의 걸음


func setup(body: PersonBody, talk: PersonTalk) -> void:
	_body = body
	_talk = talk
	_body.walk.arrived.connect(_on_arrived)
	_body.walk.stepped.connect(_on_step)
	_steps.unit_size = 2.0
	_steps.max_distance = 18.0
	_steps.volume_db = -9.0
	owner.add_child.call_deferred(_steps)
	add_to_group("errands")


func _go(path: Array[Vector3], look: Vector3) -> void:
	_path = path
	_look_at = look
	_going = true
	_paused = false
	_body.walk.go(_path)


## 자리를 잡고 하루를 시작했는가
func is_set() -> bool:
	return _body != null and _body.walk != null


## 플레이어의 끔찍한 짓을 보았다. 함께 다니던 사람이면 곁을 떠난다
func part_ways() -> void:
	if guest is Companion:
		dismiss()


## 무서운 일을 보거나 당했다. 하던 일을 버리고 달아나 얼마 동안 나오지 않는다
func flee(how_long: float) -> void:
	if guest is Companion and guest.endures():
		return
	dismiss()
	if _scared <= 0.0:
		_usual = _body.walk.speed
	_scared = maxf(_scared, how_long)
	_paused = false
	take_shelter()
	_body.walk.speed = RUN_AWAY


func is_fleeing() -> bool:
	return _scared > 0.0 and _going


## 쓰러졌다. 일어날 때까지 아무 일도 하지 않는다
func lie_down() -> void:
	if not guest is Companion:
		dismiss()
	_going = false
	_paused = false
	_body.walk.stop()
	remove_from_group("errands")
	set("doing", "event" if guest is Companion else "out")
	set_process(false)


func get_up() -> void:
	add_to_group("errands")
	set_process(true)


func _process(delta: float) -> void:
	if _body == null:
		return
	if _scared > 0.0:
		_scared -= delta
		if _scared <= 0.0:
			_body.walk.speed = _usual
	var player: Node3D = get_tree().get_first_node_in_group("player")
	if player == null:
		return
	var walk := _body.walk
	walk.obstacles.clear()
	walk.player_at = player.global_position
	if _going or walk.pace > 0.0 or guest is Companion:     # 걷지 않는 사람은 비켜 갈 것이 없다
		for node: Node3D in [player] + get_tree().get_nodes_in_group("errands").map(func(other: Node) -> Node: return other.owner):
			if node != owner and node.visible and node.global_position.distance_to(owner.global_position) < NEAR:
				walk.obstacles.append(node.global_position)
	if guest is Companion:           # 플레이어를 따라다니는 동안에는 걸으면서도 말한다
		walk.obstacles.clear()
		guest.run(delta)
		return
	if _talk.is_busy():
		if _going and not _paused:
			_paused = true
			_path = walk.rest_of_path()
			walk.stop()
		walk.face(player.global_position)
		return
	if _paused:
		_paused = false
		walk.go(_path)
	if _going:
		return
	if _talk.partner != null:
		walk.face(_talk.partner.owner.global_position)
		return
	walk.face(_look_at)
	if guest != null:
		guest.be(delta)
		return
	_stay -= delta
	_wait(delta)
	if _stay <= 0.0 and not _going:
		_next()


## 의자에 앉는다. seat는 엉덩이가 놓일 곳, sit은 앉는 판의 높이, mug는 잔이 놓일 곳, table은 손을 얹는 상의 높이. spot은 자리에 적힌 두 수를 세상의 자리로 바꾼다
func _sit_down(place: Dictionary, spot: Callable, at_once: bool) -> void:
	if not place.has("seat"):
		return
	var at: Vector3 = spot.call(place.seat)
	var way: Vector3 = spot.call(place.look) - at
	_body.walk.sit(at, atan2(way.x, way.z), place.sit, at_once, 9.0 if place.has("table") else -2.0, place.get("step", 0.0))
	_body.rest_hands = resting(place)
	if place.has("mug"):
		mug = Mug.new()
		owner.add_child(mug)
		mug.setup(_body, spot.call([place.mug[0], place.mug[1]]) + Vector3.UP * place.table, atan2(way.x, way.z))


## 상이 있으면 팔을 상에 얹고, 없으면 무릎에 둔다
static func resting(place: Dictionary) -> Dictionary:
	var hands := {}
	for side: String in ["left", "right"]:
		var out := 1.0 if side == "left" else -1.0
		if place.has("arm"):             # 팔걸이: [가운데에서 바깥으로, 높이, 앞으로]
			hands[side] = {at = Vector3(place.arm[0] * out, place.arm[1], place.arm[2]), along = Vector3(-0.90 * out, 0.12, 0.35).normalized(), fist = 0.12, much = 1.0}
		elif place.has("table"):
			hands[side] = {at = Vector3((0.15 if side == "left" else 0.19) * out, place.table + 0.032, place.get("reach", 0.40)), along = Vector3(-0.90 * out, 0.12, 0.35).normalized(), fist = 0.14, much = 1.0}
		else:
			hands[side] = {at = Vector3(0.105 * out, place.sit + 0.185, 0.27), along = Vector3(-0.90 * out, 0.25, 0.25).normalized(), fist = 0.18, much = 1.0}
	return hands


## 잔을 두고 일어선다
func _leave_seat() -> void:
	if mug != null:
		mug.let_go()
		mug.queue_free()
		mug = null
		_body.grasp.erase("right")
	_body.rest_hands = {}


## 큰 사건에 불려 나온다. 하던 일은 그만둔다
func invite(one: Guest) -> void:
	if guest != null:
		guest.leave()
	guest = one
	_going = false
	_paused = false
	_body.walk.stop()
	set("doing", "event")


## 불려 나왔던 일이 끝났다. 제 일로 돌아가는 것은 go_back이 한다
func dismiss() -> void:
	if guest == null:
		return
	guest.leave()
	guest = null
	_going = false
	_body.walk.stop()


## 큰 사건이 끝나 하던 일로 돌아간다
func go_back() -> void:
	pass


## 지금 불러도 되는가
func can_come() -> bool:
	return is_set() and guest == null and not _talk.is_busy() and _talk.partner == null and not _talk.harm.is_out() and _scared <= 0.0


## 함께 가자고 할 수 있는 때인가
func can_join() -> bool:
	return is_set() and (guest == null or guest is Housemate) and not _talk.harm.is_out() and _scared <= 0.0 and get("doing") not in ["enter", "exit", "late"]


## 골목과 광장을 지나 그곳까지 가는 길
static func way_between(here: Vector3, to: Vector3) -> Array[Vector3]:
	var inside := SquareRoute.knows(here)
	if inside and SquareRoute.knows(to):
		return SquareRoute.along(here, to)
	if inside:
		return SquareRoute.along(here, ResidentErrand.GATE) + PersonRoute.along(ResidentErrand.GATE, to)
	if SquareRoute.knows(to):
		return PersonRoute.along(here, ResidentErrand.GATE) + SquareRoute.along(ResidentErrand.GATE, to)
	return PersonRoute.along(here, to)


## 플레이어가 자고 일어나 새 아침이 되었다
func start_day() -> void:
	pass


## 늑대가 울면 하는 일
func take_shelter() -> void:
	pass


## 머무는 동안 매 프레임
func _wait(_delta: float) -> void:
	pass


## 머물 만큼 머물렀다. 다음 일을 정한다
func _next() -> void:
	pass


## 정한 곳에 닿았다
func _reached() -> void:
	pass


func _on_arrived() -> void:
	if _paused:
		return
	_going = false
	if guest != null:
		guest.arrive()
		return
	_reached()


func _on_step(at: Vector3) -> void:
	_steps.global_position = at
	var floor_kind := "res://alley/sounds/step_stone_%d.ogg" % randi_range(1, 6)
	if Forest.is_outside(at) and not Place.is_indoors(at) and not City.holds(at):
		floor_kind = "res://forest/sounds/step_earth_%d.ogg" % randi_range(1, 4)
	elif Place.is_indoors(at) and not Ruin.holds(at) and not Deep.holds(at) and not IceCave.holds(at):
		floor_kind = "res://bakery/sounds/step_wood_%d.ogg" % randi_range(1, 4)
	_steps.stream = load(floor_kind)
	_steps.pitch_scale = randf_range(0.92, 1.05)
	_steps.bus = _body.bus()
	_steps.play()


## 플레이어의 눈에 띄지 않는가
func _is_unseen(point: Vector3) -> bool:
	var player: Node3D = get_tree().get_first_node_in_group("player")
	var away := player.global_position.distance_to(point)
	if Place.is_indoors(player.global_position):
		return away > 5.0
	return away > 32.0 or away > 9.0 and player.facing(point + Vector3.UP) < 0.35
