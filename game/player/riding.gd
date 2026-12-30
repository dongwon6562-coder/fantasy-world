class_name Riding
extends Node
## 말타기. 타고 있는 동안 플레이어의 걸음 대신 말을 몬다.
## 막대를 밀면 바라보는 쪽으로 나아가고, 좌우로 기울이면 돌고, 당기면 서거나 뒷걸음친다. "박차"를 누르면 힘이 남는 동안 내달린다.
## 말은 사람을 밟지 않고, 벼랑과 문 안으로는 들어가지 않는다. 낮은 울타리("hurdle" 무리)는 달려서 뛰어넘는다.

signal mounted
signal left
signal leapt

const WALK := 1.7
const TROT := 3.6
const CANTER := 6.6
const GALLOP := 10.5
const CITY := 3.0                ## 도시와 광장에서 낼 수 있는 빠르기
const BACK := -0.75
const TURNS := [[0.0, 1.9], [2.0, 1.7], [4.0, 1.25], [7.0, 0.95], [11.0, 0.65]]      ## [빠르기, 1초에 도는 각도]
const EYE := 0.80                ## 앉는 자리에서 눈까지
const WIND := 9.0                ## 쉬지 않고 내달릴 수 있는 시간(초)
const LESSON := 45.0             ## 이만큼 갈 때마다 말타기가 는다(m)
const DROP := 1.5                ## 이보다 깊이 꺼진 곳으로는 내려가지 않는다
const LOW := 0.34                ## 넘을 수 있는 턱의 높이
const HIGH := 0.55               ## 산길에서 몸이 앞뒤로 기울 수 있는 만큼
const HALF := 1.15               ## 말의 가운데에서 가슴까지
const SUMMIT := -152.0           ## 산에서는 산막까지만 오른다

var horse: Creature              ## 타고 있는 말. 없으면 null
var speed := 0.0
var _ridden := 0.0               # 아직 배움으로 셈하지 않은 길
var heading := 0.0               ## 말이 향한 쪽(말의 +z)
var stamina := 1.0
var spurred := false

var _want := 0.0
var _shape := CollisionShape3D.new()
var _tall := CollisionShape3D.new()
var _busy := false               # 오르거나 내리는 중
var _seat := 0.0                 # 안장에 앉은 정도
var _from := Vector3.ZERO        # 오르내리기 전의 눈
var _tilt := 0.0
var _look := 0.0
var _cap := INF                  # 앞을 살펴 정한 빠르기의 한도
var _why := ""
var _leap := -1.0                # 뛰어넘는 중이면 0~1
var _leap_from := Vector3.ZERO
var _leap_to := Vector3.ZERO
var _leap_time := 0.6
var _stuck := 0.0
var _jam := 0.0                  # 막혀서 잠깐 서는 시간
var _told := {}
var _off: Button
var _spur: Button
var _bar := ColorRect.new()
var _bar_back := ColorRect.new()
var _rush := AudioStreamPlayer.new()       # 귓가를 스치는 바람
var _choosing := false
@onready var _player: CharacterBody3D = get_parent()


func _ready() -> void:
	add_to_group("beside_choices")
	var barrel := CapsuleShape3D.new()
	barrel.radius = 0.36
	barrel.height = 2.3
	_shape.shape = barrel
	var rider := CapsuleShape3D.new()
	rider.radius = 0.26
	rider.height = 2.45
	_tall.shape = rider
	for shape: CollisionShape3D in [_shape, _tall]:
		shape.disabled = true
		_player.add_child.call_deferred(shape)
	_rush.stream = load("res://mountain/sounds/air.ogg")
	_rush.volume_db = -60.0
	add_child(_rush)
	_build_buttons()


func _build_buttons() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 9
	_off = UiStyle.button("내리기")
	UiStyle.place_action(_off, 0)
	_off.offset_top -= 40
	_off.offset_bottom -= 40
	_off.pressed.connect(dismount)
	_spur = UiStyle.button("박차")
	_spur.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_spur.offset_left = -UiStyle.MARGIN - 192      # 막기 자리. 말 위에서는 방패를 들지 않는다
	_spur.offset_right = -UiStyle.MARGIN - 100
	_spur.offset_top = -170
	_spur.offset_bottom = -82
	_spur.pressed.connect(spur)
	Coach.mark(_spur, "spur")
	for made: Control in [_off, _spur]:
		made.visible = false
		layer.add_child(made)
	for bar: ColorRect in [_bar_back, _bar]:
		bar.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.offset_left = -UiStyle.MARGIN - 186
		bar.offset_right = -UiStyle.MARGIN - 106
		bar.offset_top = -176
		bar.offset_bottom = -173
		bar.visible = false
		layer.add_child(bar)
	_bar_back.color = Color(0, 0, 0, 0.45)
	_bar.color = UiStyle.GOLD
	add_child(layer)


func make_room(choosing: bool) -> void:
	_choosing = choosing
	_show_buttons()


func _show_buttons() -> void:
	var on := horse != null and not _busy and not _choosing
	_off.visible = on
	_spur.visible = on
	_bar.visible = _spur.visible and stamina < 0.995
	_bar_back.visible = _bar.visible


func is_on() -> bool:
	return horse != null


## 지금 올라탈 수 있는가
func can_mount() -> bool:
	return horse == null and not _busy and not _player.is_holding() and not _player.is_working() and not _player._seated and not _player.wounds.fallen


# ---------------------------------------------------------------- 오르고 내리기

func mount(what: Creature) -> void:
	if not can_mount():
		return
	_busy = true
	_player.blade.sheathe()
	what.take_reins(true)
	what.body.saddle_up()
	# 왼쪽 옆구리로 다가가 등자를 밟고 오른다
	var side := what.global_transform * Vector3(0.72, 0, 0.12)
	if what.to_local(_player.global_position).x < 0.0:
		side = what.global_transform * Vector3(-0.72, 0, 0.12)
	_player.work_at(side, what.global_transform * Vector3(0, 1.45, 0.25), _player.EYE_HEIGHT, 0.45)
	await get_tree().create_timer(0.5).timeout
	if not is_instance_valid(what):
		_player.leave_work()
		_busy = false
		return
	horse = what
	heading = what.heading()
	speed = 0.0
	stamina = 1.0
	spurred = false
	_tilt = 0.0
	_cap = INF
	_from = _player.eye_position()
	_seat = 0.0
	_play("res://beasts/sounds/tack_%d.ogg" % randi_range(1, 2), -4.0)
	_player._working = false
	_player._seated = false
	_player.global_position = what.global_position + Vector3(0, 0.02, 0)
	_player.velocity = Vector3.ZERO
	_player.get_node("Shape").disabled = true
	_shape.disabled = false
	_tall.disabled = false
	_player.add_collision_exception_with(what.solid)
	what.body.tack.ride(true)
	what.body.tack.show_hands(false)
	_player._yaw = heading + PI
	_player._pitch = -0.28
	_player._follow = 5.0
	Spot.hushed = true
	mounted.emit()
	var rise := create_tween()
	rise.tween_property(self, "_seat", 1.0, 0.85).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await get_tree().create_timer(0.5).timeout
	if horse != null:
		horse.body.tack.show_hands(true)
	if rise.is_running():
		await rise.finished
	_busy = false
	_show_buttons()


## 내릴 자리를 찾아 내려선다. 둘 곳이 없으면 거짓
func dismount(thrown := false) -> bool:
	if horse == null or _busy or _leap >= 0.0:
		return false
	var at := _landing()
	if not at.is_finite():
		get_tree().call_group("notice", "tell", "여기에는 내려설 자리가 없다.")
		return false
	if absf(speed) > 2.2 and not thrown:
		spurred = false
		_want = 0.0
		while horse != null and absf(speed) > 1.0:
			await get_tree().process_frame
			speed = move_toward(speed, 0.0, get_process_delta_time() * 6.0)
		if horse == null:
			return false
		at = _landing()
		if not at.is_finite():
			return false
	_busy = true
	speed = 0.0
	_show_buttons()
	_player.blade.sheathe()
	var was := horse
	was.body.tack.show_hands(false)
	was.body.speed = 0.0
	_from = at + Vector3(0, _player.EYE_HEIGHT, 0)
	if not thrown:
		_play("res://beasts/sounds/tack_%d.ogg" % randi_range(1, 2), -6.0)
		var down := create_tween()
		down.tween_property(self, "_seat", 0.0, 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		await down.finished
	_leave(at)
	return true


func _leave(at: Vector3) -> void:
	var was := horse
	horse = null
	_busy = false
	speed = 0.0
	Spot.hushed = false
	_rush.stop()
	_shape.disabled = true
	_tall.disabled = true
	_player.get_node("Shape").disabled = false
	_player.global_position = at + Vector3(0, 0.03, 0)
	_player.velocity = Vector3.ZERO
	_player._height = _player.EYE_HEIGHT
	if is_instance_valid(was):
		_player.remove_collision_exception_with(was.solid)
		was.body.tack.ride(false)
		was.body.rotation.x = 0.0
		was.take_reins(false)
	_show_buttons()
	left.emit()


## 말의 옆에서 내려설 만한 땅. 없으면 INF
func _landing() -> Vector3:
	var space := _player.get_world_3d().direct_space_state
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.27
	capsule.height = 1.5
	for spot: Vector3 in [Vector3(0.80, 0, 0.1), Vector3(-0.80, 0, 0.1), Vector3(0.85, 0, -0.7), Vector3(-0.85, 0, -0.7), Vector3(0, 0, -1.7), Vector3(0, 0, 1.9)]:
		var at := horse.global_transform * spot
		var down := PhysicsRayQueryParameters3D.create(at + Vector3(0, 1.3, 0), at - Vector3(0, 1.0, 0))
		down.exclude = [_player.get_rid(), horse.solid.get_rid()]
		var floor_ := space.intersect_ray(down)
		if floor_.is_empty() or floor_.normal.y < 0.6:
			continue
		var room := PhysicsShapeQueryParameters3D.new()
		room.shape = capsule
		room.transform.origin = floor_.position + Vector3(0, 1.08, 0)
		room.exclude = down.exclude
		if space.intersect_shape(room, 1).is_empty():
			return floor_.position
	return Vector3.INF


# ---------------------------------------------------------------- 몰기

func spur() -> void:
	if horse == null or stamina < 0.2:
		return
	spurred = not spurred
	if spurred:
		horse.say("snort_%d" % randi_range(1, 3), -2.0)
		Input.vibrate_handheld(25)


## 놀라거나 맞았다. 말이 뛰쳐나간다
func startle() -> void:
	if horse == null or _busy or Life.has("ride", 4):
		return
	horse.say("neigh_%d" % randi_range(1, 2), 1.0)
	stamina = maxf(stamina, 0.5)
	if speed > 0.5:
		spurred = true


## 쉬지 않고 내달릴 수 있는 시간
func _wind() -> float:
	return WIND * (1.0 + 0.4 * Life.ease_of("ride") + (0.4 if Life.has("ride", 1) else 0.0)) * (3.0 if Life.has("ride", 5) else 1.0)


## 걸은 길이만큼 말타기가 는다. 내달리면 더 는다
func _learn(delta: float) -> void:
	_ridden += absf(speed) * delta * (1.5 if speed > CANTER else 1.0)
	if _ridden > LESSON:
		_ridden -= LESSON
		Life.practise("ride", 0.25)


func _turn_rate() -> float:
	var fast := absf(speed)
	for i in TURNS.size() - 1:
		if fast <= TURNS[i + 1][0]:
			return remap(fast, TURNS[i][0], TURNS[i + 1][0], TURNS[i][1], TURNS[i + 1][1])
	return TURNS[-1][1]


## 물리 장면마다 부른다. input은 막대(x 오른쪽, y 뒤쪽)
func drive(delta: float, input: Vector2) -> void:
	if _player.wounds.fallen:
		dismount(true)
		return
	if _leap >= 0.0:
		_fly(delta)
		return
	if _busy:
		input = Vector2.ZERO
	var push := clampf(input.length(), 0.0, 1.0)
	var ahead := -input.y
	_want = 0.0
	if push > 0.12 and ahead > -0.35 * push:
		_want = lerpf(WALK * 0.8, TROT, smoothstep(0.12, 0.62, push)) if push < 0.62 else lerpf(TROT, CANTER, smoothstep(0.62, 0.98, push))
		if spurred:
			_want = GALLOP * (1.14 if Life.has("ride", 3) else 1.0)
	elif push > 0.12:
		_want = BACK if speed < 0.15 else 0.0
	if spurred and (_want <= 0.0 or stamina <= 0.0):
		spurred = false
	stamina = clampf(stamina + delta * (-1.0 / _wind() if speed > CANTER + 0.6 else 0.18 if Life.has("ride", 2) else 0.10), 0.0, 1.0)
	_learn(delta)
	_look -= delta
	if _look <= 0.0:
		_look = 0.10
		_look_ahead()
	_jam = maxf(_jam - delta, 0.0)
	if _want > 0.0:
		_want = minf(_want, _cap if _jam <= 0.0 else 0.0)
	# 막대를 옆으로 기울이면 눈길과 말머리가 함께 돌아간다
	var rate := _turn_rate()
	if push > 0.12:
		var side := input.x if absf(input.x) > 0.10 else 0.0
		_player._yaw -= side * rate * delta * 0.95
		if _want >= 0.0 and ahead > -0.35 * push:
			var aim := wrapf(_player._yaw + PI, -PI, PI)
			var off := angle_difference(heading, aim)
			var step := clampf(off * 3.0, -rate, rate) * delta
			if not _is_wall_beside(step):
				heading = wrapf(heading + step, -PI, PI)
			_want *= clampf(1.35 - absf(off) * 0.75, 0.10, 1.0)
			horse.body.turn = lerpf(horse.body.turn, clampf(off, -1.0, 1.0), 1.0 - exp(-5.0 * delta))
	else:
		horse.body.turn = lerpf(horse.body.turn, 0.0, 1.0 - exp(-4.0 * delta))
	var pull := 5.5 if absf(_want) < absf(speed) else 2.6 if not spurred else 4.2
	if _cap < speed - 1.0:
		pull = 11.0
	speed = move_toward(speed, _want, pull * delta)
	var way := Vector3(sin(heading), 0, cos(heading))
	_player.velocity.x = way.x * speed
	_player.velocity.z = way.z * speed
	_player.velocity.y = 0.0 if _player.is_on_floor() else _player.velocity.y - _player.GRAVITY * delta
	if _player.bound:
		_player.velocity -= _player.bound * maxf(_player.velocity.dot(_player.bound), 0.0)
	_place_shapes()
	var was := _player.global_position
	_player.move_and_slide()
	var gone := (_player.global_position - was) * Vector3(1, 0, 1)
	var real := gone.dot(way) / delta
	if absf(speed) > 0.6 and absf(real) < absf(speed) * 0.45:
		_stuck += delta
		speed = move_toward(speed, real, delta * 14.0)
		if _stuck > 0.25:            # 막힌 데에 대고 제자리걸음을 하지 않는다
			_jam = 1.2
	else:
		_stuck = 0.0
	if _stuck > 0.5 and not _told.has("stuck"):
		_told["stuck"] = true
		horse.say("snort_%d" % randi_range(1, 3), -2.0)


func _place_shapes() -> void:
	var turn := Basis(Vector3.UP, heading - _player.rotation.y)
	_shape.transform = Transform3D(turn * Basis(Vector3.RIGHT, PI / 2.0 - _tilt), Vector3(0, 0.98, 0) + turn * Vector3(0, 0, 0.12))
	_tall.position = Vector3(0, 1.245, 0)


## 머리나 엉덩이가 벽을 파고들지 않게 도는 것을 막는다
func _is_wall_beside(step: float) -> bool:
	if absf(step) < 0.0005:
		return false
	var next := heading + step
	var way := Vector3(sin(next), 0, cos(next))
	var side := Vector3(way.z, 0, -way.x) * signf(step) * 0.34
	var space := _player.get_world_3d().direct_space_state
	for end: float in [HALF, -HALF]:
		var from := _player.global_position + Vector3(0, 1.0, 0)
		var query := PhysicsRayQueryParameters3D.create(from, from + way * end + side * signf(end))
		query.exclude = [_player.get_rid(), horse.solid.get_rid()]
		if space.intersect_ray(query):
			return true
	return false


## 앞에 사람이나 벼랑, 문, 울타리가 있는지 살펴 빠르기를 정한다
func _look_ahead() -> void:
	_cap = INF
	_why = ""
	var at := _player.global_position
	var way := Vector3(sin(heading), 0, cos(heading))
	if City.inside(at) or at.z > 6.0 and at.x < 40.0 and Place.of(at) == "street" and at.z > Forest.GATE:
		_cap = CITY
	_mind_people(at, way)
	var reach := HALF + 0.55 + maxf(speed, 0.0) * maxf(speed, 0.0) / 20.0
	var front := at + way * reach
	if Place.is_indoors(front):
		_hold("door", "하누스는 문 안으로 들어가지 않는다. 내려서 들어가자.")
		return
	if at.x < Mountain.WEST and front.x < SUMMIT:
		_hold("high", "하누스가 귀를 눕히고 버틴다. 여기부터는 걸어서 올라가야겠다.")
		return
	var space := _player.get_world_3d().direct_space_state
	var mine := [_player.get_rid(), horse.solid.get_rid()]
	# 낮은 울타리는 달려와서 뛰어넘는다
	var bar := PhysicsRayQueryParameters3D.create(at + Vector3(0, 0.7, 0), at + Vector3(0, 0.7, 0) + way * (HALF + 1.2 + maxf(speed, 0.0) * 0.45))
	bar.exclude = mine
	var hit := space.intersect_ray(bar)
	if hit and hit.collider.is_in_group("hurdle"):
		if speed > TROT - 0.4 and _begin_leap(hit.position, way):
			return
	for part: float in [HALF + 0.35, reach]:
		var edge := at + way * part
		var down := PhysicsRayQueryParameters3D.create(edge + Vector3(0, 1.2, 0), edge - Vector3(0, DROP + part * 0.55, 0))
		down.exclude = mine
		if space.intersect_ray(down).is_empty():
			_hold("edge", "하누스가 멈춰 서서 고개를 젓는다. 앞이 낭떠러지다.")
			return


func _hold(why: String, words: String) -> void:
	_cap = 0.0
	_why = why
	spurred = false
	if not _told.has(why) and _want > 0.0:
		_told[why] = true
		horse.say("snort_%d" % randi_range(1, 3), 0.0)
		get_tree().call_group("notice", "tell", words)


## 사람이 앞에 있으면 늦추고, 코앞이면 선다
func _mind_people(at: Vector3, way: Vector3) -> void:
	for person: PersonTalk in get_tree().get_nodes_in_group("talkers"):
		if person.owner.visible:
			_slow_for(person.owner.global_position - at, way)
	var city: CityLife = get_tree().get_first_node_in_group("city") as CityLife
	if city != null and City.inside(at):
		for one: Vector2 in city.crowd.around(Vector2(at.x, at.z), 5.0):
			_slow_for(Vector3(one.x - at.x, 0, one.y - at.z), way)


func _slow_for(gap: Vector3, way: Vector3) -> void:
	if absf(gap.y) > 2.0:
		return
	gap.y = 0.0
	var ahead := gap.dot(way)
	var side := absf(gap.dot(Vector3(way.z, 0, -way.x)))
	if ahead > 0.3 and ahead < 9.0 and side < 0.62 + ahead * 0.05:
		_cap = minf(_cap, maxf((ahead - HALF - 0.75) * 1.5, 0.55 if ahead > HALF + 0.35 else 0.0))


# ---------------------------------------------------------------- 뛰어넘기

func _begin_leap(bar: Vector3, way: Vector3) -> bool:
	var at := _player.global_position
	var space := _player.get_world_3d().direct_space_state
	var mine := [_player.get_rid(), horse.solid.get_rid()]
	var far := (bar - at).dot(way) + 2.3
	var to := at + way * far
	var down := PhysicsRayQueryParameters3D.create(to + Vector3(0, 1.6, 0), to - Vector3(0, 1.4, 0))
	down.exclude = mine
	var ground := space.intersect_ray(down)
	if ground.is_empty() or ground.normal.y < 0.75 or absf(ground.position.y - at.y) > 1.1:
		return false
	var over := PhysicsRayQueryParameters3D.create(ground.position + Vector3(0, 1.2, 0), ground.position + Vector3(0, 1.2, 0) + way * 1.6)      # 내려설 자리 앞이 트였는가
	over.exclude = mine
	if space.intersect_ray(over):
		return false
	_leap_from = at
	_leap_to = ground.position
	_leap_time = clampf(far / maxf(speed, 4.5), 0.55, 0.95)
	_leap = 0.0
	horse.body.leap = 0.0
	Input.vibrate_handheld(30)
	return true


func _fly(delta: float) -> void:
	_leap += delta / _leap_time
	var t := minf(_leap, 1.0)
	_player.global_position = _leap_from.lerp(_leap_to, t) + Vector3(0, sin(t * PI) * 1.05 + 0.02, 0)
	_player.velocity = Vector3.ZERO
	horse.body.leap = t
	if _leap >= 1.0:
		_leap = -1.0
		horse.body.leap = -1.0
		_player.quake(0.05)
		_player.bob(0.8)
		_look = 0.25
		horse.thud()
		leapt.emit()


# ---------------------------------------------------------------- 보이는 것

## 화면을 그리기 전에 말의 몸을 옮긴다
func show_horse(delta: float) -> void:
	if horse == null:
		return
	if not is_instance_valid(horse):
		horse = null
		_leave(_player.global_position)
		return
	var at := _player.global_position
	if _leap >= 0.0:
		_tilt = lerpf(_tilt, cos(minf(_leap, 1.0) * PI) * 0.34, 1.0 - exp(-10.0 * delta))
	else:
		_tilt = lerpf(_tilt, _slope(at), 1.0 - exp(-6.0 * delta))
	horse.carry(at, heading, speed, _tilt, delta)
	var tack: Tack = horse.body.tack
	tack.pull = lerpf(tack.pull, clampf((speed - _want) * 0.35, 0.0, 1.0) if _want < speed - 0.3 else 0.0, 1.0 - exp(-6.0 * delta))
	tack.steer = lerpf(tack.steer, horse.body.turn, 1.0 - exp(-6.0 * delta))
	tack.one_hand = _player.blade.out or _player.is_hand_busy()
	var fast := clampf(absf(speed) / GALLOP, 0.0, 1.0)
	if fast > 0.3 and not _rush.playing:
		_rush.play()
	_rush.volume_db = lerpf(_rush.volume_db, linear_to_db(maxf(smoothstep(0.3, 1.0, fast) * 0.45, 0.001)), 1.0 - exp(-4.0 * delta))
	_bar.offset_right = lerpf(_bar.offset_left, -UiStyle.MARGIN - 106, stamina)
	_show_buttons()
	_spur.modulate.a = 1.0 if stamina >= 0.2 or spurred else 0.45


func _slope(at: Vector3) -> float:
	var way := Vector3(sin(heading), 0, cos(heading)) * 0.85
	var front := horse.ground(at + way + Vector3(0, 0.3, 0))
	var back := horse.ground(at - way + Vector3(0, 0.3, 0))
	return clampf(atan2(front - back, 1.7), -HIGH, HIGH)


## 말 위의 눈
func eye() -> Vector3:
	var high: Vector3 = horse.body.tack.eye(EYE)
	# 말의 흔들림은 절반쯤만 눈에 옮긴다
	var calm := horse.global_position + Vector3(0, 1.49 + EYE, 0) + Basis(Vector3.UP, heading) * Vector3(0, sin(_tilt) * 0.0, 0.02 - sin(_tilt) * 1.2)
	var at := calm.lerp(high, 0.55)
	var arc := Vector3(0, sin(_seat * PI) * 0.12, 0)
	return _from.lerp(at, _seat) + arc


## 시야가 넓어지는 정도
func wide() -> float:
	return smoothstep(CANTER, GALLOP, speed) * 0.07 if horse != null else 0.0


## 밟고 있는 바닥: stone, earth, wood
static func floor_at(at: Vector3) -> String:
	if MountainThings.on_bridge(at) or House.standing() and House.mine.has_floor(at):
		return "wood"
	if Wilds.holds(at):
		return Wilds.floor_at(at)
	if City.inside(at) or City.holds(at) or Ruin.has_floor(at):
		return "stone"
	if Forest.is_outside(at) or at.x > Homes.EDGE:
		return "earth"
	return "stone"


func _play(path: String, louder: float) -> void:
	var sound := AudioStreamPlayer.new()
	sound.stream = load(path)
	sound.volume_db = louder
	sound.pitch_scale = randf_range(0.94, 1.06)
	sound.finished.connect(sound.queue_free)
	add_child(sound)
	sound.play()
