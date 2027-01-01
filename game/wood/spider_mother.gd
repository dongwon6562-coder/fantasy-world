class_name SpiderMother
extends WoodFoe
## 거미 어미. 어미 나무 꼭대기의 방에서 산다. 방에 들어서면 천장에서 내려온다.
## 앞다리로 찍고, 물려고 내닫고, 줄을 뱉어 발을 묶고, 방을 가로질러 뛴다. 3분의 2와 3분의 1에서 천장으로 올라가 새끼를 부르고, 밑에 있는 사람 위로 떨어진다.
## 떨어지거나 뛰어내린 뒤에는 잠깐 배를 드러낸다. 배는 살이 무르다.

const TOUGH := 210.0
const SIZE := 3.1
const CENTER := Vector3(-150, 68.55, 1290)
const EDGE := 5.3                ## 몸이 나가지 않는 반지름
const ROOM := 9.6
const ROOF := 7.4                ## 매달렸을 때의 높이
const HURT := {"stab": 0.24, "bite": 0.34, "fall": 0.36, "leap": 0.32, "web": 0.05}

## sleep 천장에 웅크림, come 내려옴, face 마주 봄, stab 앞다리로 찍음, bite 내달아 묾, spit 줄을 뱉음, crouch 뛸 채비, leap, climb 올라감, above 천장에서 노림, fall 떨어짐, reel, home, dead
var _body: SpiderBody
var _rope: MeshInstance3D
var _up := ROOF
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _calls := 0                  # 새끼를 부른 횟수
var _falls := 0
var _dazed := 0.0
var _mark := MeshInstance3D.new()
var _mark_look := ShaderMaterial.new()
var _last := ""
var _stabs := 0
var _gone := 0.0                 # 사람이 방에서 사라진 시간


func title() -> String:
	return "spidermother"


func _ready() -> void:
	fights = ["come", "face", "stab", "bite", "spit", "crouch", "leap", "climb", "above", "fall", "reel"]
	_room = 1.35
	hp = TOUGH
	home = CENTER
	super()
	_voice.unit_size = 12.0
	_body = SpiderBody.make(SIZE, true)
	_body.ground = _ground
	add_child(_body)
	_capsule(0.75, 2.9, Vector3(0, 1.15, -0.5), true)
	_rope = thread(0.035)
	add_child(_rope)
	_rope.visible = false
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * 6.4
	_mark.mesh = plane
	_mark_look.shader = load("res://effects/fall_mark.gdshader")
	_mark.material_override = _mark_look
	_mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mark.top_level = true
	_mark.visible = false
	add_child(_mark)
	_body.stepped.connect(func(_at: Vector3) -> void:
		if not _feet.playing:
			_play(_feet, "gaunt_step_%d" % randi_range(1, 3), -3.0, 0.8))
	_sleep()


func _sleep() -> void:
	_up = ROOF
	global_position = CENTER + Vector3(2.0, _up, -2.0)
	_body.hang = 1.0
	_body.glow = 0.0
	_solid.process_mode = Node.PROCESS_MODE_DISABLED
	_begin("sleep")
	_body.settle()


func _ground(_at: Vector3) -> float:
	return CENTER.y


func _may_stand(_to_: Vector3) -> bool:
	return true


## 방 밖으로 나가지 않는다
func _put(to: Vector3) -> void:
	var out := (to - CENTER) * Vector3(1, 0, 1)
	if out.length() > EDGE:
		to = Vector3(CENTER.x, to.y, CENTER.z) + out.normalized() * EDGE
	super(to)


func might() -> float:
	return 4.0


func girth() -> float:
	return 1.5


func chest() -> Vector3:
	return global_position + Vector3(0, 1.05, 0)


func is_out() -> bool:
	return state == "dead"


func is_open() -> bool:
	return state == "reel"


func is_flying() -> bool:
	return state in ["sleep", "come", "climb", "above", "fall", "leap"]


func threat() -> float:
	match state:
		"stab": return clampf((_time - 0.2) / 0.4, 0.0, 1.0) if not _struck and _gap().length() < 4.6 else 0.0
		"bite": return clampf(1.0 - (_gap().length() - 2.2) / 3.0, 0.0, 1.0) if not _struck else 0.0
		"leap", "fall": return 1.0 if not _struck and _gap().length() < 5.0 else 0.0
	return 0.0


## 플레이어가 꼭대기 방에 올라왔는가
func _is_in_room() -> bool:
	var gap := (_player.global_position - CENTER) * Vector3(1, 0, 1)
	return gap.length() < ROOM and _player.global_position.y > CENTER.y - 0.6 and _player.global_position.y < CENTER.y + 8.0


func _is_lost() -> bool:
	return _player.wounds.fallen or Indoors.now() != "" or _gone > 14.0 or _gap().length() > 16.0


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
		return
	_time += delta
	_wait -= delta
	_look -= delta
	_gone = 0.0 if _is_in_room() else _gone + delta
	_solid.process_mode = Node.PROCESS_MODE_DISABLED if state == "dead" or is_flying() or _gap().length() < 1.15 else Node.PROCESS_MODE_INHERIT      # 깔린 사람을 바닥 밑으로 밀어 넣지 않는다
	match state:
		"sleep":
			_hover(0.0, delta)
			if hp < TOUGH:               # 천천히 아문다. 금세 돌아오면 다친 채로 다시 내려온다
				hp = minf(hp + 1.6 * delta, TOUGH)
				if hp >= TOUGH:
					_calls = 0
			if _look < 0.0:
				_look = 0.3
				if _is_in_room() and not _player.wounds.fallen:
					den.stir(self)
		"come": _come(delta)
		"face": _face_up(delta)
		"stab": _stab(delta)
		"bite": _bite(delta)
		"spit": _spit(delta)
		"crouch": _crouch(delta)
		"leap": _leap(delta)
		"climb": _climb(delta)
		"above": _above(delta)
		"fall": _fall(delta)
		"reel":
			_put(global_position)
			if _time > _until:
				_wait = 0.4
				_begin("face")
		"home":
			_up = move_toward(_up, ROOF, delta * 4.0)
			_hover(0.0, delta)
			if _up >= ROOF:
				den.call_off()
				_sleep()
	_ease(delta)
	_body.pose(delta)


func _ease(delta: float) -> void:
	var near := _gap().length() < 5.0
	for part: Array in [["crouch", state in ["crouch", "reel"], 3.0], ["rear", state == "stab" and _time < _until * 0.62 or state == "come" and _up <= 0.0 or state == "spit", 3.6],
			["gape", state in ["bite", "spit", "leap", "fall", "come"] or state == "face" and near, 4.0], ["hang", state in ["sleep", "home", "above"] or state in ["climb", "come", "fall"] and _up > 0.5, 2.6],
			["lunge", state == "bite" and _struck or state == "stab" and _time > _until * 0.62 and _time < _until * 0.8, 8.0], ["shake", state == "reel", 5.0], ["limp", state == "dead", 1.1]]:
		_body.set(part[0], move_toward(_body.get(part[0]), float(part[1]), delta * part[2]))
	_body.glow = move_toward(_body.glow, 0.0 if state in ["dead", "sleep"] else 0.35 + 0.5 * float(hp < TOUGH * 0.34), delta)
	_rope.visible = state in ["sleep", "come", "climb", "above", "home"]
	if _rope.visible:
		stretch(_rope, global_position + Vector3(0, 1.3, 0) - _ahead() * 1.6, Vector3(global_position.x, CENTER.y + 11.0, global_position.z) - _ahead() * 1.0)


## 줄에 매달려 그 자리 위로 옮겨 간다
func _hover(fast: float, delta: float) -> void:
	var at := global_position
	if fast > 0.0:
		var to := _to - at
		to.y = 0.0
		at += to.limit_length(fast * delta)
	at.y = CENTER.y + _up + sin(_time * 0.9) * 0.06 * float(_up > 1.0)
	global_position = at
	rotation = Vector3(0, _yaw, 0)


func rouse() -> void:
	if state == "sleep":
		_say("creeper_hiss", 5.0, 0.72)
		_shake(0.015)
		get_tree().call_group("notice", "tell", "천장의 그림자가 움직인다. 눈 여덟 개가 이쪽을 본다.")
		get_tree().call_group("notebook", "learn", "spidermother")
		_begin("come")


func _come(delta: float) -> void:
	_face(_player.global_position, 1.6 * delta)
	if _time < 0.8:
		_hover(0.0, delta)
		return
	_up = move_toward(_up, 0.0, delta * 4.6)
	_hover(0.0, delta)
	if _up <= 0.0 and not _struck:
		_struck = true
		_until = _time + 1.5
		_say("creeper_shriek", 6.0, 0.70)
		_shake(0.03)
	elif _struck and _time > _until:
		_wait = 0.3
		_begin("face")


func _next_phase() -> bool:
	return _calls < 2 and hp < TOUGH * ([0.67, 0.34][_calls])


func _face_up(delta: float) -> void:
	if _is_lost():
		_begin("home")
		return
	var far := _gap().length()
	var off := absf(_off(_player.global_position))
	_face(_player.global_position, 2.3 * delta)
	var fast := 2.6 if far > 3.2 else -1.2 if far < 2.2 else 0.0
	_speed = move_toward(_speed, fast, delta * 9.0)
	_put(global_position + _gap().normalized().rotated(Vector3.UP, 0.35 * _side) * _speed * delta)
	if not _voice.playing and randf() < delta * 0.6:
		_say("creeper_click", -1.0, 0.8)
	if _next_phase():
		_calls += 1
		_falls = 1 + _calls
		_say("creeper_shriek", 4.0, 0.78)
		get_tree().call_group("notice", "tell", "어미가 천장으로 올라간다. 알이 갈라지는 소리가 난다.")
		_begin("climb")
		return
	if _wait > 0.0 or off > 0.7 or not _is_in_room():
		return
	var choice: Array[String] = []
	if far < 3.9:
		choice = ["stab", "stab", "bite"]
	elif far < 6.5:
		choice = ["bite", "spit", "crouch"]
	else:
		choice = ["spit", "crouch", "crouch"]
	if hp < TOUGH * 0.67 and far < 3.9:
		choice.append("crouch")
	var next: String = choice.pick_random()
	if next == _last and randf() < 0.7:
		next = choice.pick_random()
	_last = next
	_stabs = 2 if hp < TOUGH * 0.67 else 1
	_begin(next, {"stab": 0.95, "bite": 1.5, "spit": 1.25, "crouch": 0.72}[next])
	_say("creeper_hiss" if next != "stab" else "creeper_click", 2.0, 0.85)


func _stab(delta: float) -> void:
	_face(_player.global_position, (1.9 if _time < _until * 0.5 else 0.2) * delta)
	_put(global_position + _ahead() * (1.4 if _time > _until * 0.55 and _time < _until * 0.7 else 0.0) * delta)
	if not _struck and _time > _until * 0.68:
		_struck = true
		_say("tusker_stomp", -2.0, 1.5)
		_shake(0.02)
		if _gap().length() < 4.1 and absf(_off(_player.global_position)) < 0.62:
			_harm("stab")
			if state != "stab":
				return
	if _time > _until:
		_stabs -= 1
		if _stabs > 0 and _gap().length() < 4.4:
			_begin("stab", 0.72)
		else:
			_wait = randf_range(0.6, 1.3)
			_begin("face")


func _bite(delta: float) -> void:
	if _time < 0.45:
		_face(_player.global_position, 2.6 * delta)
		_put(global_position - _ahead() * 0.6 * delta)
		return
	_face(_player.global_position, 0.9 * delta)
	if not _struck:
		_speed = move_toward(_speed, 8.0, delta * 40.0)
		_put(global_position + _ahead() * _speed * delta)
		if _gap().length() < 2.35 and absf(_off(_player.global_position)) < 0.7:
			_struck = true
			_time = _until - 0.45
			_say("bite", 4.0, 0.75)
			_harm("bite")
			if state == "bite":
				_player.throw_self(_gap().normalized(), 3.4)
	if _time > _until:
		_speed = 0.0
		_wait = randf_range(0.7, 1.4)
		_begin("face")


func _spit(delta: float) -> void:
	_face(_player.global_position, (2.4 if _time < 0.6 else 0.3) * delta)
	_put(global_position)
	if not _struck and _time > 0.72:
		_struck = true
		_say("creeper_hiss", 3.0, 1.1)
		_tell("web", "어미가 줄을 뱉는다. 맞으면 발이 묶인다. 칼을 휘두르면 빨리 끊긴다.")
		var turns := [0.0] if _calls == 0 else [-0.24, 0.0, 0.24]
		for turn: float in turns:
			WebShot.fly(get_parent(), global_position + _ahead() * 1.4 + Vector3(0, 1.1, 0), (_player.global_position + Vector3(0, 0.9, 0) - global_position - _ahead() * 1.4 - Vector3(0, 1.1, 0)).normalized().rotated(Vector3.UP, turn), HURT.web, self, _player)
	if _time > _until:
		_wait = 0.1
		_begin("face")


func _crouch(delta: float) -> void:
	_face(_player.global_position, 2.0 * delta)
	_put(global_position)
	if _time > _until:
		_from = global_position
		_to = CENTER + ((_player.global_position - CENTER) * Vector3(1, 0, 1)).limit_length(EDGE)
		_aim_mark(_to)
		_say("gaunt_leap", 2.0, 0.7)
		_begin("leap", 0.80)


func _aim_mark(at: Vector3) -> void:
	_mark.global_position = at + Vector3(0, 0.08, 0)
	_mark.visible = true


func _leap(_delta: float) -> void:
	var t := clampf(_time / _until, 0.0, 1.0)
	_mark_look.set_shader_parameter("near", t)
	_mark_look.set_shader_parameter("much", 1.0)
	var at := _from.lerp(_to, smoothstep(0.0, 1.0, t))
	at.y = CENTER.y + sin(PI * t) * 2.3
	global_position = at
	if t >= 1.0:
		_land("leap", 2.7, 1.3)


func _climb(delta: float) -> void:
	if _time < 0.4:
		_put(global_position)
		return
	_up = move_toward(_up, ROOF, delta * 7.0)
	_hover(0.0, delta)
	if _up >= ROOF:
		den.brood(3 if _calls == 1 else 4)
		_wait = 3.2
		_begin("above")


## 천장을 기어 사람의 위를 따라다닌다
func _above(delta: float) -> void:
	_to = CENTER + ((_player.global_position - CENTER) * Vector3(1, 0, 1)).limit_length(EDGE)
	_up = ROOF
	_hover(3.0, delta)
	_face(_player.global_position, 1.0 * delta)
	if _is_lost():
		_begin("home")
	elif _wait < 0.0:
		_say("creeper_hiss", 4.0, 0.8)
		_tell("fall", "머리 위에서 소리가 난다. 바닥의 그림자에서 벗어나자.")
		_to = Vector3(global_position.x, CENTER.y, global_position.z)
		_aim_mark(_to)
		_begin("fall", 1.05)


func _fall(delta: float) -> void:
	_mark_look.set_shader_parameter("near", clampf(_time / _until, 0.0, 1.0))
	_mark_look.set_shader_parameter("much", 1.0)
	if _time < _until - 0.38:
		_hover(0.0, delta)
		return
	var t := clampf((_time - _until + 0.38) / 0.38, 0.0, 1.0)
	_up = ROOF * (1.0 - t * t)
	_hover(0.0, delta)
	if t >= 1.0:
		_falls -= 1
		if _falls > 0:
			_land("fall", 2.9, 0.0)
			_begin("climb")
			_time = 0.0
		else:
			_land("fall", 2.9, 2.6)


func _land(how: String, wide: float, dazed: float) -> void:
	_mark.visible = false
	_up = 0.0
	global_position.y = CENTER.y
	_say("tusker_stomp", 4.0, 0.95)
	_shake(0.045)
	if _gap().length() < wide and absf(_player.global_position.y - CENTER.y) < 1.6:
		_harm(how)
		_player.throw_self(_gap().normalized() if _gap().length() > 0.1 else _ahead(), 3.6)
	if dazed > 0.0:
		_tell("belly", "내려앉은 어미가 몸을 가누지 못한다. 뒤로 돌아가 무른 배를 치자.")
		_begin("reel", dazed)


func _harm(how: String) -> void:
	if absf(_player.global_position.y - CENTER.y) > 2.0:
		return
	_player.wounds.hurt(HURT[how] * randf_range(0.93, 1.07), chest(), "spidermother", self)


# ---------------------------------------------------------------- 맞기
## 배는 무르다: 뒤에서 치면 더 깊다
func _deep(from: Vector3) -> float:
	var behind := _ahead().dot(((from - global_position) * Vector3(1, 0, 1)).normalized()) < -0.1
	return (1.45 if behind else 1.0) * (1.45 if state == "reel" else 1.0)


func cut(from: Vector3, power: float, heavy: bool) -> bool:
	if _up > 2.5 and from.distance_to(global_position) < 4.0:
		return false
	return super(from, power, heavy)


func _hit(_from_: Vector3, power: float, heavy: bool) -> void:
	_say("creeper_hurt_%d" % randi_range(1, 2), 2.0, 0.8)
	if state == "sleep":
		den.stir(self)
		return
	_dazed += power * (1.5 if heavy else 1.0)
	if _dazed > TOUGH * 0.15 and state in ["face", "stab", "spit", "crouch"]:
		_dazed = 0.0
		_begin("reel", 1.6)
	elif state in ["above", "climb"] and power > 1.5 and _up > 2.0:      # 매달린 것을 활이나 불로 맞혀 떨어뜨린다
		_tell("shot", "줄이 끊어졌다. 어미가 떨어진다.")
		_falls = 1
		_to = Vector3(global_position.x, CENTER.y, global_position.z)
		_aim_mark(_to)
		_begin("fall", 0.42)


func shoved(_from_: Vector3, power: float) -> void:
	_dazed += 4.0 * power


func dazzled(_from_: Vector3, power: float) -> void:
	if state in ["face", "stab", "spit", "crouch", "bite"]:
		_begin("reel", 1.0 * power)


func parried() -> void:
	_say("creeper_hurt_1", 3.0, 0.75)
	_speed = 0.0
	_begin("reel", 1.9)


func slain_by(from: Vector3) -> void:
	super(from)


func _die(from: Vector3) -> void:
	_mark.visible = false
	_up = 0.0
	global_position.y = CENTER.y
	_say("creeper_die", 6.0, 0.72)
	super(from)
	get_tree().call_group("notice", "tell", "거미 어미가 쓰러졌다. 나무 속의 줄이 한꺼번에 늘어진다.")
	offer()


## 이미 쓰러뜨린 것으로 놓는다
func lie(at: Vector3, facing: float) -> void:
	_solid.process_mode = Node.PROCESS_MODE_DISABLED
	hp = 0.0
	_up = 0.0
	global_position = at
	_yaw = facing
	rotation.y = facing
	_begin("dead")
	_time = 20.0
	_body.hang = 0.0
	_body.limp = 1.0
	_body.settle()
	offer()


func offer() -> void:
	if den.mother_taken:
		return
	var spot := Spot.new(Vector3(0, 0.8, 0), 3.6, func() -> String: return "품은 것 꺼내기" if _time > 2.4 and not den.is_hunting() else "")
	spot.used.connect(func() -> void:
		spot.queue_free()
		den.take_heart())
	add_child(spot)
