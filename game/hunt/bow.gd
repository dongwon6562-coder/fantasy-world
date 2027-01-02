class_name Bow
extends Node3D
## 플레이어의 활. 꺼내 들면 "당기기" 단추가 나온다. 누르고 있으면 시위를 당기고, 그 손가락을 끌면 겨누는 곳이 움직이고, 놓으면 쏜다.
## 다 당기기 전에 놓으면 힘없이 날아가고, 너무 오래 당기고 있으면 팔이 떨린다. 카메라에 붙어 있다.
## 화살은 Shaft가 날아간다. 화살의 수와 활은 Gear가, 솜씨는 Skill이 기억한다.

const ARM_LAYER := 4
const PULL := 0.52               ## 다 당겼을 때 손과 활 사이
const TIME := 0.95               ## 다 당기는 데 걸리는 시간
const LEAST := 0.35              ## 이보다 덜 당기고 놓으면 쏘지 않고 되돌린다
const GLINT := 0.24              ## 다 당기고 이 안에 놓으면 딱 맞은 것이다. 겨눈 점이 금빛으로 번쩍인다
const TIMELY := 1.45
const TIRES := 2.6               ## 이만큼 당기고 있으면 팔이 떨리기 시작한다
const NOCK := 0.62               ## 새 화살을 먹이는 데 걸리는 시간
const FAST := Vector2(20.0, 50.0)      ## 화살의 빠르기: 겨우 당겼을 때와 다 당겼을 때
const LEVEL := 16.0              ## 화살이 겨눈 점을 지나는 거리. 그보다 멀면 조금씩 떨어진다
const SPREAD := 0.045            ## 곁들인 화살이 벌어지는 각도
const TOUCH := 0.72              ## 당기는 동안 둘러보는 빠르기
const GRIP := Vector3(0.0, -0.034, -0.008)      ## 쥔 손의 한가운데(팔 모형의 자리)
const HOOK := Vector3(-0.006, -0.043, -0.035)   ## 시위가 걸리는 손가락 안쪽(팔 모형의 자리)
## 자세: [손잡이의 자리, 화살이 향하는 쪽, 윗날개가 뻗는 쪽]
const AWAY := [Vector3(-0.30, -0.85, -0.45), Vector3(0.20, -0.30, -1.0), Vector3(0.90, 0.40, 0.0)]
const LOW := [Vector3(-0.145, -0.262, -0.58), Vector3(0.20, 0.03, -1.0), Vector3(0.93, 0.36, 0.05)]
const RUN := [Vector3(-0.17, -0.31, -0.54), Vector3(0.42, -0.16, -1.0), Vector3(0.95, 0.26, 0.12)]
const AIM := [Vector3(0.022, -0.136, -0.725), Vector3(-0.045, -0.022, -1.0), Vector3(0.34, 0.94, 0.0)]
const REST := Vector3(0.016, 0.066, 0.0)        ## 화살을 얹는 턱(활의 자리)
const ABOVE := 0.056             ## 오늬를 먹이는 곳은 손보다 조금 위다

var out := false                 ## 꺼내 들었다
var pull := 0.0                  ## 당긴 정도 0~1
var low := false                 ## 몸을 숙였다
var driven := false              ## 기술이 시위를 당기고 있다
var arts := BowArts.new()        ## 활로 내는 기술
var timely := 0                  ## 딱 맞춰 놓은 횟수
var shots := 0                   ## 지금까지 쏜 화살

var _rig := Node3D.new()         # 활과 왼손
var _stave: Stave
var _arrow: Node3D
var _hand := Node3D.new()        # 시위를 당기는 오른손
var _pose: Array = AWAY
var _pulling := false
var _held := 0.0                 # 다 당긴 채 버틴 시간
var _ready_in := 0.0             # 이만큼 지나야 새 화살이 먹는다
var _twang := 0.0                # 놓은 시위가 떨리는 정도
var _kick := 0.0
var _time := 0.0
var _shake := Vector2.ZERO       # 겨눈 곳이 흔들리는 각도(라디안)
var _told := false               # 화살이 없다고 알려 주었다
var _busy := false
var _choosing := false
var _button: Button
var _pull_button: Button
var _low_button: Button
var _mark := Control.new()
var _sound := AudioStreamPlayer.new()
var _creak := AudioStreamPlayer.new()


func _ready() -> void:
	add_to_group("bow")
	add_to_group("beside_choices")
	add_child(_rig)
	var left := _arm("grip")
	var back := Vector3(0.30, -0.42, -0.86).normalized()        # 팔꿈치 쪽(활의 좌표)
	var palm := (Vector3.LEFT - back * back.dot(Vector3.LEFT)).normalized()
	left.basis = Basis(-palm.cross(back), palm, back)
	left.position = -(left.basis * GRIP) + Vector3(-0.004, 0, 0)
	_rig.add_child(left)
	var right := _arm("draw")
	right.basis = Basis(Vector3.UP, 0.16) * Basis(Vector3.UP, Vector3.RIGHT, Vector3.UP.cross(Vector3.RIGHT))
	right.position = -(right.basis * HOOK)
	_hand.add_child(right)
	_rig.add_child(_hand)
	_arrow = Arms.make("arrow")
	_rig.add_child(_arrow)
	_layer(_rig)
	_rig.visible = false
	_take_up()
	Gear.changed.connect(_take_up)
	add_child(_sound)
	_creak.stream = load("res://company/sounds/bow_draw.ogg")
	add_child(_creak)
	_build_buttons()
	add_child(arts)
	make_room(false)


func _layer(thing: Node) -> void:
	for mesh: GeometryInstance3D in thing.find_children("*", "MeshInstance3D", true, false):
		mesh.layers = ARM_LAYER
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _arm(pose: String) -> Node3D:
	var arm: Node3D = load("res://people/models/arm_%s.glb" % pose).instantiate()
	PersonLook.dress(arm)
	Gear.keep_dressed(arm, pose)
	return arm


## 갖춘 활을 손에 쥔다
func _take_up() -> void:
	_show_count()
	var what: String = Gear.worn.bow
	if what == "" or _stave != null and _stave.kind == what:
		make_room(_choosing)
		return
	if _stave != null:
		_stave.queue_free()
	_stave = Stave.make(what, PULL)
	_stave.dress(ARM_LAYER)
	_rig.add_child(_stave)
	make_room(_choosing)


func _build_buttons() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 9
	_mark.set_anchors_preset(Control.PRESET_FULL_RECT)
	_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mark.draw.connect(_paint_mark)
	layer.add_child(_mark)
	_button = UiStyle.button("활")
	UiStyle.place_corner(_button, 292, 220, 146, 90)
	_button.pressed.connect(_switch)
	_pull_button = UiStyle.button("")
	UiStyle.place_corner(_pull_button, 92, 0, 170, 82)
	_pull_button.button_down.connect(begin)
	_pull_button.button_up.connect(release)
	_pull_button.gui_input.connect(func(event: InputEvent) -> void:      # 당긴 손가락으로 겨눈다
		if event is InputEventScreenDrag or event is InputEventMouseMotion and event.button_mask and not DisplayServer.is_touchscreen_available():
			owner._look(event.relative * (TOUCH if pull > 0.0 else 1.0)))
	_low_button = UiStyle.button("숙이기")
	UiStyle.place_corner(_low_button, 192, 100, 170, 82)
	_low_button.pressed.connect(func() -> void: crouch(not low))
	for made: Control in [_button, _pull_button, _low_button]:
		layer.add_child(made)
	Coach.mark(_button, "bow")
	Coach.mark(_pull_button, "pull")
	Coach.mark(_low_button, "low")
	add_child(layer)
	_show_count()


func _show_count() -> void:
	if _pull_button != null:
		_pull_button.text = "당기기\n화살 %d" % Gear.arrows if Gear.arrows > 0 else "화살이\n없다"


## 대화 선택지가 떠 있는 동안에는 단추를 감춘다
func make_room(choosing: bool) -> void:
	_choosing = choosing
	if _button == null:
		return
	var has: bool = Gear.worn.bow != "" and not choosing and not Castle.is_calm() and not (owner.riding != null and owner.riding.is_on())
	_button.visible = has
	for made: Control in [_pull_button, _low_button]:
		made.visible = has and out
	arts.make_room(has and out)
	if not has and out:
		put_away()


## 둘째 기술의 단추가 떠 있으면 활 단추를 그 위로 비켜 놓는다
func step_aside(on: bool) -> void:
	if _button != null:
		UiStyle.place_corner(_button, 272 if on else 292, 200 if on else 220, 232 if on else 146, 176 if on else 90)


## 활을 지녀 꺼내는 단추가 떠 있는가
func is_ready() -> bool:
	return _button != null and _button.visible


func draw() -> void:
	if out or _busy or Gear.worn.bow == "" or owner.is_holding() or owner.is_working() or owner.is_hand_busy() or owner.riding.is_on():
		return
	_busy = true
	if owner.blade.out:
		owner.blade.sheathe()
		await get_tree().create_timer(0.30).timeout
	_busy = false
	out = true
	pull = 0.0
	_pose = AWAY
	_ready_in = 0.35
	_rig.visible = true
	_button.text = "넣기"
	_play("res://guild/sounds/sheathe.ogg", -12.0, 1.25)
	get_tree().call_group("talkers", "see_blade")
	get_tree().call_group("city", "see_blade")
	make_room(_choosing)


func _switch() -> void:
	if out:
		put_away()
	else:
		draw()


func put_away() -> void:
	if not out:
		return
	out = false
	_pulling = false
	_creak.stop()
	crouch(false)
	_button.text = "활"
	make_room(_choosing)


func crouch(on: bool) -> void:
	low = on
	owner.low = on
	_low_button.text = "일어서기" if on else "숙이기"


## 시위를 당기기 시작한다
func begin() -> void:
	if not out or _ready_in > 0.0 and Gear.arrows > 0 and _ready_in > 0.25:
		_pulling = out
		return
	_pulling = true
	if Gear.arrows <= 0 and not _told:
		_told = true
		get_tree().call_group("notice", "tell", "화살이 없다. 쏜 화살을 찾아 뽑거나, 이졸데에게 사자.")


func release() -> void:
	if not _pulling:
		return
	_pulling = false
	_creak.stop()
	if pull >= LEAST and Gear.arrows > 0 and _ready_in <= 0.0 and not arts.is_busy():
		_loose()


func is_aiming() -> bool:
	return out and pull > 0.05


## 활을 든 동안의 걸음
func pace() -> float:
	return lerpf(1.0, 0.45, pull)


## 활과 솜씨와 별이 더해진 세기
func force() -> float:
	return Gear.worth("bow", "power") * Skill.power("bow") * (1.0 + Skill.gift("bow")) * (1.3 if Skill.has("pierce") else 1.0)


## 화살촉의 자리(세상 좌표)
func tip() -> Vector3:
	return (_rig.global_transform * _arrow.transform) * Vector3(0, 0, 0.72)


## 지금 놓으면 딱 맞는가
func is_glinting() -> bool:
	return pull >= 1.0 and _held < GLINT


func _loose() -> void:
	shots += 1
	var camera: Camera3D = get_parent()
	var power := smoothstep(LEAST * 0.6, 1.0, pull)
	var fast: float = lerpf(FAST.x, FAST.y, power) * Gear.worth("bow", "fast")
	var tip: Vector3 = (_rig.global_transform * _arrow.transform) * Vector3(0, 0, 0.72)
	var timed := is_glinting()
	var way := _aim_way() if not timed else -camera.global_basis.z      # 딱 맞춰 놓은 화살은 흔들리지 않는다
	# 활은 눈보다 아래에 있다. 겨눈 점을 LEVEL 앞에서 지나도록 조금 띄워 보낸다
	var goal := camera.global_position + way * LEVEL
	var time := tip.distance_to(goal) / fast
	var speed := (goal - tip) / time + Vector3(0, Shaft.DROP * time * 0.5, 0)
	var strength: float = power * Gear.worth("bow", "power") * Skill.power("bow") * (1.0 + Skill.gift("bow")) * (1.3 if Skill.has("pierce") and pull >= 1.0 else 1.0)
	if timed:
		strength *= TIMELY
		timely += 1
		owner.punch(0.5)
		_kick = 1.0
		Arts.fill(0.10)
		owner.blade._play("slay", -9.0)
		Streak.line(owner.get_parent(), tip, tip + way * 9.0, 0.03, 0.22)
	Gear.arrows -= 1
	Gear.rub("bow", 0.004)
	Gear.changed.emit()
	var shaft := Shaft.new()
	get_tree().current_scene.add_child(shaft)
	shaft.fly(tip, speed, strength, owner)
	if pull >= 1.0 and Skill.can("bow", 3):      # 겹화살, 화살비: 곁들인 화살은 통에서 줄지 않고 다시 뽑을 수도 없다
		for side: float in [-1.0, 1.0] if Skill.can("bow", 5) else [1.0]:
			var more := Shaft.new()
			more.spare = true
			get_tree().current_scene.add_child(more)
			more.fly(tip, speed.rotated(camera.global_basis.y, side * SPREAD), strength * 0.6, owner)
	_play("res://company/sounds/bow_shot.ogg", lerpf(-8.0, 0.0, power))
	Input.vibrate_handheld(int(30 + 30 * power))
	owner.jolt(Vector3(0.010 * power, 0, 0), Vector3.ZERO)
	get_tree().call_group("listeners", "hear", global_position, 5.0)
	get_tree().call_group("herd", "hear_shot", global_position)
	_twang = 1.0
	_kick = power
	pull = 0.0
	_held = 0.0
	_ready_in = NOCK / (1.45 if Skill.has("swift") else 1.0) / Skill.ease_of("bow") + 0.30


## 지금 겨눈 쪽(세상 좌표)
func _aim_way() -> Vector3:
	var camera: Node3D = get_parent()
	return camera.global_basis * (Basis(Vector3.UP, _shake.x) * Basis(Vector3.RIGHT, _shake.y) * Vector3.FORWARD)


func _process(delta: float) -> void:
	_time += delta
	if not _rig.visible:
		return
	if out and (owner.is_holding() or owner.is_working() or owner.blade.out or owner.riding.is_on() or owner.wounds.fallen):
		put_away()
	if not out and _pose[0].distance_to(AWAY[0]) < 0.06:
		_rig.visible = false
		owner.zoom = 1.0
		return
	_ready_in = maxf(_ready_in - delta, 0.0)
	_twang = maxf(_twang - delta * 3.2, 0.0)
	_kick = lerpf(_kick, 0.0, 1.0 - exp(-9.0 * delta))
	var can := _pulling and out and not arts.is_busy() and Gear.arrows > 0 and _ready_in <= 0.0
	if can:
		if pull <= 0.0:
			_creak.volume_db = -5.0
			_creak.play()
		var before := pull
		pull = minf(pull + delta / TIME * Skill.ease_of("bow") * (1.35 if Skill.has("swift") else 1.0) * Gear.worth("bow", "ease"), 1.0)
		if pull >= 1.0:
			_held += delta
			if before < 1.0:
				Input.vibrate_handheld(18)
	elif not driven:
		pull = move_toward(pull, 0.0, delta * 3.0)
		_held = 0.0
	_sway(delta)
	var drawn := smoothstep(0.0, 1.0, pull)
	var step: float = clampf(Vector2(owner.velocity.x, owner.velocity.z).length() / 3.4, 0.0, 1.0)
	var goal: Array = AWAY if not out else _blend(_blend(LOW, RUN, smoothstep(0.45, 0.95, step)), AIM, smoothstep(0.0, 0.55, pull))
	_pose = _blend(_pose, goal, 1.0 - exp(-(16.0 if pull > 0.0 else 8.0) * delta))
	if owner.blade.out == false and not owner.is_working():
		owner.zoom = lerpf(1.0, 0.84, drawn)
	_stand(step, drawn)
	_mark.queue_redraw()


## 숨과 걸음, 지친 팔이 겨눈 곳을 흔든다
func _sway(_delta: float) -> void:
	var steady: float = Skill.ease_of("bow") * (2.4 if Skill.has("hold") else 1.0) * (1.35 if low else 1.0)
	var tired := smoothstep(TIRES, TIRES + 3.0, _held / (2.2 if Skill.has("hold") else 1.0))
	var walk: float = clampf(Vector2(owner.velocity.x, owner.velocity.z).length() / 1.5, 0.0, 1.0)
	var much: float = (0.0030 + 0.016 * tired + 0.014 * walk + 0.012 * (1.0 - owner.wounds.health)) / steady
	_shake = Vector2(sin(_time * 1.3) + 0.5 * sin(_time * 2.9 + 1.0), 0.8 * sin(_time * 1.7 + 0.6) + 0.5 * sin(_time * 3.7)) * much
	_shake += Vector2(sin(_time * 31.0), sin(_time * 27.0)) * 0.0022 * tired / steady


func _stand(step: float, drawn: float) -> void:
	var way: Vector3 = (_pose[1] as Vector3).normalized()
	var up: Vector3 = _pose[2]
	up = (up - way * up.dot(way)).normalized()
	var at: Vector3 = _pose[0]
	at += Vector3(sin(_time * 1.1) * 0.003 + sin(_time * 5.2) * 0.007 * step, sin(_time * 1.7) * 0.003 + absf(sin(_time * 5.2)) * 0.010 * step, 0) * (1.0 - drawn)
	at += Vector3(-0.010, -0.012, -0.030) * _kick
	var turn := Basis(Vector3.UP, _shake.x) * Basis(Vector3.RIGHT, _shake.y)
	_rig.transform = Transform3D(turn * Basis(up.cross(way), up, way) * Basis(Vector3.BACK, 0.10 * _kick), turn * at)
	var nock := Vector3(0, ABOVE, -lerpf(Stave.BRACE, PULL, pull))
	nock.z += sin(_time * 95.0) * 0.012 * _twang * _twang
	if _stave != null:
		_stave.bend(nock)
	# 오른손: 쏜 다음 화살통으로 갔다가 새 화살을 쥐고 돌아온다
	var fresh := Gear.arrows > 0
	var fetch := NOCK / (1.45 if Skill.has("swift") else 1.0) / Skill.ease_of("bow")
	var gone := clampf(_ready_in / fetch, 0.0, 1.0) if fresh else 1.0
	var hidden := smoothstep(0.0, 0.62, gone)
	if _ready_in > fetch:            # 놓은 손이 뒤로 흘러 나간다
		hidden = 0.0 if fresh else hidden
		var slip := 1.0 - (_ready_in - fetch) / 0.30
		_hand.position = Vector3(0, ABOVE, -PULL).lerp(Vector3(-0.10, 0.0, -PULL - 0.14), smoothstep(0.0, 1.0, slip))
		_hand.position = _hand.position.lerp(Vector3(-0.30, -0.45, -0.55), smoothstep(0.35, 1.0, slip))
	else:
		_hand.position = nock.lerp(Vector3(-0.30, -0.45, -0.55), hidden)
	_hand.visible = hidden < 0.98 or _ready_in > fetch
	_arrow.visible = fresh and _ready_in <= fetch and hidden < 0.98
	var along := (REST - _hand.position).normalized().slerp(Vector3(0.10, 0.75, 0.65).normalized(), hidden)
	_arrow.transform = Transform3D(Basis.looking_at(-along, Vector3.UP), _hand.position)


## 겨눈 곳에 작은 점을 찍는다. 덜 당겼을 때는 벌어진 고리로 보인다
func _paint_mark() -> void:
	if pull < 0.06 or _choosing:
		return
	var camera: Camera3D = get_parent()
	var at := camera.unproject_position(camera.global_position + _aim_way() * 30.0)
	var shown := smoothstep(0.06, 0.4, pull)
	var wide := lerpf(22.0, 5.0, smoothstep(0.0, 1.0, pull))
	_mark.draw_arc(at, wide, 0.0, TAU, 40, Color(0, 0, 0, 0.30 * shown), 2.6, true)
	_mark.draw_arc(at, wide, 0.0, TAU, 40, Color(UiStyle.INK, 0.62 * shown), 1.2, true)
	if is_glinting():
		_mark.draw_arc(at, 11.0, 0.0, TAU, 40, Color(UiStyle.GOLD, 0.95), 3.0, true)
	if pull >= 1.0:
		_mark.draw_circle(at, 1.3, Color(UiStyle.GOLD, 0.95), true, -1.0, true)


func _blend(from: Array, to: Array, part: float) -> Array:
	return [from[0].lerp(to[0], part), from[1].normalized().slerp(to[1].normalized(), part), from[2].normalized().slerp(to[2].normalized(), part)]


func _play(sound: String, louder := 0.0, pitch := 1.0) -> void:
	_sound.stream = load(sound)
	_sound.volume_db = louder
	_sound.pitch_scale = pitch * randf_range(0.96, 1.04)
	_sound.play()
