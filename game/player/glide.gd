class_name Glide
extends Node3D
## 천 날개로 미끄러져 날기. 높은 데서 펴서 낮은 데로 내려앉는다. 나는 동안에는 player.perch가 이것을 가리켜 걸음과 칼이 쉰다.
## 막대를 좌우로 기울이면 돌고, 밀면 머리를 숙여 빨라지고, 당기면 머리를 들어 느려진다. 바람을 맞는 비탈 위에서는 덜 가라앉는다.

signal opened
signal closed(how: String)

const SLOW := 8.5                ## 가장 느린 빠르기(m/s). 이보다 느리면 뜨지 못한다
const EASY := 12.5               ## 가만히 두었을 때
const FAST := 19.0
const LEAN := deg_to_rad(40.0)   ## 가장 많이 기운 몸
const ROOM := 5.0                ## 발밑이 이만큼 비어야 편다(m)
const SOFT := 5.5                ## 이보다 빨리 가라앉으며 닿으면 다친다(m/s)
const WIND := Vector2(4.6, 1.9)  ## 언덕에 늘 부는 바람(x, z)
const LIFT := 0.6                ## 바람을 타고 떠오를 수 있는 가장 큰 빠르기

static var owned := false        ## 날개를 가졌는가
static var total := 0.0          ## 지금까지 난 거리(m)

var flying := false
var speed := 0.0
var sink := 0.0                  ## 가라앉는 빠르기(아래가 양수)
var heading := 0.0               ## 플레이어의 _yaw와 같은 각
var bank := 0.0
var flown := 0.0                 ## 이번에 난 거리
var _time := 0.0
var _eye := Vector3.ZERO
var _spread := 0.0               # 날개가 펴진 정도
var _wing: Node3D
var _button := UiStyle.button("날개 펴기")
var _air := AudioStreamPlayer.new()
var _flap := AudioStreamPlayer.new()
var _flaps := []
var _flap_in := 0.0
var _check := 0.0
@onready var _player: CharacterBody3D = get_parent()


## 날개와 지금까지 난 거리를 저장한다
func remember() -> Dictionary:
	return {owned = owned, total = total}


func recall(kept: Dictionary) -> void:
	owned = kept.get("owned", false)
	total = kept.get("total", 0.0)


func _ready() -> void:
	owned = false
	total = 0.0
	Memory.keep(self, "glide")
	top_level = true
	visible = false
	var layer := CanvasLayer.new()
	layer.layer = 9
	_button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_button.offset_left = -UiStyle.MARGIN - 200
	_button.offset_right = -UiStyle.MARGIN - 76
	_button.offset_top = -236
	_button.offset_bottom = -186
	_button.visible = false
	_button.pressed.connect(press)
	layer.add_child(_button)
	add_child(layer)
	_air.stream = load("res://mountain/sounds/air.ogg")
	_air.volume_db = -60.0
	add_child(_air)
	_flap.volume_db = -11.0
	add_child(_flap)


## 날개의 모형. 처음 펼 때 한 번 만든다(art/wilds/wind_places.py의 wingworn)
func _spread_wing() -> void:
	if _wing != null:
		return
	WildPlaces.gather()
	_wing = Node3D.new()
	add_child(_wing)
	for stuff: String in WildPlaces.pieces.wingworn:
		var node := MeshInstance3D.new()
		node.mesh = WildPlaces.pieces.wingworn[stuff]
		node.material_override = WildPlaces.look(stuff)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		_wing.add_child(node)
	for s: float in [-1.0, 1.0]:          # 가로대를 쥔 두 손. 팔은 아래 바깥에서 온다
		var hand := Node3D.new()
		var arm: Node3D = load("res://people/models/arm_grip.glb").instantiate()
		PersonLook.dress(arm)
		Gear.keep_dressed(arm, "grip")
		arm.position = -Kitchen.GRIP
		hand.add_child(arm)
		var at := Vector3(0.19 * s, -0.28, -0.52)
		var back := (Vector3(0.34 * s, -0.66, 0.12) - at).normalized()
		var x := (Vector3.RIGHT - back * back.x).normalized()
		hand.transform = Transform3D(Basis(x, back.cross(x), back) * Basis.from_scale(Vector3(s, 1, 1)), at)
		_wing.add_child(hand)
		for mesh: GeometryInstance3D in hand.find_children("*", "MeshInstance3D", true, false):
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 3:
		_flaps.append(load("res://wilds/sounds/sail_%d.ogg" % (i + 1)))


func press() -> void:
	if flying:
		fold("fold")
	else:
		open()


## 지금 날개를 펴면 날 수 있는가: 떠 있거나, 바라보는 앞이 푹 꺼졌다
func can_open() -> bool:
	if flying or not owned or _player.perch != null or _player.riding.is_on() or _player.wounds.fallen or _player.is_working() or _player._seated or _player.held_load() != null or Indoors.now() != "":
		return false
	var at := _player.global_position
	if not Wilds.holds(at):
		return false
	if not _player.is_on_floor():
		return at.y - _floor(at.x, at.z) > ROOM
	var way := Basis(Vector3.UP, _player._yaw) * Vector3.FORWARD
	return at.y - _floor(at.x + way.x * 9.0, at.z + way.z * 9.0) > 2.6 and at.y - _floor(at.x + way.x * 26.0, at.z + way.z * 26.0) > 8.0


func open() -> void:
	if not can_open():
		return
	flying = true
	visible = true
	_player.blade.sheathe()
	_eye = _player.eye_position()
	heading = _player._yaw
	speed = maxf(Vector2(_player.velocity.x, _player.velocity.z).length(), 7.5)
	sink = -5.2 if _player.is_on_floor() else clampf(-_player.velocity.y, 0.0, 9.0)
	bank = 0.0
	flown = 0.0
	_time = 0.0
	_spread = 0.0
	_flap_in = 0.0
	_player.perch = self
	_spread_wing()
	Spot.hushed = true
	_button.text = "날개 접기"
	_air.play()
	opened.emit()


## 접는다. how: land 내려앉음, fold 스스로 접음, hit 부딪힘, water 물
func fold(how: String) -> void:
	if not flying:
		return
	flying = false
	visible = false
	var ahead := Basis(Vector3.UP, heading) * Vector3.FORWARD
	_player.perch = null
	_player.velocity = ahead * (speed * {"land": 0.35, "fold": 0.7, "hit": 0.0, "water": 0.2}[how]) + Vector3.DOWN * (0.0 if how == "land" else maxf(sink, 0.0))
	_player._swing = 0.0
	Spot.hushed = false
	_button.text = "날개 펴기"
	if how == "land":
		_player.quake(0.03 + 0.05 * smoothstep(1.5, SOFT, sink))
		_player._steps.play()
		if sink > SOFT:
			_player.wounds.tumble((sink - SOFT * 0.7) / 16.0)
	elif how == "hit":
		_player.quake(0.08)
		_player.wounds.tumble(0.05 + 0.014 * speed)
	closed.emit(how)


func eye() -> Vector3:
	return _eye


func wide() -> float:
	return smoothstep(EASY, FAST, speed) * 0.08 * _spread if flying else 0.0


func _physics_process(delta: float) -> void:
	_check -= delta
	if _check < 0.0:
		_check = 0.15
		_button.visible = flying and _time > 0.8 or can_open()
	if flying:
		_fly(delta, _player._stick_value + _player._keyboard())


func _fly(delta: float, stick: Vector2) -> void:
	_time += delta
	if _player.wounds.fallen:
		fold("fold")
		return
	var at := _player.global_position
	var room := at.y - maxf(_floor(at.x, at.z), Wilds.water_at(at))
	_spread = minf(_spread + delta * 2.2, 1.0)
	# 내려앉을 때가 되면 저절로 머리를 들어 느려진다
	var near := smoothstep(5.0, 1.0, room) * smoothstep(1.2, 2.2, _time)
	var want := lerpf(EASY, FAST, -stick.y) if stick.y < 0.0 else lerpf(EASY, SLOW, stick.y)
	want = lerpf(want, SLOW, near)
	var was := speed
	speed = move_toward(speed, want, delta * (4.2 if want > speed else 3.4))
	bank = lerpf(bank, clampf(stick.x, -1.0, 1.0) * LEAN * (1.0 - 0.6 * near), 1.0 - exp(-2.4 * delta))
	var turn := 9.8 * tan(bank) / maxf(speed, 8.0)
	heading = wrapf(heading - turn * delta, -PI, PI)
	_player._yaw -= turn * delta
	# 가라앉는 빠르기: 12m/s 언저리에서 가장 적고, 빠르거나 몸이 기울면 는다. 빨라지는 만큼 높이를 내어 준다
	var base := 1.15 + pow((speed - 11.5) / 7.5, 2.0) * 2.1
	base = base / pow(cos(bank), 1.5) + (speed - was) / delta * speed / 9.8 * 0.55
	base -= _updraft(at, room) + 0.25 * sin(_time * 0.9) * sin(_time * 0.37 + 1.0)
	base = lerpf(3.0, maxf(base, -LIFT if speed >= was else -3.0), smoothstep(0.0, 0.8, _spread))
	sink = lerpf(sink, base * (Gear.worth("cloak", "loft", 1.0) if base > 0.0 else 1.0), 1.0 - exp(-(2.6 + 4.0 * near) * delta))
	var ahead := Basis(Vector3.UP, heading) * Vector3.FORWARD
	_player.velocity = ahead * speed + Vector3.DOWN * sink
	if _player.bound:
		_player.velocity -= _player.bound * maxf(_player.velocity.dot(_player.bound), 0.0)
	_player.safe_margin = maxf(0.001, maxf(absf(at.x), absf(at.z)) * 1e-6)
	_player.move_and_slide()
	var moved := Vector2(_player.global_position.x - at.x, _player.global_position.z - at.z).length()
	flown += moved
	total += moved
	if _time < 0.5:                      # 땅을 박차고 나가는 중
		return
	var held: bool = _player.get_slide_collision_count() > 0
	if _player.is_on_floor() or held and room < 1.2:
		fold("land")
		return
	if held and _player.get_real_velocity().length() < speed * 0.6:
		fold("hit")
		return
	if Wilds.water_at(_player.global_position) > _player.global_position.y - 0.1:
		fold("water")


## 바람이 비탈을 타고 오르는 데서는 몸이 뜬다
func _updraft(at: Vector3, room: float) -> float:
	var n := WIND.normalized() * 28.0
	var rise := (_floor(at.x + n.x, at.z + n.y) - _floor(at.x - n.x, at.z - n.y)) / 56.0
	return clampf(rise * WIND.length() * 0.85, -0.3, 1.8) * exp(-room / 45.0)


static func _floor(x: float, z: float) -> float:
	return Wilds.height(x, z)


func _process(delta: float) -> void:
	var loud := smoothstep(6.0, FAST, speed) if flying else 0.0
	_air.volume_db = lerpf(_air.volume_db, linear_to_db(maxf(loud * 0.55, 0.001)), 1.0 - exp(-4.0 * delta))
	if not flying:
		if _air.playing and _air.volume_db < -50.0:
			_air.stop()
		return
	# 매달린 몸은 눈이 조금 낮고, 도는 쪽으로 고개가 기운다
	var high: float = lerpf(1.62, 1.35, _spread)
	_eye = _player.get_global_transform_interpolated().origin + Vector3(0, high, 0) + Vector3(0, sin(_time * 2.1) * 0.012, 0)
	_player._swing = -bank * 0.62
	var open_ := smoothstep(0.0, 1.0, _spread)          # 접혀 있던 살이 좌우로 펴지고, 바람을 먹어 천이 부푼다
	_wing.scale = Vector3(lerpf(0.16, 1.0, open_), 1.0 + 0.05 * sin(_time * 7.0) * open_, lerpf(0.7, 1.0, open_))
	_wing.position = Vector3(0, lerpf(-0.5, 0.0, open_) + 0.012 * sin(_time * 5.3), 0)
	_flap_in -= delta
	if _flap_in <= 0.0:          # 펼 때 한 번 크게, 나는 동안에는 이따금 펄럭인다. 몸이 기울수록 잦다
		_flap.stream = _flaps[randi() % _flaps.size()]
		_flap.volume_db = -4.0 if _time < 0.1 else -17.0 + 8.0 * absf(bank) / LEAN
		_flap.pitch_scale = randf_range(0.8, 1.15)
		_flap.play()
		_flap_in = randf_range(0.5, 2.4) * (1.0 - 0.6 * absf(bank) / LEAN) if _time > 0.1 else 0.45
	global_transform = Transform3D(Basis(Vector3.UP, heading) * Basis(Vector3.FORWARD, bank) * Basis(Vector3.RIGHT, -0.10 + clampf((EASY - speed) * 0.018, -0.14, 0.1)), _eye)
