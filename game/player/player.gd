extends CharacterBody3D
## 1인칭 이동과 시선.
## 터치: 화면 왼쪽 절반을 끌면 걷고, 오른쪽 절반을 끌면 둘러본다.
## 컴퓨터: WASD와 마우스 끌기.

const WALK_SPEED := 1.7
const RUN_SPEED := 3.4
const ACCELERATION := 9.0
const ABYSS := -40.0               ## 가장 깊은 지하(-20)보다도 한참 아래
const START := Vector3(0, 0.3, 12)
const STEP := 0.3                  ## 걸려 멈췄을 때 발을 들어 넘는 높이(m)
const GRAVITY := 18.0
const STICK_RADIUS := 64.0
const LOOK_SPEED := 0.0052        ## 화면 1포인트를 끌 때 도는 각도(라디안)
const LOOK_SMOOTHING := 26.0
const PITCH_LIMIT := deg_to_rad(80)
const EYE_HEIGHT := 1.62
const LOW_HEIGHT := 1.02           ## 몸을 숙였을 때의 눈높이
const SEAT_HEIGHT := 1.16          ## 앉았을 때의 눈높이
const STRIDE := 0.72              ## 한 걸음의 길이(미터)

@onready var _camera: Camera3D = $Camera
@onready var _hand: Node3D = $Camera/Hand
@onready var _steps: AudioStreamPlayer = $Steps
@onready var _stick: Control = $Controls/Stick

var _handing := Handing.new()     # 사람과 물건을 주고받는 손
var _move_finger := -1
var _look_finger := -1
var _stick_center := Vector2.ZERO
var _stick_value := Vector2.ZERO
var _yaw := 0.0
var _pitch := 0.0
var _walked := 0.0
var _bob := 0.0
var _follow := LOOK_SMOOTHING
var _nod := 0.0
var merry := 0.0                 ## 마신 술. 1이 한 잔이고 서서히 깬다
var _breath := 0.0
var _seated := false
var arranging := false           ## 내 방을 꾸미는 중
var _seat_height := SEAT_HEIGHT
var zoom := 1.0                  ## 일할 때 화면을 당기는 정도. 1보다 작으면 가까이 보인다
var _zoom := 1.0
var _working := false             # 두 손으로 일하는 동안에는 둘러보지 않는다
var _stood := Vector3.ZERO         # 앉기 전에 서 있던 자리
var _height := EYE_HEIGHT
var _floors := {}                 # 바닥마다의 발소리
var _puddles := AudioStreamPlayer.new()     # 젖은 땅을 밟는 소리
var _ground := ""                 # 마을 밖에서 밟는 바닥. 마을 안에서는 빈 글
var _jolt := Vector3.ZERO         # 부딪혀 꺾인 고개(위아래, 좌우, 기울기)
var _quake := 0.0                 # 땅이 울리는 정도
var _fall := 0.0                  # 쓰러진 정도
var _firm := Vector3.INF          # 마지막으로 단단히 딛고 선 자리
var _drive := Vector3.ZERO        # 기술로 달려 나가는 빠르기
var _drive_left := 0.0
var _halt := false
var _ghosts: Array[Node] = []    # 달려 나가는 동안 뚫고 지나가는 몸
var _hop := 0.0
var _stalled := 0.0                ## 걸으려는데 몸이 멈춰 있던 시간(초)
var _rush := Vector3.ZERO         # 몸을 던져 옮겨 가는 빠르기
var _dip := Vector2.ZERO          # 몸을 던질 때 기우는 고개(기울기, 낮춤)
var _swing := 0.0                 # 춤추며 좌우로 기우는 고개
var _stamp := 0.0                 # 발을 굴러 몸이 꺼진 정도
var _punch := 0.0                 # 부딪힌 순간 시야가 조여드는 정도
var _wide := 50.0                 # 평소의 시야
var _still := 0.0                 # 멈춘 것 같은 순간이 남은 시간
var wind := Vector3.ZERO         ## 산바람에 떠밀리는 빠르기
var tow := Vector3.ZERO          ## 무엇에 감겨 끌려가는 빠르기
var perch: Node3D                ## 올라타고 매달린 큰 짐승. eye()가 눈의 자리를 알려 준다
var bound := Vector3.ZERO        ## 이쪽으로는 더 갈 수 없다
var low := false                 ## 몸을 숙여 살금살금 걷는다
var drag := 1.0                  ## 물속을 걸을 때 느려지는 정도
var _slow := 0.0                  # 느리게 흐르는 순간이 남은 시간
var _slowness := 1.0

## 다친 몸
@onready var wounds: Wounds = $Wounds
## 배고픔
@onready var hunger: Hunger = $Hunger
var warmth := Warmth.new()
## 칼과 방패
@onready var blade: Blade = $Camera/Blade
## 활
@onready var bow: Bow = $Camera/Bow
## 말타기
@onready var riding: Riding = $Riding
## 천 날개
@onready var glide: Glide = $Glide
@onready var swim: Swim = $Swim
## 옆으로 비키기
@onready var sidestep: Sidestep = $Sidestep


func _ready() -> void:
	add_to_group("player")
	_wide = _camera.fov
	_yaw = rotation.y
	_floors["stone"] = _step_sounds("res://alley/sounds/step_stone_%d.ogg", 6)
	_puddles.stream = _step_sounds("res://weather/sounds/step_wet_%d.ogg", 3)
	add_child(_puddles)
	_floors["wood"] = _step_sounds("res://bakery/sounds/step_wood_%d.ogg", 4)
	_floors["snow"] = _step_sounds("res://weather/sounds/step_snow_%d.ogg", 6)
	_floors["earth"] = _step_sounds("res://forest/sounds/step_earth_%d.ogg", 4)
	walk_on("stone")
	Memory.keep(self, "player")
	add_child(_handing)
	add_child(warmth)
	_handing.setup(_hand)


func remember() -> Dictionary:
	var at := _stood if _seated else MountainEdge.keepable(global_position)
	if Castle.is_calm():              # 성 안에서 저장하면 앞마당에서 이어진다
		at = Castle.YARD
	elif FenCrypt.inside:             # 종탑 밑에서 저장하면 탑의 문 앞에서 이어진다
		at = FenCrypt.way_out()
	elif Indoors.now():               # 길가 여관이나 굴 안에서 저장하면 문 앞에서 이어진다
		at = Indoors.step(Indoors.now())
	if riding.is_on():               # 말 위에서 저장하면 내려선 자리에서 이어진다
		var beside := riding._landing()
		at = beside if beside.is_finite() else at
	var bread: Food = _hand.held()
	return {x = at.x, y = at.y, z = at.z, yaw = _yaw, bread = bread.remember() if bread else {}}


func recall(kept: Dictionary) -> void:
	if kept.get("bread", {}):
		hold_bread(Food.revive(kept.bread), func() -> void: get_tree().call_group("baker", "hear_taste"))
	var at := Vector3(kept.get("x", 0.0), kept.get("y", 0.0), kept.get("z", 0.0))
	if Wilds.holds(at):
		if absf(at.y - Wilds.height(at.x, at.z) - 9.0) > 12.0:
			return
	elif at.y < (-21.0 if Deep.holds(at) else -12.0 if Forest.is_outside(at) else -4.0) or at.y > (150.0 if Mountain.on_land(at) else 4.0):   # 이상한 곳에 있었다면 처음 자리에서 시작한다
		return
	global_position = at + Vector3(0, 0.05, 0)
	_yaw = kept.get("yaw", _yaw)
	rotation.y = _yaw


## 같은 소리가 연달아 나지 않게 섞는다
func _step_sounds(path: String, count: int) -> AudioStreamRandomizer:
	var steps := AudioStreamRandomizer.new()
	steps.random_pitch = 1.08
	steps.random_volume_offset_db = 2.0
	for i in range(1, count + 1):
		steps.add_stream(-1, load(path % i))
	return steps


## 밟는 바닥이 바뀌었다: "stone", "wood", "earth"
## 눈이 쌓인 데서는 발이 푹푹 빠진다
func _wade() -> float:
	if Wilds.holds(global_position):         # 물속에서는 깊을수록 느리다
		return (1.0 - 0.10 * smoothstep(0.4, 1.0, Weather.snow)) * lerpf(1.0, 0.45, smoothstep(0.1, 1.0, Wilds.depth(global_position)) * (1.0 - Gear.worth("relic", "wade", 0.0)))
	return 1.0 - 0.10 * smoothstep(0.4, 1.0, Weather.snow) if Forest.is_outside(global_position) and not Place.is_indoors(global_position) else 1.0


func walk_on(floor_kind: String) -> void:
	_steps.stream = _floors[floor_kind]


func _unhandled_input(event: InputEvent) -> void:
	if _working:
		return
	if event is InputEventScreenTouch:
		_on_touch(event)
	elif event is InputEventScreenDrag:
		_on_drag(event)
	elif event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION \
			and event.button_mask & MOUSE_BUTTON_MASK_LEFT and not DisplayServer.is_touchscreen_available():
		_look(event.relative)


func _on_touch(event: InputEventScreenTouch) -> void:
	if event.pressed:
		var left := event.position.x < get_viewport().get_visible_rect().size.x * 0.5
		if left and _move_finger < 0:
			_move_finger = event.index
			_stick_center = event.position
			_set_stick(Vector2.ZERO)
		elif not left and _look_finger < 0:
			_look_finger = event.index
	elif event.index == _move_finger:
		_move_finger = -1
		_set_stick(Vector2.ZERO)
	elif event.index == _look_finger:
		_look_finger = -1


func _on_drag(event: InputEventScreenDrag) -> void:
	if event.index == _move_finger:
		var offset := event.position - _stick_center
		# 손가락이 원 밖으로 나가면 원이 따라온다
		if offset.length() > STICK_RADIUS:
			_stick_center = event.position - offset.limit_length(STICK_RADIUS)
			offset = offset.limit_length(STICK_RADIUS)
		_set_stick(offset / STICK_RADIUS)
	elif event.index == _look_finger:
		_look(event.relative)


## 카메라가 있는 자리
func eye_position() -> Vector3:
	return _camera.global_position


## 그곳이 화면 가운데 쪽에 보이는가
func is_facing(point: Vector3) -> bool:
	return facing(point) > 0.78


## 그곳이 화면 가운데에서 얼마나 가까운가. 한가운데면 1
func facing(point: Vector3) -> float:
	return -_camera.global_basis.z.dot((point - _camera.global_position).normalized())


## 그곳으로 천천히 고개를 돌린다
func face(point: Vector3) -> void:
	var way := point - _camera.global_position
	_yaw = atan2(-way.x, -way.z)
	_pitch = atan2(way.y, Vector2(way.x, way.z).length())
	_follow = 4.0


## 짧은 동안 그곳으로 고개를 돌린다
func look_to(point: Vector3, time: float) -> void:
	var way := point - _camera.global_position
	var yaw := _yaw + angle_difference(_yaw, atan2(-way.x, -way.z))
	var turn := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	turn.tween_property(self, "_yaw", yaw, time)
	turn.tween_property(self, "_pitch", clampf(atan2(way.y, Vector2(way.x, way.z).length()), -0.95, 0.7), time)


## 물리거나 부딪혀 고개가 꺾이고 몸이 밀린다
func jolt(turn: Vector3, push: Vector3) -> void:
	_jolt = turn
	if held_load() != null:
		held_load().shake(0.35)
	if riding.is_on():
		riding.startle()
		return
	velocity += Vector3(push.x, 0, push.z).normalized() * 3.2


## 칼이 닿은 순간 세상이 잠깐 멎는다. 손에 무게가 전해진다
func stop_short(time: float) -> void:
	_still = maxf(_still, time)


## 잠깐 모든 것이 느려진다
func slow(how: float, time: float) -> void:
	_slowness = how
	_slow = maxf(_slow, time)


func punch(much: float) -> void:
	_punch = maxf(_punch, much)


## 바라보는 쪽으로 내디딘다
func lunge(fast: float) -> void:
	if held_load() == null and not _seated and not riding.is_on():
		_rush = Basis(Vector3.UP, _yaw) * Vector3(0, 0, -fast)


## 그쪽으로 몸을 던진다. way는 세상 좌표
func throw_self(way: Vector3, fast: float) -> void:
	_rush = way * fast
	var side := Basis(Vector3.UP, _yaw).inverse() * way
	_dip = Vector2(-0.085 * side.x, 0.17)


## 그쪽으로 time 동안 고른 빠르기로 미끄러지듯 달린다. 기술이 쓴다. 상대의 몸을 뚫고 지나간다
func drive(way: Vector3, fast: float, time: float, halt := false) -> void:
	_halt = halt                         # 참이면 미끄러지지 않고 그 자리에 딱 선다
	_drive = way * Vector3(1, 0, 1) * fast
	_drive_left = time
	_rush = Vector3.ZERO
	for beast: Node3D in get_tree().get_nodes_in_group("beasts"):
		if beast.visible and beast.global_position.distance_to(global_position) < fast * time + 6.0:
			for body: Node in beast.find_children("*", "PhysicsBody3D", true, false):
				if not _ghosts.has(body):
					add_collision_exception_with(body)
					_ghosts.append(body)


func is_driven() -> bool:
	return _drive_left > 0.0


## 땅을 박차고 뛰어오른다
func hop(up: float) -> void:
	if is_on_floor():
		_hop = up


## 칼을 휘두를 때 앞의 상대 쪽으로 시선을 조금 당겨 준다
func aim_help(foe: Node3D) -> void:
	if foe == null:
		return
	var way: Vector3 = foe.chest() - _camera.global_position
	_yaw += clampf(angle_difference(_yaw, atan2(-way.x, -way.z)), -0.22, 0.22) * 0.75


## 시간의 흐름은 진짜 시간으로 재어 되돌린다
func _keep_time(delta: float) -> void:
	var passed := minf(delta / Engine.time_scale, 0.05)
	_still = maxf(_still - passed, 0.0)
	_slow = maxf(_slow - passed, 0.0)
	var goal := 0.04 if _still > 0.0 else _slowness if _slow > 0.0 else 1.0
	Engine.time_scale = goal if goal < Engine.time_scale else move_toward(Engine.time_scale, goal, passed * 9.0)


func _exit_tree() -> void:
	Engine.time_scale = 1.0


## 땅이 울려 시야가 떨린다
func quake(much: float) -> void:
	_quake = maxf(_quake, much)


## 쓰러진다. 더는 움직일 수 없다
func fall() -> void:
	_seated = false
	_set_stick(Vector2.ZERO)
	create_tween().tween_property(self, "_fall", 1.0, 0.85).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


## 무릎을 꿇고 앉아 그곳을 들여다본다
func kneel(at: Vector3, time: float, height := 0.98) -> void:
	_seated = true
	_seat_height = height
	velocity = Vector3.ZERO
	_stood = global_position
	face(at)
	await get_tree().create_timer(time).timeout
	_seated = false


## 갇혔다가 풀려나 그 자리에 선다
func release(at: Vector3, look: Vector3) -> void:
	var query := PhysicsRayQueryParameters3D.create(at + Vector3(0, 2.5, 0), at - Vector3(0, 3, 0))
	query.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	global_position = (hit.position if hit else at) + Vector3(0, 0.05, 0)
	velocity = Vector3.ZERO
	_working = false
	_seated = false
	_swing = 0.0
	_fall = 0.0
	wounds.fallen = false
	wounds.heal(1.0)
	var way := look - global_position
	_yaw = atan2(-way.x, -way.z)
	_pitch = 0.0


## 그 자리에 앉아 정해진 쪽을 본다. 앉아 있는 동안에는 걷지 않고 둘러보기만 한다
func sit(at: Vector3, way: Vector3, eye_height := SEAT_HEIGHT) -> void:
	_seated = true
	_seat_height = eye_height
	_stood = global_position
	velocity = Vector3.ZERO
	create_tween().tween_property(self, "global_position", Vector3(at.x, global_position.y, at.z), 0.7).set_trans(Tween.TRANS_SINE)
	face(_camera.global_position + way * 10.0)


## 춤추며 몸을 좌우로 기울인다
func sway(lean: float) -> void:
	_swing = lean


## 발을 굴러 몸이 잠깐 꺼진다
func bob(much: float) -> void:
	_stamp = much


## 일하는 자리에 서서 그곳을 들여다본다. leave_work를 부를 때까지 걷거나 둘러보지 않는다
func work_at(at: Vector3, look: Vector3, eye_height := EYE_HEIGHT, time := 0.6) -> void:
	if not _working:
		_stood = global_position
	_working = true
	_move_finger = -1
	_look_finger = -1
	_seated = true
	_seat_height = eye_height
	velocity = Vector3.ZERO
	_set_stick(Vector2.ZERO)
	create_tween().tween_property(self, "global_position", Vector3(at.x, global_position.y, at.z), time).set_trans(Tween.TRANS_SINE)
	# 옮겨 갈 자리에서 본 방향으로 고개를 돌린다
	var way := look - Vector3(at.x, global_position.y + eye_height, at.z)
	_yaw = atan2(-way.x, -way.z)
	_pitch = atan2(way.y, Vector2(way.x, way.z).length())
	_follow = 4.0


func leave_work() -> void:
	_working = false
	_seated = false
	global_position = Vector3(_stood.x, global_position.y, _stood.z)


func is_seated() -> bool:
	return _seated


## 두 손으로 다른 일을 하는 중인가. 방을 꾸밀 때는 일하면서도 걷고 둘러본다
func is_working() -> bool:
	return _working or arranging


## 오른손으로 무언가를 들거나 마법을 부리는 중인가
func is_hand_busy() -> bool:
	return _hand.visible


## 다른 손 모형이 일하는 동안 들고 있던 것을 감춘다
func hide_hand(on: bool) -> void:
	_hand.tuck(on)


## 들고 있는 잔을 앞으로 내민다
func raise_cup() -> void:
	_hand.toast()


## 카메라. 손으로 하는 일을 화면에 맞출 때 쓴다
func camera() -> Camera3D:
	return _camera


## 일어난다. 내려설 자리를 주면 그리로 간 다음에 걷는다
func stand(at := Vector3.INF) -> void:
	if at.is_finite():
		_seat_height = EYE_HEIGHT
		var step := create_tween()
		step.tween_property(self, "global_position", at, 0.9).set_trans(Tween.TRANS_SINE)
		await step.finished
	_seated = false


## 걷는 중인가. 바람에 밀리는 것은 걷는 것이 아니다
func is_striding() -> bool:
	return (_stick_value + _keyboard()).length() > 0.12


## 짐승의 귀에 닿는 발소리. 가만히 있으면 0, 끝까지 뛰면 1
func noise() -> float:
	var speed := Vector2(velocity.x - wind.x, velocity.z - wind.z).length()
	return smoothstep(0.1, RUN_SPEED, speed) * (0.55 if low else 1.0) * (1.0 - Gear.worth("shoes", "hush", 0.0)) * (0.65 if Skill.on_path("hunter", 1) else 1.0)


func is_holding() -> bool:
	return _hand.is_holding()


## 손에 든 빵. 없으면 null
func held_bread() -> Bread:
	return _hand.held() as Bread


## 손에 든 먹을 것. 없으면 null
func held_food() -> Food:
	return _hand.held()


## 빈손을 뻗어 그곳을 쓰다듬는다
func stroke(at: Callable, time: float, thick: float, lean: float) -> void:
	_hand.stroke(at, time, thick, lean)


## 들고 있는 먹이를 그 입 밑으로 내민다
func offer(at: Callable, time: float) -> void:
	_hand.offer(at, time)


## 두 손으로 나르는 짐. 없으면 null
func held_load() -> Load:
	return _hand.load_held()


func carry(load_: Load) -> void:
	_hand.carry(load_)


func put_load_down() -> Load:
	return _hand.put_load_down()


## 먹을 것을 받아 든다. 다 먹으면 eaten을 부른다
func hold_bread(bread: Food, eaten := Callable()) -> void:
	var giver := _handing.giver()
	if giver != null:
		_handing.give(bread, eaten, giver)
	else:
		_hand.hold(bread, eaten)


## 들고 있던 빵을 내려놓는다
func release_bread() -> Food:
	return _hand.release()


func _set_stick(value: Vector2) -> void:
	_stick_value = value
	_stick.show_stick(_stick_center, value * STICK_RADIUS, STICK_RADIUS, _move_finger >= 0)


func _look(relative: Vector2) -> void:
	if wounds.fallen or _working:
		return
	relative *= LOOK_SPEED * Settings.look
	_yaw -= relative.x
	_pitch = clampf(_pitch - relative.y * (-1.0 if Settings.flip else 1.0), -PITCH_LIMIT, PITCH_LIMIT)


func _physics_process(delta: float) -> void:
	if riding.is_on():
		riding.drive(delta, _stick_value + _keyboard())
		return
	if _seated or perch != null:
		return
	var input := _stick_value + _keyboard() if not wounds.fallen else Vector2.ZERO
	var strength := clampf(input.length(), 0.0, 1.0)
	# 살짝 밀면 걷고, 끝까지 밀면 빠르게 걷는다
	var speed := 0.0 if strength < 0.12 else lerpf(WALK_SPEED * 0.6, RUN_SPEED, smoothstep(0.12, 1.0, strength)) * wounds.pace() * hunger.pace() * warmth.pace() * _wade() * blade.pace() * bow.pace() * (0.52 if low else 1.0) * drag
	if held_load() != null:
		speed = minf(speed, held_load().top_speed())
	var direction := Basis(Vector3.UP, _yaw) * Vector3(input.x, 0, input.y).normalized()
	var target := direction * speed * (0.4 if tow else 1.0) + wind + tow
	velocity.x = lerpf(velocity.x, target.x, 1.0 - exp(-ACCELERATION * delta))
	velocity.z = lerpf(velocity.z, target.z, 1.0 - exp(-ACCELERATION * delta))
	if _rush.length() > 0.8:             # 몸을 던지는 동안에는 걸음이 끼어들지 않는다
		velocity.x = _rush.x + target.x * 0.25
		velocity.z = _rush.z + target.z * 0.25
	_rush = _rush.lerp(Vector3.ZERO, 1.0 - exp(-7.5 * delta))
	if _drive_left > 0.0:
		var part := minf(_drive_left / delta, 1.0)      # 마지막 한 장은 남은 만큼만 간다
		velocity.x = _drive.x * part
		velocity.z = _drive.z * part
		_drive_left -= delta
	elif _halt:
		_halt = false
		velocity.x = target.x
		velocity.z = target.z
	elif _ghosts:
		for body: Node in _ghosts:
			if is_instance_valid(body):
				remove_collision_exception_with(body)
		_ghosts.clear()
	velocity.y = _hop if _hop > 0.0 else 0.0 if is_on_floor() else velocity.y - GRAVITY * delta
	_hop = 0.0
	if bound:
		velocity -= bound * maxf(velocity.dot(bound), 0.0)
	# 가운데에서 멀수록 자리의 숫자가 거칠어져(10km에서 1mm) 몸이 땅에 낀 것으로 셈한다. 그만큼 틈을 넓힌다
	safe_margin = maxf(0.001, maxf(absf(global_position.x), absf(global_position.z)) * 1e-6)
	move_and_slide()
	_step_over(target, delta)


## 걷는데 몸이 멈추면 발을 조금 들어 넘는다. 가파른 땅의 이음매나 낮은 턱에 걸리지 않게 한다. 벽과 나무는 넘지 못한다
func _step_over(target: Vector3, delta: float) -> void:
	var way := Vector3(target.x, 0, target.z)
	way -= bound * maxf(way.dot(bound), 0.0)      # 세상의 끝과 깊은 물에서 멈춘 것은 턱에 걸린 것이 아니다
	var gone := get_real_velocity()
	if way.length() < 0.5 or _drive_left > 0.0 or not is_on_floor() or Vector2(gone.x, gone.z).length() > way.length() * 0.12:
		_stalled = 0.0
		return
	_stalled += delta
	if _stalled < 0.07:
		return
	var from := global_transform
	var ahead := way.normalized() * 0.16
	var hit := KinematicCollision3D.new()
	if test_move(from, Vector3.UP * STEP, hit) and hit.get_normal().y < 0.1 or test_move(from.translated(Vector3.UP * STEP), ahead):
		return
	var over := from.translated(Vector3.UP * STEP + ahead)
	if test_move(over, Vector3.DOWN * (STEP + 0.3), hit) and hit.get_normal().y > 0.72:
		global_position = over.origin + hit.get_travel()
		velocity = Vector3(way.x, 0, way.z)


## 틈으로 빠져 땅 밑으로 끝없이 떨어지면, 마지막으로 딛고 선 자리로 돌려놓는다
func _keep_above() -> void:
	if perch != null:
		return
	if global_position.y < ABYSS and not (Country.open(global_position) and global_position.y > Country.height(global_position.x, global_position.z) - 6.0):
		velocity = Vector3.ZERO
		global_position = _firm if _firm.is_finite() else START
	elif is_on_floor() and not (_firm.is_finite() and _firm.distance_squared_to(global_position) < 1.0):
		_firm = global_position + Vector3.UP * 0.1


func _process(delta: float) -> void:
	_keep_time(delta)
	_keep_above()
	_follow = move_toward(_follow, LOOK_SMOOTHING, delta * 12.0)
	_dip = _dip.lerp(Vector2.ZERO, 1.0 - exp(-7.0 * delta))
	_punch = lerpf(_punch, 0.0, 1.0 - exp(-11.0 * delta))
	_zoom = lerpf(_zoom, zoom, 1.0 - exp(-4.0 * delta))
	_camera.fov = _wide * _zoom * (1.0 - 0.045 * _punch + riding.wide() + glide.wide() + 0.05 * clampf(_rush.length() / 7.0, 0.0, 1.0))
	var follow := 1.0 - exp(-_follow * delta)
	rotation.y = lerp_angle(rotation.y, _yaw, follow)
	_nod = lerp_angle(_nod, _pitch, follow)
	# 걸음에 맞춘 아주 작은 흔들림
	var speed := Vector2(velocity.x - wind.x, velocity.z - wind.z).length()
	var stride_before := floori(_walked / STRIDE)
	_walked += speed * delta
	if riding.is_on():
		speed = 0.0
	elif floori(_walked / STRIDE) != stride_before and is_on_floor():
		var ground: String = "wood" if RoadInn.within else VillageRoom.ROOMS[VillageRoom.within].foot if VillageRoom.within else "" if not Forest.is_outside(global_position) else Wilds.floor_at(global_position) if Wilds.holds(global_position) else "wood" if House.standing() and House.mine.has_floor(global_position) else "wood" if MountainThings.on_bridge(global_position) else "stone" if Ruin.has_floor(global_position) else "earth"
		if ground in ["", "earth"] and Weather.snow > 0.25 and not Place.is_indoors(global_position):
			ground = "snow"
		if IceCave.holds(global_position):
			ground = "stone" if global_position.y < IceCave.LAKE + 0.25 else "snow"
		if ground != _ground:
			_ground = ground
			walk_on(ground if ground else "stone")
		_steps.play()
		if Wilds.holds(global_position) and Wilds.depth(global_position) > 0.08:
			_puddles.volume_db = -5.0
			_puddles.play()
		elif Weather.wet > 0.35 and not Place.is_indoors(global_position):
			_puddles.volume_db = linear_to_db(Weather.wet) - 13.0
			_puddles.play()
	_stamp = maxf(_stamp - delta * 3.0, 0.0)
	_bob = lerpf(_bob, clampf(speed / RUN_SPEED, 0.0, 1.0), 1.0 - exp(-6.0 * delta))
	var phase := _walked / STRIDE * PI
	_height = lerpf(_height, _seat_height if _seated else LOW_HEIGHT if low else EYE_HEIGHT, 1.0 - exp(-4.0 * delta))
	# 다치면 한쪽 다리를 절고, 숨이 거칠어 시야가 흔들린다
	var limp := wounds.limp()
	var hobble := maxf(sin(phase), 0.0) * 0.05 * _bob * limp
	_camera.position = Vector3(cos(phase) * 0.012 * _bob, lerpf(_height - absf(sin(phase)) * 0.032 * _bob - hobble - _dip.y - _stamp * 0.07, 0.24, _fall), 0)
	if riding.is_on():
		riding.show_horse(delta)
		if riding.is_on():
			_camera.global_position = riding.eye() - Vector3(0, _stamp * 0.10, 0)
	if perch != null:
		_camera.global_position = perch.eye()
	_jolt = _jolt.lerp(Vector3.ZERO, 1.0 - exp(-5.0 * delta))
	_breath += delta
	_quake = lerpf(_quake, 0.0, 1.0 - exp(-4.5 * delta))
	var tremble := Vector2(sin(_breath * 47.0), sin(_breath * 39.0 + 1.0)) * _quake
	var sway := Vector2(sin(_breath * 1.9), sin(_breath * 1.1)) * 0.011 * limp
	merry = maxf(merry - delta * Day.hurry / 150.0, 0.0)
	sway += Vector2(sin(_breath * 0.8) * 0.022, sin(_breath * 0.57) * 0.05) * smoothstep(1.0, 4.0, merry)
	sway += Vector2(sin(_breath * 0.9) * 0.05, sin(_breath * 0.63) * 0.11) * smoothstep(0.0, 0.5, wounds.queasy)      # 독버섯에 취했다
	_camera.rotation = Vector3(lerpf(_nod + _jolt.x + sway.x + tremble.x, 0.12, _fall), _jolt.y + tremble.y * 0.5, _jolt.z + sway.y + _dip.x + _swing - hobble * 0.6 + 1.25 * _fall)


func _keyboard() -> Vector2:
	var v := Vector2.ZERO
	v.x = float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A))
	v.y = float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))
	return v.limit_length(1.0) * (1.0 if Input.is_physical_key_pressed(KEY_SHIFT) else 0.55)
