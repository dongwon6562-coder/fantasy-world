class_name Risen
extends Bandit
## 묻힌 병사. 싸움터의 흙이 옛 병사를 기억해 다시 빚은 것이라, 쓰러져도 나팔 소리가 들리면 또 일어난다.
## 직책은 넷: 방패(shield)는 줄을 지어 막고, 창(spear)은 그 뒤에서 찌르고, 활(bow)은 멀리서 쏘고, 나팔(horn)은 쓰러진 동무를 다시 일으킨다.
## 싸우는 법은 산적(Bandit)의 것을 빌리고, 플레이어뿐 아니라 맞은편 병사도 노린다. 누구를 노릴지는 band.foes_of(이 병사)가 알려 준다.

const ROLES := {"shield": "bandit", "spear": "pike", "bow": "archer", "horn": "bandit", "knight": "bandit"}
const HOLDS := {"shield": "sword", "spear": "spear", "bow": "bow", "horn": "sword", "knight": "sword"}
const STATS := {
	"shield": {hp = 20.0, walk = 1.0, run = 2.5, hurt = {"chop": 0.25, "sweep": 0.20, "back": 0.18, "bash": 0.10}, pause = [0.9, 2.0], poise = 5.0, daze = 1.1, girth = 0.42, push = 2.2},
	"spear": {hp = 15.0, walk = 1.0, run = 2.7, hurt = {"stab": 0.27, "jab": 0.17, "sweep": 0.18}, pause = [0.8, 1.7], poise = 3.2, daze = 1.1, girth = 0.38, push = 2.8},
	"bow": {hp = 11.0, walk = 1.0, run = 2.8, hurt = {"shot": 0.20}, pause = [0.8, 1.4], poise = 1.5, daze = 1.0, girth = 0.36, push = 3.2},
	"horn": {hp = 30.0, walk = 0.9, run = 2.3, hurt = {"chop": 0.28, "sweep": 0.22, "back": 0.20, "bash": 0.10}, pause = [1.0, 2.2], poise = 6.0, daze = 1.2, girth = 0.44, push = 1.8},
	"knight": {hp = 34.0, walk = 1.1, run = 2.9, hurt = {"chop": 0.30, "sweep": 0.25, "back": 0.22, "bash": 0.12}, pause = [0.6, 1.4], poise = 7.0, daze = 1.0, girth = 0.44, push = 1.6},
}
const KIN := 8.5                 ## 병사끼리 때릴 때 플레이어에게 주는 아픔에 곱하는 만큼
const BLOW := [1.1, 3.4]         ## 나팔: [부는 동안 일으키기 시작하는 때, 다 부는 때]
const CALLS := 28.0              ## 나팔 소리가 닿는 거리
const RAISES := 3                ## 한 번에 일으키는 수
const LIES := 9.0                ## 쓰러진 뒤 흙으로 돌아갈 때까지. 그 전에도 뒤에도 나팔은 일으킨다

signal rose

var post := "shield"
var side := "blue"
var ally := false                ## 플레이어와 같은 편에 섰다
var last := false                ## 다시는 일어나지 않는다
var _kin := false                # 병사에게 맞는 중
var _blow_wait := randf_range(7.0, 11.0)
var _blew := false
var _tween: Tween
var _calm := Vector3.ZERO         # 멈춰 섰을 때 바라보는 곳


func _init(what := "shield", of := "blue") -> void:
	post = what
	side = of
	super(ROLES[what])
	_k = _k.duplicate(true)
	_k.merge(STATS[what], true)
	hp = _k.hp
	name = "Risen"


func _make_body() -> GoblinBody:
	return RisenBody.new()


func mine() -> RisenBody:
	return body as RisenBody


func title() -> String:
	return "risen_" + post


func might() -> float:
	return 2.8 if post in ["horn", "knight"] else 2.2


func made_of() -> String:
	return "iron" if _rang or post in ["shield", "horn", "knight"] and randf() < 0.5 else "stone"


func is_hollow() -> bool:
	return true


## 자리에 세운다. buried면 흙 속에 누워 부르기를 기다린다
func place(at: Vector3, yaw: float, look: float, buried := false) -> void:
	mine().post = post
	mine().side = side
	setup(HOLDS[post], look, at, yaw)
	_voice_low()
	if buried:
		_lie_in_earth()
	else:
		mine().awake = 1.0


func _voice_low() -> void:
	body._voice.pitch_scale = {"shield": 0.86, "spear": 0.96, "bow": 1.02, "horn": 0.80, "knight": 0.74}[post] * randf_range(0.95, 1.05)


func _ready() -> void:
	super()
	remove_from_group("bandits")
	add_to_group("risen")
	_feet.volume_db = -4.0


# ---------------------------------------------------------------- 소리. 말은 하지 않고 쇠와 흙이 운다
func _call_out(_topic: String, _louder := 0.0, _press := false) -> void:
	pass


func _say(act: String, louder := 0.0) -> void:
	if act == "chat" and randf() < 0.6 or act == "bark" and randf() < 0.5:
		return
	body.speak({"mutter": ["husk_creak_1", "husk_creak_2"], "shout": ["husk_wake"], "bark": ["husk_creak_1", "husk_creak_2"], "chat": ["husk_creak_1", "husk_creak_2"], "hurt": ["husk_hit_1", "husk_hit_2"]}[act].pick_random(), louder - 4.0)


func _last_cry() -> void:
	body.speak("husk_die", 0.0)


func _treads() -> String:
	return "husk"


# ---------------------------------------------------------------- 맞은편 병사가 노리고 때릴 수 있게 하는 것. 이름은 동료(Companion)의 것과 같다
func at() -> Vector3:
	return global_position


func eyes() -> Vector3:
	return global_position + Vector3(0, 1.62, 0)


func can_be_hit() -> bool:
	return is_inside_tree() and state not in ["dead", "still", "rising", "hush", "rest"] and visible


func lure() -> float:
	return {"shield": 1.5, "horn": -5.0, "bow": -2.0}.get(post, 0.0)


func struck_by_beast(by: Node3D, much: float) -> void:
	_kin = true
	cut(by.chest(), much * KIN, randf() < 0.22)
	_kin = false
	if state != "dead" and _prey == null and randf() < 0.5:
		turn_on(by)


func pierced(from: Vector3, much: float) -> void:
	_kin = true
	cut(from + (from - global_position).normalized() * 6.0, much * KIN, false)
	_kin = false


# ---------------------------------------------------------------- 누구와 싸우는가
func _is_hunting_ground(at_: Vector3) -> bool:
	return Wilds.holds(at_)


func _leash() -> float:
	return 90.0


## 가장 가까운 상대를 고른다. 편이 아닌 플레이어도 그 가운데 하나다
func _choose_prey(delta: float) -> void:
	if _prey != null and (not is_instance_valid(_prey) or not _prey.can_be_hit()):
		_prey = null
		_weigh = 0.0
	_weigh -= delta
	if _weigh > 0.0 or state not in ["chase", "recover", "idle", "back"]:
		return
	_weigh = randf_range(0.7, 1.4)
	var best: Node3D = null
	var near := 60.0
	for one: Node3D in band.foes_of(self):
		if not one.can_be_hit():
			continue
		var far: float = _flat(one.at() - global_position).length() - one.lure() - (1.2 if one == _prey else 0.0)
		if far < near:
			near = far
			best = one
	if best != null and _wants_player() and _player_gap().length() - (1.2 if _prey == null else 0.0) < near:
		best = null
	_prey = best


func _wants_player() -> bool:
	return not ally and _player != null and not _player.wounds.fallen and _player_gap().length() < _k.sight * 1.3


func _has_foe() -> bool:
	return _prey != null or _wants_player()


func _idle(delta: float) -> void:
	if _prey != null:
		_begin("chase")
	elif not ally:
		super(delta)


func _chase(delta: float) -> void:
	if not _has_foe():
		_lost += delta
		if _lost > 1.2:
			_seen = 0.0
			_begin("back")
		else:
			_walk().stop()
		return
	_lost = 0.0
	if post == "horn" and _would_blow(delta):
		return
	var way := _gap()
	_dodge_blade(way, way.length())
	_press(delta, way, way.length())


func _go_back(delta: float) -> void:
	if _has_foe():
		_begin("chase")
		return
	super(delta)


func _watch(delta: float) -> void:
	if not ally:
		super(delta)


func _give_up() -> void:
	_seen = 0.0
	_prey = null
	_begin("back")


func _daze() -> void:
	if _time > _dazed:
		body.kneel = 0.0
		_begin("chase")


func _run_away() -> void:
	_begin("chase")


func yield_up() -> void:
	pass


func _shoot_from_afar(delta: float, way: Vector3, away: float) -> void:
	if _prey != null and away < SHOOT[1] and away > 4.6 and _shot_wait < 0.0 and absf(_off(way)) < 0.45:
		_shot_wait = randf_range(2.4, 4.6)      # 병사끼리는 차례를 기다리지 않는다
		_attack("shot")
		return
	super(delta, way, away)


func _swinging(delta: float) -> void:
	if _swing == "shot" and _prey != null:
		if body.windup() < 0.86:
			_aim = _prey.chest()
		_my_body().bow.aim = _aim
		if not body.is_swinging():
			_wait = 0.8
			_begin("recover")
		return
	super(delta)


func _throw() -> void:
	var arrow := LoosedArrow.new()
	get_parent().add_child(arrow)
	arrow.called = "risen_bow"
	arrow.at_foe = _prey
	arrow.fly(_my_body().bow._bow.global_position, _aim + Vector3(randf_range(-0.12, 0.12), randf_range(-0.10, 0.10), randf_range(-0.12, 0.12)), _k.hurt.shot, self, _player)


# ---------------------------------------------------------------- 나팔
## 쓰러진 동무가 가까이 있으면 멈춰 서서 분다. 부는 동안 맞으면 끊긴다
func _would_blow(delta: float) -> bool:
	_blow_wait -= delta
	if _blow_wait > 0.0 or band.fallen_of(self).is_empty():
		return false
	if _gap().length() < 2.2 and randf() > delta * 0.6:       # 코앞에 적이 있으면 좀처럼 불지 못한다
		return false
	_walk().stop()
	_blew = false
	_begin("blow")
	return true


func _other(delta: float) -> void:
	match state:
		"blow":
			mine().blowing = move_toward(mine().blowing, 1.0, delta * 2.4)
			_walk().face(_mark())
			if not _blew and _time > 0.65:
				_blew = true
				WarLand.sound("horn_%d" % (1 if side == "blue" else 2), eyes(), 4.0, 22.0)
			if _time > BLOW[0] and _time - delta <= BLOW[0]:
				for one: Risen in band.fallen_of(self).slice(0, RAISES):
					one.raise_up(randf_range(0.0, 0.8))
			if _time > BLOW[1]:
				_blow_wait = randf_range(15.0, 21.0)
				_begin("chase")
		"rising":
			if _time > 1.2 and body.body.fallen:
				body.body.rise()
				_walk().rise()
			elif _time > 1.6 and not body.body.is_lying():
				_shape.set_deferred("disabled", false)
				_begin("chase")
				rose.emit()
		"hush":
			_walk().face(_calm)
		_: super(delta)


func _process(delta: float) -> void:
	if state == "still":
		if _player == null:
			_player = get_tree().get_first_node_in_group("player")
		return
	if state != "blow" and mine().blowing > 0.0:
		mine().blowing = move_toward(mine().blowing, 0.0, delta * 3.0)
	mine().awake = move_toward(mine().awake, 0.0 if state == "dead" else 1.0, delta * 0.9)
	super(delta)


## 플레이어를 노릴 때만 참이다. 저희끼리 싸우는 병사 곁에서는 쉬거나 말을 걸 수 있다
func is_hunting() -> bool:
	return not ally and _prey == null and _in_fight()


func _in_fight() -> bool:
	return super.is_hunting() or state == "blow"


func is_out() -> bool:
	return state in ["dead", "still", "rising", "rest"]


# ---------------------------------------------------------------- 쓰러지고 일어난다
func _take(amount: float, from: Vector3, shock: float) -> void:
	if state in ["still", "rising", "hush", "rest"]:
		return
	if ally and not _kin:            # 섞여 싸우다 스치는 것은 봐준다
		band.betrayed(self)
		return
	mine().hurt = 1.0
	if not _kin:
		super(amount, from, shock)
		if state == "blow" and shock > 0.0:
			_blow_wait = 5.0
			_reel(from, _k.daze)
		return
	var was := _prey                 # 병사끼리 맞았을 때는 노리던 상대를 바꾸지 않는다
	super(amount, from, shock)
	if state != "dead":
		_prey = was


func _teach() -> void:
	pass


func _die(from: Vector3) -> void:
	_begin("dead")
	body.guard = 0.0
	body.kneel = 0.0
	mine().blowing = 0.0
	body.lean()
	_last_cry()
	_shape.set_deferred("disabled", true)
	var way := _flat(from - global_position)
	_walk().stop()
	_walk().fall_toward(_walk().clear_way(atan2(way.x, way.z)))
	body.body.looking = false
	body.body.fall()
	gone.emit(true)
	_sink(LIES if not last else 2.5, 2.6)


## 무기를 내리고 멈춰 선다
func hush(centre: Vector3) -> void:
	if is_out() or state == "hush":
		return
	_calm = centre
	_prey = null
	_walk().stop()
	_begin("hush")
	mine().blowing = 0.0
	body.kneel = 0.0


func bow() -> void:
	if state == "hush":
		body.kneel = 1.0


## 무릎을 꿇은 채 조용히 흙으로 돌아간다. 다시는 일어나지 않는다
func rest(wait: float) -> void:
	last = true
	if state == "dead":
		return
	if state in ["still", "rising"]:
		queue_free()
		return
	state = "rest"
	_shape.set_deferred("disabled", true)
	_sink(wait, 3.4)


func _sink(wait: float, time: float) -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_interval(wait)
	_tween.tween_property(body, "sunk", 1.0, time)
	_tween.tween_callback(func() -> void:
		visible = false
		if last:
			queue_free())


func _lie_in_earth() -> void:
	state = "still"
	_shape.disabled = true
	mine().sunk = 1.0
	mine().awake = 0.0
	visible = false
	body.body.fall(true)


## 흙이 사람 모양으로 뭉쳐 일어난다
func raise_up(wait := 0.0) -> void:
	if state not in ["dead", "still"] or last:
		return
	if wait > 0.0:
		await get_tree().create_timer(wait).timeout
		if state not in ["dead", "still"]:
			return
	hp = _k.hp * (0.65 if state == "dead" else 1.0)
	_strain = 0.0
	_prey = null
	visible = true
	body.body.lifeless = false
	_begin("rising")
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(body, "sunk", 0.0, 1.3)
	_kick_dust()
	_feet.global_position = global_position
	_feet.stream = load("res://beasts/sounds/husk_wake.ogg")
	_feet.play()
