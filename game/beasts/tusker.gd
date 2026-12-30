class_name Tusker
extends Node3D
## 이끼엄니. 숲 서쪽의 진흙탕에 사는 집채만 한 늙은 멧돼지. 의뢰를 맡으면 숲에 흔적이 남고, 흔적을 따라가면 자고 있는 것을 만난다.
## 몸통의 털가죽은 두꺼워 잘 베이지 않는다. 다리를 거듭 치면 주저앉고, 그때 등에 올라 오래전에 박힌 창을 밀어 넣을 수 있다. 엄니는 부러진다.

const TOUGH := 300.0
const LEGS := 17.0               ## 다리를 이만큼 치면 주저앉는다. 주저앉을 때마다 버티는 힘이 는다
const TUSK := 11.0
const HURT := {"charge": 0.35, "toss": 0.27, "stomp": 0.20, "kick": 0.24, "dirt": 0.10}
const RETURN := 12               ## 죽은 뒤 이만큼 지나면 다시 나타난다는 말이 돈다(일)
const ARENA := 46.0
const SLOW := 1.9
const TROT := 3.4
const FAST := 10.5
const KNEEL := 7.5
const STUN := 3.8
const HOLD := 12.5               ## 등에서 이보다 오래는 못 버틴다(초)
const STAB := 10.0
const WOUND := Vector3(0, 1.03, 0.02)       ## 등에 박힌 창(모형을 빚은 좌표)
const SEAT := Vector3(0, 1.00, -0.215)
## 제자리에서 하는 공격: [다 걸리는 시간, 맞는 때, 닿는 거리]
const SWINGS := {"toss": [1.55, 0.78, 3.0], "stomp": [2.3, 1.25, 6.0], "kick": [1.4, 0.62, 3.2], "dirt": [1.7, 0.80, 12.0]}

## away 아직 숲에 없음, sleep 잠, root 땅을 팜, wake 깨어 울부짖음, stalk 다가옴, paw 땅을 긁으며 겨눔, charge 돌진, swing 제자리 공격,
## daze 휘청임, stun 나무나 바위에 머리를 박음, down_ 주저앉음, ridden 등에 사람이 올라탐, home 제자리로 돌아감, dead 죽음
var state := "away"
var hp := TOUGH
static var here: Tusker

var slain := -1
var taken := false
var broken := {"l": false, "r": false}
var trail := TuskerTrail.new()

var _body: TuskerBody
var _ahead_files: Ahead
var _player: Node3D
var _solid := AnimatableBody3D.new()
var _shapes: Array[CollisionShape3D] = []
var _voice := AudioStreamPlayer3D.new()
var _feet := AudioStreamPlayer3D.new()
var _crash := AudioStreamPlayer3D.new()
var _dust := CPUParticles3D.new()
var _time := 0.0
var _until := 0.0
var _yaw := 0.0
var _speed := 0.0
var _side := 1.0
var _swing := ""
var _struck := false
var _knees := 0.0
var _falls := 0                  # 주저앉은 횟수
var _tusks := {"l": TUSK, "r": TUSK}
var _part := "flank"             # 지금 맞을 곳
var _way: PackedVector3Array
var _way_to := Vector3.INF
var _rethink := 0.0
var _met := -1
var _angry := false
var _pounds := 0                 # 더 구를 횟수
var _again := 0                  # 이어서 돌진할 횟수
var _minding := false
var _hinted := {}
var _spot: Spot
var _climb: Spot
var _leave_spot: Spot
var _seat := 0.0                 # 등에 앉은 정도 0~1
var _from := Vector3.ZERO        # 오르기 시작한 눈의 자리
var _bucks := 0.0
var _stabbed := 0
var _next_stab := 0.0
var _laid := false


func _ready() -> void:
	here = self
	name = "Tusker"
	for group: String in ["beasts", "windblown", "tusker"]:
		add_to_group(group)
	add_child(_solid)
	_solid.sync_to_physics = false
	_block(1.18, 5.6, Vector3(0, 2.45, 0.1))
	_block(0.62, 1.7, Vector3(0, 1.9, 3.1))
	for at: Vector3 in [Vector3(0.72, 0.9, 1.5), Vector3(-0.72, 0.9, 1.5), Vector3(0.66, 0.9, -1.5), Vector3(-0.66, 0.9, -1.5)]:
		_block(0.36, 1.8, at, true)
	for voice: AudioStreamPlayer3D in [_voice, _feet, _crash]:
		voice.position = Vector3(0, 2.4, 2.0)
		voice.unit_size = 12.0
		voice.max_distance = 170.0
		voice.attenuation_filter_cutoff_hz = 20500.0
		voice.bus = "Outside" if AudioServer.get_bus_index("Outside") >= 0 else "Master"
		add_child(voice)
	_feet.unit_size = 6.0
	_feet.max_distance = 60.0
	_add_dust()
	add_child(trail)
	trail.top_level = true
	visible = false
	Memory.keep(self, "tusker")
	Requests.changed.connect(_check)
	_check.call_deferred()


func _block(wide: float, long: float, at: Vector3, upright := false) -> void:
	var capsule := CapsuleShape3D.new()
	capsule.radius = wide
	capsule.height = maxf(long, wide * 2.0)
	var node := CollisionShape3D.new()
	node.shape = capsule
	node.position = at
	if not upright:
		node.rotation.x = PI / 2
	node.disabled = true
	_solid.add_child(node)
	_shapes.append(node)


func remember() -> Dictionary:
	return {slain = slain, taken = taken, seen = trail.seen.duplicate(), broken = broken.duplicate(), at = [global_position.x, global_position.y, global_position.z, _yaw] if state == "dead" else []}


func recall(kept: Dictionary) -> void:
	slain = int(kept.get("slain", -1))
	taken = kept.get("taken", false)
	trail.seen.assign(kept.get("seen", []))
	broken = kept.get("broken", {"l": false, "r": false}).duplicate()
	var at: Array = kept.get("at", [])
	if at.size() == 4 and slain >= 0 and Day.count - slain < 2:
		global_position = Vector3(at[0], at[1], at[2])
		_yaw = at[3]
		state = "dead"
		_time = 10.0
	else:
		state = "away"
	_check.call_deferred()


## 의뢰를 맡은 동안에만 숲에 있다
func _check() -> void:
	if state == "away" and slain < 0 and Requests.taken.has("tusker"):
		_settle()
	elif not Requests.taken.has("tusker") and state in ["sleep", "root"]:
		_vanish()


func _settle() -> void:
	state = "sleep"
	_time = 0.0
	hp = TOUGH
	_knees = 0.0
	_falls = 0
	_angry = false
	_tusks = {"l": TUSK, "r": TUSK}
	broken = {"l": false, "r": false}
	_yaw = 2.3
	global_position = TuskerTrail.LAIR + Vector3(0, -4.3, 0)
	if _body != null:                 # 부러진 엄니를 되돌리려면 새로 입힌다
		_body.queue_free()
		_body = null


func _vanish() -> void:
	state = "away"
	visible = false
	trail.clear()
	_laid = false
	_let_through(true)
	if _body != null:
		_body.queue_free()
		_body = null


## 게시판에 의뢰가 붙을 만한가. 죽은 지 오래되면 다른 것이 나타난다
func is_back() -> bool:
	if slain >= 0 and Day.count - slain >= RETURN and state == "away":
		slain = -1
		taken = false
	return slain < 0


## 길 안내가 데려다줄 곳
func lead() -> Vector3:
	var at := trail.next()
	return at if at.is_finite() else TuskerTrail.LAIR if trail.signs else TuskerTrail.FROM


func is_hunting() -> bool:
	return not state in ["away", "sleep", "root", "home", "dead"]


func is_out() -> bool:
	return state in ["dead", "away"]


func made_of() -> String:
	return "stone" if _part.begins_with("tusk") else "flesh"


func might() -> float:
	return 3.4


func girth() -> float:
	return 1.15


## 벨 수 있는 곳 가운데 지금 겨누는 곳
func chest() -> Vector3:
	if _body == null or _player == null:
		return to_global(Vector3(0, 1.6, 0))
	var eye: Vector3 = _player.eye_position()
	var look: Vector3 = -_player.camera().global_basis.z
	var best := Vector3.INF
	var most := -9.0
	for part: Array in _parts():
		var gap: Vector3 = part[1] - eye
		var much := gap.normalized().dot(look) - 0.05 * gap.length()
		if much > most:
			most = much
			best = part[1]
			_part = part[0]
	return best


func _parts() -> Array:
	var out := []
	for side: String in ["l", "r"]:
		if not state in ["down_", "dead"]:
			out.append(["leg", _body.spot("wrist_" + side)])
			out.append(["leg", _body.spot("hock_" + side) - Vector3(0, 0.15, 0)])
		if not broken[side]:
			out.append(["tusk_" + side, _body.spot("head") + _body.global_basis * Vector3(0.62 if side == "l" else -0.62, -0.75, 1.15)])
	out.append(["head", _body.spot("head") + _body.global_basis * Vector3(0, -0.45, 0.75)])
	var eye: Vector3 = _player.eye_position()
	var low := 1.75 if state != "down_" else 1.5
	if state in ["sleep", "dead"]:
		low = 0.9
	var flank := Geometry3D.get_closest_point_to_segment(eye, to_global(Vector3(0, low, -1.9)), to_global(Vector3(0, low, 1.6)))
	out.append(["flank", flank + ((eye - flank) * Vector3(1, 0, 1)).limit_length(0.65)])
	return out


## 얼마나 곧 맞을 참인가 0~1
func threat() -> float:
	match state:
		"charge":
			return clampf(1.0 - (_nose_gap() - 1.2) / 7.0, 0.0, 1.0) if absf(_off(_player.global_position)) < 0.9 else 0.0
		"swing":
			return smoothstep(0.15, SWINGS[_swing][1], _time) if _time < SWINGS[_swing][1] and _is_within(_swing, 1.2) else 0.0
	return 0.0


func is_open() -> bool:
	return state in ["stun", "daze", "down_"]


func doomed() -> bool:
	return state in ["stun", "down_"] and hp > 0.0 and hp <= TOUGH * 0.09


func slain_by(from: Vector3) -> void:
	if state != "dead":
		hp = minf(hp, 0.01)          # 한 번에 잃는 몫에 걸리지 않게 한다
		_take(hp + 1.0, from)


func wind_at() -> Vector3:
	return chest() if visible and state != "dead" else Vector3.INF


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
	if state == "away" or _player == null:
		return
	var away := _gap().length()
	if state == "dead" and Day.count - slain >= 2 and away > 60.0:
		_vanish()
		return
	var near := _player.global_position.z < -48.0 and _player.global_position.z > -170.0 and _player.global_position.x > -62.0
	if near and slain < 0 and not _laid and get_tree().get_frame() % 3 == 0:
		_laid = true
		var kept := trail.seen.duplicate()
		trail.lay()
		trail.seen.assign(kept)
	if _body == null:
		if near and _ahead_files == null:
			_ahead_files = Ahead.new(["res://beasts/models/tusker.glb", "res://beasts/shaders/tusker.gdshader", "res://beasts/shaders/tusker_fern.gdshader", "res://forest/textures/rock_moss_set_02.webp", "res://forest/textures/rock_moss_set_02_n.webp"])
		if away < 95.0 and near and _ahead_files != null and _ahead_files.is_ready():
			_dress()
		return
	visible = away < 100.0 and not Place.of(_player.global_position) in ["ruin", "deep", "icecave"]
	if not visible and not is_hunting():
		return
	_time += delta
	_knees = maxf(_knees - delta * 0.25, 0.0)
	_body.scorch = move_toward(_body.scorch, 0.0, delta * 0.35)
	_ease(delta)
	match state:
		"sleep": _sleep(delta)
		"root": _root(delta)
		"wake": _wake(delta)
		"stalk": _stalk(delta)
		"paw": _paw(delta)
		"charge": _charge(delta)
		"swing": _swinging(delta)
		"daze", "stun": _daze(delta)
		"down_": _downed(delta)
		"ridden": _ridden(delta)
		"home": _go_home(delta)
		"dead": _dead(delta)
	_mind(is_hunting())
	if state == "dead" and _time > 6.0 and away > 40.0:
		return
	rotation = Vector3(0, _yaw, 0)
	_body.speed = _speed
	_body.move(delta)
	if state == "ridden":
		_carry()


func _dress() -> void:
	_body = TuskerBody.new()
	add_child(_body)
	_body.set_process(false)
	_body.stepped.connect(_on_step)
	for side: String in broken:
		if broken[side]:
			_body.snap(side)
	global_position.y = _ground(global_position)
	_let_through(false)
	if state == "dead":
		_body.fallen = 1.0
		_offer()
	_climb = Spot.new(Vector3(0, 1.4, 0), 3.4, func() -> String: return "등에 올라타기" if state == "down_" and _time > 0.7 and _player.blade.out else "")
	_climb.always = func() -> bool: return state == "down_" and _time > 0.7 and _player.blade.out and hp > TOUGH * 0.09 and _flank_away() < 1.5
	_climb.used.connect(_mount)
	add_child(_climb)
	_leave_spot = Spot.new(Vector3.ZERO, 0.0, func() -> String: return "뛰어내리기")
	_leave_spot.always = func() -> bool: return state == "ridden" and _seat >= 1.0
	_leave_spot.used.connect(func() -> void: _drop_rider(false))
	add_child(_leave_spot)


func _let_through(on: bool) -> void:
	for shape in _shapes:
		shape.set_deferred("disabled", on)


func _begin(next: String) -> void:
	state = next
	_time = 0.0
	_struck = false


func _gap() -> Vector3:
	return _player.global_position - global_position


func _ahead() -> Vector3:
	return Vector3(sin(_yaw), 0, cos(_yaw))


## 등뼈에서 사람까지 남은 거리. 몸통의 두께를 뺀 것
func _flank_away() -> float:
	var at := _player.global_position * Vector3(1, 0, 1)
	var flat := global_position * Vector3(1, 0, 1)
	return at.distance_to(Geometry3D.get_closest_point_to_segment(at, flat - _ahead() * 2.2, flat + _ahead() * 2.6)) - 1.1


func _nose_gap() -> float:
	return ((_player.global_position - global_position - _ahead() * 3.2) * Vector3(1, 0, 1)).length()


func _is_prey() -> bool:
	var at := _player.global_position
	return not _player.wounds.fallen and at.z < -62.0 and Forest.is_outside(at) and not Place.is_indoors(at) and not Ruin.is_under(at) and not Hollow.holds(at) and not Den.holds(at) and Vector2(at.x - TuskerTrail.LAIR.x, at.z - TuskerTrail.LAIR.z).length() < ARENA


## 싸우는 동안에는 저절로 저장하지 않는다. 쓰러지면 싸우기 바로 전으로 돌아간다
func _mind(danger: bool) -> void:
	if danger == _minding:
		return
	_minding = danger
	if danger and not Memory.risky:
		Memory.save()
	Memory.risky = danger


# ---------------------------------------------------------------- 쉴 때

func _sleep(delta: float) -> void:
	if not Requests.taken.has("tusker") and _gap().length() > 45.0:
		_vanish()
		return
	_body.sleep = move_toward(_body.sleep, 1.0, delta * 0.5) if _time > 0.1 else 1.0
	_speed = 0.0
	if fmod(_time, 5.2) < delta and _gap().length() < 40.0:
		_say("tusker_snore", 0.0)
	if Day.night > 0.35 and _time > 20.0:
		_begin("root")
	_listen()


## 밤에는 일어나 진흙탕 둘레의 땅을 판다
func _root(delta: float) -> void:
	_body.sleep = move_toward(_body.sleep, 0.0, delta * 0.5)
	_body.root_ = move_toward(_body.root_, float(_body.sleep < 0.1 and fmod(_time, 13.0) < 9.0), delta * 0.8)
	if fmod(_time, 3.1) < delta:
		_say("tusker_grunt_%d" % randi_range(1, 2), -5.0)
	if Day.night < 0.2 and _time > 20.0:
		_begin("sleep")
	_listen()


func _listen() -> void:
	if not _is_prey():
		return
	var ear := lerpf(3.2, 17.0, _player.noise()) * (1.25 if state == "root" else 1.0)
	if _flank_away() < ear:
		_rouse()


func _rouse() -> void:
	if Day.count != _met:            # 하루가 지나면 상처가 아문다
		hp = TOUGH
	_met = Day.count
	_tell("wake", "땅이 울린다. 이끼 낀 바위인 줄 알았던 것이 일어섰다!")
	get_tree().call_group("notebook", "learn", "tusker")
	_begin("wake")


func _wake(delta: float) -> void:
	_body.sleep = move_toward(_body.sleep, 0.0, delta * 1.1)
	_body.root_ = move_toward(_body.root_, 0.0, delta * 3.0)
	_face(_player.global_position, 0.8 * delta)
	if _time > 1.1:
		if _time - delta <= 1.1:
			_say("tusker_roar", 8.0)
		var much := sin(clampf((_time - 1.1) / 2.0, 0.0, 1.0) * PI)
		_body.hoist = much
		_body.growl = much
		_shake(0.035 * much * delta * 60.0 * 0.12)
	if _time > 3.2:
		_until = 0.3
		_begin("stalk")


func _go_home(delta: float) -> void:
	if _walk_to(TuskerTrail.LAIR, SLOW, delta):
		_begin("sleep")
	elif _is_prey() and _gap().length() < 13.0:
		_until = 0.4
		_begin("stalk")


# ---------------------------------------------------------------- 싸움

func _stalk(delta: float) -> void:
	if not _is_prey():
		_until = 0.0
		_speed = move_toward(_speed, 0.0, delta * 5.0)
		if _time > 7.0:
			_begin("home")
		return
	var away := _flank_away()
	var off := absf(_off(_player.global_position))
	if away > 2.2 or off > 1.2:
		_walk_to(_player.global_position, TROT if away > 7.0 else SLOW, delta, 2.6)
	else:
		_speed = move_toward(_speed, 0.0, delta * 6.0)
		_face(_player.global_position, 0.9 * delta)
	if _time < _until:
		return
	var straight := trail.is_clear(global_position, _player.global_position)
	if away < 2.6 and off > 2.1:
		_attack("kick")
	elif away < 3.4 and off < 0.75:
		_attack("stomp" if randf() < 0.36 else "toss")
	elif away < 3.4 and randf() < 0.5:
		_attack("stomp")
	elif away > 5.5 and off < 1.0 and (straight or _angry):
		_again = 1 if _angry else 0
		_say("tusker_grunt_1", 4.0)
		_begin("paw")
	elif away > 4.0 and away < 13.0 and off < 0.7 and not straight:
		_attack("dirt")
	else:
		_until = _time + 0.35


## 앞발로 땅을 긁으며 겨눈다
func _paw(delta: float) -> void:
	var need := 0.75 if _again == 0 and _angry else 1.35
	_speed = move_toward(_speed, 0.0, delta * 9.0)
	_body.ram = move_toward(_body.ram, 1.0, delta * 2.2)
	_body.paw_at = move_toward(_body.paw_at, 1.0, delta * 4.0)
	_face(_player.global_position, 1.3 * delta)
	_tell("paw", "앞발로 땅을 긁는다. 달려들 참이다. 옆으로 비키거나 나무 뒤에 서자!")
	if fmod(_time, 0.55) < delta:
		_puff(0.35, _ahead() * 1.6)
	if _time > need:
		_say("tusker_charge", 7.0)
		_begin("charge")


func _charge(delta: float) -> void:
	_body.paw_at = move_toward(_body.paw_at, 0.0, delta * 8.0)
	_body.ram = 1.0
	_body.growl = move_toward(_body.growl, 1.0, delta * 3.0)
	_speed = move_toward(_speed, FAST * (1.12 if _angry else 1.0), delta * 15.0)
	var gap := _nose_gap()
	var off := _off(_player.global_position)
	if gap > 2.5 and absf(off) < 1.2:          # 달리는 동안에는 거의 돌지 못한다
		_face(_player.global_position, 0.34 * delta)
	_shake(0.010)
	var nose := global_position + _ahead() * 2.9
	var met := trail.bump(nose, 0.75)
	if met.has("tree") and met.tree.wide < TuskerTrail.THIN:
		trail.fell(met.tree, _ahead())
		_shake(0.03)
	elif met:
		_ram_into(met)
		return
	if not _struck and gap < 1.55 and absf(_gap().y) < 2.2:
		_struck = true
		_hit_player("charge", nose)
		if state != "charge":
			return
		_player.throw_self((_ahead() + _ahead().cross(Vector3.UP) * (0.8 if off < 0.0 else -0.8)).normalized(), 9.0)
	var edge := not trail.is_free(nose + _ahead() * 1.2)
	var past := absf(off) > 1.9 and _flank_away() > 5.0
	if past or _time > 3.6 or edge and not met and _is_edge(nose + _ahead() * 1.5):
		_skid()
		return
	_advance(_speed * delta)


## 숲의 가장자리나 울타리 앞이다
func _is_edge(at: Vector3) -> bool:
	return at.x < -43.0 or at.x > 27.0 or at.z < -128.0 or at.z > -63.5 or Den.holds(at, 1.5) or Vector2(at.x + 32.0, at.z + 121.0).length() < 8.0


func _skid() -> void:
	_puff(0.8, _ahead() * 1.5)
	if _again > 0 and _is_prey():
		_again -= 1
		_begin("paw")
	else:
		_until = randf_range(0.9, 1.6)
		_begin("stalk")


## 큰 나무나 바위에 머리를 박았다
func _ram_into(met: Dictionary) -> void:
	_speed = 0.0
	_play(_crash, "tusker_crash", 9.0)
	_shake(0.10)
	_puff(1.3, _ahead() * 3.0)
	var side := "l" if randf() < 0.5 else "r"
	if not broken[side]:
		_hurt_tusk(side, 5.0)
	_say("tusker_hurt_1", 6.0)
	_tell("ram", "제 머리를 박고 비틀거린다. 지금이다!")
	_body.ram = 0.2
	hp = maxf(hp - 4.0, 1.0)
	_until = STUN
	_begin("stun")


func _attack(what: String) -> void:
	_swing = what
	_pounds = 2 if what == "stomp" and _angry and _pounds <= 0 else _pounds
	_side = 1.0 if _off(_player.global_position) > 0.0 else -1.0
	if what in ["stomp", "toss"]:
		_say("tusker_grunt_2" if what == "toss" else "tusker_charge", 4.0)
	_begin("swing")


func _is_within(what: String, more := 0.0) -> bool:
	var off := absf(_off(_player.global_position))
	match what:
		"toss": return _nose_gap() < SWINGS.toss[2] + more and off < 1.15
		"stomp": return ((_player.global_position - global_position - _ahead() * 1.6) * Vector3(1, 0, 1)).length() < SWINGS.stomp[2] + more
		"kick": return ((_player.global_position - global_position + _ahead() * 2.4) * Vector3(1, 0, 1)).length() < SWINGS.kick[2] + more and off > 1.7
	return _flank_away() < SWINGS.dirt[2] + more and off < 0.42


func _swinging(delta: float) -> void:
	var all: Array = SWINGS[_swing]
	var hit: float = all[1]
	_speed = move_toward(_speed, 0.0, delta * 8.0)
	match _swing:
		"toss":                      # 고개를 반대쪽으로 뺐다가 엄니로 걷어 올린다
			if _time < hit * 0.7:
				_face(_player.global_position, 1.0 * delta)
			_body.toss = -_side * 0.75 * smoothstep(0.0, hit * 0.75, _time) * (1.0 - smoothstep(hit * 0.8, hit * 0.95, _time)) + _side * smoothstep(hit * 0.82, hit + 0.08, _time) * (1.0 - smoothstep(hit + 0.3, all[0], _time))
			_body.ram = 0.6 * (1.0 - smoothstep(hit * 0.8, hit + 0.1, _time))
			_body.hoist = smoothstep(hit * 0.85, hit + 0.15, _time) * (1.0 - smoothstep(hit + 0.35, all[0], _time)) * 0.7
			if _is_moment(hit - 0.08, delta):
				_play(_crash, "tusker_toss", 3.0)
		"stomp":                     # 앞발을 들었다가 내리찍는다
			_body.rear = smoothstep(0.1, hit * 0.72, _time) * (1.0 - smoothstep(hit * 0.86, hit, _time))
			_body.growl = _body.rear
			_tell("stomp", "앞발을 든다. 땅이 울리기 전에 물러서거나 몸을 던지자!")
			if _is_moment(hit, delta):
				_play(_crash, "tusker_stomp", 9.0)
				_shake(0.11)
				_puff(1.6, _ahead() * 1.8)
		"kick":
			_body.kick = smoothstep(hit * 0.35, hit * 0.95, _time) * (1.0 - smoothstep(hit + 0.10, hit + 0.45, _time))
			if _is_moment(hit - 0.05, delta):
				_play(_crash, "tusker_toss", 1.0)
		"dirt":                      # 코로 흙을 퍼 던진다
			if _time < hit:
				_face(_player.global_position, 1.2 * delta)
			_body.root_ = smoothstep(0.0, hit * 0.6, _time) * (1.0 - smoothstep(hit * 0.85, hit, _time))
			_body.hoist = smoothstep(hit * 0.9, hit + 0.12, _time) * (1.0 - smoothstep(hit + 0.3, all[0], _time))
			if _is_moment(hit, delta):
				_play(_crash, "tusker_dirt", 4.0)
				_fling()
	if not _struck and _time >= hit and _time < hit + 0.18 and _swing != "dirt":
		if _is_within(_swing) and absf(_gap().y) < 2.2 and (_swing != "stomp" or _player.is_on_floor()):
			_struck = true
			_hit_player(_swing, global_position + _ahead() * (2.5 if _swing != "kick" else -2.5))
			if state != "swing":
				return
			if _swing != "stomp":
				_player.throw_self((_gap() * Vector3(1, 0, 1)).normalized(), 7.5)
	if _swing == "stomp" and _pounds > 0 and _time > hit + 0.22:      # 성이 나면 한 걸음씩 다가오며 세 번을 잇달아 구른다
		_pounds -= 1
		_struck = false
		_body.rear = 0.0
		_tell("pounds", "연달아 땅을 구른다. 세 번째까지 물러나야 한다!")
		_begin("swing")
		_time = 0.45                 # 다음 것은 더 빨리 든다
		return
	if _swing == "stomp" and _pounds < 2 and _angry and _time < hit * 0.8 and trail.is_free(global_position + _ahead() * 4.2):
		_face(_player.global_position, 0.9 * delta)
		_advance(1.5 * delta)
	if _time > all[0]:
		_pounds = 0
		_until = randf_range(0.35, 0.8) if _angry else randf_range(0.7, 1.4)
		_begin("stalk")


func _is_moment(when: float, delta: float) -> bool:
	return _time >= when and _time - delta < when


## 던진 흙덩이. 날아가는 동안 옆으로 비키면 맞지 않는다
func _fling() -> void:
	var from := global_position + _ahead() * 3.6 + Vector3(0, 0.8, 0)
	var to: Vector3 = _player.eye_position() - Vector3(0, 0.4, 0)
	for i in 3:
		var stone := ThrownStone.new()
		get_parent().add_child(stone)
		stone.scale = Vector3.ONE * randf_range(1.6, 2.6)
		stone.fly(from, to + Vector3(randf_range(-0.9, 0.9), randf_range(-0.2, 0.5), randf_range(-0.9, 0.9)) * float(i > 0), HURT.dirt, self, _player)
	_puff(0.7, _ahead() * 3.4)


func _hit_player(what: String, from: Vector3) -> void:
	_player.wounds.hurt(HURT[what] * (0.72 if what == "toss" and broken.l and broken.r else 0.86 if what in ["toss", "charge"] and (broken.l or broken.r) else 0.7 if what == "stomp" and _angry else 1.0), from + Vector3(0, 1.2, 0), "tusker", self)
	_shake(0.05)


func _daze(delta: float) -> void:
	_speed = move_toward(_speed, 0.0, delta * 14.0)
	var much := 1.0 - smoothstep(_until - 0.8, _until, _time)
	_body.gaze = Vector2(sin(_time * 2.3) * 0.5, -0.35) * much
	_body.growl = 0.35 * much
	_body.lame = much
	if _time > _until:
		_until = 0.4
		_begin("stalk")


func _kneel_down() -> void:
	_knees = 0.0
	_falls += 1
	_say("tusker_hurt_2", 7.0)
	_play(_crash, "tusker_fall", 7.0)
	_shake(0.07)
	_puff(1.2, _ahead() * 1.4)
	_tell("kneel", "다리가 꺾여 주저앉았다! 등에 올라가 박힌 창을 노리자.")
	_begin("down_")


func _downed(delta: float) -> void:
	_speed = move_toward(_speed, 0.0, delta * 12.0)
	var up := smoothstep(KNEEL - 1.0, KNEEL, _time)
	_body.kneel = move_toward(_body.kneel, 1.0 - up, delta * 4.0)
	_body.growl = 0.3
	_body.gaze = _body.gaze.lerp(Vector2(sin(_time * 1.7) * 0.25, -0.2), 0.1)
	if _time > KNEEL:
		_until = 0.3
		_begin("stalk")


# ---------------------------------------------------------------- 등 위

func _mount() -> void:
	if state != "down_":
		return
	_from = _player.eye_position()
	_seat = 0.0
	_stabbed = 0
	_bucks = 0.0
	_next_stab = 0.4
	_player.get_node("Shape").disabled = true
	_player.velocity = Vector3.ZERO
	_player.blade.guarding = false
	_player.blade.breath = 1.0
	_player.perch = self
	_player.blade.make_room(false)
	_play(_crash, "tusker_climb", 2.0)
	_tell("ride", "베기를 누르면 창을 밀어 넣는다. 몸을 털 때는 막기를 눌러 꽉 붙잡자!")
	_begin("ridden")


## 등에 앉은 사람의 눈
func eye() -> Vector3:
	var seat := _body.spot("spine_1", SEAT) + Vector3(0, 0.98, 0)
	var t := smoothstep(0.0, 1.0, _seat)
	return _from.lerp(seat, t) + Vector3(0, sin(t * PI) * 0.5, 0)


func _carry() -> void:
	var at := eye()
	_player.global_position = Vector3(at.x, at.y - _player.EYE_HEIGHT, at.z)
	_player.velocity = Vector3.ZERO


## 몸을 터는 중인가
func is_bucking() -> bool:
	return state == "ridden" and _body.buck > 0.35


func _ridden(delta: float) -> void:
	if _seat < 1.0:
		_seat = move_toward(_seat, 1.0, delta / 0.95)
		_player.look_to(_body.spot("spine_2", WOUND) + Vector3(0, 0.35, 0), 0.25) if fmod(_time, 0.2) < delta else null
		_body.kneel = move_toward(_body.kneel, 0.0, delta * (0.4 if _seat < 0.7 else 1.2))
		if _seat >= 1.0:
			_time = 0.0
			_say("tusker_roar", 7.0)
		return
	_next_stab -= delta
	_body.kneel = move_toward(_body.kneel, 0.0, delta * 1.2)
	# 달리다가 멈춰 몸을 털기를 되풀이한다
	var beat := fmod(_time, 4.4)
	var wild := smoothstep(1.7, 2.1, beat) * (1.0 - smoothstep(3.9, 4.3, beat))
	if beat >= 1.55 and beat - delta < 1.55:
		_say("tusker_buck", 6.0)
	_body.buck = wild
	_body.growl = maxf(wild * 0.8, 0.25)
	_player.quake(0.012 * wild + 0.003)
	_player._yaw = lerp_angle(_player._yaw, _player._yaw + angle_difference(_player._yaw, _yaw + PI) * 0.6, delta * 1.2)
	var grip: float = _player.blade.breath
	if wild > 0.3:
		grip -= delta * (0.13 if _player.blade.guarding else 0.60)
	else:
		grip += delta * 0.15
	_player.blade.breath = clampf(grip, 0.0, 1.0)
	_run_wild(delta, wild)
	if grip <= 0.0:
		_drop_rider(true)
	elif _time > HOLD:
		_tell("rear", "앞발을 들고 일어선다. 더는 못 버틴다!")
		_drop_rider(true)


func _run_wild(delta: float, wild: float) -> void:
	var want := 0.4 if wild > 0.3 else 3.8
	_speed = move_toward(_speed, want, delta * 5.0)
	var goal := _yaw + _side * 0.5
	for i in 7:
		var try_: float = _yaw + [0.0, 0.5, -0.5, 1.1, -1.1, 1.8, -1.8][i] * _side
		var way := Vector3(sin(try_), 0, cos(try_))
		if trail.is_free(global_position + way * 3.5) and trail.is_free(global_position + way * 6.0) and not _is_edge(global_position + way * 6.0):
			goal = try_
			break
		if i == 6:
			_speed = minf(_speed, 0.5)
	_yaw = lerp_angle(_yaw, goal, delta * 1.5)
	_body.turn = lerpf(_body.turn, clampf(angle_difference(_yaw, goal), -1.0, 1.0), 0.05)
	if trail.is_free(global_position + _ahead() * 2.2):
		_advance(_speed * delta)
	else:
		_speed = 0.0


## 베기를 눌렀다. 창을 깊이 밀어 넣는다
func drive() -> void:
	if state != "ridden" or _seat < 1.0 or _next_stab > 0.0:
		return
	var blade: Node3D = _player.blade
	if blade.guarding:
		return
	_next_stab = 0.95
	blade.breath = maxf(blade.breath - (0.34 if is_bucking() else 0.14), 0.0)
	_player.look_to(_body.spot("spine_2", WOUND) + Vector3(0, 0.3, 0), 0.14)
	await blade.plunge()
	if state != "ridden":
		return
	_stabbed += 1
	create_tween().tween_property(_body, "sunk", minf(_body.sunk + 0.022, 0.16), 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	var much := STAB * lerpf(1.0, Gear.worth("sword", "power"), 0.45) * Requests.edge() * Settings.might() * (0.55 if is_bucking() else 1.0)
	_player.stop_short(0.10)
	_player.punch(0.8)
	_player.quake(0.05)
	Input.vibrate_handheld(110)
	_say("tusker_hurt_%d" % randi_range(1, 2), 7.0)
	Skill.practise(blade._way.art, 1.5, self)
	hp -= much
	_check_rage()
	if hp <= 0.0:
		_player.slow(0.30, 0.9)
		_drop_rider(false)
		_die()


func _drop_rider(thrown: bool) -> void:
	if _player.perch != self:
		return
	var at := _landing()
	_player.perch = null
	_player.get_node("Shape").disabled = false
	_player.blade.guarding = false
	_player.blade.make_room(false)
	_player.global_position = at + Vector3(0, 0.05 if not thrown else 0.4, 0)
	_body.buck = 0.0
	if thrown:
		_player.wounds.tumble(0.10)
		_player.throw_self((_gap() * Vector3(1, 0, 1)).normalized(), 5.0)
		get_tree().call_group("notice", "tell", "손이 미끄러져 내동댕이쳐졌다.")
	if hp > 0.0:
		_until = 1.6
		_begin("stalk")


## 옆에서 내려설 만한 땅
func _landing() -> Vector3:
	var space := get_world_3d().direct_space_state
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.27
	capsule.height = 1.5
	for i in 12:
		var way := _ahead().rotated(Vector3.UP, [1.57, -1.57, 1.1, -1.1, 2.1, -2.1, 2.7, -2.7, 0.6, -0.6, 3.14, 0.0][i])
		var at := global_position + way * (3.0 if absf(way.dot(_ahead())) < 0.6 else 4.4)
		var down := PhysicsRayQueryParameters3D.create(at + Vector3(0, 2.0, 0), at - Vector3(0, 4.0, 0))
		down.exclude = [_player.get_rid(), _solid.get_rid()]
		var floor_ := space.intersect_ray(down)
		if floor_.is_empty() or floor_.normal.y < 0.6:
			continue
		var room := PhysicsShapeQueryParameters3D.new()
		room.shape = capsule
		room.transform.origin = floor_.position + Vector3(0, 1.08, 0)
		room.exclude = down.exclude
		if space.intersect_shape(room, 1).is_empty():
			return floor_.position
	return Vector3(global_position.x, _ground(global_position), global_position.z) + _ahead().cross(Vector3.UP) * 2.0


# ---------------------------------------------------------------- 맞았을 때

func cut(from: Vector3, power: float, heavy: bool) -> bool:
	if state == "dead":
		return true
	if state in ["sleep", "root"]:
		_tell("ambush", "자는 것을 깊이 베었다.") if state == "sleep" else null
		_take(power * 2.4, from)
		return true
	var much := power * (1.35 if is_open() else 1.0)
	match _part:
		"leg":
			_knees += power * (1.35 if heavy else 1.0)
			_body.lame = 1.0
			_take(much * 0.55, from)
		"tusk_l", "tusk_r":
			_hurt_tusk(_part.right(1), power * (1.4 if heavy else 1.0))
			_take(much * 0.45, from)
			return false
		"head":
			_take(much * (1.25 if is_open() else 0.75), from)
		_:
			_tell("thick", "털가죽이 두꺼워 깊이 들어가지 않는다. 다리를 노리자.")
			_take(much * 0.38, from)
	return true


func _hurt_tusk(side: String, much: float) -> void:
	if broken[side]:
		return
	_tusks[side] -= much
	if _tusks[side] > 0.0:
		return
	broken[side] = true
	_body.snap(side)
	_play(_crash, "tusker_snap", 8.0)
	_shake(0.06)
	_player.slow(0.35, 0.35)
	Gear.gain({"ivory": 1}, "엄니가 부러졌다! ")
	if not state in ["down_", "ridden", "dead", "stun"]:
		_reel(1.8)


func _reel(time: float) -> void:
	for part: String in ["toss", "rear", "kick", "root_", "hoist"]:
		_body.set(part, 0.0)
	_until = time
	_begin("daze")


func burn(from: Vector3, _fire := true) -> void:
	if state == "dead":
		return
	_body.scorch = 1.0
	_tell("burn", "털에 불이 붙자 날뛴다.")
	_take(2.2 * Foe.burn(self), from)


func smoulder() -> void:
	if _body != null:
		_body.scorch = maxf(_body.scorch, 0.6)


func shoved(_from_: Vector3, power: float) -> void:
	_knees += 1.2 * power
	_check_knees()


## 달려들다가 눈이 부시면 헛디딘다
func dazzled(_from_: Vector3, power: float) -> void:
	if state in ["charge", "paw", "stalk"]:
		_reel(1.8 * power)


## 방패로 받아 냈다. 이만한 몸은 튕겨 나지 않지만 고개가 돌아간다
func parried() -> void:
	if state == "swing" and _swing == "toss":
		_hurt_tusk("l" if _side < 0.0 else "r", 4.0)
		if state == "swing":
			_reel(1.5)
	elif state == "charge":
		_yaw += 0.6 * (1.0 if randf() < 0.5 else -1.0)
		_knees += 4.0


func blow(_from_: Vector3, power: float) -> void:
	_knees += 1.6 * power
	_check_knees()


func notice() -> void:
	if state in ["sleep", "root"]:
		_rouse()


func _take(amount: float, _from_: Vector3) -> void:
	hp -= Foe.bear(self, amount, TOUGH)
	if hp <= 0.0:
		_die()
		return
	if state in ["sleep", "root", "home"]:
		_rouse()
		_time = 0.7
		return
	if _voice.get_playback_position() > 0.7 or not _voice.playing:
		_say("tusker_hurt_%d" % randi_range(1, 2), 2.0)
	_check_rage()
	_check_knees()


func _check_knees() -> void:
	if _knees > LEGS + 5.0 * _falls and state in ["stalk", "paw", "swing", "daze", "stun", "charge"]:
		for part: String in ["toss", "rear", "kick", "root_", "hoist", "paw_at", "ram"]:
			_body.set(part, 0.0)
		_kneel_down()


func _check_rage() -> void:
	if not _angry and hp < TOUGH * 0.5 and hp > 0.0:
		_angry = true
		_tell("rage", "눈이 붉어졌다. 이제 쉬지 않고 달려든다!")


func _die() -> void:
	if state == "dead":
		return
	if _player.perch == self:
		_drop_rider(false)
	slain = Day.count
	taken = false
	_speed = 0.0
	_say("tusker_die", 9.0)
	_begin("dead")
	_mind(false)
	trail.clear()
	Requests.count_deed("hunt", "tusker")
	get_tree().call_group("notice", "tell", "이끼엄니가 쓰러졌다. 숲이 한 번 크게 울리고 조용해졌다.")
	_offer()


func _dead(delta: float) -> void:
	_speed = 0.0
	_body.kneel = move_toward(_body.kneel, 0.0, delta * 0.6)
	var was := _body.fallen
	_body.fallen = move_toward(_body.fallen, 1.0, delta * (0.25 + 1.4 * _body.fallen))
	if was < 1.0 and _body.fallen >= 1.0:
		_play(_crash, "tusker_fall", 10.0)
		_shake(0.12)
		_puff(1.8, Vector3.ZERO)
	for part: String in ["growl", "hoist", "ram", "toss", "rear", "kick", "buck", "lame", "paw_at", "root_", "sleep"]:
		_body.set(part, move_toward(_body.get(part), 0.0, delta * 2.0))


## 쓰러진 이끼엄니에게서 엄니와 가죽을 거둔다
func _offer() -> void:
	if taken or is_instance_valid(_spot):
		return
	_spot = Spot.new(Vector3(0, 1.0, 1.4), 4.6, func() -> String: return "엄니와 가죽 거두기" if state == "dead" and _time > 2.8 else "")
	_spot.used.connect(func() -> void:
		taken = true
		_spot.queue_free()
		var left := int(not broken.l) + int(not broken.r)
		var got := {"bristle": 4}
		if left > 0:
			got.ivory = left
		if broken.l and broken.r:    # 싸우다 둘 다 부러뜨렸으면 거친 가죽을 더 성하게 벗긴다
			got.bristle = 6
		Gear.gain(got, "오래 산 짐승이었다. "))
	add_child(_spot)


# ---------------------------------------------------------------- 움직임

## 그 자리로 걸어간다. stop 안에 들면 멈추고 참
func _walk_to(goal: Vector3, fast: float, delta: float, stop := 1.2) -> bool:
	var flat := (goal - global_position) * Vector3(1, 0, 1)
	if flat.length() < stop:
		_speed = move_toward(_speed, 0.0, delta * 5.0)
		return true
	_rethink -= delta
	if _rethink < 0.0 or _way_to.distance_to(goal) > 3.0:
		_rethink = 0.7
		_way_to = goal
		_way = PackedVector3Array() if trail.is_clear(global_position, goal) else trail.route(global_position, goal)
	var next := goal
	while _way.size() > 0 and ((_way[0] - global_position) * Vector3(1, 0, 1)).length() < 1.5:
		_way.remove_at(0)
	if _way.size() > 0:
		next = _way[0]
	var off := _face(next, (0.95 if fast < 3.0 else 1.25) * delta)
	_speed = move_toward(_speed, fast * clampf(1.25 - absf(off), 0.12, 1.0), delta * 4.0)
	_advance(_speed * delta)
	return false


func _advance(step: float) -> void:
	var at := global_position + _ahead() * step
	at.y = lerpf(global_position.y, _ground(at), 0.16)
	global_position = at
	var met := trail.bump(global_position + _ahead() * 2.4, 0.5)
	if state != "charge" and met.has("tree") and met.tree.wide < TuskerTrail.THIN:
		trail.fell(met.tree, _ahead())


func _off(goal: Vector3) -> float:
	var way := goal - global_position
	return angle_difference(_yaw, atan2(way.x, way.z))


func _face(goal: Vector3, most: float) -> float:
	var off := _off(goal)
	_yaw = wrapf(_yaw + clampf(off, -most, most), -PI, PI)
	_body.turn = lerpf(_body.turn, clampf(off, -1.0, 1.0), 0.08)
	if _speed < 0.3 and absf(off) > 0.3:       # 제자리에서 돌 때도 발을 옮긴다
		_speed = 0.32
	return off


## 앞뒤 발밑의 땅 높이의 가운데. 나무 기둥 속에서 시작한 것은 세지 않는다
func _ground(at: Vector3) -> float:
	var sum := 0.0
	var many := 0
	for way: Vector3 in [Vector3.ZERO, _ahead() * 1.6, _ahead() * -1.6]:
		var from := at + way
		var query := PhysicsRayQueryParameters3D.create(Vector3(from.x, at.y + 2.2, from.z), Vector3(from.x, at.y - 14.0, from.z))
		query.exclude = [_player.get_rid(), _solid.get_rid()]
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		if hit:
			sum += hit.position.y
			many += 1
	return sum / many if many > 0 else at.y


func _ease(delta: float) -> void:
	for part: Array in [["sleep", ["sleep", "root", "wake"], 1.2], ["kneel", ["down_", "ridden", "dead"], 1.4], ["ram", ["paw", "charge", "swing"], 2.0], ["paw_at", ["paw", "charge"], 5.0], ["hoist", ["wake", "swing"], 2.0], ["growl", ["wake", "charge", "swing", "daze", "stun", "down_", "ridden"], 1.4],
			["toss", ["swing"], 3.0], ["rear", ["swing"], 3.0], ["kick", ["swing"], 3.0], ["root_", ["root", "swing"], 2.0], ["buck", ["ridden"], 3.0], ["lame", ["daze", "stun"], 0.25]]:
		if not state in part[1]:
			_body.set(part[0], move_toward(_body.get(part[0]), 0.0, delta * part[2]))
	if state in ["stalk", "paw"]:
		var off := clampf(_off(_player.global_position), -0.9, 0.9)
		_body.gaze = _body.gaze.lerp(Vector2(off, 0.0), 1.0 - exp(-3.0 * delta))
	elif not state in ["daze", "stun", "down_"]:
		_body.gaze = _body.gaze.lerp(Vector2.ZERO, 1.0 - exp(-3.0 * delta))
	if not state in ["stalk", "wake", "paw", "home", "ridden"]:
		_body.turn = move_toward(_body.turn, 0.0, delta * 2.0)


func _tell(key: String, words: String) -> void:
	if not _hinted.has(key):
		_hinted[key] = true
		get_tree().call_group("notice", "tell", words)


func _say(sound: String, louder := 0.0) -> void:
	_play(_voice, sound, louder)


func _play(where: AudioStreamPlayer3D, sound: String, louder: float) -> void:
	where.stream = load("res://beasts/sounds/%s.ogg" % sound)
	where.pitch_scale = randf_range(0.95, 1.05)
	where.volume_db = louder
	where.play()


func _on_step(_at: Vector3) -> void:
	_play(_feet, "tusker_step_%d" % randi_range(1, 3), 3.0 if _speed > 6.0 else -1.0)
	_shake(0.016 if _speed > 6.0 else 0.007)


func _shake(much: float) -> void:
	_player.quake(much * clampf(1.3 - _gap().length() / 20.0, 0.0, 1.0))


func _puff(much: float, ahead := Vector3.ZERO) -> void:
	var at := global_position + ahead
	_dust.global_position = Vector3(at.x, _ground(at) + 0.2, at.z)
	_dust.initial_velocity_max = 1.0 + 3.4 * much
	_dust.restart()


func _add_dust() -> void:
	_dust.top_level = true
	_dust.emitting = false
	_dust.one_shot = true
	_dust.explosiveness = 0.85
	_dust.amount = 44
	_dust.lifetime = 1.6
	_dust.local_coords = false
	_dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_dust.emission_ring_axis = Vector3.UP
	_dust.emission_ring_radius = 1.7
	_dust.emission_ring_inner_radius = 0.4
	_dust.emission_ring_height = 0.2
	_dust.direction = Vector3.UP
	_dust.spread = 80.0
	_dust.gravity = Vector3(0.6, -0.8, 0.4)
	_dust.initial_velocity_min = 0.7
	_dust.initial_velocity_max = 4.0
	_dust.damping_max = 2.2
	_dust.scale_amount_min = 0.6
	_dust.scale_amount_max = 2.2
	_dust.color = Color(0.27, 0.225, 0.17)
	_dust.color_ramp = Speck.fade([[0.0, 0.0], [0.1, 0.42], [1.0, 0.0]])
	_dust.mesh = Speck.puff(0.5)
	add_child(_dust)
