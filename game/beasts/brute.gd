class_name Brute
extends Node3D
## 고블린과 돌트롤의 마음. 자리를 지키다가 플레이어를 보거나 소리를 들으면 무리에게 알리고 덤벼든다.
## 휘두르기 전에 크게 치켜들므로 보고 막거나 물러설 수 있다. 무리에서 한꺼번에 덤비는 수는 band가 정한다.

signal gone(slain: bool)         ## 쓰러졌거나 달아나 버렸다

## sight 보는 거리, near 등 뒤에서도 알아채는 거리, run 쫓는 빠르기, reach 닿는 거리, hurt 휘두르기마다 다치는 만큼,
## pause 다시 덤빌 때까지, poise 이만큼 베여야 비틀거림, daze 비틀거리는 시간, girth 몸의 반지름, tall 가슴 높이, push 바람에 밀리는 정도
const KINDS := {
	"goblin": {hp = 4.6, sight = 14.0, near = 3.6, walk = 0.8, run = 3.1, reach = 1.42, hurt = {"chop": 0.15, "sweep": 0.11, "back": 0.10, "throw": 0.07}, pause = [0.7, 1.9], poise = 0.0, daze = 0.55, parried = 1.6,
		girth = 0.34, tall = 0.80, height = 1.25, push = 5.5, burn = 1.6, ring = 2.7},
	"troll": {hp = 37.0, sight = 18.0, near = 5.0, walk = 0.7, run = 2.0, reach = 2.55, hurt = {"chop": 0.46, "sweep": 0.36, "pound": 0.40, "ram": 0.42}, pause = [0.8, 1.8], poise = 4.6, daze = 1.7, parried = 1.9,
		girth = 0.72, tall = 1.45, height = 2.4, push = 1.2, burn = 1.9, ring = 3.4},
	"husk": {hp = 9.0, sight = 12.0, near = 6.0, walk = 0.8, run = 1.9, reach = 1.95, hurt = {"chop": 0.26, "sweep": 0.20, "stab": 0.24}, pause = [0.9, 2.0], poise = 2.6, daze = 1.1, parried = 1.7,
		girth = 0.44, tall = 1.22, height = 1.8, push = 2.6, burn = 1.2, ring = 3.0},
	"warden": {hp = 90.0, sight = 26.0, near = 26.0, walk = 0.8, run = 2.3, reach = 3.2, hurt = {"chop": 0.52, "sweep": 0.36, "back": 0.32, "stab": 0.40}, pause = [0.7, 1.5], poise = 9.0, daze = 2.2, parried = 0.9,
		girth = 0.80, tall = 1.86, height = 2.9, push = 0.5, burn = 1.5, ring = 4.0},
	# 산적 소굴의 사람들(bandit.gd)
	"bandit": {hp = 7.5, sight = 17.0, near = 5.0, walk = 0.9, run = 3.1, reach = 1.80, hurt = {"chop": 0.16, "sweep": 0.13, "back": 0.12, "bash": 0.05}, pause = [0.8, 1.9], poise = 2.6, daze = 0.9, parried = 1.7,
		girth = 0.34, tall = 1.25, height = 1.74, push = 3.2, burn = 1.8, ring = 3.0},
	"pike": {hp = 6.0, sight = 17.0, near = 5.0, walk = 0.9, run = 3.2, reach = 2.50, hurt = {"stab": 0.17, "jab": 0.10, "sweep": 0.11}, pause = [0.7, 1.6], poise = 1.4, daze = 0.9, parried = 1.7,
		girth = 0.32, tall = 1.25, height = 1.74, push = 3.6, burn = 1.8, ring = 3.7},
	"archer": {hp = 4.8, sight = 22.0, near = 5.0, walk = 0.9, run = 3.3, reach = 1.40, hurt = {"shot": 0.12}, pause = [0.6, 1.2], poise = 0.0, daze = 0.8, parried = 1.4,
		girth = 0.32, tall = 1.25, height = 1.72, push = 3.8, burn = 1.8, ring = 9.0},
	"chief": {hp = 65.0, sight = 20.0, near = 7.0, walk = 0.8, run = 2.8, reach = 2.20, hurt = {"chop": 0.34, "sweep": 0.27, "back": 0.25, "leap": 0.40, "stab": 0.30}, pause = [0.7, 1.5], poise = 7.5, daze = 1.6, parried = 1.5,
		girth = 0.40, tall = 1.34, height = 1.86, push = 1.4, burn = 1.7, ring = 3.3},
}
## 때마다 내는 소리. 여럿이면 그 가운데 하나를 고른다
const VOICES := {
	"goblin": {mutter = ["goblin_mutter_1", "goblin_mutter_2"], shout = ["goblin_shriek"], bark = ["goblin_bark_1", "goblin_bark_2", "goblin_bark_3"], chat = ["goblin_laugh", "goblin_bark_1", "goblin_bark_2"], hurt = ["goblin_hurt_1", "goblin_hurt_2"]},
	"troll": {mutter = ["troll_grunt_1", "troll_grunt_2", "troll_grunt_3"], shout = ["troll_roar"], bark = ["troll_grunt_1", "troll_grunt_2", "troll_grunt_3"], chat = ["troll_grunt_1", "troll_grunt_2", "troll_grunt_3"], hurt = ["troll_hurt"]},
	"husk": {mutter = ["husk_creak_1", "husk_creak_2"], shout = ["husk_wake"], bark = ["husk_creak_1", "husk_creak_2"], chat = ["husk_creak_1", "husk_creak_2"], hurt = ["husk_hit_1", "husk_hit_2"]},
	"warden": {mutter = ["warden_breath"], shout = ["warden_roar"], bark = ["warden_grunt_1", "warden_grunt_2", "warden_grunt_3"], chat = ["warden_breath"], hurt = ["warden_hit_1", "warden_hit_2"]},
}
const LOSE := 9.0                ## 이만큼 보지 못하면 돌아간다
const LEASH := 34.0              ## 제자리에서 이보다 멀리는 쫓지 않는다
const FLED := 26.0               ## 달아나다 이만큼 멀어지면 사라진다

const FELLED := 2.3              ## 이만큼 세게 맞으면 고블린은 나가떨어진다
const DOWN_TIME := 1.5
const LEAP := [2.3, 3.7]         ## 고블린이 이 사이의 거리에서는 가끔 뛰어들며 내려친다
const LEAP_EVERY := 5.0
const DOOMED := {"goblin": 0.60, "troll": 0.26, "husk": 0.40, "warden": 0.10, "bandit": 0.42, "pike": 0.45, "archer": 0.60, "chief": 0.14}      ## 비틀거릴 때 이만큼도 남지 않았으면 마무리할 수 있다
## 맞은 곳: [깊이, 버티는 힘을 깎는 만큼]
const PARTS := {"head": [1.25, 1.35], "body": [1.0, 1.0], "legs": [0.85, 1.0]}
const LIMP := 4.5                ## 다리를 맞고 절뚝거리는 시간
const KNEE := 4.2                ## 다리를 이만큼 맞으면 돌트롤이 무릎을 꿇는다
const RAM := [4.6, 9.5]          ## 돌트롤이 이 사이의 거리에서는 가끔 어깨로 들이받으러 달려온다
const RAM_FAST := 6.4
const RAM_FAR := 1.9             ## 달려가는 가장 긴 시간
const POUND := 3.5               ## 땅을 내리찍은 울림이 닿는 거리
const THROW := [3.0, 11.0]       ## 차례를 기다리는 고블린이 돌을 던지는 거리
const SPLIT := [5.2, 10.5]       ## 돌트롤이 이 사이의 거리에서는 가끔 땅을 내리쳐 돌기둥을 줄지어 보낸다
## 막기: [이만큼 이어 맞으면 막는다, 막을 가능성, 막는 시간]. 힘껏 치거나 기술로 치면 무너지고, 옆이나 뒤는 막지 못한다
const WARDS := {"goblin": [2.0, 0.40, 1.5], "troll": [4.0, 0.55, 1.8], "husk": [2.0, 0.80, 1.8], "pike": [2.0, 0.70, 1.5], "chief": [3.0, 0.85, 1.6], "risen_spear": [2.0, 0.60, 1.5]}
const WARD_WIDE := 1.1           ## 막아 주는 쪽의 반 너비(라디안)
const THROUGH := 0.12            ## 막혀도 스미는 만큼
const BROKEN := 1.9              ## 막은 것이 무너져 비틀거리는 시간
## 때리는 척할 가능성. 치켜들었다가 거두고, 한 박자 뒤에 빠르게 친다
const FEINTS := {"goblin": 0.10, "troll": 0.16, "husk": 0.20, "bandit": 0.20, "pike": 0.24, "chief": 0.30, "warden": 0.20, "risen_shield": 0.16, "risen_spear": 0.20, "gatekeeper": 0.16}
const FEINT_AT := 0.62
const AGAIN := 0.4               ## 돌트롤이 내려친 다음 곧바로 한 번 더 휩쓸 가능성

## idle 제자리, alarm 알아채고 소리 지름, chase 쫓음, swing 휘두름, ram 들이받으러 달려옴, recover 숨 고름, daze 비틀거림, down 나가떨어짐, flee 달아남, back 돌아감, dead
var state := "idle"
var band: Node                   ## 무리. may_attack(brute), alarm(brute), is_broken()에 답한다
var kind := "goblin"
var hp := 1.0
var body := _make_body()

var _k: Dictionary
var _player: Node3D
var _solid := AnimatableBody3D.new()
var _shape := CollisionShape3D.new()
var _feet := AudioStreamPlayer3D.new()
var _smoke := CPUParticles3D.new()
var _post := Vector3.ZERO
var _post_yaw := 0.0
var _time := 0.0
var _wait := 0.0
var _seen := 0.0                 # 얼마나 알아챘는가 0~1
var _lost := 0.0                 # 보지 못한 시간
var _strain := 0.0               # 버티는 힘을 깎아 먹은 만큼
var _swing := ""
var _side := 1.0                 # 도는 쪽
var _around := 0.0               # 나무를 비켜 가는 쪽
var _look := 0.0
var _chat := 3.0
var _dazed := 0.0
var _was_striking := false
var _leaping := false            # 뛰어들며 내려치는 중
var _leap_wait := 2.0
var _chained := false            # 이어서 휘두르는 중
var _part := "body"              # 이번에 맞은 곳. 한 번 맞을 때마다 잊는다
var _limp := 0.0                 # 절뚝거리는 남은 시간
var _knee := 0.0                 # 다리에 쌓인 상처
var _ram_wait := 5.0
var _split_wait := randf_range(3.0, 7.0)
var _splitting := false          # 멀리까지 땅을 가르는 중
var _ram_hit := false
var _throw_wait := randf_range(2.0, 6.0)
var _pestered := 0.0             # 가볍게 이어 맞은 횟수. 쌓이면 무기를 세워 막는다
var _ward := 0.0                 # 막고 있을 남은 시간
var _wards := 0                  # 이번에 막아 낸 횟수
var _rung := false               # 방금 무기에 걸렸다
var _feint := false              # 때리는 척만 하려 한다
var hard := 1.0                  ## 여느 것보다 단단한 만큼
var _spot: Spot
var _searched := false
var _prey: Object                  # 플레이어 대신 노리는 동료나 맞은편 병사. 없으면 플레이어를 노린다
var _weigh := 0.0                # 누구를 노릴지 다시 따질 때까지


func _init(what := "goblin") -> void:
	kind = what
	_k = KINDS[kind]
	hp = _k.hp
	name = kind.capitalize()


## 여느 것보다 센 놈으로 만든다. 장면에 넣기 전에 부른다
func harden(much: float) -> void:
	hard = much
	_k = _k.duplicate(true)
	_k.hp *= much
	_k.poise *= minf(lerpf(1.0, much, 0.5), 2.4)
	for swing: String in _k.hurt:
		_k.hurt[swing] *= minf(lerpf(1.0, much, 0.35), 1.5)
	hp = _k.hp


## 이름표와 레벨, 맞았을 때의 말을 고르는 이름
func title() -> String:
	return kind


func _make_body() -> GoblinBody:
	return GoblinBody.new()


func _say(act: String, louder := 0.0) -> void:
	body.speak(VOICES[kind][act].pick_random(), louder)


## 싸움이 이어질 수 있는 자리인가. 고블린과 트롤은 마을과 실내로 따라 들어오지 않는다
func _is_hunting_ground(at: Vector3) -> bool:
	return Indoors.of(at) == Indoors.now() if Indoors.of(at) in VillageRoom.DENS else Forest.is_outside(at) and not Place.is_indoors(at)


## 제자리에서 이보다 멀리는 쫓지 않는다
func _leash() -> float:
	return LEASH


## 몸을 입고 그 자리에 선다. 장면에 넣은 다음에 부른다
func setup(weapon: String, look: float, at: Vector3, yaw: float) -> void:
	position = at
	rotation.y = yaw
	_post = at
	_post_yaw = yaw
	add_child(body)
	body.setup(kind, weapon, look)
	body.struck.connect(_on_struck)
	body.body.walk.stepped.connect(_on_step)
	body.body.walk.stand_at(at, yaw)


func _ready() -> void:
	for group: String in ["beasts", "windblown", "listeners", "brutes"]:
		add_to_group(group)
	var capsule := CapsuleShape3D.new()
	capsule.radius = _k.girth * 0.8
	capsule.height = _k.height
	_shape.shape = capsule
	_shape.position.y = _k.height * 0.5 + 0.05
	_solid.sync_to_physics = false
	_solid.add_child(_shape)
	add_child(_solid)
	_feet.unit_size = 2.5 if kind == "goblin" else 8.0
	_feet.max_distance = 20.0 if kind == "goblin" else 60.0
	_feet.volume_db = -8.0 if kind == "goblin" else 0.0
	add_child(_feet)
	_side = 1.0 if randf() < 0.5 else -1.0
	_wait = randf_range(1.0, 8.0)
	_chat = randf_range(2.0, 12.0)


func is_hunting() -> bool:
	return state in ["alarm", "chase", "swing", "ram", "recover", "daze", "down"]


## 싸울 자세로 서 있는가
func _in_fight() -> bool:
	return is_hunting()


func is_out() -> bool:
	return state in ["flee", "dead"]


## 불을 겨눌 자리
func chest() -> Vector3:
	return global_position + Vector3(0, _k.tall, 0)


## 얼마나 센 상대인가. 센 상대에게서 더 배운다
func might() -> float:
	return {"goblin": 1.0, "archer": 1.2, "pike": 1.4, "bandit": 1.5, "husk": 1.6, "troll": 2.6}.get(kind, 3.4)


## 무엇으로 되어 있는가. 칼이 닿을 때의 소리와 불꽃이 갈린다
func made_of() -> String:
	return "flesh"


## 얼마나 곧 맞을 참인가 0~1
func threat() -> float:
	if state == "ram":
		return clampf(1.25 - (_gap().length() - _k.girth) / 3.5, 0.0, 1.0) if _prey == null else 0.0
	if state == "swing" and _swing in ["throw", "shot"]:
		return body.windup() * 0.5
	return body.windup() if state == "swing" and _prey == null and _gap().length() < _k.reach + (2.4 if _leaping else 0.7) else 0.0


## 비틀거리거나 나가떨어져 막지 못한다
func is_open() -> bool:
	return state in ["daze", "down"]


## 비틀거리고 있고, 얼마 버티지 못한다
func doomed() -> bool:
	return is_open() and hp > 0.0 and hp <= _k.hp * DOOMED[kind]


## 마무리 일격을 맞을 때까지 꼼짝 못 한다
func pinned(time: float) -> void:
	if state == "daze":
		_dazed = maxf(_dazed, _time + time)
	elif state == "down":
		_time = minf(_time, 0.0)


func slain_by(from: Vector3) -> void:
	if state != "dead":
		hp = minf(hp, 0.01)          # 한 번에 잃는 몫에 걸리지 않게 한다
		_take(hp + 1.0, from, 0.0)


## 눈길이 몸의 어디를 지나는지, 무기가 어느 쪽으로 미는지. cut 바로 앞에 부른다
func aimed(from: Vector3, way: Vector3, push: Vector3) -> void:
	var out := maxf(_flat(global_position - from).length() - _k.girth, 0.3)
	var high: float = (from.y + way.y / maxf(_flat(way).length(), 0.2) * out - global_position.y) / _k.height
	_part = "body" if state == "down" else "head" if high > 0.80 and high < 1.12 else "legs" if high < 0.38 else "body"
	body.take_blow(_part, push)


func smoulder() -> void:
	_puff_smoke()


## 방패에 떠밀렸다
func shoved(from: Vector3, power: float) -> void:
	if state == "dead" or state == "down":
		return
	if state in ["idle", "back"]:
		notice()
	if kind == "goblin" or body.windup() > 0.0 and body.windup() < 0.6:
		_reel(from, 1.1 * power)
		_walk().slide = _flat(global_position - from).normalized() * (4.0 if kind == "goblin" else 1.2)
	else:
		_strain += 1.6 * power
		body.shaken = maxf(body.shaken, 0.4)


## 터진 빛에 눈이 멀었다
func dazzled(from: Vector3, power: float) -> void:
	if state != "dead" and state != "down":
		_reel(from, _k.parried * 1.35 * power)


func girth() -> float:
	return _k.girth + 0.2


func wind_at() -> Vector3:
	return chest() if state != "dead" else Vector3.INF


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
		return
	if _walk() == null:          # 몸이 아직 다 만들어지지 않았다
		return
	_time += delta
	_strain = maxf(_strain - delta * 0.6, 0.0)
	_pestered = maxf(_pestered - delta * 0.45, 0.0)
	if _ward > 0.0 and state != "chase":
		_ward = 0.0
	body.warding = _ward > 0.0
	_limp = maxf(_limp - delta, 0.0)
	_knee = maxf(_knee - delta * 0.12, 0.0)
	var away := _player_gap().length()
	_choose_prey(delta)
	body.body.lag = 0 if away < 16.0 else 1 if away < 32.0 else 3
	match state:
		"idle": _idle(delta)
		"alarm": _alarm()
		"chase": _chase(delta)
		"swing": _swinging(delta)
		"ram": _ramming(delta)
		"recover": _recover(delta)
		"daze": _daze()
		"down": _lie()
		"flee": _flee()
		"back": _go_back(delta)
		"dead": return
		_: _other(delta)
	body.guard = move_toward(body.guard, float(_in_fight()), delta * 3.0)
	body.body.looking = _in_fight()
	body.body.target = _mark_eye()
	body.lean()
	_keep_clear(delta)


## 물려받은 것이 더한 상태
func _other(_delta: float) -> void:
	pass


func _begin(next: String) -> void:
	if state in ["swing", "ram"] and next != state:
		band.leave_attack(self)
	if state == "ram" and next != "ram":
		body.charge = 0.0
	state = next
	_time = 0.0


func _gap() -> Vector3:
	return _flat(_mark() - global_position)


func _player_gap() -> Vector3:
	return _flat(_player.global_position - global_position)


## 노리는 상대가 있는 자리
func _mark() -> Vector3:
	return _player.global_position if _prey == null else _prey.at()


func _mark_eye() -> Vector3:
	return _player.eye_position() if _prey == null else _prey.eyes()


## 가깝고, 앞을 막아서고, 방금 때린 사람을 노린다. 휘두르는 동안에는 바꾸지 않는다
func _choose_prey(delta: float) -> void:
	if _prey != null and not _prey.can_be_hit():
		_prey = null
	_weigh -= delta
	if _weigh > 0.0 or state not in ["chase", "recover"]:
		return
	_weigh = randf_range(0.8, 1.6)
	var friend := Company.fighting()
	if friend == null or absf(friend.at().y - global_position.y) > 3.0 or not _is_hunting_ground(friend.at()):
		_prey = null
		return
	var to_friend := _flat(friend.at() - global_position).length() - friend.lure()
	var to_player := _player_gap().length()
	_prey = friend if to_friend + (0.0 if _prey != null else 0.8) < to_player + (0.8 if _prey != null else 0.0) else null


## 동료에게 맞고 그쪽으로 돌아선다
func turn_on(friend: Object) -> void:
	if state != "swing" and state != "dead" and _is_hunting_ground(friend.at()):
		_prey = friend
		_weigh = randf_range(1.5, 3.0)


func _walk() -> PersonWalk:
	return body.body.walk


## 제자리를 어슬렁거리며 중얼거린다
func _idle(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		_wait = randf_range(5.0, 14.0)
		_walk().speed = _k.walk
		if _flat(global_position - _post).length() > 0.6:
			_walk().go([_post] as Array[Vector3])
		elif randf() < 0.6:
			_walk().go([_post + Vector3(randf_range(-1.8, 1.8), 0, randf_range(-1.8, 1.8))] as Array[Vector3])
	if not _walk().is_going() and _flat(global_position - _post).length() < 0.5:
		_walk().face(global_position + Vector3(sin(_post_yaw), 0, cos(_post_yaw)))
	_chat -= delta
	if _chat <= 0.0:
		_chat = randf_range(6.0, 16.0)
		_say("mutter", -7.0)
	_watch(delta)


## 보이는 만큼 조금씩 알아챈다
func _watch(delta: float) -> void:
	if absf(_player.global_position.y - global_position.y) > 4.0:       # 발밑의 지하에 있는 사람은 모른다
		return
	var way := _player_gap()
	var away := way.length()
	var clear: float = 0.0
	if away < _reach_of_sight() and _can_see():
		clear = 1.8 - 1.4 * away / _reach_of_sight()
		if way.normalized().dot(_ahead()) < 0.15:
			clear = 1.4 if away < _k.near else 0.0
	if clear == 0.0 and away < 7.0 and Vector2(_player.velocity.x, _player.velocity.z).length() > 2.4:     # 뛰는 발소리
		clear = 0.9
		if _seen > 0.35:
			_walk().stop()
			_walk().face(_player.global_position)
	_seen = clampf(_seen + (clear if clear > 0.0 else -0.35) * delta, 0.0, 1.0)
	if _seen >= 1.0:
		notice()


func _reach_of_sight() -> float:
	var dark := smoothstep(0.35, 0.8, Day.night)
	return _k.sight * lerpf(1.0, 1.15 if _player.find_child("LightSpell", true, false).lit else 0.55, dark)


func _can_see() -> bool:
	if _player.wounds.fallen or not _is_hunting_ground(_mark()):
		return false
	var query := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, _k.height * 0.85, 0), _mark_eye())
	query.exclude = _others() + [_player.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


## 플레이어를 알아챘다. first면 소리 질러 무리를 부른다
func notice(first := true) -> void:
	if state not in ["idle", "back"]:
		return
	_seen = 1.0
	_lost = 0.0
	_walk().stop()
	_begin("alarm")
	_wait = randf_range(0.7, 1.0) if first else randf_range(0.3, 1.1)
	if first:
		_say("shout", 5.0)
		band.alarm(self)


func _alarm() -> void:
	_walk().face(_mark())
	if _time > _wait + (0.9 if kind != "goblin" else 0.0):
		_begin("chase")


func _chase(delta: float) -> void:
	var way := _gap()
	var away := way.length()
	_lost = 0.0 if away < 26.0 and _can_see() else _lost + delta
	if _lost > LOSE or _flat(global_position - _post).length() > _leash() or _player.wounds.fallen or not _is_hunting_ground(_mark()) or Deep.holds(_mark()) != Deep.holds(global_position):
		_give_up()
		return
	if _ward > 0.0:
		_hold_ward(delta, way, away)
		return
	_dodge_blade(way, away)
	_press(delta, way, away)
	_chatter(delta)


## 무기를 세운 채 마주 보고 버틴다. 다 버티면 곧바로 되친다
func _hold_ward(delta: float, way: Vector3, away: float) -> void:
	_walk().stop()
	_walk().face(_mark())
	_glide(way.normalized().cross(Vector3.UP) * _side * 0.35 + way.normalized() * clampf(away - _k.reach * 0.8, -0.6, 0.6), delta)
	_ward -= delta
	if _ward <= 0.0 and away < _k.reach + 0.6 and band.may_attack(self):
		_strike_back()


func _strike_back() -> void:
	_ward = 0.0
	_pestered = 0.0
	body.warding = false
	_attack()
	_feint = false
	body.hasten(0.30)


## 이어 맞다가 막기로 마음먹는다
func _think_ward() -> void:
	var how: Array = WARDS.get(title(), [])
	if how.is_empty() or _pestered < how[0] or _prey != null or state not in ["chase", "recover", "alarm", "daze"]:
		return
	_pestered = 0.0
	if randf() > how[1] * (1.0 if hard > 1.0 or kind != "goblin" else 0.7):
		return
	_begin("chase")
	_ward = how[2]
	_wards = 0


## 세운 무기에 걸리는가
func _is_warded(from: Vector3) -> bool:
	return _ward > 0.0 and state == "chase" and absf(_off(_flat(from - global_position))) < WARD_WIDE


## 막는 중에 맞았다. 힘껏 친 것이면 무너지고 참을 돌려준다
func _meet(from: Vector3, power: float, heavy: bool) -> bool:
	if heavy:
		_ward = 0.0
		_feet.global_position = chest()
		_feet.stream = load("res://guild/sounds/bash.ogg")
		_feet.play()
		_reel(from, BROKEN)
		return true
	_rung = true
	_wards += 1
	_ward = maxf(_ward, 0.5)
	_walk().slide = _flat(global_position - from).normalized() * 0.9
	hp = maxf(hp - Foe.bear(self, power * THROUGH, _k.hp), 0.05)
	_teach_ward()
	if _wards >= 2 and band.may_attack(self):
		_strike_back()
	return false


func _teach_ward() -> void:
	var book := get_tree().get_first_node_in_group("notebook")
	if book == null or book.notes.learned.has("ward"):
		return
	get_tree().call_group("notebook", "learn", "ward")
	get_tree().call_group("notice", "tell", "무기를 세워 막는다. 길게 눌러 힘껏 치거나, 옆으로 돌아가자.")


## 다가가고, 차례를 기다리고, 덤빌 때를 고른다
func _press(delta: float, way: Vector3, away: float) -> void:
	if band.may_attack(self) and away < _k.reach * 0.96 and absf(_off(way)) < 0.5 and absf(_mark().y - global_position.y) < 1.2:
		_attack()
		return
	_leap_wait -= delta
	if kind == "goblin" and _leap_wait < 0.0 and band.may_attack(self) and away > LEAP[0] and away < LEAP[1] and absf(_off(way)) < 0.3 and _can_see():
		_leap_wait = LEAP_EVERY * randf_range(0.7, 1.5)
		if randf() < 0.6:
			_attack("chop")
			_leaping = true
			return
	var turn := band.may_attack(self) as bool
	_ram_wait -= delta
	if kind == "troll" and turn and _ram_wait < 0.0 and _limp <= 0.0 and away > RAM[0] and away < RAM[1] and absf(_off(way)) < 0.35 and _can_see() and not _is_shut(global_position + Vector3(0, 0.9, 0), way.normalized(), away - 0.8):
		_ram_wait = randf_range(8.0, 14.0)
		_begin_ram()
		return
	_split_wait -= delta
	if kind == "troll" and turn and _split_wait < 0.0 and away > SPLIT[0] and away < SPLIT[1] and absf(_off(way)) < 0.35 and _can_see() and absf(_mark().y - global_position.y) < 1.5:
		_split_wait = randf_range(9.0, 15.0)
		_attack("pound")
		_splitting = true
		return
	if not turn and away < _k.ring + 1.2:
		_circle(delta, way, away)
	elif turn and away < _k.reach * 0.96:
		_walk().stop()
		_walk().face(_mark())
	else:
		_run_to(_mark() + way.normalized() * 3.0, _k.run * (1.0 if away > 3.0 else 0.8), delta)


## 차례가 아닐 때는 둘레를 돌며 틈을 본다
func _circle(delta: float, way: Vector3, away: float) -> void:
	_walk().stop()
	_walk().face(_mark())
	if fmod(_time, 2.6) < delta and randf() < 0.45:
		_side = -_side
	_throw_wait -= delta
	if kind == "goblin" and _prey == null and _throw_wait < 0.0 and away > THROW[0] and away < THROW[1] and absf(_off(way)) < 0.4:
		_throw_wait = randf_range(4.5, 9.0)
		if _can_see():
			_attack("throw")
			return
	var out := way.normalized()
	if _prey == null and band.has_method("may_flank") and band.may_flank(self):      # 한 명은 등 뒤로 돌아간다
		var eye: Vector3 = -_player.global_basis.z * Vector3(1, 0, 1)
		var back := eye.signed_angle_to(-out, Vector3.UP)
		if absf(back) < 2.3:
			_side = signf(back) if absf(back) > 0.05 else _side
			_glide(out.cross(Vector3.UP) * _side * 2.7 + out * clampf(away - _k.ring, -1.0, 1.0) * 1.2, delta)
			return
	_glide(out.cross(Vector3.UP) * _side * 0.75 + out * clampf(away - _k.ring, -1.0, 1.0) * 1.2, delta)


## 보는 쪽은 그대로 두고 그 빠르기로 옮긴다
func _glide(speed: Vector3, delta: float) -> void:
	_walk().slide = _walk().slide.lerp(speed, 1.0 - exp(-9.0 * delta))


## 칼을 휘두르려 하면 가끔 뒤로 뛴다
func _dodge_blade(way: Vector3, away: float) -> void:
	var striking: bool = _prey == null and _player.blade.is_striking()
	if striking and not _was_striking and kind == "goblin" and away < 2.3 and randf() < 0.3:
		_walk().slide = -way.normalized() * 5.0
	_was_striking = striking


func _attack(how := "") -> void:
	if how not in ["throw", "shot"]:               # 멀리서 던지는 것은 둘까지만 덤비는 차례에 들지 않는다
		band.join_attack(self)
	_walk().stop()
	_leaping = false
	_splitting = false
	_swing = how if how else _pick_swing()
	_begin("swing")
	body.swing(_swing)
	_say("bark", 2.0)
	_feint = how == "" and not _chained and _prey == null and randf() < FEINTS.get(title(), 0.0) * (1.0 if hard > 1.0 or kind != "goblin" else 0.0)


func _pick_swing() -> String:
	var luck := randf()
	if kind == "troll" and luck < (0.45 if _gap().length() < 1.9 else 0.14):
		return "pound"               # 바짝 붙은 것은 땅을 울려 떼어 낸다
	if kind == "husk" and luck < 0.32:
		return "stab"
	return "chop" if randf() < 0.55 else "sweep"


## 고개를 숙이고 어깨로 들이받으러 온다. 달리는 동안에는 거의 돌지 못하니 옆으로 비키면 지나쳐 간다
func _begin_ram() -> void:
	band.join_attack(self)
	_walk().stop()
	_ram_hit = false
	_begin("ram")
	_say("shout", 4.0)


func _ramming(delta: float) -> void:
	const BRACE := 0.75          # 발을 구르며 겨누는 동안
	body.charge = move_toward(body.charge, 1.0, delta * 2.6)
	if _time < BRACE:
		_walk().face(_mark())
		return
	if _feet.stream == null or not _ram_hit and _time - delta < BRACE:
		_feet.stream = load("res://guild/sounds/dash.ogg")
		_feet.play()
	var way := _ahead()
	_walk().face(global_position + way.rotated(Vector3.UP, clampf(_off(_gap()), -0.35, 0.35) * delta * 1.2))
	_glide(way * RAM_FAST, delta)
	_player.quake(0.010 * clampf(1.4 - _player_gap().length() / 8.0, 0.0, 1.0))
	if not _ram_hit and _gap().length() < _k.girth + 0.95 and absf(_off(_gap())) < 1.0 and absf(_mark().y - global_position.y) < 1.4:
		_ram_hit = true
		if _prey != null:
			_prey.struck_by_beast(self, _k.hurt.ram)
		else:
			_player.wounds.hurt(_k.hurt.ram, chest(), title(), self)
		if state != "ram":           # 방패로 받아 쳐 냈다
			return
		_wait = 0.9
		_begin("recover")
	elif _is_shut(global_position + Vector3(0, 0.9, 0), way, 1.1):      # 나무나 바위에 제 머리를 박았다
		_player.quake(0.05)
		_feet.stream = load("res://guild/sounds/slam.ogg")
		_feet.play()
		hp = maxf(hp - 2.0, 0.5)
		_say("hurt", 5.0)
		_reel(global_position + way, 2.6)
	elif _time > BRACE + RAM_FAR:
		_wait = 1.3                  # 지나쳐 가서 숨을 고른다
		_begin("recover")


func _throw() -> void:
	var stone := ThrownStone.new()
	get_parent().add_child(stone)
	stone.fly(body.palm(), _mark_eye() - Vector3(0, 0.35, 0), _k.hurt.throw, self, _player)
	body.speak("goblin_laugh", -2.0)


func _swinging(delta: float) -> void:
	var wound := body.windup()
	if _feint and wound > FEINT_AT:      # 거두고 곧바로 다시 친다
		_feint = false
		_chained = true
		body.hold_back()
		_begin("chase")
		_attack(_pick_swing())
		body.hasten(0.22)
		return
	var planted := _swing in ["throw", "pound", "shot"]      # 선 자리에서 한다
	if wound > 0.0 and wound < 0.8:       # 내려치기 바로 전에는 더 따라 돌지 못한다. 옆으로 비키면 빗나간다
		_walk().face(_mark())
		var away := _gap().length()
		if wound > 0.45 and away > _k.reach * 0.75 and not planted:
			_glide(_ahead() * (7.5 if _leaping else 1.8), delta)
	elif wound > 0.0:
		_walk().face(global_position + _ahead())
		if _leaping and _gap().length() > _k.reach * 0.7:
			_glide(_ahead() * 7.5, delta)
	if not body.is_swinging():
		var more := _follow_up()
		if more:
			_chained = true
			_begin("chase")
			_attack(more)
			return
		_chained = false
		_wait = randf_range(_k.pause[0], _k.pause[1])
		_side = 1.0 if randf() < 0.5 else -1.0
		_begin("recover")


## 휘두른 다음 곧바로 이어서 칠 것. 없으면 빈 글
func _follow_up() -> String:
	if _chained:
		return ""
	if kind == "troll" and _swing == "chop" and _gap().length() < _k.reach + 1.2 and randf() < AGAIN:
		return "sweep"
	if kind == "goblin" and _swing == "sweep" and _gap().length() < _k.reach + 0.5 and randf() < 0.5:      # 되돌려 한 번 더 친다
		return "back"
	return ""


func _on_struck() -> void:
	if state != "swing":
		return
	if _swing in ["throw", "shot"]:
		_throw()
		return
	_feet.global_position = global_position + _ahead() * _k.reach
	var way := _gap()
	if _swing == "pound":
		_pound(way)
		return
	var wide := 0.55 if _swing in ["chop", "stab", "jab", "leap"] else 1.05
	if kind == "troll":
		_player.quake(0.030 * clampf(1.6 - _player_gap().length() / 8.0, 0.0, 1.0))
		if _swing == "chop":
			_feet.stream = load("res://guild/sounds/slam.ogg")
			_feet.play()
	if way.length() > _k.reach + 0.15 or absf(_off(way)) > wide or absf(_mark().y - global_position.y) > 1.4:
		return
	if _prey != null:
		_prey.struck_by_beast(self, _k.hurt[_swing] * randf_range(0.9, 1.1))
	elif not _player.wounds.fallen:
		_player.wounds.hurt(_k.hurt[_swing] * randf_range(0.9, 1.1), chest(), title(), self)
		if _player.wounds.fallen and kind == "goblin":
			body.speak("goblin_laugh", 3.0)


## 땅이 울려 둘레가 모두 흔들린다. 등 뒤도 안전하지 않다
func _pound(way: Vector3) -> void:
	_feet.global_position = global_position
	_feet.stream = load("res://guild/sounds/stomp.ogg")
	_feet.play()
	_player.quake(0.07 * clampf(1.5 - _player_gap().length() / 7.0, 0.0, 1.0))
	_kick_dust()
	if _splitting:
		_split_ground()
	if way.length() > POUND or absf(_mark().y - global_position.y) > 1.2:
		return
	var much: float = _k.hurt.pound * lerpf(1.0, 0.45, way.length() / POUND)
	if _prey != null:
		_prey.struck_by_beast(self, much)
	else:
		_player.wounds.hurt(much, chest(), title(), self)


## 내리친 자리에서 돌기둥이 사람 쪽으로 줄지어 솟는다. 옆으로 비키면 된다
func _split_ground() -> void:
	var line := GroundBurst.line(get_parent(), global_position + _ahead() * 1.2, _ahead(), 10, "stone", 0.95, [_player.get_rid()])
	line.catches(_player, _k.hurt.pound * 0.8, kind, self)


## 휘두른 다음 한 걸음 물러나 숨을 고른다. 이때가 빈틈이다
func _recover(delta: float) -> void:
	var way := _gap()
	_walk().face(_mark())
	if kind == "goblin" and way.length() < _k.ring and _time > 0.25:
		_glide(-way.normalized() * 1.1 + way.normalized().cross(Vector3.UP) * _side * 0.5, delta)
	if _time > _wait:
		_begin("chase")


func _daze() -> void:
	if _time > _dazed:
		body.kneel = 0.0
		if kind == "goblin" and band.is_broken() and randf() < 0.6:
			_run_away()
		else:
			_begin("chase")
			_think_ward()


## 세게 맞아 나가떨어졌다
func _topple(from: Vector3) -> void:
	_begin("down")
	body.stagger(from, 1.0)
	body.guard = 0.0
	var way := _flat(from - global_position)
	_walk().stop()
	_walk().slide = -way.normalized() * 4.2
	_walk().fall_toward(_walk().clear_way(atan2(way.x, way.z)))
	body.body.looking = false
	body.body.nimble = 1.9
	body.body.fall()
	get_tree().create_timer(0.42).timeout.connect(func() -> void:
		_feet.global_position = global_position
		_feet.stream = load("res://guild/sounds/topple.ogg")
		_feet.play())


func _lie() -> void:
	if _time > DOWN_TIME and body.body.fallen:
		body.body.rise()
		_walk().rise()
	elif _time > DOWN_TIME and not body.body.is_lying():
		_dazed = 0.35
		_begin("daze")


## 무리가 무너지면 달아난다
func _run_away() -> void:
	body.speak("goblin_flee", 3.0)
	_begin("flee")


func _flee() -> void:
	var way := _player_gap()
	_run_to(global_position - way.normalized().rotated(Vector3.UP, 0.35 * _side) * 6.0, _k.run * 1.15, get_process_delta_time())
	if way.length() > FLED or _time > 14.0 and not _can_see():
		gone.emit(false)
		queue_free()


func _give_up() -> void:
	_seen = 0.0
	_prey = null
	_begin("back")
	if kind == "goblin":
		body.speak("goblin_laugh", 0.0)


func _go_back(delta: float) -> void:
	_run_to(_post, _k.walk * 1.5, delta)
	if _time > 2.0:
		_watch(delta)
	if _flat(global_position - _post).length() < 0.5:
		_walk().stop()
		_begin("idle")


## 그곳으로 간다. 나무가 가로막으면 옆으로 돌아간다
func _run_to(goal: Vector3, speed: float, delta: float) -> void:
	_look -= delta
	if _look > 0.0 and _walk().is_going():
		return
	_look = 0.16
	var way := _flat(goal - global_position)
	var ahead := way.normalized()
	var from := global_position + Vector3(0, 0.7, 0)
	if _is_shut(from, ahead, minf(way.length(), 2.6)):
		if _around == 0.0:
			_around = 1.0 if randf() < 0.5 else -1.0
		for turn: float in [0.5, 0.9, 1.3]:
			var beside := ahead.rotated(Vector3.UP, turn * _around)
			if not _is_shut(from, beside, 2.0):
				ahead = beside
				break
			beside = ahead.rotated(Vector3.UP, -turn * _around)
			if not _is_shut(from, beside, 2.0):
				_around = -_around
				ahead = beside
				break
		way = ahead * 4.0
	else:
		_around = 0.0
	_walk().speed = speed * (0.55 if _limp > 0.0 else 1.0)
	_walk().go([global_position + way] as Array[Vector3])


func _is_shut(from: Vector3, way: Vector3, far: float) -> bool:
	var side: Vector3 = way.cross(Vector3.UP) * _k.girth * 0.9
	for shift: Vector3 in [side, -side]:
		var query := PhysicsRayQueryParameters3D.create(from + shift, from + shift + way * far)
		query.exclude = _others() + [_player.get_rid()]
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		if hit and hit.normal.y < 0.6:
			return true
	return false


func _others() -> Array[RID]:
	var out: Array[RID] = []
	for one: Brute in get_tree().get_nodes_in_group("brutes"):
		out.append(one._solid.get_rid())
	return out


## 나무와 바위, 동료와 플레이어의 몸을 뚫고 들어가지 않는다
func _keep_clear(delta: float) -> void:
	if _player_gap().length() > 40.0:
		return
	var push := Vector3.ZERO
	for one: Brute in get_tree().get_nodes_in_group("brutes"):
		if one == self or one.state == "dead":
			continue
		var way := _flat(global_position - one.global_position)
		var room: float = _k.girth + one._k.girth + 0.25
		if way.length() < room:
			push += (way.normalized() if way.length() > 0.01 else Vector3.RIGHT) * (room - way.length()) * 6.0 * delta
	var from_player := -_player_gap()
	if from_player.length() < _k.girth + 0.42:
		push += from_player.normalized() * (_k.girth + 0.42 - from_player.length()) * 10.0 * delta
	var ball := SphereShape3D.new()
	ball.radius = _k.girth
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = ball
	query.transform.origin = global_position + Vector3(0, _k.girth + 0.42, 0)
	query.exclude = _others() + [_player.get_rid()]
	var hit := get_world_3d().direct_space_state.get_rest_info(query)
	if hit and absf(hit.normal.y) < 0.6:
		var out := _flat(global_position - hit.point)
		if out.length() > 0.01 and out.length() < _k.girth:
			push += out.normalized() * (_k.girth - out.length())
	global_position += push.limit_length(0.25)
	if Wilds.heights != null and Wilds.holds(global_position):       # 비탈에서 밀려 땅속으로 들어가지 않는다
		global_position.y = maxf(global_position.y, Wilds.height(global_position.x, global_position.z) - 0.05)


## 소리를 들었다. 자리를 지키던 중이면 그쪽을 살피러 간다
func hear(at: Vector3, loud: float) -> void:
	if state != "idle" or _flat(at - global_position).length() > loud:
		return
	_seen = maxf(_seen, 0.6)
	_wait = 7.0
	_walk().speed = _k.walk
	_walk().go([global_position + _flat(at - global_position) * 0.6] as Array[Vector3])


## 칼에 베였다. 살이 드러나 깊이 베였으면 참
func cut(from: Vector3, power: float, heavy: bool) -> bool:
	if state == "dead":
		return true
	if state in ["idle", "back"]:       # 모르고 있다가 맞으면 더 아프다
		power *= 2.0
	elif state == "daze" and _dazed > 1.0 or state == "down":
		power *= 1.4
	var part := _part
	_part = "body"
	_rung = false
	if _is_warded(from) and not _meet(from, power, heavy):
		return false
	power *= PARTS[part][0]
	if part == "legs" and kind != "goblin":
		_knee += power * (1.4 if heavy else 1.0)
	if part == "legs":
		_limp = LIMP
	var fell := heavy and kind == "goblin" and power >= FELLED * (0.7 if part == "legs" else 1.0) and state != "down"
	_take(power, from, power * (1.5 if heavy else 1.0) * PARTS[part][1])
	if fell and state != "dead":
		_topple(from)
	elif state != "dead" and _knee > KNEE:
		_drop_to_knee(from)
	elif part == "head" and state == "daze":
		_dazed += 0.25               # 머리를 맞으면 더 오래 비틀거린다
	if not heavy and _flat(from - global_position).length() < 5.0:
		_pestered += 1.0
		if state in ["chase", "recover"]:
			_think_ward()
	return kind == "goblin" or state in ["daze", "dead"] or heavy


## 다리가 버티지 못해 무릎을 꿇는다
func _drop_to_knee(from: Vector3) -> void:
	_knee = 0.0
	_strain = 0.0
	_reel(from, 2.4)
	body.kneel = 1.0
	_say("hurt", 5.0)
	_feet.global_position = global_position
	_feet.stream = load("res://guild/sounds/topple.ogg")
	_feet.play()


## 불에 데었다
func burn(from: Vector3, _fire := true) -> void:
	if state == "dead":
		return
	_puff_smoke()
	_take(_k.burn * Foe.burn(self), from, 3.0)


func parried() -> void:
	_reel(_mark(), _k.parried)


## 바람에 밀려난다. 큰 몸은 휘두르던 것만 멈춘다
func blow(from: Vector3, power: float) -> void:
	if state == "dead" or state == "down":
		return
	if state in ["idle", "back"]:
		notice()
	var way := _flat(global_position - from).normalized()
	if kind == "goblin" or body.windup() > 0.0:
		_reel(from, 1.0 * power)
	_walk().slide = way * _k.push * power


func _take(amount: float, from: Vector3, shock: float) -> void:
	hp -= Foe.bear(self, amount, _k.hp)
	if hp <= 0.0:
		_die(from)
		return
	if state in ["idle", "back", "alarm"]:
		_lost = 0.0
		band.alarm(self)
		_begin("chase")
	if _prey != null and state != "swing":        # 때린 쪽으로 돌아선다. 동료가 때렸으면 곧 turn_on이 되돌린다
		_prey = null
		_weigh = randf_range(1.2, 2.4)
	_strain += shock
	if state == "down":
		body.speak("goblin_hurt_%d" % randi_range(1, 2), 3.0)
		return
	_say("hurt", 3.0)
	if _strain > _k.poise and state != "daze" or kind == "goblin":
		_strain = 0.0
		_reel(from, _k.daze)
	else:
		body.shaken = maxf(body.shaken, 0.35)


func _reel(from: Vector3, time: float) -> void:
	if state == "dead" or state == "down":
		return
	_dazed = time
	_walk().stop()
	_begin("daze")
	body.kneel = 0.0
	body.stagger(from, 1.0 if kind == "goblin" or time > 1.0 else 0.6)
	var away := _flat(global_position - from).normalized()
	_walk().slide = (away + body.blow_way() * 0.8).limit_length(1.6) * (2.6 if kind == "goblin" else 0.9)


func _die(from: Vector3) -> void:
	_begin("dead")
	body.guard = 0.0
	body.kneel = 0.0
	body.lean()
	body.drop()
	_last_cry()
	_shape.set_deferred("disabled", true)
	var way := _flat(from - global_position)
	_walk().stop()
	_walk().fall_toward(_walk().clear_way(atan2(way.x, way.z)))
	body.body.looking = false
	body.body.fall()
	gone.emit(true)
	if kind == "troll":
		get_tree().create_timer(1.0).timeout.connect(func() -> void:
			_player.quake(0.05)
			_feet.stream = load("res://guild/sounds/slam.ogg")
			_feet.play())
	await get_tree().create_timer(1.4).timeout
	body.body.lifeless = true
	_spot = Spot.new(Vector3(0, 0.3, 0), 2.1, func() -> String: return "" if _searched else "주머니 뒤지기")
	add_child(_spot)
	_spot.global_position = body.body.chest()
	_spot.used.connect(_search)


func _last_cry() -> void:
	body.speak(kind + "_die", 5.0)


func _search() -> void:
	_searched = true
	Gear.gain({"hide": 2, "scrap": randi_range(1, 3)} if kind == "troll" else {"scrap": randi_range(1, 2), "leather": randi_range(0, 1), "charm": int(randf() < 0.25)})
	var coins := randi_range(5, 8) if kind == "troll" else randi_range(0, 2)
	if coins:
		Purse.gain(coins)
	elif randf() < 0.5:
		var found: String = ["turnip", "carrot", "apple", "onion"].pick_random()
		Bag.put(found)
		get_tree().call_group("notice", "tell", "마을 밭에서 훔친 %s 나왔다." % PersonHarm.with(Bag.name_of(found), "이", "가"))
	else:
		get_tree().call_group("notice", "tell", ["반짝이는 단추 하나와 생선 뼈뿐이다.", "주머니에 조약돌이 가득하다. 색깔별로 모은 것 같다."].pick_random())


func _chatter(delta: float) -> void:
	_chat -= delta
	if _chat <= 0.0:
		_chat = randf_range(2.0, 5.0)
		_say("chat", -2.0)


func _on_step(at: Vector3) -> void:
	if state == "dead" or _player_gap().length() > _feet.max_distance:
		return
	_feet.global_position = at
	_feet.stream = load("res://beasts/sounds/%s_step_%d.ogg" % [_treads(), randi_range(1, 3)])
	_feet.pitch_scale = randf_range(0.92, 1.08)
	_feet.play()
	if kind == "troll" and _player_gap().length() < 9.0:
		_player.quake(0.004)


## 발소리를 빌려 올 짐승
func _treads() -> String:
	return kind


func _puff_smoke() -> void:
	if _smoke.get_parent() == null:
		_smoke.one_shot = true
		_smoke.emitting = false
		_smoke.amount = 14
		_smoke.lifetime = 1.6
		_smoke.explosiveness = 0.5
		_smoke.local_coords = false
		_smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		_smoke.emission_sphere_radius = _k.girth * 0.7
		_smoke.direction = Vector3.UP
		_smoke.gravity = Vector3(0, 0.5, 0)
		_smoke.initial_velocity_min = 0.2
		_smoke.initial_velocity_max = 0.6
		_smoke.color = Color(0.22, 0.19, 0.18)
		_smoke.color_ramp = Speck.fade([[0.0, 0.0], [0.15, 0.4], [1.0, 0.0]])
		_smoke.mesh = Speck.puff(0.3)
		_smoke.position.y = _k.tall
		add_child(_smoke)
	_smoke.restart()


## 내리찍은 자리에서 흙먼지가 둥글게 퍼진다
func _kick_dust() -> void:
	var dust := CPUParticles3D.new()
	dust.one_shot = true
	dust.amount = 26
	dust.lifetime = 1.1
	dust.explosiveness = 1.0
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	dust.emission_ring_axis = Vector3.UP
	dust.emission_ring_radius = 1.5
	dust.emission_ring_inner_radius = 0.7
	dust.emission_ring_height = 0.1
	dust.direction = Vector3.UP
	dust.spread = 35.0
	dust.radial_accel_min = 5.0
	dust.radial_accel_max = 9.0
	dust.gravity = Vector3(0, -0.6, 0)
	dust.initial_velocity_min = 0.4
	dust.initial_velocity_max = 1.1
	dust.color = Color(0.42, 0.36, 0.28)
	dust.color_ramp = Speck.fade([[0.0, 0.0], [0.1, 0.42], [1.0, 0.0]])
	dust.mesh = Speck.puff(0.55)
	add_child(dust)
	dust.position.y = 0.15
	dust.restart()
	dust.finished.connect(dust.queue_free)


func _ahead() -> Vector3:
	return Vector3(sin(_walk().heading()), 0, cos(_walk().heading()))


## 바라보는 쪽에서 그쪽까지 남은 각도
func _off(way: Vector3) -> float:
	return angle_difference(_walk().heading(), atan2(way.x, way.z))


static func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0, v.z)
