class_name HydraHead
extends RiverFoe
## 머리 셋 달린 물뱀의 머리 하나. 셋이 몸통 하나(_trunk)를 함께 쓰고, 저마다 다르게 싸운다.
## 볏 달린 가운데 머리는 내리찍어 물고, 넓적한 왼쪽 머리는 독침을 뱉고, 흰 오른쪽 머리는 찬 안개를 내쉰다.
## 쓰러진 머리는 죽은 것이 아니라 늘어졌을 뿐이라, 셋을 모두 눕히기 전에 하나가 다시 깨어난다. 불로 마무리한 머리는 깨어나지 못한다.

const CENTRE := Vector3(-2500, -3.4, 3215)
const WIDE := 66.0               ## 웅덩이의 반지름
const KEEP := 5.4                ## 몸통은 사람에게서 이만큼 떨어져 선다
const DEEP := 1.1                ## 몸통이 들어갈 만한 물의 깊이
const WAKES := 48.0              ## 늘어진 머리가 깨어나는 때
const PARTS := [{file = "hydra_hood", big = 0.84, tint = Color(0.13, 0.12, 0.05)}, {file = "hydra_crest", big = 0.98, tint = Color(0.13, 0.12, 0.05)}, {file = "hydra_pale", big = 0.82, tint = Color(0.18, 0.18, 0.13)}]
const HURT := {"strike": 0.27, "sweep": 0.22, "spit": 0.12, "mist": 0.05}
const BUSY := ["strike", "sweep", "spit", "mist"]

static var _trunk := {at = CENTRE, out = false, rest = 0.0, heads = []}      ## 세 머리가 함께 아는 것

## gone 물 밑, rise 솟음, watch 내려다봄, strike 내리찍음, stuck 놓임, lift 거둠, sweep 쓸기, spit 독침, mist 안개, reel, down 늘어짐, sink 물러남, dead
var which := 1
var _body := SerpentBody.new()
var _base := Vector3.ZERO
var _head := Vector3.ZERO
var _aim := Vector3.BACK
var _mark := Vector3.ZERO
var _dazed := 0.0
var _ring_in := 0.0
var _seared := false
var _burnt := -99.0
var _bite_in := 0.0
var _fog: CPUParticles3D


func title() -> String:
	return "hydra"


func _ready() -> void:
	fights = ["rise", "watch", "strike", "stuck", "lift", "sweep", "spit", "mist", "reel"]
	state = "gone"
	_room = 0.0
	home = CENTRE
	_far = 1e6
	super()
	_voice.unit_size = 18.0
	_voice.max_distance = 220.0
	_body.file = PARTS[which].file
	_body.big = PARTS[which].big
	_body.tint = PARTS[which].tint
	_body.deep = 1.6
	_body.tall = 0.55
	_body.top_level = true
	_body.level = CENTRE.y
	add_child(_body)
	_trunk.heads = _trunk.heads.filter(func(one: Variant) -> bool: return is_instance_valid(one) and one != self)
	_trunk.heads.append(self)
	_trunk.out = false
	_base = CENTRE
	_head = CENTRE + Vector3.DOWN * 4.0
	_body.base = _base
	_body.head_at = _head
	_body.lay(Vector3(0, 0, 1))
	_body.visible = false
	_capsule(0.50, 2.2, Vector3.ZERO, true)
	global_position = _head


func _others() -> Array:
	return _trunk.heads.filter(func(one: Variant) -> bool: return is_instance_valid(one) and one != self)


func _fallen() -> int:
	return _trunk.heads.filter(func(one: Variant) -> bool: return is_instance_valid(one) and one.state in ["down", "dead"]).size()


func _is_lead() -> bool:
	for one: HydraHead in _others():
		if one.which < which and one.state not in ["down", "dead"]:
			return false
	return true


func might() -> float:
	return 3.0


func chest() -> Vector3:
	return _head + _aim * 0.95 * _body.big


func girth() -> float:
	return 0.95


func is_out() -> bool:
	return state in ["dead", "down", "sink"]


func is_open() -> bool:
	return state in ["stuck", "reel"]


func wind_at() -> Vector3:
	return chest() if not is_out() and state != "gone" else Vector3.INF


func threat() -> float:
	match state:
		"strike": return 0.0 if _struck else clampf(_time / _windup(), 0.0, 1.0)
		"sweep": return 0.0 if _struck else clampf(_time / 1.1, 0.0, 1.0)
		"spit": return 0.0 if _struck else clampf(_time / 0.8, 0.0, 0.7)
	return 0.0


func _is_angry() -> bool:
	return _fallen() > 0


func _in_reach() -> bool:
	var at: Vector3 = _player.global_position
	return Vector2(at.x - CENTRE.x, at.z - CENTRE.z).length() < WIDE + 4.0 and not _player.wounds.fallen and Indoors.now() == ""


## 사람에게서 가까우면서 몸통이 잠길 만큼 깊은 자리
func _stand() -> Vector3:
	var at: Vector3 = _player.global_position
	var to := ((CENTRE - at) * Vector3(1, 0, 1))
	var way_ := to.normalized() if to.length() > 1.0 else Vector3.FORWARD
	for turned: float in [0.0, 0.5, -0.5, 1.0, -1.0]:
		for far: float in [KEEP, KEEP + 1.5, KEEP + 3.5]:
			var spot := at + way_.rotated(Vector3.UP, turned) * far
			if CENTRE.y - Wilds.height(spot.x, spot.z) > DEEP:
				return Vector3(spot.x, CENTRE.y, spot.z)
	var far_ := minf(to.length(), 14.0)
	return Vector3(at.x + way_.x * far_, CENTRE.y, at.z + way_.z * far_)


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
		return
	_time += delta
	_look -= delta
	_wait -= delta
	_ring_in -= delta
	if _is_lead() and is_hunting():
		_trunk.rest -= delta
		if state != "rise":
			var goal := _stand()
			if not _trunk.heads.any(func(one: Variant) -> bool: return is_instance_valid(one) and one.state in ["strike", "stuck", "sweep"]):
				_trunk.at += ((goal - _trunk.at) * Vector3(1, 0, 1)).limit_length(1.0) * 2.6 * delta
	var turned := _toward(_trunk.at).cross(Vector3.UP)
	_base = _base.lerp(_trunk.at - turned * (which - 1) * 1.0 * (1.0 if state != "down" else 1.3), 1.0 - exp(-6.0 * delta))
	match state:
		"gone": _lie_in_wait()
		"rise": _rise(delta)
		"watch": _watch(delta)
		"strike": _strike(delta)
		"stuck": _stuck(delta)
		"lift": _lift(delta)
		"sweep": _sweep(delta)
		"spit": _spit(delta)
		"mist": _mist(delta)
		"reel": _reel(delta)
		"sink": _go_down(delta)
		"down", "dead": _lie(delta)
	_show(delta)


func _show(delta: float) -> void:
	_body.visible = state != "gone"
	if not _body.visible:
		return
	_body.base = _base
	_body.head_at = _head
	_body.aim = _aim
	_body.hurt = move_toward(_body.hurt, 0.0, delta * 3.0)
	_body.hump = move_toward(_body.hump, float(which == 1 and state not in ["sink", "dead"]), delta * 1.2)
	_body.limp = move_toward(_body.limp, float(state in ["down", "dead"]), delta * 0.7)
	_body.glow = lerpf(_body.glow, 0.0 if state in ["down", "dead"] else 0.2 + 1.1 * Day.night + 0.6 * float(_is_angry()), 1.0 - exp(-2.0 * delta))
	var open := 0.07 + 0.05 * sin(_time * 1.3 + which)
	match state:
		"rise": open = smoothstep(1.2, 1.6, _time) * (1.0 - smoothstep(2.6, 3.1, _time))
		"strike": open = smoothstep(0.1, _windup() * 0.8, _time) if not _struck else 0.15
		"spit", "mist": open = smoothstep(0.3, 0.8, _time) * 0.8
		"sweep": open = 0.4
		"reel": open = 0.5 + 0.2 * sin(_time * 7.0)
		"down", "dead": open = 0.35
	_body.gape = move_toward(_body.gape, open, delta * 4.5)
	_body.pose(delta)
	global_position = _head
	_solid.global_transform = Transform3D(Basis.looking_at(-_aim, Vector3.UP if absf(_aim.y) < 0.95 else Vector3.RIGHT), chest())
	if _ring_in < 0.0 and state not in ["sink", "dead"]:
		_ring_in = 0.55
		_ripple(Vector3(_base.x, CENTRE.y, _base.z), 0.4)


func _player_chest() -> Vector3:
	return _player.global_position + Vector3(0, 1.0, 0)


func _toward(from: Vector3) -> Vector3:
	var to: Vector3 = (_player.global_position - from) * Vector3(1, 0, 1)
	return to.normalized() if to.length() > 0.1 else Vector3.BACK


func _carry(to: Vector3, quick: float, delta: float) -> void:
	_head = _head.lerp(to, 1.0 - exp(-quick * delta))


func _turn_to(way_: Vector3, quick: float, delta: float) -> void:
	if way_.length() > 0.01:
		_aim = _aim.slerp(way_.normalized(), 1.0 - exp(-quick * delta)).normalized() if _aim.dot(way_.normalized()) > -0.98 else (_aim + Vector3(0.1, 0, 0.1)).normalized()


## 쉬는 머리가 떠 있는 자리. 가운데는 높고 양쪽은 벌어져 낮다
func _perch_at() -> Vector3:
	var ahead := _toward(_base)
	var side := ahead.cross(Vector3.UP) * (1 - which)
	return _base + Vector3.UP * ((4.3 if which == 1 else 3.1) + 0.3 * sin(_time * 1.2 + which * 2.0)) + ahead * (1.5 + 0.4 * sin(_time * 0.9 + which)) + side * 2.2 + side.normalized() * 0.4 * sin(_time * 0.7)


func _lie_in_wait() -> void:
	if _look < 0.0:
		_look = 0.4
		if _in_reach() and Vector2(_player.global_position.x - CENTRE.x, _player.global_position.z - CENTRE.z).length() < 58.0 and CENTRE.y - Wilds.height(_player.global_position.x, _player.global_position.z) > -1.6:
			den.stir(self)


func rouse() -> void:
	if state != "gone":
		return
	if not _trunk.out:
		_trunk.out = true
		_trunk.at = _stand()
		_trunk.rest = 1.0
		_learn()
		for one: HydraHead in _others():
			one.rouse()
	_base = _trunk.at
	_head = _base + Vector3.DOWN * 4.0
	_aim = _toward(_base)
	_body.base = _base
	_body.head_at = _head
	_body.lay(-_aim)
	if which == 1:
		_say("toad_boom", 2.0, 0.6)
		_shake(0.02)
	_begin("rise", 3.3 + 0.3 * absi(which - 1))


func _rise(delta: float) -> void:
	var late := 0.45 * absi(which - 1) + 0.2 * float(which == 2)
	var t := smoothstep(0.4 + late, 1.5 + late, _time)
	if _time > 0.5 + late and not _struck:
		_struck = true
		_splash(Vector3(_base.x, CENTRE.y, _base.z), 5.0)
	_carry((_base + Vector3.DOWN * 4.0).lerp(_perch_at(), t), 5.0, delta)
	_turn_to(_toward(_base) + Vector3.DOWN * 0.2, 2.5, delta)
	if _time > 1.5 + late and _time - delta <= 1.5 + late:
		_say("wyvern_roar", 6.0, [0.78, 0.64, 0.88][which])
		_shake(0.04)
		if which == 2:
			get_tree().call_group("notice", "tell", "물이 세 갈래로 솟는다. 머리가 셋이다.")
	if _time > _until:
		_rest(0.5 * which)


func _rest(least := 0.0) -> void:
	_mark = Vector3.ZERO
	_wait = least + (randf_range(0.8, 1.8) if _is_angry() else randf_range(1.6, 3.2))
	_trunk.rest = maxf(_trunk.rest, 0.35 if _is_angry() else 0.7)
	_begin("watch")


func _watch(delta: float) -> void:
	if not _in_reach():
		if _time > 4.0:
			for one: HydraHead in _trunk.heads.filter(func(q: Variant) -> bool: return is_instance_valid(q)):
				one.withdraw()
		return
	_carry(_perch_at(), 2.6, delta)
	_turn_to(_player_chest() - _head, 4.0, delta)
	if randf() < delta * 0.12 and not _voice.playing:
		_say("wyvern_growl_%d" % randi_range(1, 2), 0.0, [0.8, 0.62, 0.9][which])
	if _wait > 0.0 or _trunk.rest > 0.0:
		return
	if _trunk.heads.filter(func(one: Variant) -> bool: return is_instance_valid(one) and one.state in BUSY).size() >= (2 if _is_angry() else 1):
		return
	var gap := ((_player.global_position - _base) * Vector3(1, 0, 1)).length()
	_trunk.rest = 0.4 if _is_angry() else 0.9
	if which == 1 or gap < 6.5 and randf() < 0.45:
		if gap > 10.0:
			_wait = 0.6
		elif which == 1 and randf() < 0.35:
			_side = -_side
			_say("wyvern_growl_1", 4.0, 0.6)
			_tell("sweep", "목을 옆으로 낮췄다. 낮게 쓸고 지나간다. 물러나거나 몸을 낮추자.")
			_begin("sweep", 2.6)
		else:
			_say("wyvern_shriek", 2.0, [0.8, 0.66, 0.95][which])
			_tell("strike", "목을 뒤로 젖히면 내리찍는다. 비키면 머리가 바닥에 놓인다. 그때 베자.")
			_begin("strike", 3.0)
	elif which == 0:
		_say("toad_swell", 3.0, 0.8)
		_tell("spit", "목 주름을 부풀린다. 독침을 뱉는다.")
		_begin("spit", 1.9)
	else:
		_say("creeper_hiss", 4.0, 0.6)
		_tell("mist", "흰 머리가 숨을 들이마신다. 안개 속에 서 있지 말자.")
		_begin("mist", 4.0)


func _windup() -> float:
	return 0.80 if _is_angry() else 1.0


func _strike(delta: float) -> void:
	var wind := _windup()
	var ahead := _toward(_base)
	if _time < wind:
		_carry(_base + Vector3.UP * (4.9 if which == 1 else 4.0) - ahead * 0.9, 4.5, delta)
		_turn_to(_player_chest() - _head, 6.0, delta)
		if _time < wind * 0.82 or _mark == Vector3.ZERO:
			_mark = _player.global_position + _player.velocity * Vector3(0.2, 0, 0.2)
		return
	var t := clampf((_time - wind) / 0.28, 0.0, 1.0)
	var low := maxf(CENTRE.y, Wilds.height(_mark.x, _mark.z)) + 0.55
	var reach := _mark - ahead * 1.0
	_carry(Vector3(reach.x, low, reach.z), 22.0, delta)
	_turn_to((ahead + Vector3.DOWN * 0.55 * (1.0 - t)).normalized(), 12.0, delta)
	if not _struck and t >= 0.75:
		_struck = true
		_say("bite", 4.0, 0.6)
		_shake(0.045)
		if Wilds.water_at(_head) > Wilds.height(_head.x, _head.z):
			_splash(Vector3(_head.x, CENTRE.y, _head.z) + ahead * 0.8, 2.6)
		else:
			_play(_feet, "tusker_dirt", 0.0, 1.2)
		var jaws := _head + _aim * 1.3
		if ((_player.global_position - jaws) * Vector3(1, 0, 1)).length() < 1.55 and absf(_player.global_position.y - jaws.y) < 2.4:
			_player.wounds.hurt(HURT.strike * randf_range(0.93, 1.07), _head, title(), self)
			if state == "strike":
				_player.throw_self(ahead, 4.5)
		if state == "strike":
			_mark = Vector3.ZERO
			_begin("stuck", 1.7 if _is_angry() else 2.3)


func _stuck(delta: float) -> void:
	var near := _toward(_head)
	var gap := ((_player.global_position - _head) * Vector3(1, 0, 1)).length()
	var goal := _head + near * clampf(gap - 2.4, -0.5, 0.5)
	goal.y = maxf(CENTRE.y, Wilds.height(_head.x, _head.z)) + 0.60 + 0.08 * sin(_time * 3.0)
	_carry(goal, 2.5, delta)
	_turn_to(near + Vector3.DOWN * 0.06, 1.6, delta)
	if _time > _until:
		_begin("lift", 1.0)


func _lift(delta: float) -> void:
	_carry(_perch_at(), 3.5, delta)
	_turn_to(_player_chest() - _head, 3.0, delta)
	if _time > _until:
		_rest()


func _sweep(delta: float) -> void:
	var gap := clampf(((_player.global_position - _base) * Vector3(1, 0, 1)).length(), 3.0, 8.5)
	if _time < 1.1:
		_mark = _toward(_base)
	var a := (-1.2 if _time < 1.1 else lerpf(-1.2, 1.2, smoothstep(1.1, 1.7, _time))) * _side
	var out: Vector3 = _mark.rotated(Vector3.UP, a)
	var spot := _base + out * gap
	spot.y = maxf(CENTRE.y, maxf(Wilds.height(spot.x, spot.z), _player.global_position.y - 0.2 if _time > 1.1 else -1e6)) + 1.05
	_carry(spot, 5.0 if _time < 1.1 else 20.0, delta)
	_turn_to((out + _mark.rotated(Vector3.UP, a + 0.9 * _side) * 0.9).normalized(), 9.0, delta)
	if _time > 1.1 and _time < 1.75 and not _struck and ((_player.global_position - chest()) * Vector3(1, 0, 1)).length() < 1.5:
		_struck = true
		if _player._height > 1.3:
			_say("tusker_toss", 2.0, 0.8)
			_player.wounds.hurt(HURT.sweep * randf_range(0.93, 1.07), chest(), title(), self)
			if state == "sweep":
				_player.throw_self(out.cross(Vector3.UP) * -_side, 6.0)
		else:
			_tell("duck", "큰 머리가 머리카락을 스치고 지나갔다.")
	if _time > _until:
		_rest()


func _spit(delta: float) -> void:
	_carry(_perch_at() + _toward(_base) * (1.6 * smoothstep(0.8, 0.95, _time) - 0.8 * smoothstep(0.1, 0.7, _time)), 7.0, delta)
	_turn_to(_player_chest() - _head, 7.0, delta)
	if not _struck and _time > 0.85:
		_struck = true
		_say("toad_tongue", 4.0, 0.8)
		for i in 5 if _is_angry() else 3:
			var spread := Vector3(randf_range(-1.5, 1.5), 0, randf_range(-1.5, 1.5)) * float(i > 0)
			get_tree().create_timer(0.14 * i).timeout.connect(func() -> void:
				if is_instance_valid(self) and state == "spit":
					FenShot.throw("venom", get_parent(), _head + _aim * 1.5, _player_chest() + _player.velocity * Vector3(0.2, 0, 0.2) + spread, HURT.spit, self, _player))
	if _time > _until:
		_rest()


## 찬 안개를 낮게 깔아 보낸다. 머리를 천천히 돌리므로 옆으로 벗어날 수 있다
func _mist(delta: float) -> void:
	var ahead := _toward(_base)
	_carry(_base + Vector3.UP * 2.4 + ahead * 1.9 + ahead.cross(Vector3.UP) * (1 - which) * 1.4, 3.0, delta)
	_turn_to(_player_chest() + Vector3.DOWN * 0.5 - _head, 5.0 if _time < 0.9 else 0.85, delta)
	if _fog == null:
		_make_fog()
	_fog.global_position = _head + _aim * 1.5
	_fog.direction = _aim
	_fog.emitting = _time > 0.9 and _time < 3.3
	if _fog.emitting:
		_bite_in -= delta
		if not _struck:
			_struck = true
			_say("wyvern_dive", 2.0, 0.7)
		var to := _player_chest() - _fog.global_position
		if to.length() < 10.0 and to.normalized().dot(_aim) > 0.90 and _time > 0.9 + to.length() / 9.0:
			_player.slow(0.45, 0.4)
			if _bite_in < 0.0:
				_bite_in = 0.6
				_player.wounds.hurt(HURT.mist, _head, title(), self)
	if _time > _until:
		_rest()


func _make_fog() -> void:
	_fog = CPUParticles3D.new()
	_fog.top_level = true
	_fog.amount = 34
	_fog.lifetime = 1.5
	_fog.emitting = false
	_fog.local_coords = false
	_fog.spread = 13.0
	_fog.gravity = Vector3(0, -0.4, 0)
	_fog.initial_velocity_min = 7.0
	_fog.initial_velocity_max = 9.5
	_fog.damping_min = 2.0
	_fog.damping_max = 3.5
	_fog.angle_min = -180.0
	_fog.angle_max = 180.0
	_fog.scale_amount_min = 0.9
	_fog.scale_amount_max = 1.5
	_fog.scale_amount_curve = Curve.new()
	_fog.scale_amount_curve.add_point(Vector2(0, 0.25))
	_fog.scale_amount_curve.add_point(Vector2(1, 1.0))
	_fog.color_ramp = Gradient.new()
	_fog.color_ramp.offsets = PackedFloat32Array([0.0, 0.2, 0.6, 1.0])
	_fog.color_ramp.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.34), Color(1, 1, 1, 0.22), Color(1, 1, 1, 0)])
	var sheet := QuadMesh.new()
	sheet.size = Vector2(2.6, 2.6)
	var puff := StandardMaterial3D.new()
	puff.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	puff.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	puff.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	puff.vertex_color_use_as_albedo = true
	puff.albedo_color = Color(0.74, 0.82, 0.84).lerp(Color(0.10, 0.14, 0.20), Day.night)
	var soft := GradientTexture2D.new()
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(0.5, 0.0)
	soft.gradient = Gradient.new()
	soft.gradient.set_color(0, Color.WHITE)
	soft.gradient.set_color(1, Color(1, 1, 1, 0))
	puff.albedo_texture = soft
	puff.proximity_fade_enabled = true
	sheet.material = puff
	_fog.mesh = sheet
	add_child(_fog)


func _reel(delta: float) -> void:
	if _fog != null:
		_fog.emitting = false
	var low := maxf(CENTRE.y, Wilds.height(_head.x, _head.z)) + 0.8 + 0.25 * sin(_time * 5.0)
	_carry(Vector3(_head.x, low, _head.z), 3.0, delta)
	_turn_to(_aim.rotated(Vector3.UP, sin(_time * 4.0) * 0.3) * Vector3(1, 0.3, 1), 3.0, delta)
	if _time > _until:
		_begin("lift", 0.9)


## 사람이 멀리 가 버리면 물 밑으로 돌아가 기운을 되찾는다
func withdraw() -> void:
	if state in ["gone", "sink", "dead"]:
		return
	hp = minf(maxf(hp, 0.0) + whole * 0.5, whole)
	_seared = false
	_trunk.out = false
	_solid.process_mode = Node.PROCESS_MODE_INHERIT
	_begin("sink", 2.6)


func _go_down(delta: float) -> void:
	_carry(_base + Vector3.DOWN * 4.5, 2.0, delta)
	_turn_to(_toward(_base) + Vector3.DOWN * 0.4, 2.0, delta)
	if _time > _until:
		_begin("gone")


## 늘어진 머리. 물낯이나 물가에 떠 있다
func _lie(delta: float) -> void:
	if _fog != null:
		_fog.emitting = false
	if _time > 0.9 and not _struck:
		_struck = true
		_shake(0.04)
		_splash(Vector3(_head.x, CENTRE.y, _head.z), 4.0)
	var goal := _head
	goal.y = maxf(CENTRE.y + 0.12 + 0.05 * sin(_time * 1.1), Wilds.height(_head.x, _head.z) + 0.30)
	_carry(goal, 3.0 if _time > 1.0 else 5.5, delta)
	_turn_to(_aim * Vector3(1, 0, 1) + Vector3.DOWN * 0.05, 1.2, delta)
	if state == "down" and not _seared and _time > WAKES:
		hp = whole * 0.4
		_solid.process_mode = Node.PROCESS_MODE_INHERIT
		get_tree().call_group("notice", "tell", "늘어졌던 머리가 다시 눈을 떴다!")
		_say("wyvern_roar", 5.0, 0.8)
		_begin("lift", 1.6)


# ---------------------------------------------------------------- 맞기
func cut(from: Vector3, power: float, heavy: bool) -> bool:
	return false if is_out() or state == "gone" else super(from, power, heavy)


func _deep(_from: Vector3) -> float:
	return 1.35 if is_open() else 0.8


func _hit(_from: Vector3, power: float, heavy: bool) -> void:
	_body.hurt = 1.0
	_say("wyvern_hurt_%d" % randi_range(1, 2), 2.0, [0.85, 0.7, 0.95][which])
	_dazed += power * (1.5 if heavy else 1.0)
	if _dazed > whole * 0.34 and state in ["watch", "strike", "sweep", "spit", "mist", "stuck", "lift"]:
		_dazed = 0.0
		_mark = Vector3.ZERO
		_begin("reel", 2.4)


func burn(from: Vector3, _fire := true) -> void:
	if is_out() or state == "gone":
		return
	_burnt = Time.get_ticks_msec() * 0.001
	cut(from, 2.2 * Foe.burn(self), true)


func shoved(_from: Vector3, power: float) -> void:
	_dazed += whole * 0.10 * power


func dazzled(_from: Vector3, power: float) -> void:
	if state in ["watch", "strike", "spit", "mist"]:
		_mark = Vector3.ZERO
		_begin("reel", 1.6 * power)


func parried() -> void:
	_mark = Vector3.ZERO
	_begin("reel", 2.4)


## 머리 하나가 늘어진다. 셋이 모두 늘어지면 비로소 죽는다
func _die(from: Vector3) -> void:
	hp = 0.0
	_speed = 0.0
	_say("wyvern_die", 5.0, [0.8, 0.62, 0.9][which])
	_seared = Time.get_ticks_msec() * 0.001 - _burnt < 5.0
	_begin("down")
	_solid.process_mode = Node.PROCESS_MODE_DISABLED
	var left: int = _trunk.heads.filter(func(one: Variant) -> bool: return is_instance_valid(one) and one.state not in ["down", "dead"]).size()
	if left > 0:
		get_tree().call_group("notice", "tell", ("불에 덴 머리가 늘어졌다. 다시 깨어나지 못할 것이다. " if _seared else "머리 하나가 늘어졌다. 아직 숨을 쉰다. 깨어나기 전에 나머지도 눕히자. ") + "남은 머리 %d개." % left)
		return
	for one: HydraHead in _others():
		one._perish()
		den.killed[one.id] = Day.count
	super(from)
	_struck = true
	get_tree().call_group("notice", "tell", "마지막 머리가 물낯에 늘어졌다. 웅덩이가 조용해진다.")
	var spot := Spot.new(Vector3.ZERO, 6.0, func() -> String: return "비늘과 독니 거두기" if state == "dead" and _time > 2.4 and not Village.locking else "")
	add_child(spot)
	spot.used.connect(func() -> void:
		spot.queue_free()
		Village.black_out("세 머리의 입을 차례로 벌리고 독니를 뽑았다. 가장 큰 것은 단검만 하다.", func() -> void:
			FenFoes.fen.take_heads()
			for one: HydraHead in _others():
				one.queue_free()
			queue_free()))


func _perish() -> void:
	state = "dead"
	_solid.process_mode = Node.PROCESS_MODE_DISABLED
