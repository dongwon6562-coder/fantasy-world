class_name Wolf
extends Node3D
## 밤마다 들판에서 내려오는 늑대. 멀리서 울고, 담 너머에서 지켜보다가, 무너진 담을 넘어 골목으로 들어온다.
## 빛을 보면 머뭇거리고 불에 데면 달아난다. 플레이어가 가게로 피하면 문밖을 서성이다 돌아간다.

const GAP := -10.3                                ## 담이 무너져 낮은 자리(z)
const OUTSIDE := Vector3(3.55, 0, GAP)            ## 담을 넘기 전에 웅크리는 곳
const INSIDE := Vector3(0.45, 0, GAP)
const LOOKOUT := Vector3(5.9, 0, -11.6)           ## 처음 모습을 드러내는 곳
const AWAY := Vector3(34.0, 0, -31.0)
const FAR_SOUND := Vector3(70, 6, -80)            ## 무리가 우는 언덕
const LIVING_LAYER := 2
## 밤늦게까지 밖에 남아 있을 수 있는 사람과 그 자리
const STRAGGLERS := {
	"finn": [Vector3(3.0, 0, 13.4), Vector3(-2.4, 0, 18.2)], "helga": [Vector3(5.4, 0, 10.6)], "linet": [Vector3(5.6, 0, 19.2)],
	"gunter": [Vector3(3.2, 0, 21.4)], "neighbor": [Vector3(0.3, 0, -16.5), Vector3(0.5, 0, 1.5)],
}

const STALK := 0.85              ## 빠르기(m/s)
const TROT := 2.6
const CHARGE := 5.6
const FLEE := 7.0
const BITE_RANGE := 1.55
const BITE_HURT := 0.27
const BITE_PERSON := 0.5         ## 주민이 한 번 물렸을 때 다치는 만큼
const REACH := 40.0              ## 이 안에 있는 사람을 노린다
const LATE := 0.4                ## 늑대가 우는 밤에 누군가 밖에 남아 있을 가능성
const BITE_TIME := 0.55
const LEAP_TIME := 0.72
const DEEP := 1.9                ## 이만큼 깊이 베일 때마다 한 번 덴 것과 같다
const BURNS := 2                 ## 이만큼 데면 달아난다
const EDGE := 1.15               ## 골목 가운데에서 벗어날 수 있는 거리
const INN_DOOR := Vector3(-2.95, 0, -33.1)       ## 여관 문 앞의 길
const SIEGE := 38.0              ## 플레이어가 숨으면 이만큼 기다리다 돌아간다

## gone 없음, call 언덕에서 울음, watch 담 너머에서 지켜봄, come 담으로 다가옴, crouch, leap,
## prowl 노려보며 맴돎, charge 달려듦, bite, retreat 물러남, flinch 불에 데어 움찔함, flee, leave
var state := "gone"
var ending := ""                 ## 지난번에 어떻게 끝났는가: won 불로 쫓음, left 스스로 돌아감
var last_night := -1             ## 마지막으로 다녀간 밤

var _body: WolfBody
var _player: Node3D
var _solid := AnimatableBody3D.new()
var _shape := CollisionShape3D.new()
var _voice := AudioStreamPlayer3D.new()
var _paws := AudioStreamPlayer3D.new()
var _far := AudioStreamPlayer3D.new()
var _land: Array = []            # 들판의 땅: [모양, 자리]
var _time := 0.0                 # 지금 상태로 지낸 시간
var _wait := 8.0
var _yaw := 0.0
var _speed := 0.0
var _burns := 0
var _cuts := 0.0                 # 베인 깊이
var _struck := false             # 칼에 베이거나 방패에 튕겨 나간 적이 있다
var _bites := 0
var _hidden := 0.0               # 플레이어가 숨은 시간
var _side := 1.0
var _bitten := false
var _howls := 0
var _breath := 0.0
var _outward := false            # 담을 넘어 나가는 중
var _smoke: CPUParticles3D
var _prey: PersonHarm            # 노리는 주민. 없으면 플레이어를 노린다
var _fed := false                # 누군가를 쓰러뜨렸다. 더 싸우지 않고 돌아간다


func _ready() -> void:
	add_to_group("wolf")
	add_to_group("beasts")
	add_to_group("windblown")
	_body = WolfBody.new()
	add_child(_body)
	for node: VisualInstance3D in _body.find_children("*", "MeshInstance3D", true, false):
		node.layers |= LIVING_LAYER
	_body.stepped.connect(_on_step)
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.26
	capsule.height = 1.2
	_shape.shape = capsule
	_shape.rotation.x = PI / 2
	_shape.position = Vector3(0, 0.6, 0)
	_shape.disabled = true
	_solid.sync_to_physics = false
	_solid.add_child(_shape)
	add_child(_solid)
	_voice.position = Vector3(0, 0.85, 0.7)
	_voice.unit_size = 5.0
	_voice.max_distance = 70.0
	_voice.attenuation_filter_cutoff_hz = 20500.0
	_paws.unit_size = 2.2
	_paws.max_distance = 22.0
	_paws.volume_db = -7.0
	add_child(_voice)
	add_child(_paws)
	_far.top_level = true
	_far.position = FAR_SOUND
	_far.unit_size = 55.0
	_far.max_distance = 400.0
	add_child(_far)
	_add_smoke()
	_vanish()
	_learn_land.call_deferred()
	Memory.keep(self, "wolf")


func remember() -> Dictionary:
	return {ending = ending, last_night = last_night}


## 늑대가 와 있던 때를 불러오면 울음소리부터 다시 시작한다
func recall(kept: Dictionary) -> void:
	ending = kept.get("ending", "")
	last_night = int(kept.get("last_night", -1))
	_wait = 12.0


func is_here() -> bool:
	return state != "gone"


## 골목에서 플레이어를 노리는 중인가
func is_hunting() -> bool:
	return _prey == null and state in ["prowl", "charge", "bite", "retreat", "flinch", "crouch", "leap"]


## 불을 겨눌 자리
func chest() -> Vector3:
	return global_position + Vector3(0, 0.62, 0) + _ahead() * 0.25


func might() -> float:
	return 1.5


## 얼마나 곧 물릴 참인가 0~1
func threat() -> float:
	if _prey != null:
		return 0.0
	var away := _flat(_player.global_position - global_position).length()
	if state == "bite" and not _bitten:
		return 1.0
	return clampf(1.0 - (away - 1.4) / 2.6, 0.0, 1.0) if state == "charge" else 0.0


func is_open() -> bool:
	return state == "flinch"


func smoulder() -> void:
	_smoke.restart()


## 방패에 떠밀렸다
func shoved(_from: Vector3, _power: float) -> void:
	if is_hunting() and state not in ["crouch", "leap"]:
		parried()


## 터진 빛에 눈이 멀었다. 늑대는 빛을 무서워한다
func dazzled(from: Vector3, _power: float) -> void:
	shoved(from, 1.0)
	_wait = 6.0


## 불이 이만큼 안을 지나면 맞는다
func girth() -> float:
	return 0.62


func wind_at() -> Vector3:
	return chest() if visible else Vector3.INF


## 바람을 맞으면 데지는 않지만 물러난다. 덤벼들던 것도 그친다
func blow(from: Vector3, power: float) -> void:
	if state in ["gone", "call", "flee", "leap", "crouch", "leave"]:
		return
	_body.bite = 0.0
	_body.howl = 0.0
	_play("snarl_2", 0.0)
	if state in ["watch", "come"]:     # 담 밖에서는 멈칫할 뿐이다
		_speed = -2.0
		return
	_yaw_away(from)
	_speed = -5.5 * power
	_begin("flinch")


## 늑대가 다녀갔고, 이 밤 이야기를 아직 할 만한가
func news() -> String:
	return ending if not is_here() and last_night >= 0 and Day.count - last_night <= 1 and Day.night < 0.7 else ""


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
		return
	_time += delta
	match state:
		"gone": _rest(delta)
		"call": _call()
		"watch": _watch(delta)
		"come": _come(delta)
		"crouch": _crouch()
		"leap": _leap()
		"prowl": _prowl(delta)
		"charge": _charge(delta)
		"bite": _bite(delta)
		"retreat": _retreat(delta)
		"flinch": _flinch(delta)
		"flee", "leave": _go_away(delta)
	if state in ["gone", "call"]:
		RenderingServer.global_shader_parameter_set("beast", Vector4.ZERO)
		return
	if is_here() and (Day.part in [0, 4, 5] or (Day.part == 3 and Day.night < 0.55)) and state in ["watch", "come", "prowl", "retreat"]:
		_begin("leave")
	_breathe(delta)
	_body.speed = _speed if state != "leap" else 7.5
	_body.shine = 2.0 * smoothstep(0.3, 0.8, Day.night)
	var at := global_position
	RenderingServer.global_shader_parameter_set("beast", Vector4(at.x, at.z, _yaw, 1.0 - clampf((at.y - _ground(at)) * 1.6, 0.0, 1.0)))


func _begin(next: String) -> void:
	state = next
	_time = 0.0


## 이번 밤에 아직 오지 않았으면, 어두워진 뒤 얼마쯤 지나 온다
func _rest(delta: float) -> void:
	var dark := (Day.part == 1 and Day.night > 0.5) or Day.part == 2
	if not dark or last_night == Day.count or Happenings.is_taken():
		_wait = maxf(_wait, 4.0)
		return
	_wait -= delta
	if _wait > 0.0:
		return
	Memory.save()                # 쓰러지면 돌아올 때
	Memory.keep_before()
	_prey = null
	_fed = false
	Memory.risky = true
	_burns = 0
	_cuts = 0.0
	_bites = 0
	_hidden = 0.0
	_howls = 0
	_play_far(randi_range(1, 3))
	get_tree().call_group("seat", "rouse")
	get_tree().call_group("notice", "tell", "멀리서 늑대가 운다.")
	get_tree().call_group("talkers", "hear_howl")
	_begin("call")
	if last_night >= 0 and randf() < LATE:   # 처음 오는 밤에는 아무도 남지 않는다
		_leave_someone_out()


## 누군가 미처 집에 들어가지 못했다. 플레이어가 들여보내거나 지켜 주지 않으면 늑대가 노린다
func _leave_someone_out() -> void:
	var errands := []
	for who: String in STRAGGLERS:
		if Village.is_well(who) and Village.harm_of(who).state == "well":
			var errand: PersonErrand = get_tree().get_first_node_in_group(who).owner.get_node("Errand")
			if errand.get("doing") == "away":
				errands.append([errand, STRAGGLERS[who]])
	errands.shuffle()
	for found: Array in errands:
		var at: Vector3 = found[1].pick_random()
		if found[0]._is_unseen(at):
			found[0].be_late(at)
			await get_tree().create_timer(4.5).timeout
			get_tree().call_group("notice", "tell", "%s 아직 누가 남아 있다." % ("광장에" if at.z > SquareRoute.GATE_Z else "골목 아래쪽에"))
			return


## 가장 가까운 먹이를 고른다. 문 안에 있는 사람은 노리지 못한다
func _choose_prey(anew: bool) -> void:
	if _prey != null and _prey.state == "down":
		_prey = null
		_fed = true
		return
	if _prey != null and not anew and _prey.owner_node().visible:
		return
	var was := _prey
	_prey = null
	var least := INF if Place.is_indoors(_player.global_position) else _flat(_player.global_position - global_position).length()
	for talk: PersonTalk in get_tree().get_nodes_in_group("talkers"):
		var away := _flat(talk.owner.global_position - global_position).length()
		if talk.owner.visible and not talk.is_inside() and not talk is GuardTalk and not PersonHarm.is_child(talk.harm.who()) and away < minf(least, REACH):
			least = away
			_prey = talk.harm
	if _prey != null and _prey != was:
		get_tree().call_group("notice", "tell", "늑대가 %s 노린다!" % PersonHarm.with(PersonHarm.name_of(_prey.who()), "을", "를"))
		_prey.owner_node().get_node("Errand").flee(60.0)


## 노리는 상대가 있는 자리
func _mark() -> Vector3:
	return _player.global_position if _prey == null else _prey.owner_node().global_position


func _is_mark_inside() -> bool:
	return _is_player_inside() if _prey == null else not _prey.owner_node().visible


## 언덕의 무리가 운다. 사람들이 집에 들어갈 때까지 기다린다
func _call() -> void:
	if _time > 16.0 and (_time > 55.0 or not _is_street_busy()):
		_appear(LOOKOUT)
		_turn_to(_player.global_position, 100.0)
		_begin("watch")


func _is_street_busy() -> bool:
	return get_tree().get_nodes_in_group("talkers").any(func(person: PersonTalk) -> bool:
		return person.owner.visible and not person is GuardTalk and not person.is_inside() and person.owner.global_position.z > -30.0)


## 담 너머에서 한 번 울고, 이쪽을 바라본다
func _watch(delta: float) -> void:
	_speed = move_toward(_speed, 0.0, delta * 3.0)
	var crying := _howls == 1 and _time < 6.6
	_body.howl = move_toward(_body.howl, float(crying and _time > 1.6), delta * 1.6)
	if _howls == 0 and _time > 1.2:
		_howls = 1
		_play("howl_near", 9.0)
	if not crying:
		_turn_to(_mark(), 1.6 * delta)
		_stare(delta, 1.0)
	if _time > 11.0:
		_body.howl = 0.0
		_begin("come")


func _come(delta: float) -> void:
	_stare(delta, 0.6)
	var hidden := _is_mark_inside()
	# 플레이어가 바로 앞에 있으면 넘어오지 않고 노려본다
	if _walk_to(OUTSIDE, TROT if global_position.distance_to(OUTSIDE) > 3.0 else STALK * 1.4, delta) and (hidden or _flat(_mark() - INSIDE).length() > 2.0 or _time > 14.0):
		_outward = false
		_begin("crouch")


func _crouch() -> void:
	_speed = 0.0
	var way := (OUTSIDE - INSIDE) if _outward else (INSIDE - OUTSIDE)
	_turn_to(global_position + way, 0.12)
	_body.stalk = move_toward(_body.stalk, 1.0, 0.06)
	if _time > 0.55:
		_shape.disabled = true
		_play("pant_1", -4.0)
		_begin("leap")


func _leap() -> void:
	var from := INSIDE if _outward else OUTSIDE
	var to := OUTSIDE if _outward else INSIDE
	var t := clampf(_time / LEAP_TIME, 0.0, 1.0)
	var at := from.lerp(to, t)
	at.y = lerpf(_ground(from), _ground(to), t) + 4.0 * t * (1.0 - t)
	global_position = at
	_yaw = lerp_angle(_yaw, atan2(to.x - from.x, to.z - from.z), 0.3)
	global_rotation = Vector3(lerpf(-0.42, 0.42, t), _yaw, 0)
	_body.stalk = 0.0
	if t < 1.0:
		return
	global_rotation = Vector3(0, _yaw, 0)
	_on_step(global_position)
	_speed = 1.8
	if _outward:
		_begin("flee" if ending == "won" else "leave")
	else:
		_shape.disabled = false
		_begin("prowl")
		_wait = 3.2
		_play("snarl_1", 1.0)


## 낮게 엎드려 다가오며 틈을 본다. 빛이 있으면 더 멀리서 오래 머뭇거린다
func _prowl(delta: float) -> void:
	_choose_prey(_time <= delta * 1.5)
	if _fed:
		_begin("leave")
		return
	var gap := _flat(_mark() - global_position)
	if _is_mark_inside():
		_besiege(delta)
		return
	_hidden = 0.0
	var bright := _is_bright()
	var room := 5.4 if bright else 3.9
	_stare(delta, 1.0)
	_body.stalk = move_toward(_body.stalk, 1.0, delta * 1.5)
	_body.growl = move_toward(_body.growl, 1.0 if gap.length() < 9.0 else 0.3, delta * 1.8)
	if _time > _wait * 0.5 and fmod(_time, 2.3) < delta:
		_side = -_side
	if gap.length() > room + 0.5:
		_walk_to(_along(_mark()), TROT if gap.length() > 10.0 else STALK * 1.5, delta)
	elif gap.length() < room - 1.2 and bright:   # 빛에서 뒷걸음질하는 대신 옆으로 비킨다
		_walk_to(_along(global_position - gap.normalized() * 3.0), STALK * 1.6, delta)
	else:
		# 정면을 보면서 좌우로 천천히 옮겨 다닌다
		var goal := global_position + Vector3(_side * 0.8, 0, 0)
		_slide(goal, STALK * 0.55, delta)
		_turn_to(_mark(), 2.4 * delta)
	_snarl(delta)
	if _time > _wait and gap.length() < room + 1.5 and _faces_player(0.5):
		_bitten = false
		_play("snarl_%d" % randi_range(1, 2), 4.0)
		_begin("charge")


## 문밖을 서성이다가, 나오지 않으면 돌아간다
func _besiege(delta: float) -> void:
	_hidden += delta
	_body.growl = move_toward(_body.growl, 0.0, delta)
	_body.stalk = move_toward(_body.stalk, 0.25, delta)
	_body.gaze = _body.gaze.lerp(Vector2(-0.5 * _side, -0.15), 1.0 - exp(-2.0 * delta))
	var goal := Vector3(-0.15 + 0.5 * _side, 0, -9.6 + 2.6 * _side)
	if Place.of(_player.global_position) != "bakery":
		goal = INN_DOOR + Vector3(0.35, 0, -1.9) * _side
	if _walk_to(_along(goal), STALK * 1.25, delta) and fmod(_time, 6.0) < delta:
		_side = -_side
		_play("growl_%d" % randi_range(1, 4), -4.0)
	if _hidden > SIEGE:
		_begin("leave")


func _charge(delta: float) -> void:
	var gap := _flat(_mark() - global_position)
	_body.stalk = move_toward(_body.stalk, 0.0, delta * 4.0)
	_body.growl = 1.0
	_body.gaze = _body.gaze.lerp(Vector2.ZERO, 1.0 - exp(-8.0 * delta))
	if _is_mark_inside() or _time > 2.6:
		_step_back()
	elif gap.length() < BITE_RANGE + 0.25 and _faces_player(0.6):
		_begin("bite")
	else:
		_walk_to(_mark(), CHARGE, delta, 7.0)


func _bite(delta: float) -> void:
	var gap := _flat(_mark() - global_position)
	_body.bite = clampf(_time / BITE_TIME, 0.0, 1.0)
	_speed = move_toward(_speed, 2.2 if gap.length() > 1.05 else 0.0, delta * 16.0)
	_turn_to(_mark(), 4.0 * delta)
	_move(delta)
	if not _bitten and _time > BITE_TIME * 0.45:
		_bitten = true
		if gap.length() < BITE_RANGE and not _is_mark_inside():
			_bites += 1
			_play("bite", 5.0)
			if _prey != null:
				_prey.hit(BITE_PERSON, "wolf", global_position)
			else:
				_player.wounds.hurt(BITE_HURT * randf_range(0.9, 1.15), global_position + Vector3(0, 0.8, 0), "wolf", self)
	if _time > BITE_TIME:
		_body.bite = 0.0
		_step_back()


## 한 번 덤빈 뒤에는 거리를 벌리고 다시 틈을 본다
func _step_back() -> void:
	_side = -1.0 if randf() < 0.5 else 1.0
	_wait = randf_range(1.8, 3.4) * (1.9 if _is_bright() else 1.0)
	_begin("retreat")


func _retreat(delta: float) -> void:
	var away := signf(global_position.z - _mark().z)
	if away == 0.0:
		away = -1.0
	var z := clampf(_mark().z + away * 6.0, -24.0, 5.5)
	var goal := Vector3(PersonRoute.center(z) + _side * 0.5, 0, z)
	if SquareRoute.has(_mark()):
		goal = _mark() + _flat(global_position - _mark()).normalized().rotated(Vector3.UP, _side * 0.5) * 6.0
	_body.growl = move_toward(_body.growl, 0.2, delta * 2.0)
	_body.stalk = move_toward(_body.stalk, 0.0, delta * 3.0)
	_body.gaze = _body.gaze.lerp(Vector2.ZERO, 1.0 - exp(-5.0 * delta))
	if _walk_to(goal, TROT * 1.25, delta, 4.5) or _time > 2.6:
		_begin("prowl")


## 불에 데었다. 처음에는 움찔해 물러나고, 더 데면 달아난다
func burn(from: Vector3, fire := true) -> void:
	if state in ["gone", "call", "flee", "leap"]:
		return
	_burns += 1
	_body.bite = 0.0
	_body.howl = 0.0
	if fire:
		_smoke.restart()
	_play("yelp", 5.0)
	if state in ["watch", "come", "leave"]:   # 담 밖에 있거나 돌아가던 중이면 그대로 달아난다
		_finish("won")
		_begin("flee")
		return
	_yaw_away(from)
	_begin("flinch")


## 칼에 베였다. 두 번 깊이 베이면 불에 덴 것만큼 겁을 먹는다
func cut(from: Vector3, power: float, _heavy: bool) -> bool:
	if state in ["gone", "call", "flee", "leap"]:
		return true
	_cuts += power
	_struck = true
	if _cuts >= DEEP:
		_cuts = 0.0
		burn(from, false)
		return true
	_body.bite = 0.0
	_play("yelp", 3.0)
	if state != "flinch":
		_yaw_away(from)
		_step_back()
	return true


## 물려다가 방패에 튕겨 나갔다
func parried() -> void:
	_struck = true
	_body.bite = 0.0
	_play("yelp", 1.0)
	_yaw_away(_player.global_position)
	_begin("flinch")


func _yaw_away(from: Vector3) -> void:
	var way := _flat(global_position - from).normalized()
	_side = signf(way.x) if way.x != 0.0 else 1.0
	_speed = -2.6


func _flinch(delta: float) -> void:
	_body.growl = move_toward(_body.growl, 0.0, delta * 5.0)
	_body.stalk = 0.7 * (1.0 - clampf(_time / 0.5, 0.0, 1.0))
	_body.gaze = Vector2(0.5 * _side, -0.2) * sin(PI * clampf(_time / 0.6, 0.0, 1.0))
	_speed = move_toward(_speed, 0.0, delta * 6.0)
	_move(delta)
	if _time < 0.6:
		return
	if _burns >= BURNS:
		_finish("won")
		_begin("flee")
	else:
		_wait = 5.0
		_begin("retreat")


## 담을 넘어 들판으로 돌아간다
func _go_away(delta: float) -> void:
	var speed := FLEE if state == "flee" else TROT
	_body.growl = move_toward(_body.growl, 0.0, delta * 3.0)
	_body.stalk = move_toward(_body.stalk, 0.0, delta * 3.0)
	_body.gaze = _body.gaze.lerp(Vector2.ZERO, 1.0 - exp(-4.0 * delta))
	if state == "leave" and last_night != Day.count:
		_finish("left")
	if _is_in_street():
		if _walk_to(_along(INSIDE), minf(speed, 4.8), delta, 5.0):
			_outward = true
			_begin("crouch")
		return
	if state == "flee" and _time > 0.8 and fmod(_time, 0.42) < delta:
		_play("pant_%d" % randi_range(1, 2), -6.0)
	_walk_to(AWAY, speed, delta)
	if global_position.x > 27.0 or _time > 14.0:
		_vanish()
		if ending == "won":
			await get_tree().create_timer(5.0).timeout
			_play_far(randi_range(1, 3), -7.0)


func _finish(how: String) -> void:
	if how == "won":
		Requests.count_deed("hunt", "wolf")
		if _struck:              # 칼이나 방패에 부딪혀 이가 부러졌다. 불로 쫓으면 남지 않는다
			_drop_fang()
	_struck = false
	ending = how
	_prey = null
	last_night = Day.count - int(Day.part in [0, 4, 5])   # 날이 샌 뒤에 물러가도 지난밤의 일이다
	Memory.risky = false


func _drop_fang() -> void:
	var fang := Arms.make("m_fang")
	fang.rotation = Vector3(0, randf() * TAU, 0)
	var spot := Spot.new(Vector3.ZERO, 2.6, func() -> String: return "송곳니 줍기")
	spot.top_level = true
	spot.add_child(fang)
	spot.used.connect(func() -> void:
		Gear.gain({"fang": randi_range(1, 2)}, "부러진 ")
		spot.queue_free())
	get_parent().add_child(spot)
	spot.global_position = global_position + Vector3(0, 0.02, 0)


func _vanish() -> void:
	state = "gone"
	_wait = 14.0
	_speed = 0.0
	visible = false
	_body.process_mode = Node.PROCESS_MODE_DISABLED
	_shape.set_deferred("disabled", true)


func _appear(at: Vector3) -> void:
	global_position = Vector3(at.x, _ground(at), at.z)
	visible = true
	_body.process_mode = Node.PROCESS_MODE_INHERIT
	for part in ["stalk", "growl", "howl", "bite"]:
		_body.set(part, 0.0)


func _is_player_inside() -> bool:
	return Place.is_indoors(_player.global_position) or Forest.is_outside(_player.global_position)     # 마을 밖까지는 쫓지 않는다


## 골목이나 광장에 들어와 있는가. 거짓이면 담 밖의 들판이다
func _is_in_street() -> bool:
	return SquareRoute.has(global_position) or absf(global_position.x - PersonRoute.center(global_position.z)) < 2.0


func _is_bright() -> bool:
	return _player.find_child("LightSpell", true, false).lit and _flat(_player.global_position - global_position).length() < 8.0


func _faces_player(narrow: float) -> bool:
	var way := _flat(_mark() - global_position)
	return absf(angle_difference(_yaw, atan2(way.x, way.z))) < narrow


## 휜 골목을 따라가도록 조금 앞의 자리를 돌려준다
func _along(goal: Vector3) -> Vector3:
	var far := goal.z - global_position.z
	if SquareRoute.has(global_position) != SquareRoute.has(goal):   # 광장의 문으로
		if SquareRoute.has(global_position):
			return Vector3(0, 0, 9.0 if absf(global_position.x) > 0.6 and global_position.z > 9.4 else 5.5)
		return Vector3(0, 0, minf(global_position.z + 3.0, 10.0))
	if absf(far) < 3.5 or SquareRoute.has(goal):
		return goal
	var z := global_position.z + signf(far) * 3.0
	return Vector3(PersonRoute.center(z), 0, z)


## 그곳으로 걸어간다. 닿으면 참
func _walk_to(goal: Vector3, speed: float, delta: float, agile := 3.2) -> bool:
	var way := _flat(goal - global_position)
	if way.length() < 0.35:
		_speed = move_toward(_speed, 0.0, delta * 7.0)
		_body.turn = 0.0
		_move(delta)
		return _speed < 0.3
	var off := _turn_to(goal, agile * delta)
	var wish := minf(speed, way.length() * 2.6 + 0.3) * clampf(1.25 - absf(off) * 0.75, 0.15, 1.0)
	_speed = move_toward(_speed, wish, delta * (7.0 if wish > _speed else 9.0))
	_move(delta)
	return false


## 몸은 그대로 두고 옆으로 옮긴다
func _slide(goal: Vector3, speed: float, delta: float) -> void:
	_speed = move_toward(_speed, speed, delta * 3.0)
	global_position += _flat(goal - global_position).limit_length(speed * delta)
	_settle()


func _move(delta: float) -> void:
	global_position += _ahead() * _speed * delta
	_settle()


## 골목에서는 벽과 술통에 닿지 않게 하고, 발밑의 땅에 맞춘다
func _settle() -> void:
	var at := global_position
	if SquareRoute.has(at):
		at = SquareRoute.clear(at)
	elif _is_in_street():
		var middle := PersonRoute.center(at.z)
		at.x = clampf(at.x, middle - (0.75 if at.z < -5.5 and at.z > -12.0 else EDGE), middle + EDGE)
		at.z = maxf(at.z, -38.0)
	at.y = lerpf(at.y, _ground(at), 0.35)
	global_position = at
	global_rotation = Vector3(0, _yaw, 0)


## 그쪽으로 몸을 돌리고, 남은 각도를 돌려준다
func _turn_to(goal: Vector3, most: float) -> float:
	var way := goal - global_position
	var off := angle_difference(_yaw, atan2(way.x, way.z))
	var step := clampf(off, -most, most)
	_yaw = wrapf(_yaw + step, -PI, PI)
	_body.turn = lerpf(_body.turn, clampf(off * 2.0, -1.5, 1.5), 0.1)
	global_rotation = Vector3(0, _yaw, 0)
	return off


## 머리를 플레이어에게 고정한다
func _stare(delta: float, much: float) -> void:
	var way: Vector3 = (_player.eye_position() if _prey == null else _prey.eyes()) - (global_position + Vector3(0, 0.8, 0))
	var goal := Vector2(clampf(angle_difference(_yaw, atan2(way.x, way.z)), -1.2, 1.2), clampf(atan2(way.y, _flat(way).length()), -0.3, 0.5)) * much
	_body.gaze = _body.gaze.lerp(goal, 1.0 - exp(-5.0 * delta))


func _ahead() -> Vector3:
	return Vector3(sin(_yaw), 0, cos(_yaw))


func _snarl(delta: float) -> void:
	_breath -= delta
	if _breath <= 0.0 and not _voice.playing:
		_breath = randf_range(0.15, 0.7)
		_play("growl_%d" % randi_range(1, 4), 1.0)


## 가까이에서 뛰거나 노려볼 때 들리는 숨
func _breathe(_delta: float) -> void:
	if state in ["come", "retreat"] and not _voice.playing and _speed > 2.0:
		_play("pant_%d" % randi_range(1, 2), -9.0)


func _play(sound: String, louder := 0.0) -> void:
	_voice.stream = load("res://beasts/sounds/%s.ogg" % sound)
	_voice.pitch_scale = randf_range(0.95, 1.04)
	_voice.volume_db = louder
	_voice.bus = _bus()
	_voice.play()


func _play_far(number: int, louder := 0.0) -> void:
	_far.stream = load("res://beasts/sounds/howl_far_%d.ogg" % number)
	_far.volume_db = louder
	_far.bus = _bus()
	_far.play()


## 가게 안에서는 문밖의 소리로 들린다
func _bus() -> StringName:
	return &"Outside" if _is_player_inside() and AudioServer.get_bus_index("Outside") >= 0 else &"Master"


func _on_step(at: Vector3) -> void:
	if not _is_in_street():
		return
	_paws.global_position = at
	_paws.stream = load("res://beasts/sounds/paw_%d.ogg" % randi_range(1, 4))
	_paws.pitch_scale = randf_range(0.9, 1.1)
	_paws.bus = _bus()
	_paws.play()


## 들판에는 걸을 수 있는 땅이 없으므로 보이는 모형에서 높이를 찾는다
func _learn_land() -> void:
	for node: MeshInstance3D in get_parent().find_children("land*", "MeshInstance3D", true, false):
		_land.append([node.mesh.generate_triangle_mesh(), node.global_transform])


func _ground(at: Vector3) -> float:
	if SquareRoute.has(at) or absf(at.x - PersonRoute.center(at.z)) < 1.75:
		var query := PhysicsRayQueryParameters3D.create(Vector3(at.x, 1.0, at.z), Vector3(at.x, -4.0, at.z))
		query.exclude = [_solid.get_rid(), _player.get_rid()] if _player != null else [_solid.get_rid()]
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		return hit.position.y if hit else 0.0
	for land: Array in _land:
		var inward: Transform3D = land[1].affine_inverse()
		var hit: Dictionary = land[0].intersect_ray(inward * Vector3(at.x, 30, at.z), inward.basis * Vector3.DOWN)
		if hit:
			return (land[1] * hit.position).y
	return 0.0


## 불에 덴 털에서 피어나는 연기
func _add_smoke() -> void:
	_smoke = CPUParticles3D.new()
	_smoke.emitting = false
	_smoke.one_shot = true
	_smoke.position = Vector3(0, 0.8, 0.2)
	_smoke.amount = 14
	_smoke.lifetime = 1.6
	_smoke.explosiveness = 0.5
	_smoke.local_coords = false
	_smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_smoke.emission_sphere_radius = 0.22
	_smoke.direction = Vector3.UP
	_smoke.gravity = Vector3(0, 0.5, 0)
	_smoke.initial_velocity_min = 0.2
	_smoke.initial_velocity_max = 0.6
	_smoke.scale_amount_min = 0.7
	_smoke.scale_amount_max = 1.5
	_smoke.color = Color(0.22, 0.19, 0.18)
	_smoke.color_ramp = Speck.fade([[0.0, 0.0], [0.15, 0.4], [1.0, 0.0]])
	_smoke.mesh = Speck.puff(0.3)
	add_child(_smoke)


static func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0, v.z)
