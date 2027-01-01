class_name RiverSerpent
extends RiverFoe
## 강의 큰 뱀. 소용돌이 못의 바닥에 산다. 배를 타고 들어온 사람을 밑에서 들이받고, 목을 세워 내려다보다가 머리로 내리찍는다.
## 내리찍은 머리는 잠깐 물낯에 놓인다. 그때 배 위나 바위 위에서 칼로 벨 수 있다. 목이 높이 있을 때는 활과 마법만 닿는다.

const CENTER := RiverLand.POOL
const WIDE := 47.0               ## 못의 반지름
const ROAM := 27.0               ## 목이 솟는 자리는 못의 한가운데서 이보다 멀지 않다
const FAR := 9.0                 ## 사람에게서 이만큼 떨어져 선다
const HURT := {"strike": 0.34, "sweep": 0.26, "spout": 0.16, "bump": 0.20}

## gone 물 밑, rise 솟음, watch 내려다봄, strike 내리찍음, stuck 놓임, lift 거둠, sweep 쓸기, spout 물 뿜기, dive 잠김, bump 들이받음, reel, dead
var _body: SerpentBody
var _base := Vector3.ZERO
var _head_ := Vector3.ZERO
var _aim := Vector3.BACK
var _mark := Vector3.ZERO
var _last := ""
var _dazed := 0.0
var _under := Vector3.ZERO
var _ring_in := 0.0
var _angry := false
var _bar := 0.0


func title() -> String:
	return "riverserpent"


func _ready() -> void:
	fights = ["rise", "watch", "strike", "stuck", "lift", "sweep", "spout", "dive", "bump", "reel"]
	state = "gone"
	_room = 0.0
	home = CENTER
	_far = 1e6
	super()
	_voice.unit_size = 22.0
	_voice.max_distance = 260.0
	_body = SerpentBody.new()
	_body.top_level = true
	_body.level = CENTER.y
	add_child(_body)
	_base = CENTER + Vector3(0, 0, -8)
	_head_ = _base + Vector3.DOWN * 5.0
	_body.base = _base
	_body.head_at = _head_
	_body.lay(Vector3(0, 0, -1))
	_body.visible = false
	_capsule(0.75, 3.4, Vector3.ZERO, true)
	global_position = _head_


func might() -> float:
	return 3.4


func chest() -> Vector3:
	return _head_ + _aim * 1.5


func girth() -> float:
	return 1.5


func is_open() -> bool:
	return state in ["stuck", "reel"]


func wind_at() -> Vector3:
	return chest() if state not in ["gone", "dead", "dive"] else Vector3.INF


func threat() -> float:
	match state:
		"strike": return 0.0 if _struck else clampf(_time / _windup(), 0.0, 1.0)
		"sweep": return 0.0 if _struck else clampf(_time / 1.1, 0.0, 1.0)
		"spout": return 0.0 if _struck else clampf(_time / 0.9, 0.0, 0.8)
	return 0.0


## 못의 물 위나 바위 위에 있는 사람만 상대한다
func _in_pool() -> bool:
	var at: Vector3 = _player.global_position
	return Vector2(at.x - CENTER.x, at.z - CENTER.z).length() < WIDE and (_depth(at) > 0.5 or _boat() != null)


func _in_reach() -> bool:
	var at: Vector3 = _player.global_position
	return Vector2(at.x - CENTER.x, at.z - CENTER.z).length() < WIDE + 9.0 and not _player.wounds.fallen and Indoors.now() == ""


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
		return
	_time += delta
	_look -= delta
	_wait -= delta
	_ring_in -= delta
	match state:
		"gone": _lie_in_wait()
		"rise": _rise(delta)
		"watch": _watch(delta)
		"strike": _strike(delta)
		"stuck": _stuck(delta)
		"lift": _lift(delta)
		"sweep": _sweep(delta)
		"spout": _spout(delta)
		"dive": _dive(delta)
		"bump": _bump(delta)
		"reel": _reel(delta)
		"dead": _float_dead(delta)
	_show(delta)


func _show(delta: float) -> void:
	_body.visible = state != "gone"
	if not _body.visible:
		return
	_body.base = _base
	_body.head_at = _head_
	_body.aim = _aim
	_body.hurt = move_toward(_body.hurt, 0.0, delta * 3.0)
	_body.hump = move_toward(_body.hump, 0.0 if state in ["dive", "dead"] else 1.0, delta * 1.2)
	_body.limp = move_toward(_body.limp, float(state == "dead"), delta * 0.5)
	_body.glow = lerpf(_body.glow, 0.0 if state == "dead" else 0.25 + 1.2 * Day.night + 0.6 * float(_angry), 1.0 - exp(-2.0 * delta))
	var open := 0.06
	match state:
		"rise": open = smoothstep(1.3, 1.7, _time) * (1.0 - smoothstep(2.9, 3.4, _time))
		"strike": open = smoothstep(0.1, _windup() * 0.8, _time) if not _struck else 0.15
		"spout": open = smoothstep(0.3, 0.9, _time)
		"sweep": open = 0.45
		"bump": open = 0.8
		"reel": open = 0.5 + 0.2 * sin(_time * 7.0)
		"dead": open = 0.35
	_body.gape = move_toward(_body.gape, open, delta * 4.5)
	_body.pose(delta)
	global_position = _head_
	_solid.global_transform = Transform3D(Basis.looking_at(-_aim, Vector3.UP if absf(_aim.y) < 0.95 else Vector3.RIGHT), chest())
	if _ring_in < 0.0 and _base.y > CENTER.y - 3.0 and state != "dive":
		_ring_in = 0.45
		_ripple(Vector3(_base.x, CENTER.y, _base.z), 0.5)


func _player_chest() -> Vector3:
	return _player.global_position + Vector3(0, 1.0, 0)


func _toward(from: Vector3) -> Vector3:
	return ((_player.global_position - from) * Vector3(1, 0, 1)).normalized()


## 머리를 그쪽으로 옮긴다
func _carry(to: Vector3, quick: float, delta: float) -> void:
	_head_ = _head_.lerp(to, 1.0 - exp(-quick * delta))


func _turn_to(way: Vector3, quick: float, delta: float) -> void:
	if way.length() > 0.01:
		_aim = _aim.slerp(way.normalized(), 1.0 - exp(-quick * delta)).normalized() if _aim.dot(way.normalized()) > -0.98 else (_aim + Vector3(0.1, 0, 0.1)).normalized()


## 목이 솟을 만한 자리: 사람에게서 FAR만큼 떨어지고 못 안쪽인 곳
func _stand_for(turned: float) -> Vector3:
	var at: Vector3 = _player.global_position
	var to := (CENTER - at) * Vector3(1, 0, 1)
	if to.length() < 1.0:
		to = Vector3.FORWARD
	var place := at + to.normalized().rotated(Vector3.UP, turned) * FAR
	var off := ((place - CENTER) * Vector3(1, 0, 1)).limit_length(ROAM)
	return Vector3(CENTER.x + off.x, CENTER.y, CENTER.z + off.z)


func _drift_base(delta: float, fast := 2.2) -> void:
	_base += ((_stand_for(0.5 * _side) - _base) * Vector3(1, 0, 1)).limit_length(1.0) * fast * delta
	_base.y = CENTER.y


func _lie_in_wait() -> void:
	if _look < 0.0:
		_look = 0.4
		if _in_pool() and _in_reach():
			den.stir(self)


func rouse() -> void:
	if state != "gone":
		return
	_learn()
	_base = _stand_for(0.0)
	_head_ = _base + Vector3.DOWN * 6.0
	_aim = _toward(_base)
	_body.base = _base
	_body.head_at = _head_
	_body.lay(-_aim)
	_say("toad_boom", 4.0, 0.5)
	_shake(0.02)
	_begin("rise", 3.8)


func _rise(delta: float) -> void:
	var t := smoothstep(0.5, 1.9, _time)
	if _time > 0.6 and not _struck:
		_struck = true
		_splash(Vector3(_base.x, CENTER.y, _base.z), 7.0)
		_rock_boat(1.6)
	_carry(_base + Vector3.UP * lerpf(-6.0, 7.6, t) + _aim * 2.0 * t, 5.0, delta)
	_turn_to(_toward(_base) + Vector3.DOWN * 0.25, 2.5, delta)
	if _time > 1.5 and _time - delta <= 1.5:
		_say("wyvern_roar", 8.0, 0.58)
		_shake(0.05)
		get_tree().call_group("notice", "tell", "못이 솟구친다. 강의 큰 뱀이 내려다본다.")
	if _time > _until:
		_rest(0.8)


func _rest(least := 0.0) -> void:
	_wait = least + (randf_range(0.5, 1.2) if _angry else randf_range(1.0, 2.2))
	_begin("watch")


func _watch(delta: float) -> void:
	if not _in_reach():
		if _time > 3.0:
			hp = minf(hp + whole * 0.5, whole)
			_angry = hp < whole * 0.5
			_begin("dive", 99.0)
			_under = CENTER
		return
	_drift_base(delta)
	var way := _toward(_base)
	_carry(_base + Vector3.UP * (6.6 + 0.5 * sin(_time * 1.3)) + way * (2.4 + 0.5 * sin(_time * 0.9)) + way.cross(Vector3.UP) * sin(_time * 0.8) * 1.5, 2.6, delta)
	_turn_to(_player_chest() - _head_, 4.0, delta)
	if randf() < delta * 0.3 and not _voice.playing:
		_say("wyvern_growl_%d" % randi_range(1, 2), 2.0, 0.6)
	if _wait > 0.0:
		return
	var gap := ((_player.global_position - _base) * Vector3(1, 0, 1)).length()
	var picks: Array[String] = []
	if gap < 13.0:
		picks.append_array(["strike", "strike", "sweep"])
	if gap > 9.0:
		picks.append("spout")
	picks.append("dive" if _last != "dive" else "strike")
	if gap > 16.0:
		picks = ["dive", "spout"]
	var next: String = picks.pick_random()
	if next == _last and next != "strike":
		next = "strike" if gap < 13.0 else "dive"
	_last = next
	match next:
		"strike":
			_say("wyvern_shriek", 3.0, 0.62)
			_tell("strike", "목을 뒤로 젖히면 머리로 내리찍는다. 비키면 머리가 물낯에 놓인다.")
			_begin("strike", 3.0)
		"sweep":
			_side = -_side
			_say("wyvern_growl_1", 5.0, 0.55)
			_tell("sweep", "목을 옆으로 낮췄다. 물낯을 쓸고 지나간다. 물러나거나 몸을 낮추자.")
			_begin("sweep", 2.8)
		"spout":
			_say("toad_swell", 4.0, 0.6)
			_begin("spout", 1.9)
		"dive":
			_say("toad_gurgle", 4.0, 0.5)
			_splash(Vector3(_base.x, CENTER.y, _base.z), 4.0)
			_tell("dive", "물 밑으로 사라졌다. 물결이 모이는 곳에서 솟는다.")
			_under = _base
			_begin("dive", 2.6 if _angry else 3.2)


func _windup() -> float:
	return 0.85 if _angry else 1.1


## 젖혔다가 내리찍는다. 사람이 움직이는 쪽을 조금 앞질러 노린다
func _strike(delta: float) -> void:
	var wind := _windup()
	var way := _toward(_base)
	if _time < wind:
		_carry(_base + Vector3.UP * 8.2 - way * 1.2, 4.5, delta)
		_turn_to(_player_chest() - _head_, 6.0, delta)
		if _time > wind * 0.80 or _mark == Vector3.ZERO:
			if _time - delta <= wind * 0.80 or _mark == Vector3.ZERO:
				var boat := _boat()
				var drift: Vector3 = Vector3(boat.speed.x, 0, boat.speed.y) * 0.5 if boat != null else _player.velocity * 0.22
				_mark = _player.global_position + drift * Vector3(1, 0, 1)
		return
	var t := clampf((_time - wind) / 0.30, 0.0, 1.0)
	var down := Vector3(_mark.x, CENTER.y + 0.75, _mark.z) - way * 1.6
	_carry(down, 22.0, delta)
	_turn_to((way + Vector3.DOWN * 0.55 * (1.0 - t)).normalized(), 12.0, delta)
	if not _struck and t >= 0.75:
		_struck = true
		_say("bite", 6.0, 0.5)
		_shake(0.06)
		_splash(Vector3(_head_.x, CENTER.y, _head_.z) + way * 1.5, 5.0)
		var jaws := _head_ + _aim * 2.2
		var near := ((_player.global_position - jaws) * Vector3(1, 0, 1)).length()
		if near < 4.5:
			_rock_boat(2.6)
		if near < 2.0 and absf(_player.global_position.y - jaws.y) < 2.6:
			_player.wounds.hurt(HURT.strike * randf_range(0.93, 1.07), _head_, "riverserpent", self)
			if state == "strike" and _boat() == null:
				_player.throw_self(way, 5.0)
		if state == "strike":
			_mark = Vector3.ZERO
			_begin("stuck", 1.9 if _angry else 2.6)


## 물낯에 놓인 머리. 벨 수 있다. 사람 쪽을 천천히 돌아본다
func _stuck(delta: float) -> void:
	var near := _toward(_head_)
	var gap := ((_player.global_position - _head_) * Vector3(1, 0, 1)).length()
	var goal := _head_ + near * clampf(gap - 3.4, -0.6, 0.6)
	goal.y = CENTER.y + 0.85 + 0.12 * sin(_time * 3.0)
	_carry(goal, 2.5, delta)
	_turn_to(near + Vector3.DOWN * 0.06, 1.6, delta)
	if _time > _until:
		if _angry and randf() < 0.35 and gap < 6.0:
			_begin("lift", 0.5)
			_last = "again"
		else:
			_begin("lift", 1.1)


func _lift(delta: float) -> void:
	_carry(_base + Vector3.UP * 6.6 + _toward(_base) * 2.0, 3.5, delta)
	_turn_to(_player_chest() - _head_, 3.0, delta)
	if _time > _until:
		if _last == "again" and _in_reach():
			_last = "strike"
			_begin("strike", 3.0)
			_time = 0.25
		else:
			_rest()


## 목을 옆으로 낮췄다가 물낯을 쓸고 지나간다
func _sweep(delta: float) -> void:
	var way := _toward(_base)
	var gap := clampf(((_player.global_position - _base) * Vector3(1, 0, 1)).length(), 5.0, 11.0)
	var a := -1.25 * _side
	if _time > 1.1:
		a = lerpf(-1.25, 1.25, smoothstep(1.1, 1.75, _time)) * _side
	if _time < 1.1:
		_mark = way
	var out: Vector3 = _mark.rotated(Vector3.UP, a)
	_carry(Vector3(_base.x, CENTER.y + 1.25, _base.z) + out * gap, 5.0 if _time < 1.1 else 20.0, delta)
	_turn_to((out + _mark.rotated(Vector3.UP, a + 0.9 * _side) * 0.9).normalized(), 9.0, delta)
	if _time > 1.1 and _time < 1.8:
		if _ring_in < 0.0:
			_ring_in = 0.07
			_ripple(Vector3(_head_.x, CENTER.y, _head_.z), 0.8)
		if not _struck and ((_player.global_position - chest()) * Vector3(1, 0, 1)).length() < 2.1:
			_struck = true
			_rock_boat(3.0)
			if _player._height > 1.3 or _player.perch != null:
				_say("tusker_toss", 4.0, 0.7)
				_player.wounds.hurt(HURT.sweep * randf_range(0.93, 1.07), chest(), "riverserpent", self)
				if state == "sweep" and (_boat() == null or _boat().standing):
					_player.throw_self(out.cross(Vector3.UP) * -_side, 7.0)
			else:
				_tell("duck", "큰 머리가 머리카락을 스치고 지나갔다.")
	if _time > _until:
		_mark = Vector3.ZERO
		_rest()


func _spout(delta: float) -> void:
	_drift_base(delta, 1.0)
	_carry(_base + Vector3.UP * 6.0 + _toward(_base) * (2.0 - 1.5 * smoothstep(0.1, 0.8, _time) + 2.5 * smoothstep(0.9, 1.05, _time)), 7.0, delta)
	_turn_to(_player_chest() - _head_, 7.0, delta)
	if not _struck and _time > 0.95:
		_struck = true
		_say("toad_tongue", 6.0, 0.55)
		var from := _head_ + _aim * 3.2
		for i in 3 if _angry else 1:
			var spread := Vector3(randf_range(-1.6, 1.6), 0, randf_range(-1.6, 1.6)) * float(i > 0)
			get_tree().create_timer(0.16 * i).timeout.connect(func() -> void:
				if is_instance_valid(self) and state == "spout":
					WaterShot.fly(get_parent(), from, _player_chest() + spread, HURT.spout, self, _player))
	if _time > _until:
		_rest()


## 물 밑으로 들어가 사람의 발밑으로 온다. 물결이 그 자리를 알려 준다
func _dive(delta: float) -> void:
	_carry(Vector3(_under.x, CENTER.y - 6.0, _under.z), 3.0, delta)
	_turn_to(_toward(_head_) + Vector3.DOWN * 0.3, 2.0, delta)
	if _time < 0.9:
		return
	if _until > 90.0:
		if _time > 2.4:
			_begin("gone")
		return
	var goal: Vector3 = _player.global_position
	if _time < _until - 0.55:
		var step := ((goal - _under) * Vector3(1, 0, 1)).limit_length(8.5 * delta)
		_under += step
		var off := ((_under - CENTER) * Vector3(1, 0, 1)).limit_length(ROAM + 8.0)
		_under = CENTER + off
	_base = Vector3(_under.x, CENTER.y - 5.0, _under.z)
	if _ring_in < 0.0:
		_ring_in = 0.16
		_ripple(Vector3(_under.x, CENTER.y, _under.z) + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)), 0.9)
	if _time > _until:
		_begin("bump", 1.7)


func _bump(delta: float) -> void:
	_base.y = CENTER.y
	_carry(_base + Vector3.UP * 7.2 * smoothstep(0.0, 0.5, _time), 9.0, delta)
	_turn_to(Vector3.UP + _toward(_base) * 0.5 if _time < 0.7 else _player_chest() - _head_, 6.0, delta)
	if not _struck and _time > 0.10:
		_struck = true
		_say("wyvern_roar", 6.0, 0.66)
		_shake(0.06)
		_splash(Vector3(_under.x, CENTER.y, _under.z), 7.0)
		var gap := ((_player.global_position - _under) * Vector3(1, 0, 1)).length()
		if gap < 6.5:
			_rock_boat(4.2 if gap < 3.4 else 2.4)
		if gap < 2.9 and _player.global_position.y < CENTER.y + 0.9:
			_player.wounds.hurt(HURT.bump * randf_range(0.93, 1.07), _head_, "riverserpent", self)
			if state == "bump" and (_boat() == null or _boat().standing):
				_player.throw_self(_toward(_under), 7.0)
	if _time > 0.7:
		_drift_base(delta, 5.0)
	if _time > _until:
		_rest(0.3)


func _reel(delta: float) -> void:
	_carry(Vector3(_head_.x, CENTER.y + 1.0 + 0.3 * sin(_time * 5.0), _head_.z), 3.0, delta)
	_turn_to(_aim.rotated(Vector3.UP, sin(_time * 4.0) * 0.3) * Vector3(1, 0.3, 1), 3.0, delta)
	if _time > _until:
		_begin("lift", 1.0)


func _float_dead(delta: float) -> void:
	var t := smoothstep(0.3, 1.5, _time)
	if _time > 1.1 and not _struck:
		_struck = true
		_shake(0.05)
		_splash(Vector3(_head_.x, CENTER.y, _head_.z), 7.0)
		_rock_boat(2.0)
	var gap := ((_player.global_position - _head_) * Vector3(1, 0, 1)).length()
	var goal := _head_ + _toward(_head_) * clampf(gap - 4.2, 0.0, 1.5)
	goal.y = lerpf(_head_.y, CENTER.y + 0.30 + 0.07 * sin(_time * 1.1), t)
	_carry(goal, 2.5 if _time > 1.2 else 5.0, delta)
	_turn_to((_toward(_head_) * Vector3(1, 0, 1) + Vector3.DOWN * 0.05), 0.8, delta)


# ---------------------------------------------------------------- 맞기
func cut(from: Vector3, power: float, heavy: bool) -> bool:
	return false if state in ["gone", "dive"] else super(from, power, heavy)


func _deep(_from: Vector3) -> float:
	return 1.35 if is_open() else 0.75


func _hit(_from: Vector3, power: float, heavy: bool) -> void:
	_body.hurt = 1.0
	_say("wyvern_hurt_%d" % randi_range(1, 2), 4.0, 0.62)
	if not _angry and hp < whole * 0.5:
		_angry = true
		get_tree().call_group("notice", "tell", "뱀의 눈이 타오른다. 못이 더 빠르게 돈다.")
		_say("wyvern_roar", 8.0, 0.55)
		_begin("lift", 1.2)
		return
	_dazed += power * (1.5 if heavy else 1.0)
	if _dazed > whole * 0.17 and state in ["watch", "strike", "sweep", "spout", "stuck", "lift"]:
		_dazed = 0.0
		_mark = Vector3.ZERO
		_say("wyvern_shriek", 6.0, 0.6)
		_begin("reel", 2.8)


func burn(from: Vector3, _fire := true) -> void:
	if state not in ["gone", "dive", "dead"]:
		cut(from, 2.4 * Foe.burn(self), true)


func shoved(_from: Vector3, power: float) -> void:
	if state == "strike" and not _struck or state == "stuck":
		_dazed += whole * 0.07 * power


func dazzled(_from: Vector3, power: float) -> void:
	if state in ["watch", "strike", "spout"]:
		_mark = Vector3.ZERO
		_begin("reel", 1.8 * power)


func parried() -> void:
	_mark = Vector3.ZERO
	_begin("reel", 2.8)


func lie_dead() -> void:
	pass


func _die(from: Vector3) -> void:
	_say("wyvern_die", 8.0, 0.55)
	super(from)
	get_tree().call_group("notice", "tell", "강의 큰 뱀이 물낯에 늘어졌다. 소용돌이가 느려진다.")
	var spot := Spot.new(Vector3.ZERO, 6.5, func() -> String: return "비늘과 송곳니 거두기" if state == "dead" and _time > 2.4 and not Village.locking else "")
	add_child(spot)
	spot.used.connect(func() -> void:
		spot.queue_free()
		Village.black_out("늘어진 머리 곁에 앉아 비늘을 젖히고 송곳니를 뽑았다. 어른 팔뚝만 하다.", func() -> void:
			(den as RiverFoes).take_heart()
			queue_free()))
