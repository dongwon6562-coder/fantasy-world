class_name Companion
extends Guest
## 플레이어와 함께 다니는 주민. 하루 일과 대신 플레이어를 따라 걷고, 덤비는 것이 있으면 함께 싸우고, 모닥불 곁에서 쉰다.
## 따라올 때는 플레이어가 밟고 온 자리를 되밟으므로 나무나 벼랑에 걸리지 않는다. 멀리 뒤처지면 보이지 않는 뒤쪽에서 따라잡는다.

const GAP := 2.0                 ## 이만큼 떨어져 선다
const FASTEST := 4.3
const STEP := 0.5                ## 이만큼마다 발자국을 남긴다
const TRAIL := 180
const BEHIND := 17.0             ## 이보다 뒤처지면 따라잡을 틈을 본다
const SEE := 14.0                ## 이 안의 적과 싸운다
const LEASH := 13.0              ## 싸우면서도 플레이어에게서 이보다 멀어지지 않는다
const SPENT := 0.30              ## 몸이 이만큼만 남으면 물러난다
const RESTED := 0.55
const HEALS := 190.0             ## 걷는 동안 다 낫는 데 걸리는 시간(초)
const BY_FIRE := 40.0
## 따라 들어가지 않고 문밖에서 기다리는 곳
const OUTSIDE := ["bakery", "hall", "loft", "room", "cabin", "guild", "hollow"]
## 사람마다: arm 무기, reach 닿는 거리, power 한 번에 주는 만큼, pause 휘두르는 사이, tough 맞은 힘을 받는 만큼, lure 적의 눈을 끄는 정도(m), moves 휘두르기
const MAKE := {
	"konrad": {arm = "sword", reach = 1.55, power = 1.0, pause = [0.9, 1.8], tough = 0.48, lure = 1.6, moves = ["chop", "sweep", "thrust"]},
	"luka": {arm = "axe", reach = 1.50, power = 1.45, pause = [1.5, 2.6], tough = 0.58, lure = 0.0, moves = ["chop", "sweep"]},
	"isolde": {arm = "bow", reach = 13.0, power = 0.95, pause = [0.7, 1.6], tough = 0.85, lure = -1.5, moves = []},
}

var fighter: Fighter
var foe: Node3D
var waiting := false             ## 그 자리에서 기다려 달라고 했다
var fire: Campfire               ## 함께 쉬는 모닥불
var spent := false               ## 크게 다쳐 싸우지 못한다
var skill := 0.0                 ## 함께 싸운 만큼 는 솜씨

var _k: Dictionary
var _me: Node3D
var _player: Node3D
var _crumbs: Array[Vector3] = []
var _porch := Vector3.INF        # 플레이어가 문안으로 들기 전에 마지막으로 있던 바깥
var _think := 0.0
var _behind := 0.0               # 뒤처진 시간
var _wait_hit := 0.6
var _calm := 9.0                 # 마지막으로 싸운 뒤
var _battle := 0.0               # 싸움이 이어진 시간
var _around := 0.0
var _side := 1.0
var _aside := Vector3.ZERO
var _aloft := false              # 플레이어가 말을 타고 앞서갔다
var _idle := 0.0
var _rested := 0.0


func _init(name: String) -> void:
	super(name, "along", {})
	_k = MAKE[who]
	waiting = false


# ---------------------------------------------------------------- 만나고 헤어지기
func call_in(one: PersonErrand, _at_once: bool) -> void:
	errand = one
	body = one._body
	_me = one.owner
	_player = _me.get_tree().get_first_node_in_group("player")
	here = false
	one.invite(self)
	_me.visible = true
	_me.get_node("Solid/Shape").set_deferred("disabled", false)
	(_me.get_node("Solid") as CollisionObject3D).collision_layer = 0      # 좁은 데서 플레이어의 길과 칼을 막지 않는다
	body.walk.quick = 1.55
	body.walk.brake = 2.6
	body.walk.climb = 1.1
	fighter = Fighter.new()
	_me.add_child(fighter)
	fighter.setup(body, _k.arm)
	fighter.struck.connect(_on_struck)
	fighter.loosed.connect(_on_loosed)


func leave() -> void:
	if body == null:
		return
	super()
	if is_instance_valid(fighter):
		fighter.take_off()
	body.walk.quick = 1.0
	body.walk.brake = 1.0
	body.walk.climb = 0.55
	body.walk.get_up()
	body.rest_hands = {}
	(_me.get_node("Solid") as CollisionObject3D).collision_layer = 1
	busy = false
	Company.here.on_left(self)


func arrive(_at_once := false) -> void:
	pass


func harm() -> PersonHarm:
	return errand._talk.harm


func at() -> Vector3:
	return _me.global_position


func eyes() -> Vector3:
	return body.eye_position()


## 몬스터가 노리고 때릴 수 있는가
func can_be_hit() -> bool:
	return is_instance_valid(_me) and errand.guest == self and not harm().is_out() and _me.visible and not waiting


func lure() -> float:
	return _k.lure - (4.0 if spent else 0.0)


func is_fighting() -> bool:
	return foe != null or _calm < 3.0


## 하던 일을 버리고 달아날 만한 일에도 곁을 지키는가. 플레이어에게 맞았거나 죄를 보았으면 떠난다
func endures() -> bool:
	return not harm().grudge and not Village.is_shunned_by(who)


## 새 아침이 되었다. 플레이어가 자는 동안 문밖에서 기다렸거나 불을 지켰다
func new_day() -> void:
	harm().ease(0.6)
	spent = false
	if fire != null or waiting:
		return
	_stand_by_porch()
	Company.here.greet_morning = true


func _stand_by_porch() -> void:
	var spot_ := _porch if _porch.is_finite() else _player.global_position
	body.walk.stand_at(spot_ + Vector3(0, 0.3, 0), _player.rotation.y)
	_crumbs.clear()


# ---------------------------------------------------------------- 매 프레임
func run(delta: float) -> void:
	_think -= delta
	_calm += delta
	_leave_crumb()
	if body.walk.is_going() and Engine.get_process_frames() % 20 == 0:
		_keep_afoot()
	var health := harm().health
	if spent and health > RESTED:
		spent = false
	elif not spent and health < SPENT:
		spent = true
		Memory.keep_before()
		Company.here.say(self, "back")
	if foe == null and _calm > 4.0:
		harm().ease(delta / (BY_FIRE if fire != null else HEALS))
	foe = _find_foe()
	busy = foe != null
	gaze = foe.chest() if foe != null else Vector3.INF
	fighter.drawn = foe != null and not spent
	if foe != null:
		_calm = 0.0
		_battle += delta
		_stand_up()
		if spent:
			_fall_back(delta)
		else:
			_fight(delta)
		_keep_clear(delta)
		return
	if _battle > 0.0 and _calm > 2.5:
		if _battle > 3.0:
			Company.here.count_fight(self)
		_battle = 0.0
	if _calm < 1.6:                  # 숨을 고르고 둘러본다
		body.walk.stop()
		return
	if errand._talk.is_choosing():
		if fire == null:
			body.walk.stop()
			body.walk.face(_player.global_position)
		return
	if fire != null:
		_sit_by_fire(delta)
	elif waiting:
		body.walk.stop()
		_look_about(delta)
	else:
		_follow(delta)


## 가파른 데서 발이 땅속에 묻혔으면 끌어올린다
func _keep_afoot() -> void:
	var hit := _ray(at() + Vector3.UP * 1.7, at() + Vector3.UP * 0.35)
	if hit and hit.collider is StaticBody3D and hit.collider is not AnimatableBody3D and hit.normal.y > 0.6 and _me.visible:      # 지나가는 사람의 정수리에 올라서지 않게
		body.walk.stand_at(hit.position + Vector3.UP * 0.2, body.walk.heading())


## 플레이어가 지나온 자리를 적어 둔다
func _leave_crumb() -> void:
	var now := _player.global_position
	if _player.riding.is_on():
		_aloft = true
		_crumbs.clear()
		return
	var last: Vector3 = _crumbs[-1] if not _crumbs.is_empty() else Vector3.INF
	if last.is_finite() and last.distance_to(now) < STEP:
		return
	if last.is_finite() and last.distance_to(now) > 5.0:        # 순식간에 다른 곳으로 옮겨 갔다
		_crumbs.clear()
	_crumbs.append(now)
	if _crumbs.size() > TRAIL:
		_crumbs.pop_front()
	if not _is_shut_out(Place.of(now)):
		_porch = now


func _is_shut_out(place_name: String) -> bool:
	return place_name in OUTSIDE or place_name.begins_with("home_") or place_name.begins_with("shop_") or Castle.is_calm() or Indoors.now() != ""


# ---------------------------------------------------------------- 따라가기
func _follow(delta: float) -> void:
	var walk := body.walk
	var here_ := at()
	var goal := _player.global_position
	var inside := _is_shut_out(Place.of(goal))
	if inside:                       # 문밖에서 기다린다
		if not _porch.is_finite() or _flat(_porch - here_).length() < 1.6:
			walk.stop()
			_step_off_porch(delta)
			return
		goal = _porch
	var gap := _flat(goal - here_)
	var away := gap.length() + absf(goal.y - here_.y) * 2.0
	if _player.riding.is_on():
		if away > BEHIND:            # 말을 따라 뛸 수는 없다. 내릴 때까지 뒤에 남는다
			walk.stop()
			return
	elif away > BEHIND or _crumbs.size() < 3 and away > 6.0:
		_behind += delta
		if _behind > 0.8 and _catch_up(_behind > 7.0):
			_behind = 0.0
			return
	else:
		_behind = 0.0
	var pace_ := Vector2(_player.velocity.x, _player.velocity.z).length()
	_make_way(delta, gap, pace_)
	var near := GAP + (walk._velocity * walk._velocity * 0.13 if walk.is_going() else 0.5)      # 달려온 만큼 미끄러지므로 먼저 멈춘다
	if away < near and not inside:
		walk.stop()
		_look_about(delta)
		return
	_idle = 0.0
	walk.speed = clampf(maxf(pace_ * 1.05, away * 0.62), 0.9, FASTEST) * (1.0 - 0.3 * body.hurt)
	if _think > 0.0 and walk.is_going():
		return
	_think = 0.22
	walk.go(_way_to(goal))


## 지나온 발자국을 따라가는 길. 앞이 트였으면 가로지른다
func _way_to(goal: Vector3) -> Array[Vector3]:
	var from := at()
	var first := 0
	var least := INF
	for i in _crumbs.size():
		var away := _crumbs[i].distance_to(from)
		if away <= least:
			least = away
			first = i
	var path: Array[Vector3] = []
	if _crumbs.is_empty() or least > 4.0:
		path.append(goal)
		return path
	var last := _crumbs.size() - 1
	for i: int in [last, (first + last) / 2]:
		if i > first + 1 and _crumbs[i].distance_to(from) < 9.0 and _is_open(from, _crumbs[i]):
			first = i
			break
	for i in range(first, last + 1, 2):
		path.append(_crumbs[i])
	path.append(goal)
	return path


## 두 자리 사이가 트였고 바닥도 이어져 있는가
func _is_open(from: Vector3, to: Vector3) -> bool:
	var way := _flat(to - from)
	if _is_shut(from + Vector3(0, 0.65, 0), way.normalized(), way.length()):
		return false
	for part: float in [0.25, 0.5, 0.75]:
		var middle := from.lerp(to, part)
		var hit := _ray(middle + Vector3.UP * 1.2, middle + Vector3.DOWN * 1.6)
		if not hit or absf(hit.position.y - middle.y) > 0.55:
			return false
	return true


## 플레이어가 이쪽으로 걸어오면 비켜선다
func _make_way(delta: float, gap: Vector3, pace_: float) -> void:
	if gap.length() < 1.15 and pace_ > 0.4:
		var way := _flat(_player.velocity).normalized()
		if way.dot(-gap.normalized()) > 0.25 or gap.length() < 0.6:
			var beside := way.cross(Vector3.UP)
			if absf(beside.dot(-gap)) > 0.05:
				beside *= signf(beside.dot(-gap))
			if _is_shut(at() + Vector3(0, 0.65, 0), beside, 0.7):
				beside = -beside
			_aside = beside * 2.0
	_aside = _aside.lerp(Vector3.ZERO, 1.0 - exp(-4.0 * delta))
	if _aside.length() > 0.2:
		body.walk.slide = body.walk.slide.lerp(_aside, 1.0 - exp(-9.0 * delta))


## 서 있을 때는 플레이어를 보다가 가끔 둘레를 살핀다
func _look_about(delta: float) -> void:
	_idle += delta
	var turn := fmod(_idle, 17.0)
	if turn < 5.0 or errand._talk.is_busy():
		body.walk.face(_player.global_position)
	elif turn < 5.1:
		_side = randf_range(-1.6, 1.6)
	else:
		var way := _flat(_player.global_position - at()).rotated(Vector3.UP, _side)
		body.walk.face(at() + way)
	if fmod(_idle, 11.0) > 11.0 - delta and not body.is_moving() and body.grasp.is_empty():
		body.gesture("loosen" if randf() < 0.6 else "nod")


## 문 앞을 막지 않게 옆으로 비켜서서 기다린다
func _step_off_porch(delta: float) -> void:
	_look_about(delta)
	if _idle < 1.4 and _idle > 0.2:
		var way := _flat(_player.global_position - _porch).normalized().cross(Vector3.UP)
		if _is_shut(at() + Vector3(0, 0.65, 0), way, 1.3):
			way = -way
		if not _is_shut(at() + Vector3(0, 0.65, 0), way, 1.0):
			body.walk.slide = way * 0.9


## 플레이어가 보지 않는 뒤쪽의 발자국으로 옮겨 간다. sure면 보이더라도 등 뒤로 온다
func _catch_up(sure: bool) -> bool:
	var eye: Vector3 = _player.eye_position()
	var long := 0.0
	var before := _player.global_position
	for i in range(_crumbs.size() - 1, -1, -1):
		var crumb := _crumbs[i]
		long += before.distance_to(crumb)
		before = crumb
		if long > 13.0:
			break
		if long < 5.0 or absf(crumb.y - _player.global_position.y) > 4.0:
			continue
		if _player.facing(crumb + Vector3.UP) < 0.35 or _ray(eye, crumb + Vector3.UP * 1.3):
			_appear(crumb)
			return true
	var back := _flat(_player.global_basis.z).normalized()
	for turn: float in [0.0, 0.5, -0.5, 1.0, -1.0]:
		var way := back.rotated(Vector3.UP, turn)
		for far: float in [5.5, 3.5, 2.2]:
			var point := _player.global_position + way * far
			if (sure or far > 5.0) and _is_open(_player.global_position, point):
				_appear(point)
				return true
	if sure:
		_appear(_player.global_position + back * 0.9)
	return sure


## 좁은 틈을 함께 빠져나왔을 때처럼 바로 곁에 선다
func rejoin() -> void:
	if not waiting:
		_catch_up(true)


func _appear(point: Vector3) -> void:
	body.walk.stand_at(point + Vector3(0, 0.25, 0), atan2(_player.global_position.x - point.x, _player.global_position.z - point.z))
	if _aloft and not _player.riding.is_on():
		_aloft = false
		Company.here.say(self, "ride")


# ---------------------------------------------------------------- 싸우기
func _find_foe() -> Node3D:
	var best: Node3D = null
	var least := INF
	for beast: Node3D in _me.get_tree().get_nodes_in_group("beasts"):
		if not beast.visible or not _is_threat(beast):
			continue
		var gap := beast.global_position - at()
		var from_player := beast.global_position.distance_to(_player.global_position)
		var flying: bool = beast.has_method("is_flying") and beast.is_flying()
		if flying and (_k.arm != "bow" or gap.length() > 45.0) or not flying and (absf(gap.y) > 3.5 or gap.length() > SEE or from_player > SEE + 4.0):
			continue
		if waiting and gap.length() > 5.0 or Deep.holds(beast.global_position) != Deep.holds(at()):
			continue
		var cost := gap.length() - (2.5 if beast == foe else 0.0) + from_player * 0.35
		if cost < least:
			least = cost
			best = beast
	return best


func _is_threat(beast: Node3D) -> bool:
	if not beast.has_method("cut") or beast.has_method("is_out") and beast.is_out():
		return false
	if beast is Wolf and beast._prey == harm():
		return true
	return beast.is_hunting() or beast is Raider and beast.state == "idle"


## 칼이 들지 않는 돌비늘은 뒤집히거나 비틀거릴 때만 친다
func _is_shell(beast: Node3D) -> bool:
	return beast is Rockback and not beast.is_open()


func _fight(delta: float) -> void:
	var walk := body.walk
	_wait_hit -= delta
	_think -= delta
	var them: Vector3 = foe.global_position
	var way := _flat(them - at())
	var away := way.length()
	if _k.arm == "bow":
		_shoot_from_afar(delta, way, away)
		return
	var reach: float = _k.reach + foe.girth() * 0.7
	if _is_shell(foe):
		walk.stop()
		walk.face(them)
		if away < 4.5 and not _is_shut(at() + Vector3(0, 0.65, 0), -way.normalized(), 1.2):
			walk.slide = walk.slide.lerp(-way.normalized() * 1.6, 1.0 - exp(-8.0 * delta))
		return
	var danger: float = foe.body.windup() if foe is Brute and foe._prey == self and foe.state == "swing" else 0.0
	if danger > 0.35 and not fighter.is_swinging() and _k.arm == "sword":
		fighter.block()
	if away > reach:
		if fighter.is_swinging():
			walk.face(them)
			walk.slide = walk.slide.lerp(way.normalized() * 1.5, 1.0 - exp(-8.0 * delta))
		elif _think <= 0.0 or not walk.is_going():
			_think = 0.2
			walk.speed = clampf(away * 1.1, 1.4, 3.3) * (1.0 - 0.3 * body.hurt)
			walk.go([_flank(them, reach) if away < 5.0 else at() + _steer(way) ] as Array[Vector3])
		return
	walk.stop()
	walk.face(them)
	if _wait_hit <= 0.0 and fighter.is_ready() and not fighter.is_swinging() and absf(angle_difference(walk.heading(), atan2(way.x, way.z))) < 0.5:
		_wait_hit = randf_range(_k.pause[0], _k.pause[1]) + 0.9
		_side = 1.0 if randf() < 0.5 else -1.0
		fighter.swing(_k.moves.pick_random())
		fighter.play("res://guild/sounds/swing_%s.ogg" % ("heavy" if _k.arm == "axe" else str(randi_range(1, 3))), -5.0)
	elif not fighter.is_swinging():      # 틈을 보며 옆으로 돈다
		var out := way.normalized()
		var glide := out.cross(Vector3.UP) * _side * 0.45 + out * clampf(away - reach * 0.85, -0.6, 0.6)
		walk.slide = walk.slide.lerp(glide, 1.0 - exp(-7.0 * delta))


## 플레이어와 적 사이를 막지 않게 옆에서 다가간다. 콘라트는 앞에 선다
func _flank(them: Vector3, reach: float) -> Vector3:
	var line := _flat(_player.global_position - them).normalized()
	var mine := _flat(at() - them).normalized()
	var turn := angle_difference(atan2(line.x, line.z), atan2(mine.x, mine.z))
	if who != "konrad" and absf(turn) < 0.9:
		mine = line.rotated(Vector3.UP, 1.0 * (signf(turn) if turn != 0.0 else 1.0))
	return them + mine * reach * 0.80


## 활은 멀찍이 서서 쏜다. 다가오면 물러나고, 플레이어가 가로막으면 옆으로 옮긴다
func _shoot_from_afar(delta: float, way: Vector3, away: float) -> void:
	var walk := body.walk
	var chest: Vector3 = foe.chest()
	fighter.aim = chest
	var turned := atan2(way.x, way.z) - 0.55 * float(fighter.guard > 0.2)      # 왼쪽 어깨를 앞으로 두고 선다
	var clear := _is_line_clear(chest)
	if away > 11.0 and not fighter.is_swinging() and not (foe.has_method("is_flying") and foe.is_flying()):
		if _think <= 0.0:
			_think = 0.25
			walk.speed = 2.6
			walk.go([at() + _steer(way)] as Array[Vector3])
		return
	walk.stop()
	walk.face(at() + Vector3(sin(turned), 0, cos(turned)))
	var out := way.normalized()
	var glide := Vector3.ZERO
	if away < 4.6:
		glide = -out * (2.0 if away < 3.0 else 1.1)
		if _is_shut(at() + Vector3(0, 0.65, 0), -out, 1.2):
			glide = out.cross(Vector3.UP) * _side * 1.6
	elif not clear:
		if _think <= 0.0:
			_think = 1.6
			_side = -_side if _is_shut(at() + Vector3(0, 0.65, 0), out.cross(Vector3.UP) * _side, 1.5) else _side
		glide = out.cross(Vector3.UP) * _side * 1.3
	walk.slide = walk.slide.lerp(glide, 1.0 - exp(-7.0 * delta))
	if _wait_hit <= 0.0 and fighter.is_ready() and not fighter.is_swinging() and clear and not _is_shell(foe):
		_wait_hit = randf_range(_k.pause[0], _k.pause[1]) + Fighter.SHOT[4]
		fighter.shoot()


func _is_line_clear(chest: Vector3) -> bool:
	var from := eyes() - Vector3(0, 0.15, 0)
	var near := Geometry3D.get_closest_point_to_segment(_player.global_position + Vector3(0, 1.2, 0), from, chest)
	if near.distance_to(_player.global_position + Vector3(0, 1.2, 0)) < 0.65:
		return false
	var hit := _ray(from, chest)
	return hit.is_empty() or foe.is_ancestor_of(hit.collider) or hit.position.distance_to(chest) < foe.girth() + 0.3


func _on_struck() -> void:
	if foe == null or not is_instance_valid(foe):
		return
	var way := _flat(foe.global_position - at())
	if way.length() < _k.reach + foe.girth() + 0.35 and absf(angle_difference(body.walk.heading(), atan2(way.x, way.z))) < 0.8:
		land(foe, at() + Vector3(0, 1.2, 0), _k.power)


func _on_loosed() -> void:
	if foe == null or not is_instance_valid(foe):
		return
	var arrow := Arrow.new(foe, self, _k.power)
	_me.get_parent().add_child(arrow)
	arrow.fly(fighter._bow.global_position + fighter._bow.global_basis.z * 0.3, foe.chest())


## 상대가 맞았다
func land(beast: Node3D, from: Vector3, power: float) -> void:
	if not is_instance_valid(beast):
		return
	if beast is Raider:
		beast.last_by = who
	var soft: bool = beast.cut(from, power * (1.0 + skill), false)
	if _k.arm != "bow":
		fighter.play("res://guild/sounds/%s_%d.ogg" % (["cut", randi_range(1, 3)] if soft and not beast.has_method("is_hollow") else ["clang", randi_range(1, 2)]), 0.0)
	if beast is Brute:
		beast.turn_on(self)
		if beast.state == "dead":
			_wait_hit = 1.2


## 몬스터에게 맞았다. 콘라트는 방패로 막고, 루카는 비켜선다
func struck_by_beast(beast: Node3D, amount: float) -> void:
	amount *= Settings.harm()
	var from: Vector3 = beast.chest()
	if _k.arm == "sword" and fighter.is_ready() and randf() < (0.70 if not fighter.is_swinging() else 0.25):
		fighter.block()
		fighter.play("res://guild/sounds/block_%d.ogg" % randi_range(1, 3), 2.0)
		fighter.stagger(from, 0.25)
		_wait_hit = minf(_wait_hit, 0.45)      # 막은 다음에는 곧바로 되받아친다
		body.walk.slide = _flat(at() - from).normalized() * 1.4
		if randf() < 0.35 and beast is Brute and beast.kind in ["goblin", "husk"]:
			beast.parried()
		return
	if _k.arm == "axe" and randf() < 0.42:
		body.walk.slide = _flat(at() - from).normalized().rotated(Vector3.UP, 0.7 * _side) * 4.2
		return
	fighter.stagger(from, 0.8)
	body.walk.slide = _flat(at() - from).normalized() * 1.8
	harm().hit(amount * _k.tough, beast.get("kind") if beast.get("kind") is String else "beast", from)
	if harm().is_out():
		Company.here.on_downed(self)


## 크게 다쳐 싸우지 못한다. 적에게서 떨어져 플레이어의 뒤로 간다
func _fall_back(delta: float) -> void:
	var out := _flat(_player.global_position - foe.global_position).normalized()
	var goal := _player.global_position + out * 3.5
	var way := _flat(goal - at())
	body.walk.speed = 2.6
	if way.length() < 1.0:
		body.walk.stop()
		body.walk.face(foe.global_position)
	elif _think <= 0.0:
		_think = 0.25
		body.walk.go([at() + _steer(way)] as Array[Vector3])
	if _flat(foe.global_position - at()).length() < 1.8:
		body.walk.slide = body.walk.slide.lerp(_flat(at() - foe.global_position).normalized() * 2.2, 1.0 - exp(-8.0 * delta))


# ---------------------------------------------------------------- 모닥불
func _sit_by_fire(_delta: float) -> void:
	if fire.is_over() or _player.global_position.distance_to(fire.global_position) > 26.0:
		_stand_up()
		fire.leave()
		fire = null
		return
	var walk := body.walk
	if walk.is_seated():
		return
	var seat: Vector3 = fire.seat_of_friend()
	if _flat(seat - at()).length() > 1.3:
		if _think <= 0.0:
			_think = 0.4
			walk.speed = 1.2
			walk.go(fire.way_to_seat(at()))
		return
	walk.stop()
	var look := fire.global_position - seat
	walk.sit(seat, atan2(look.x, look.z), fire.height(), false, 4.0)
	var hands := {}
	for side: String in ["left", "right"]:
		var out := 1.0 if side == "left" else -1.0
		hands[side] = {at = Vector3(0.13 * out, fire.height() + 0.30, 0.30), along = Vector3(-0.80 * out, 0.25, 0.45).normalized(), fist = 0.25, much = 1.0}
	body.rest_hands = hands
	fighter.idle_hands = true
	fighter.lay_down(seat + look.normalized().cross(Vector3.UP) * 0.75, atan2(look.x, look.z))


func _stand_up() -> void:
	if body.walk.is_seated():
		body.walk.get_up()
		body.rest_hands = {}
	fighter.idle_hands = false
	fighter.pick_up()
	place = {}


# ---------------------------------------------------------------- 몸이 막히지 않게
func _ray(from: Vector3, to: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [_player.get_rid()]
	return _me.get_world_3d().direct_space_state.intersect_ray(query)


func _is_shut(from: Vector3, way: Vector3, far: float) -> bool:
	var side := way.cross(Vector3.UP) * 0.26
	for shift: Vector3 in [side, -side]:
		var hit := _ray(from + shift, from + shift + way * far)
		if hit and hit.normal.y < 0.6:
			return true
	return false


## 나무가 가로막으면 옆으로 돌아간다. 걸어갈 만큼의 앞을 돌려준다
func _steer(way: Vector3) -> Vector3:
	var ahead := way.normalized()
	var from := at() + Vector3(0, 0.7, 0)
	if not _is_shut(from, ahead, minf(way.length(), 2.4)):
		_around = 0.0
		return way
	if _around == 0.0:
		_around = 1.0 if randf() < 0.5 else -1.0
	for turn: float in [0.5, 0.9, 1.3, 1.8]:
		for sign_: float in [_around, -_around]:
			var beside := ahead.rotated(Vector3.UP, turn * sign_)
			if not _is_shut(from, beside, 2.0):
				_around = sign_
				return beside * 3.5
	return way


func _keep_clear(delta: float) -> void:
	var push := Vector3.ZERO
	if foe != null and is_instance_valid(foe):
		var out := _flat(at() - foe.global_position)
		var room: float = foe.girth() + 0.35
		if out.length() < room and out.length() > 0.01:
			push += out.normalized() * (room - out.length()) * 6.0 * delta
	var ball := SphereShape3D.new()
	ball.radius = 0.3
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = ball
	query.transform.origin = at() + Vector3(0, 0.78, 0)
	query.exclude = [_player.get_rid()]
	var hit := _me.get_world_3d().direct_space_state.get_rest_info(query)
	if hit and absf(hit.normal.y) < 0.6 and not instance_from_id(hit.collider_id).get_parent().is_in_group("beasts"):
		var out := _flat(at() - hit.point)
		if out.length() > 0.01 and out.length() < 0.3:
			push += out.normalized() * (0.3 - out.length())
	_me.global_position += push.limit_length(0.2)


static func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0, v.z)
