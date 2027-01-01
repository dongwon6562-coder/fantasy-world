class_name WoodStump
extends WoodFoe
## 걷는 그루터기. 썩은 숲에서 여느 그루터기처럼 잠들어 있다가, 가까이 지나가면 뿌리를 뽑고 일어난다.
## 느리지만 팔이 길다. 두 팔로 내리찍으면 팔이 땅에 박혀 잠깐 꼼짝 못 한다. 멀리 있으면 땅 밑으로 뿌리를 뻗는다. 마른나무라 불에 잘 탄다.

const WALK := 1.7
const HURT := {"smash": 0.34, "sweep": 0.25, "root": 0.20}

## sleep, wake 일어남, stalk 다가옴, smash 내리찍기, stuck 팔이 박힘, sweep 휘두르기, root 뿌리 뻗기, reel, home, settle 다시 잠듦, dead
var _body := StumpBody.new()
var _dazed := 0.0
var _fire := 0.0                 # 타는 시간
var _blaze: Node3D
var _lamp: OmniLight3D
var _roots := 0.0


func title() -> String:
	return "stump"


func _ready() -> void:
	fights = ["wake", "stalk", "smash", "stuck", "sweep", "root", "reel"]
	_room = 0.62 * _big()
	_far = 42.0
	super()
	_body.big = _big()
	_body.ground = _ground
	_body.sleep = 1.0
	add_child(_body)
	_capsule(0.50 * _big(), 2.0 * _big(), Vector3(0, 1.0 * _big(), 0))
	_body.stepped.connect(func(_at: Vector3) -> void:
		if not _feet.playing:
			_play(_feet, "troll_step_%d" % randi_range(1, 3), -5.0, 1.1))
	_begin("sleep")
	_solid.set_meta("wood", true)


func _big() -> float:
	return 0.92 + 0.07 * (lv - 22)


func made_of() -> String:
	return "shell"


func might() -> float:
	return 2.8


func chest() -> Vector3:
	return global_position + Vector3(0, 1.25 * _big(), 0)


func threat() -> float:
	match state:
		"smash": return clampf((_time - 0.35) / 0.6, 0.0, 1.0) if not _struck and _gap().length() < 4.4 * _big() else 0.0
		"sweep": return clampf((_time - 0.15) / 0.5, 0.0, 1.0) if not _struck and _gap().length() < 4.0 * _big() else 0.0
	return 0.0


func is_open() -> bool:
	return state in ["stuck", "reel"]


func rouse() -> void:
	if state in ["sleep", "settle"]:
		_say("husk_wake", 1.0, 0.72)
		get_tree().call_group("notebook", "learn", "stump")
		_begin("wake", 1.9)
	elif state == "home":
		_begin("stalk")


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
		return
	_time += delta
	_look -= delta
	_wait -= delta
	_roots -= delta
	match state:
		"sleep":
			_put(global_position)
			if _look < 0.0:
				_look = 0.3
				if _gap().length() < 5.2 * _big() and _feels(18.0):
					den.stir(self)
		"wake":
			_face(_player.global_position, smoothstep(0.8, 1.9, _time) * 1.4 * delta)
			_put(global_position)
			if _time > 0.9 and not _struck:
				_struck = true
				_say("troll_roar", 0.0, 0.72)
				_shake(0.02)
				_tell("wake", "그루터기가 뿌리를 뽑고 일어난다. 둘레의 다른 것도 믿을 수 없다.")
			if _time > _until:
				_wait = 0.5
				_begin("stalk")
		"stalk": _stalk(delta)
		"smash": _smash(delta)
		"sweep": _sweep(delta)
		"root": _root(delta)
		"stuck", "reel":
			_put(global_position)
			if _time > _until:
				_wait = randf_range(0.5, 1.0)
				_begin("stalk")
		"home":
			if _walk(home, WALK, delta, 1.3) or _time > _until:
				_begin("settle", 2.0)
		"settle":
			hp = minf(hp + whole * 0.1 * delta, whole)
			if _time > _until:
				_begin("sleep")
	_ease(delta)
	_body.pose(delta)
	if state != "sleep" or _time < 1.0:
		_burning(delta)


func _ease(delta: float) -> void:
	for part: Array in [["sleep", state in ["sleep", "settle"] or state == "wake" and _time < 0.5, 0.8], ["raise", state == "smash" or state == "stuck", 1.9 if state == "smash" else 2.2], ["shake", state == "reel", 5.0],
			["crouch", state == "root", 2.0], ["limp", state == "dead", 0.9]]:
		_body.set(part[0], move_toward(_body.get(part[0]), float(part[1]), delta * part[2]))
	if state not in ["smash", "stuck"]:
		_body.smash = move_toward(_body.smash, 0.0, delta * 2.0)
	if state != "sweep":
		_body.sweep = move_toward(_body.sweep, 0.0, delta * 3.0)
	_body.glow = 1.0 + 0.8 * float(state in ["smash", "sweep", "root"])


func _stalk(delta: float) -> void:
	if _is_lost():
		_begin("home", 60.0)
		return
	var far := _gap().length()
	var off := absf(_off(_player.global_position))
	_face(_player.global_position, 1.5 * delta)
	var want := WALK * (1.35 if hp < whole * 0.5 else 1.0) if far > 2.1 * _big() else 0.0
	_speed = move_toward(_speed, want * clampf(1.3 - off, 0.1, 1.0), delta * 4.0)
	_advance(delta)
	if not _voice.playing and randf() < delta * 0.25:
		_say("husk_creak_%d" % randi_range(1, 2), -3.0, 0.7)
	if _wait > 0.0:
		return
	if far < 3.1 * _big() and off < 0.5 and randf() < 0.5:
		_say("troll_grunt_%d" % randi_range(1, 3), 0.0, 0.75)
		_begin("smash", 1.0)
	elif far < 3.1 * _big() and off < 1.5:
		_side = 1.0 if randf() < 0.5 else -1.0
		_say("husk_creak_1", 2.0, 0.8)
		_begin("sweep", 1.45)
	elif far > 5.5 and far < 13.0 and off < 0.35 and _roots < 0.0 and den.may_strike(self, 1):
		_roots = randf_range(5.0, 8.0)
		_say("troll_grunt_1", 1.0, 0.65)
		_tell("root", "땅 밑으로 뿌리가 온다. 옆으로 비키자.")
		_begin("root", 2.0)


func _smash(delta: float) -> void:
	_face(_player.global_position, (1.3 if _time < 0.75 else 0.0) * delta)
	_speed = 0.0
	_put(global_position)
	_body.smash = smoothstep(0.84, 1.0, _time)
	if _time > _until and not _struck:
		_struck = true
		_say("tusker_stomp", 2.0, 0.9)
		_shake(0.04)
		_dust(global_position + _ahead() * 1.8 * _big())
		var at := global_position + _ahead() * 1.75 * _big()
		if ((_player.global_position - at) * Vector3(1, 0, 1)).length() < 1.35 * _big():
			_player.wounds.hurt(HURT.smash * randf_range(0.93, 1.07), chest(), "stump", self)
		if state == "smash":
			_tell("stuck", "두 팔이 땅에 박혔다. 지금 치자.")
			_begin("stuck", 1.5)


func _sweep(delta: float) -> void:
	_body.sweep = clampf(_time / _until, 0.0, 1.0) * _side
	_face(_player.global_position, (1.0 if _time < 0.5 else 0.0) * delta)
	_put(global_position)
	if not _struck and _time > _until * 0.50:
		_struck = true
		_say("tusker_toss", 0.0, 0.85)
		var gap := _gap()
		if gap.length() < 2.9 * _big() and absf(_off(_player.global_position)) < 1.7:
			_player.wounds.hurt(HURT.sweep * randf_range(0.93, 1.07), chest() + global_basis.x * _side, "stump", self)
			if state != "sweep":
				return
			_player.throw_self(gap.normalized(), 3.5)
	if _time > _until:
		_wait = randf_range(0.7, 1.5)
		_begin("stalk")


## 앞다리를 땅에 박고 뿌리를 뻗는다
func _root(delta: float) -> void:
	_put(global_position)
	_face(_player.global_position, (0.9 if _time < 0.6 else 0.0) * delta)
	if not _struck and _time > 0.9:
		_struck = true
		_shake(0.02)
		GroundBurst.line(get_parent(), global_position + _ahead() * 1.0, _ahead(), 11, "root", 1.0, [_player.get_rid()]).catches(_player, HURT.root, "stump", self)
	if _time > _until:
		_wait = 0.6
		_begin("stalk")


func _dust(at: Vector3) -> void:
	GroundBurst.line(get_parent(), at - _ahead() * 1.2, _ahead(), 1, "root", 0.5, [_player.get_rid()])


# ---------------------------------------------------------------- 맞기
func _deep(from: Vector3) -> float:
	return super(from) if state != "sleep" else 1.6


func _hit(_from: Vector3, power: float, heavy: bool) -> void:
	_say("husk_creak_2", 0.0, 0.85)
	if state in ["sleep", "settle", "home"]:
		den.stir(self)
		return
	_dazed += power * (1.6 if heavy else 1.0)
	if _dazed > whole * 0.28 and state in ["stalk", "root", "sweep"]:
		_dazed = 0.0
		_say("troll_hurt", 0.0, 0.75)
		_begin("reel", 1.6)


## 마른나무에 불이 붙으면 한동안 탄다
func burn(from: Vector3, fire := true) -> void:
	if state == "dead":
		return
	super(from, fire)
	_fire = 5.0
	_tell("fire", "마른나무에 불이 붙었다.")
	if state in ["stalk", "root"]:
		_begin("reel", 1.0)


func _burning(delta: float) -> void:
	_fire = maxf(_fire - delta, 0.0)
	if _fire > 0.0 and _blaze == null:
		_kindle()
	if _blaze != null:
		_blaze.visible = _fire > 0.0
		_blaze.scale = Vector3.ONE * maxf(smoothstep(0.0, 1.2, _fire), 0.01)
		_lamp.light_energy = move_toward(_lamp.light_energy, 2.6 * float(_fire > 0.0) * randf_range(0.8, 1.1), delta * 14.0)
		_lamp.visible = _lamp.light_energy > 0.02
	if _fire > 0.0 and state != "dead":
		hp -= whole * 0.030 * delta
		if hp <= 0.0:
			_die(global_position)


func _kindle() -> void:
	_blaze = Node3D.new()
	for one: Array in [[Vector3(0.05, 0.75, 0.42), 1.1], [Vector3(-0.42, 1.0, -0.1), 1.1], [Vector3(0.40, 1.3, -0.15), 1.0], [Vector3(-0.05, 2.05, 0.1), 1.2]]:
		var fire := HearthFire.new()
		fire.setup(Vector3.ZERO, one[1] * _big(), 0.0)
		fire.position = one[0] * _big()
		_blaze.add_child(fire)
	add_child(_blaze)
	_lamp = OmniLight3D.new()
	_lamp.position.y = 1.9 * _big()
	_lamp.light_color = Color(1.0, 0.55, 0.22)
	_lamp.omni_range = 8.0
	_lamp.light_energy = 0.0
	add_child(_lamp)


func shoved(_from: Vector3, power: float) -> void:
	if state in ["sleep", "settle"]:
		den.stir(self)
	elif state == "stalk" and power > 0.9:
		_begin("reel", 0.7)


func dazzled(_from: Vector3, power: float) -> void:
	if state == "stalk":
		_begin("reel", 1.0 * power)


func parried() -> void:
	_body.sweep = 0.0
	_begin("reel", 1.8)


func _die(from: Vector3) -> void:
	_say("troll_die", 0.0, 0.7)
	_fire = minf(_fire, 2.5)
	super(from)
	_leave_spot(Vector3(0, 0.5, 0), 2.9, "속을 파 보기", "썩은 껍질을 벗기니 속심은 아직 살아 있다. 쥐면 미지근하다.", {"livewood": 1 + int(lv > 24)})
