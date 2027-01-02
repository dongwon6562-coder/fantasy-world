class_name Hawking
extends Node3D
## 매사냥. 페트라의 매 서리를 팔에 얹고 날린다. 매는 높이 올라가 내가 보는 쪽 하늘을 맴돈다.
## 풀숲에서 자고새가 튀어 나오면 눈으로 좇다가, 매가 그 위에 왔을 때 휘파람을 불면 내리꽂는다. 너무 낮거나 비껴 있으면 놓친다.
## 하는 동안에는 player.perch가 이것을 가리키고, 나는 그 자리에 서서 둘러본다. 내기는 없다.

signal finished(caught: int)

const SPOT := Vector2(-3656, 1000)      ## 서쪽으로 탁 트인 풀밭
const OUT := Vector2(-3622, 1006)       ## 끝나고 서는 자리, 페트라의 곁
const WEST := PI / 2.0           ## 새는 숲이 없는 서쪽에서만 튀어 나온다
const TRIES := 3
const LEARN := 3                 ## 이만큼 잡을 때까지는 불 때가 되면 단추가 밝아진다
const PAY := 2                   ## 한 마리에 받는 동전
const FAST := 15.0               ## 매가 도는 빠르기
const RING := 8.0                ## 매가 그리는 동그라미
const HIGH := 18.0               ## 다 올라간 높이
const LOW := 9.0                 ## 이보다 낮으면 힘이 모자라다
const WIDE := 6.0                ## 이보다 비껴 있으면 놓친다
const RUN := 7.5                 ## 자고새의 빠르기
const COVER := 9.0               ## 자고새가 숨을 때까지의 시간(초)

static var here: Hawking

var running := false
var phase := ""                  ## hold 팔에 앉음, climb 오르며 맴돎, stoop 내리꽂음, back 돌아옴, feast 잡아서 내려앉음
var round_ := 0
var caught := 0
var total := 0                   ## 지금까지 잡은 수
var day := -1                    ## 마지막으로 날린 날
var last := ""                   ## good, miss
var falcon: Falcon
var quarry: Node3D               ## 달아나는 자고새

var _glove: Node3D
var _partridge: Node3D
var _arm: Node3D
var _player: CharacterBody3D
var _bones: Skeleton3D
var _time := 0.0
var _flush := 0.0                # 몇 초 뒤에 튀어 나오는가
var _ran := -1.0                 # 튀어 나온 뒤로 흐른 시간
var _way := Vector3.FORWARD
var _from := Vector3.ZERO
var _speed := Vector3.ZERO       # 매의 빠르기
var _from_stoop := Vector3.ZERO
var _off := Vector3.ZERO         # 빗나갈 때 비끼는 만큼
var _ring := 0.0                 # 매가 향한 쪽
var _span := 1.0
var _hit := false
var _lift := 0.0
var _eye := Vector3.ZERO
var _owner: FalconArm
var _button := UiStyle.button("날려 보내기")
var _board := Label.new()
var _layer := CanvasLayer.new()
var _puff: CPUParticles3D


func _ready() -> void:
	here = self
	name = "Hawking"
	process_priority = -20
	Memory.keep(self, "hawking")
	_layer.layer = 9
	_layer.visible = false
	_button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_button.offset_left = -UiStyle.MARGIN - 200
	_button.offset_right = -UiStyle.MARGIN - 40
	_button.offset_top = -190
	_button.offset_bottom = -90
	_button.pressed.connect(press)
	var marks := HawkMarks.new()
	marks.hunt = self
	_layer.add_child(marks)
	_layer.add_child(_button)
	_board.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_board.offset_left = -260
	_board.offset_right = 260
	_board.offset_top = 22
	_board.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_board.add_theme_font_size_override("font_size", 22)
	_board.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	_board.add_theme_constant_override("outline_size", 6)
	_layer.add_child(_board)
	add_child(_layer)


func remember() -> Dictionary:
	return {total = total, day = day, last = last}


func recall(kept: Dictionary) -> void:
	total = kept.get("total", 0)
	day = kept.get("day", -1)
	last = kept.get("last", "")


## 매는 낮에만, 하루에 한 번 날린다
func can_begin() -> bool:
	var player: CharacterBody3D = get_tree().get_first_node_in_group("player")
	return not running and player != null and player.perch == null and not player.riding.is_on() and not player.wounds.fallen and player.held_load() == null


func is_hour() -> bool:
	return Day.PARTS[Day.part][0] in ["morning", "day", "dawn", "dusk"]


func begin() -> void:
	if not can_begin() or Village.locking:
		return
	running = true
	Village.black_out("페트라가 두꺼운 장갑을 내밀었다. 팔을 뻗자 서리가 훌쩍 옮겨 앉았다. 생각보다 가볍다.", take_places)


## 화면이 어두운 동안 자리를 잡는다
func take_places() -> void:
	running = true
	day = Day.count
	_player = get_tree().get_first_node_in_group("player")
	_player.blade.sheathe()
	_player.velocity = Vector3.ZERO
	_player.global_position = Wilds.on(SPOT.x, SPOT.y, 0.02)
	_player.perch = self
	_eye = Wilds.on(SPOT.x, SPOT.y, 1.62)
	_player._yaw = WEST
	_player._pitch = 0.08
	_player._follow = 400.0
	round_ = 0
	caught = 0
	_owner = _find_owner()
	if _owner:
		_owner.away = true
	falcon = Falcon.new()
	add_child(falcon)
	_arm = Node3D.new()
	add_child(_arm)
	_glove = Arms.make("hawkglove")
	_arm.add_child(_glove)
	var sleeve: Node3D = load("res://people/models/arm_grip.glb").instantiate()
	PersonLook.dress(sleeve)
	Gear.keep_dressed(sleeve, "grip")
	sleeve.position = -Tack.GRIP
	_arm.add_child(sleeve)
	for node: GeometryInstance3D in sleeve.find_children("*", "GeometryInstance3D", true, false):
		if String(node.name).contains("skin") or String(node.name).contains("nail"):
			node.visible = false          # 손은 장갑 안에 있다
	quarry = Node3D.new()
	var model: Node3D = load("res://beasts/models/partridge.glb").instantiate()
	_partridge = model
	PlumeLook.dress(model, "falcon", 420.0)
	quarry.add_child(model)
	add_child(quarry)
	_bones = model.find_children("*", "Skeleton3D", true, false)[0]
	quarry.visible = false
	_make_puff()
	_layer.visible = true
	Memory.risky = true
	_line_up()


func _find_owner() -> FalconArm:
	for arm in get_tree().root.find_children("FalconArm", "", true, false):
		if arm is FalconArm and arm.is_inside_tree() and arm.global_position.distance_to(Vector3(SPOT.x, arm.global_position.y, SPOT.y)) < 80.0:
			return arm
	return null


func _line_up() -> void:
	round_ += 1
	phase = "hold"
	_time = 0.0
	_ran = -1.0
	_flush = randf_range(6.5, 11.0)
	falcon.flying = false
	falcon.fold = 0.0
	quarry.visible = false
	_button.text = "날려 보내기"
	_board.text = "%d번째 매   잡은 새 %d마리" % [round_, caught]
	if round_ == 1:
		_tell("'날려 보내기'를 누르면 서리가 날아올라 내가 보는 쪽 하늘을 맴돈다.")


func _tell(words: String) -> void:
	get_tree().call_group("notice", "tell", words)


func press() -> void:
	match phase:
		"hold" when _time > 0.6:
			_cast()
		"climb" when _ran >= 0.0:
			_whistle()
		"climb":
			_tell("아직이다. 풀숲에서 새가 튀어 나오기를 기다리자.")


func _look() -> Vector3:
	return Basis.from_euler(Vector3(_player._pitch, _player._yaw, 0.0)) * Vector3.FORWARD


func _cast() -> void:
	phase = "climb"
	_time = 0.0
	falcon.flying = true
	falcon.scale = Vector3.ONE
	falcon.beat = 1.0
	_speed = _look().slide(Vector3.UP).normalized() * 9.0 + Vector3(0, 3.0, 0)
	_lift = 1.0
	_ring = atan2(-_speed.x, -_speed.z)
	_button.text = "휘파람"
	_play("res://beasts/sounds/wyvern_flap_%d.ogg" % randi_range(1, 3), -14.0, 2.4)
	Input.vibrate_handheld(30)
	if round_ == 1:
		_tell("새가 튀어 나오면 눈으로 좇자. 서리가 그 위에 왔을 때 '휘파람'을 분다.")


## 풀숲에서 자고새가 튀어 나온다. 내가 보는 쪽에서 나온다
func _spring() -> void:
	_ran = 0.0
	var toward: float = WEST + clampf(angle_difference(WEST, _player._yaw), -0.8, 0.8) + [-1.0, 1.0].pick_random() * randf_range(0.45, 0.8)
	var ahead := Vector3(-sin(toward), 0, -cos(toward))
	var at := Vector3(SPOT.x, 0, SPOT.y) + ahead * randf_range(21.0, 27.0)
	_from = Wilds.on(at.x, at.z, 0.3)
	_way = ahead.rotated(Vector3.UP, [-1.0, 1.0].pick_random() * randf_range(0.4, 1.1))
	quarry.visible = true
	quarry.global_position = _from
	_play("res://beasts/sounds/wyvern_flap_%d.ogg" % randi_range(1, 3), -9.0, 2.9, _from)
	_tell("자고새다!")
	Input.vibrate_handheld(25)


func _quarry_at(t: float) -> Vector3:
	var at := _from + _way.rotated(Vector3.UP, sin(t * 0.8) * 0.16) * RUN * t
	var high := 0.3 + 3.4 * smoothstep(0.0, 1.5, t) - 2.9 * smoothstep(COVER - 2.0, COVER, t)
	return Vector3(at.x, Wilds.height(at.x, at.z) + high, at.z)


## 매가 새의 머리 위에 얼마나 가까운가(1이면 지금)
func nearness() -> float:
	if _ran < 0.0:
		return 0.0
	var apart := falcon.global_position - quarry.global_position
	return clampf(1.0 - (Vector2(apart.x, apart.z).length() - WIDE) / 14.0, 0.0, 1.0) * (1.0 if apart.y > LOW else 0.4)


## 지금 불면 잡히는가. 시험과 단추의 빛깔도 이것을 본다
func is_right() -> bool:
	if phase != "climb" or _ran < 0.7:
		return false
	var apart := falcon.global_position - quarry.global_position
	return apart.y > LOW and Vector2(apart.x, apart.z).length() < WIDE


func _whistle() -> void:
	_hit = is_right()
	phase = "stoop"
	_time = 0.0
	_from_stoop = falcon.global_position
	var high := falcon.global_position.y - quarry.global_position.y
	_span = clampf(0.5 + high / 34.0, 0.7, 1.5)
	_play("res://beasts/sounds/whistle.ogg", -4.0)
	Input.vibrate_handheld(20)
	if not _hit:
		_off = Vector3(randf_range(-1.0, 1.0), 0, randf_range(-1.0, 1.0)).normalized() * 2.6


func _process(delta: float) -> void:
	if not running or falcon == null:
		return
	if _player.wounds.fallen:
		_leave()
		return
	delta = minf(delta, 0.05)
	_time += delta
	_player._follow = 400.0
	_player.velocity = Vector3.ZERO
	_hold(delta)
	falcon.grow = _swell(falcon.global_position)
	_partridge.scale = Vector3.ONE * 0.30 * _swell(quarry.global_position)
	if _ran >= 0.0 and phase != "feast":
		_ran += delta
		_run_away()
	match phase:
		"climb":
			_climb(delta)
			if _ran < 0.0 and _time > _flush:
				_spring()
			if _ran > COVER:
				_miss("새가 덤불 속으로 숨어 버렸다.")
		"stoop":
			_stoop()
		"back":
			_come_back(delta)
		"feast":
			if _time > 2.6:
				_next()
	_button.modulate = Color(1.35, 1.15, 0.7) if is_right() and total < LEARN else Color(1, 1, 1, 1.0 if phase == "hold" or phase == "climb" and _ran >= 0.0 else 0.45)


## 멀어질수록 조금씩 크게 그린다. 작은 화면에서도 새의 몸짓이 보이게
func _swell(at: Vector3) -> float:
	return lerpf(1.0, 2.4, smoothstep(5.0, 32.0, at.distance_to(_eye)))


## 왼팔과 장갑. 매가 앉아 있으면 눈앞에 들고, 날아가면 내린다
func _hold(delta: float) -> void:
	var up := phase == "hold" or phase == "back" and falcon.global_position.distance_to(_eye) < 14.0
	_lift = move_toward(_lift, 1.0 if not up else 0.0, delta * 1.6)
	var ease_ := smoothstep(0.0, 1.0, _lift)
	var face := Basis.from_euler(Vector3(clampf(_player._pitch, -0.7, 0.5) * 0.55, _player._yaw, 0.0))
	var fist := _eye + face * Vector3(-0.17 - 0.10 * ease_, -0.27 - 0.42 * ease_ + sin(Time.get_ticks_msec() * 0.0013) * 0.003, -0.50)
	var back := face * Vector3(-0.42, -0.62, 0.62).normalized()
	_arm.global_transform = Transform3D(Basis.looking_at(-back, face * Vector3(0.25, 1, 0)), fist)
	if phase == "hold":
		falcon.global_transform = Transform3D(Basis(Vector3.UP, _player._yaw + 2.2), fist + Vector3(0, 0.032, 0))


## 내가 보는 쪽 하늘에 동그라미를 그리며 오른다. 자고새가 나온 뒤에는 눈이 머문 땅 위로 옮겨 간다
func _climb(delta: float) -> void:
	var look := _look()
	var flat := look.slide(Vector3.UP).normalized()
	var reach := 20.0
	if _ran >= 0.0:
		var aside := (quarry.global_position - _eye).slide(Vector3.UP)
		if aside.normalized().dot(flat) > 0.94:      # 새를 눈으로 좇고 있으면 매도 그 새를 본다
			reach = aside.length()
	var mid := _eye + flat * reach
	var ground := Wilds.height(mid.x, mid.z)
	var tall := ground + HIGH * smoothstep(-1.0, 9.5, _time)
	var to := mid - falcon.global_position
	to.y = 0.0
	var side := Vector3(-to.z, 0, to.x).normalized()
	var ring := RING if _ran < 0.0 else 5.5
	var want := (to.normalized() * clampf((to.length() - ring) * 0.35, -0.8, 1.0) + side * (1.0 if to.length() < ring * 2.5 else 0.12)).normalized()
	var fast := FAST if _ran < 0.0 else FAST * 1.45
	var goal := want * fast + Vector3(0, clampf((tall - falcon.global_position.y) * 1.2, -4.0, 7.0), 0)
	_speed = _speed.lerp(goal, 1.0 - exp(-2.6 * delta))
	_move(delta)
	falcon.beat = lerpf(falcon.beat, 0.75 if _speed.y > 1.5 else 0.12, 1.0 - exp(-2.0 * delta))


func _move(delta: float) -> void:
	falcon.global_position += _speed * delta
	var low := Wilds.height(falcon.global_position.x, falcon.global_position.z) + 0.25
	falcon.global_position.y = maxf(falcon.global_position.y, low)
	_point(_speed, delta)


func _point(way: Vector3, delta: float) -> void:
	if way.length() < 0.2:
		return
	var heading := atan2(way.x, way.z)
	var turn := angle_difference(_ring, heading) / maxf(delta, 0.001)
	_ring = heading
	falcon.bank = lerpf(falcon.bank, clampf(-turn * 0.5, -0.9, 0.9), 1.0 - exp(-4.0 * delta))
	falcon.global_basis = Basis.from_euler(Vector3(-atan2(way.y, Vector2(way.x, way.z).length()), heading, 0.0))


func _stoop() -> void:
	var k := clampf(_time / _span, 0.0, 1.0)
	var goal := quarry.global_position + _off * (0.0 if _hit else 1.0)
	var was := falcon.global_position
	var at := _from_stoop.lerp(goal, k * k)
	falcon.global_position = at
	falcon.fold = smoothstep(0.0, 0.25, k) * (1.0 - smoothstep(0.9, 1.0, k))
	falcon.beat = 0.0
	_point(goal - _from_stoop if k < 0.05 else at - was, get_process_delta_time())
	if k < 1.0:
		return
	if _hit:
		_strike()
	else:
		_speed = (goal - _from_stoop).slide(Vector3.UP).normalized() * 10.0 + Vector3(0, 3, 0)
		_miss("조금 비꼈다. 서리가 빈 발톱으로 지나갔다." if _from_stoop.y - goal.y > LOW else "너무 낮았다. 서리가 힘을 싣지 못했다.")


func _strike() -> void:
	phase = "feast"
	_time = 0.0
	caught += 1
	total += 1
	last = "good"
	_puff.global_position = quarry.global_position
	_puff.restart()
	_play("res://home/sounds/thud.ogg", 0.0, 1.5)
	_play("res://beasts/sounds/wyvern_flap_1.ogg", -12.0, 2.2)
	Input.vibrate_handheld(90)
	_player.quake(0.06)
	_board.text = "%d번째 매   잡은 새 %d마리" % [round_, caught]
	_tell("내리꽂았다! 깃털이 눈처럼 흩어진다.")
	if total == 1:
		Deeds.add("hawk_first")
	var drop := create_tween().set_parallel()
	var at := quarry.global_position
	var land := Wilds.on(at.x + _way.x * 3.0, at.z + _way.z * 3.0, 0.05)
	drop.tween_property(quarry, "global_position", land, 0.5).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	drop.tween_property(falcon, "global_position", land + Vector3(0, 0.10, 0), 0.62)
	falcon.fold = 0.0
	falcon.beat = 0.9
	falcon.bank = 0.0
	drop.chain().tween_callback(func() -> void:
		if falcon and phase == "feast":
			falcon.flying = false
			falcon.rotation = Vector3(0, falcon.rotation.y, 0))


func _miss(words: String) -> void:
	last = "miss"
	phase = "back"
	_time = 0.0
	falcon.fold = 0.0
	_tell(words)


func _come_back(delta: float) -> void:
	var to := _arm.global_position + Vector3(0, 0.05, 0) - falcon.global_position
	var far := to.length()
	_speed = _speed.lerp(to.normalized() * clampf(far * 1.3, 2.5, 19.0) + Vector3(0, 2.0 if far > 16.0 else 0.0, 0), 1.0 - exp(-3.0 * delta))
	_move(delta)
	falcon.beat = lerpf(falcon.beat, 1.0 if far < 8.0 else 0.5, 0.1)
	if far < 0.35 or _time > 9.0:
		_play("res://home/sounds/cloth.ogg", -4.0)
		Input.vibrate_handheld(20)
		_next()


func _next() -> void:
	if round_ < TRIES:
		if phase == "feast":                 # 잡은 새에서 불러들인다
			falcon.flying = true
			_speed = Vector3(0, 4, 0)
			quarry.visible = false
			_ran = -1.0
			phase = "back"
			_time = 0.0
			return
		_line_up()
		return
	phase = "done"
	var words: String = ["오늘은 한 마리도 잡지 못했다. 서리는 아무렇지도 않은 얼굴이다.", "한 마리를 잡았다. 페트라가 살 한 점을 떼어 서리에게 주었다.", "두 마리를 잡았다. 페트라가 입꼬리를 조금 올렸다.", "세 마리를 모두 잡았다! 페트라가 소리 내어 웃었다."][caught]
	Village.black_out(words, func() -> void:
		_leave()
		if caught > 0:
			Purse.gain(PAY * caught))


func _run_away() -> void:
	var before := quarry.global_position
	quarry.global_position = _quarry_at(minf(_ran, COVER))
	quarry.visible = _ran < COVER
	var way := quarry.global_position - before
	if way.length() > 0.001:
		quarry.global_basis = Basis.from_euler(Vector3(-atan2(way.y, Vector2(way.x, way.z).length()) * 0.6, atan2(way.x, way.z), 0.0))
	var wave := sin(_ran * TAU * 11.0)
	for side: float in [1.0, -1.0]:
		var tail := "l" if side > 0.0 else "r"
		falcon._bend(_bones, "wing_a_" + tail, Vector3(0, 0, side * (0.15 + 0.75 * wave)))
		falcon._bend(_bones, "wing_b_" + tail, Vector3(0, 0, side * 0.35 * wave))


func _make_puff() -> void:
	_puff = CPUParticles3D.new()
	_puff.emitting = false
	_puff.one_shot = true
	_puff.amount = 34
	_puff.lifetime = 2.6
	_puff.explosiveness = 0.96
	_puff.direction = Vector3.UP
	_puff.spread = 180.0
	_puff.initial_velocity_min = 0.8
	_puff.initial_velocity_max = 3.4
	_puff.damping_min = 1.4
	_puff.damping_max = 2.6
	_puff.gravity = Vector3(0.3, -0.7, 0.1)
	_puff.angle_max = 360.0
	_puff.angular_velocity_min = -160.0
	_puff.angular_velocity_max = 160.0
	_puff.scale_amount_min = 1.0
	_puff.scale_amount_max = 2.6
	_puff.color = Color(0.62, 0.50, 0.36)
	_puff.local_coords = false
	var leaf := QuadMesh.new()
	leaf.size = Vector2(0.035, 0.10)
	var paint := StandardMaterial3D.new()
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	paint.vertex_color_use_as_albedo = true
	paint.roughness = 1.0
	leaf.material = paint
	_puff.mesh = leaf
	add_child(_puff)


func _leave() -> void:
	running = false
	phase = ""
	_layer.visible = false
	Memory.risky = false
	_player.perch = null
	_player._follow = 5.0
	var health: float = _player.wounds.health
	_player.release(Wilds.on(OUT.x, OUT.y, 0.1), Wilds.on(-3629.0, 1001.0, 1.5))
	_player.wounds.health = health
	if is_instance_valid(_owner):
		_owner.away = false
	for one: Node in [falcon, quarry, _arm, _puff]:
		if is_instance_valid(one):
			one.queue_free()
	falcon = null
	quarry = null
	_arm = null
	finished.emit(caught)


func eye() -> Vector3:
	return _eye


func drive() -> void:
	pass


func _play(path: String, louder: float, pitch := 1.0, at := Vector3.ZERO) -> void:
	if at != Vector3.ZERO:
		var far := AudioStreamPlayer3D.new()
		far.stream = load(path)
		far.volume_db = louder + 8.0
		far.pitch_scale = pitch
		far.unit_size = 12.0
		far.finished.connect(far.queue_free)
		add_child(far)
		far.global_position = at
		far.play()
		return
	var sound := AudioStreamPlayer.new()
	sound.stream = load(path)
	sound.volume_db = louder
	sound.pitch_scale = pitch
	sound.finished.connect(sound.queue_free)
	add_child(sound)
	sound.play()
