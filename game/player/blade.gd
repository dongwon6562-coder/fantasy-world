class_name Blade
extends Node3D
## 손에 든 무기와 방패. 뽑아 들면 "베기"와 "막기" 단추가 나온다. 카메라에 붙어 있다. 칼, 창, 대검, 단검의 손놀림은 handling.gd에 있다.
## 잇달아 베면 오른쪽에서, 왼쪽에서, 위에서 내려친다. 누르고 있다가 놓으면 힘껏 벤다. 맞기 바로 전에 막으면 상대가 비틀거린다.
## 베이는 것은 "beasts" 그룹의 cut(from, power, heavy)로 응한다. 쳐 낸 상대는 parried()로 비틀거린다.
## 칼을 든 채 불, 바람, 얼음을 길게 누르면 칼에 실린다. 솜씨와 기술은 Skill이 기억한다.

signal cut_through
signal swung
signal imbued(kind: String)      ## 칼에 불, 바람, 얼음을 실었다

const ARM_LAYER := 4
const REACH := 2.15              ## 칼끝이 닿는 거리
const PERFECT := 0.24            ## 막기를 시작하고 이 안에 맞으면 쳐 낸다
const TIRE := 0.13               ## 한 번 벨 때 차는 숨
const REST := 0.42               ## 1초에 고르는 숨
const SPIKES := 0.35             ## 뿔 달린 방패로 막았을 때 찔리는 만큼
const PERSON := 0.6              ## 사람이 한 번 베였을 때 다치는 만큼
const GRIP := Vector3(0.0, -0.034, -0.008)
const AWAY := Handling.AWAY
## 방패로 밀치는 자세
const SHIELD_PUSH := [Vector3(-0.04, -0.12, -0.80), Vector3(-6, 4, -4)]
const HELD := 0.12               ## 치켜들고도 이만큼 더 누르고 있으면 힘을 모은다
const ABLAZE := 11.0             ## 칼에 붙은 불이 가는 시간
const FROSTY := 12.0             ## 칼에 앉은 서리가 가는 시간
const FROST_BITE := 0.36         ## 서리 앉은 칼로 한 번 벨 때 스미는 냉기
const GUSTS := 3                 ## 바람을 한 번 실으면 이만큼 벤다
const GUST_REACH := 6.5
const OPEN := 1.7                ## 빈틈 가르기, 뒤로 돌아들기로 더 깊이 베는 만큼
const BEHIND := 1.5
const FURY := 1.7
const SNEAK := 1.5               ## 숨죽인 걸음: 나를 모르는 상대를 칠 때
const WEAK_SPOT := 1.25          ## 약한 곳을 읽고 칠 때
const BACKSTAB := 1.7            ## 단검으로 뒤나 옆을 찌를 때
const PRESS := 0.06              ## 밀어붙이기: 잇달아 맞힐 때마다 붙는 힘
const COOLS := 3.0               ## 붙은 힘이 식는 시간
const QUAKE := 3.4               ## 땅 울리기가 닿는 거리
const DASH := 1.5                ## 비킨 다음 바로 칠 때 더 세지는 만큼
const DASH_LEAP := 6.6
const WAVE_REACH := 12.0         ## 레벨 50의 칼바람이 날아가는 거리
const RING := 3.4                ## 쳐 낸 울림이 닿는 거리
const FINISH_REACH := 1.1        ## 마무리 일격은 이만큼 더 멀리서도 뛰어들어 닿는다
const SHIELD_REST := [Vector3(-0.35, -0.38, -0.56), Vector3(-14, 34, 10)]
const SHIELD_UP := [Vector3(-0.15, -0.17, -0.55), Vector3(4, 8, 3)]
const SHIELD_AWAY := [Vector3(-0.45, -0.85, -0.40), Vector3(-30, 50, 20)]

var arts := ArtHand.new()        ## 기술을 내는 손
var knack := Knack.new()         ## 무기마다 다른 싸움의 이치
var stretch := 0.0               ## 기술을 쓰는 동안 더 닿는 거리
var haste := 1.0                 ## 기술로 손이 빨라진 만큼
var out := false                 ## 뽑아 들었다
var guarding := false
var struck_hard := false         ## 힘껏 베어 본 적이 있다
var breath := 1.0                ## 남은 숨 0~1
var finishing := false           ## 마무리 일격을 하는 중. 그동안은 다치지 않는다
var finished := 0                ## 마무리한 횟수

var _way: Dictionary = Handling.WAYS.sword      # 든 무기의 손놀림
var _sword := Node3D.new()
var _second := Node3D.new()      # 왼손에 쥔 단검
var _helper := Node3D.new()      # 긴 자루를 함께 쥔 왼손
var _arms: Array[Node3D] = []    # 무기를 쥔 오른팔, 짝단검을 쥔 왼팔, 자루를 함께 쥔 왼팔
var _left_pose: Array = AWAY
var _streak := 0                 # 잇달아 맞힌 횟수
var _warm := 0.0                 # 그 힘이 식을 때까지
var _pressed: Node3D             # 잇달아 베고 있는 상대
var _pressed_times := 0
var _shield := Node3D.new()
var _pose: Array = AWAY
var _drew_left := false
var _drawn: Array = AWAY         # 지난 장에 그린 자세
var _shield_pose: Array = SHIELD_AWAY
var _busy := false
var _next := false               # 베는 동안 한 번 더 눌렀다
var _lent := false               # 오른손으로 마법을 부리는 동안 칼을 내린다
var _combo := 0
var _since := 9.0                # 마지막으로 벤 뒤
var _raised := 9.0               # 막기 시작한 뒤
var _kick := 0.0                 # 방패가 밀린 정도
var _time := 0.0
var _draw_button: Button
var _cut_button: Button
var _guard_button: Button
var _sound := AudioStreamPlayer.new()
var _hit_sound := AudioStreamPlayer3D.new()
var _weight_sound := AudioStreamPlayer3D.new()      # 맞은 몸이 울리는 낮은 소리
var _bounced := false            # 단단한 것에 튕겼다
var _prone: Node3D               # 지금 마무리할 수 있는 상대
var _seek := 0.0
var _sparks := CPUParticles3D.new()
var _drops := CPUParticles3D.new()
var _glow := BladeGlow.new()
var _pressing := false           # 베기 단추를 누르고 있다
var _charge := -1.0              # 모은 힘 0~1. 모으지 않을 때는 -1
var _ablaze := 0.0               # 칼에 붙은 불이 남은 시간
var _frosty := 0.0               # 칼에 앉은 서리가 남은 시간
var _gusts := 0                  # 칼에 실린 바람이 남은 횟수
var _answer := 0.0               # 되치기를 할 수 있는 시간
var _flowing := 0.0              # 상대를 쓰러뜨린 다음의 한 번이 세지는 시간
var _sting := 0.0                # 맞은 다음 더 세게 치는 시간
var _touched := {}               # 이번 싸움에서 한 번 친 상대
var _fury := 0.0                 # 스치며 비킨 뒤 한 칼이 세지는 시간
var _pushing := false            # 방패로 밀치는 중
var _slash := MeshInstance3D.new()     # 칼끝에서 날아가는 바람
var _gauge := ColorRect.new()    # 남은 숨
var _gauge_back := ColorRect.new()


func _ready() -> void:
	add_to_group("blade")
	add_to_group("beside_choices")
	var held := Basis(Vector3.UP, deg_to_rad(-12)) * Basis(Vector3.BACK, deg_to_rad(62)) * Basis(Vector3.RIGHT, PI / 2.0)
	for hand: Array in [[_sword, held], [_second, Basis.from_scale(Vector3(-1, 1, 1)) * held], [_helper, Basis.from_scale(Vector3(-1, 1, 1)) * held]]:
		var arm := _arm()
		arm.basis = hand[1]
		arm.position = -(arm.basis * GRIP)
		hand[0].add_child(arm)
		_arms.append(arm)
	_sword.add_child(_helper)
	var left := _arm()
	var down := Vector3(-0.42, -0.70, 0.58).normalized()
	var along := (Vector3(0.0, -1.0, -0.2) - down * down.dot(Vector3(0.0, -1.0, -0.2))).normalized()
	left.basis = Basis(-along.cross(down), along, down) * Basis.from_scale(Vector3(1, 1, 1))
	left.position = Vector3(0, 0, 0.036) - left.basis * GRIP
	_shield.add_child(left)
	for tool: Node3D in [_sword, _shield, _second]:
		tool.visible = false
		add_child(tool)
		for mesh: GeometryInstance3D in tool.find_children("*", "MeshInstance3D", true, false):
			mesh.layers = ARM_LAYER
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_glow.setup(_sword)
	add_child(_glow)
	_take_up()
	Gear.changed.connect(_take_up)
	_build_slash()
	add_child(arts)
	add_child(_sound)
	for sound: AudioStreamPlayer3D in [_hit_sound, _weight_sound]:
		sound.top_level = true
		sound.unit_size = 6.0
		sound.max_distance = 50.0
		add_child(sound)
	_build_sparks()
	_build_buttons()
	make_room(false)


## 갖춘 무기와 방패를 손에 쥔다
func _take_up() -> void:
	_way = Handling.of(Gear.worn.sword)
	var pair: bool = _way.hand == "second"
	for tool: Array in [[_sword, Gear.worn.sword, 1.0], [_shield, Gear.worn.shield, 0.82], [_second, Gear.worn.sword if pair else "", 1.0]]:
		var what: String = tool[1]
		if tool[0].get_meta("what", "") == what:
			continue
		tool[0].set_meta("what", what)
		if tool[0].has_node("Held"):
			var old: Node = tool[0].get_node("Held")
			tool[0].remove_child(old)
			old.queue_free()
		if what == "":
			continue
		var thing := _turned(Arms.make(what))
		thing.name = "Held"
		thing.scale = Vector3.ONE * tool[2]
		for mesh: GeometryInstance3D in thing.find_children("*", "MeshInstance3D", true, false):
			mesh.layers = ARM_LAYER
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tool[0].add_child(thing)
	_glow.tip = Gear.KINDS[Gear.worn.sword].get("long", 0.80)
	_glow.hilt = _glow.tip * 0.72 if _way.art == "spear" else 0.16
	var held := Basis(Vector3.UP, deg_to_rad(-12)) * Basis(Vector3.BACK, deg_to_rad(62)) * Basis(Vector3.RIGHT, PI / 2.0)
	_arms[0].basis = held
	_arms[0].position = -(held * GRIP)
	_combo = 0
	_show_left()
	if _cut_button != null:
		_cut_button.text = _way.act
		if not out:
			_draw_button.text = _way.word


## 왼손이 할 일에 따라 방패, 짝이 되는 무기, 자루를 함께 쥔 손 가운데 하나만 보인다. 말 위에서는 왼손이 고삐를 쥔다
func _show_left() -> void:
	var free: bool = _sword.visible and not owner.riding.is_on()
	_shield.visible = free and _way.hand == "shield"
	_second.visible = free and _way.hand == "second"
	_helper.visible = free and _way.hand == "two"


func _arm() -> Node3D:
	var arm: Node3D = load("res://people/models/arm_grip.glb").instantiate()
	PersonLook.dress(arm)
	Gear.keep_dressed(arm, "grip")
	return arm


## 모형은 +z로 뻗는다. 카메라는 -z를 본다
func _turned(thing: Node3D) -> Node3D:
	thing.rotation.y = PI
	return thing


func _build_buttons() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 9
	_draw_button = UiStyle.button(_way.word)
	UiStyle.place_corner(_draw_button, 284, 212, 72, 16)
	_draw_button.pressed.connect(_switch)
	_cut_button = UiStyle.button(_way.act)
	UiStyle.place_corner(_cut_button, 92, 0, 170, 82)
	_cut_button.button_down.connect(_press)
	_cut_button.button_up.connect(func() -> void: _pressing = false)
	_guard_button = UiStyle.button("막기")
	UiStyle.place_corner(_guard_button, 192, 100, 170, 82)
	_guard_button.button_down.connect(func() -> void: guard(true))
	_guard_button.button_up.connect(func() -> void: guard(false))
	for made: Button in [_draw_button, _cut_button, _guard_button]:
		layer.add_child(made)
	Coach.mark(_draw_button, "draw")
	Coach.mark(_cut_button, "cut")
	Coach.mark(_guard_button, "guard")
	for bar: ColorRect in [_gauge_back, _gauge]:
		bar.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.offset_top = -78
		bar.offset_bottom = -75
		layer.add_child(bar)
	layer.add_child(knack)
	_gauge_back.color = Color(0, 0, 0, 0.45)
	_gauge.color = UiStyle.GOLD
	add_child(layer)


## 대화 선택지가 떠 있는 동안에는 단추를 감춘다
func make_room(choosing: bool) -> void:
	var has: bool = Requests.armed and not choosing and not Castle.is_calm()
	_draw_button.visible = has and owner.perch == null
	arts.make_room(has and out)
	_cut_button.visible = has and out
	_guard_button.visible = has and out and not owner.riding.is_on()      # 말 위에서는 왼손이 고삐를 쥔다
	if choosing and out:
		sheathe()


func draw() -> void:
	if out or _busy or not Requests.armed or Castle.is_calm() or owner.is_holding() or owner.is_working():
		return
	owner.bow.put_away()
	out = true
	_busy = true
	breath = 1.0
	_draw_button.text = "넣기"
	_sword.visible = true
	_show_left()
	_pose = AWAY
	_left_pose = Handling.mirrored(AWAY)
	_shield_pose = SHIELD_AWAY
	_play("draw")
	get_tree().call_group("talkers", "see_blade")
	get_tree().call_group("city", "see_blade")
	await _move(_way.hold, 0.42)
	_busy = false
	make_room(false)


func _switch() -> void:
	if out:
		sheathe()
	else:
		draw()


func sheathe() -> void:
	if not out:
		return
	out = false
	guarding = false
	_next = false
	_draw_button.text = _way.word
	_cut_button.visible = false
	_guard_button.visible = false
	arts.make_room(false)
	_play("sheathe")
	await _move(AWAY, 0.40)
	if not out:
		_sword.visible = false
		_show_left()


func lend(on: bool) -> void:
	_lent = on


func _press() -> void:
	_pressing = true
	if guarding and Skill.has("bash"):
		bash()
	else:
		strike()


## 칼에 불을 붙이거나 바람을 싣거나 서리를 입힌다. 칼을 들고 있지 않으면 거짓
func imbue(kind: String) -> bool:
	if not out:
		return false
	var deep := 2.0 if Skill.on_path("mage", 2) else 1.0
	if kind == "fire":
		_ablaze = ABLAZE * Magic.ease_of("fire") * deep
		_gusts = 0
		_frosty = 0.0
	elif kind == "ice":
		_frosty = FROSTY * Magic.ease_of("ice") * deep
		_gusts = 0
		_ablaze = 0.0
	else:
		_gusts = (GUSTS + mini(Magic.tier("wind"), 5)) * int(deep)
		_ablaze = 0.0
		_frosty = 0.0
	Input.vibrate_handheld(40)
	imbued.emit(kind)
	return true


## 스치며 비켰다. 다음 한 칼이 세진다
func enrage() -> void:
	_fury = 1.8


func guard(on: bool) -> void:
	if on and (not out or owner.riding.is_on()):
		return
	guarding = on
	_raised = 0.0


## 든 무기를 다루는 솜씨. 칼을 오래 쓴 손은 다른 무기도 금세 익힌다
func _craft() -> float:
	return maxf(Skill.power(_way.art), lerpf(1.0, Skill.power("blade"), 0.5))


## 손이 빨라진 만큼
func _deft() -> float:
	return maxf(Skill.ease_of(_way.art), lerpf(1.0, Skill.ease_of("blade"), 0.5))


## 이어 치는 차례. 레벨 30부터 마지막에 큰 한 번이 붙는다
func _cuts() -> Array:
	return _way.cuts + [Handling.FINALE[_way.art]] if Skill.can(_way.art, 3) else _way.cuts


func _cut_now() -> Dictionary:
	var cuts := _cuts()
	return cuts[mini(_combo, cuts.size() - 1)]


## 이어 칠수록 손이 빨라지는 만큼
func _haste() -> float:
	return haste * (1.0 + Skill.gift("quick")) * (1.35 if _flowing > 0.0 else 1.0) * _string()


func _string() -> float:
	return 1.0 + 0.09 * mini(_streak, 5) if Skill.has("drill") and _way.art == "spear" or Skill.has("flurry") and _way.art == "knife" else 1.0


## 벤다. 베는 동안 누르면 이어서 벤다. 치켜든 채로 누르고 있으면 힘을 모은다
func strike() -> void:
	if owner.perch != null:
		owner.perch.drive()
		return
	if not out or guarding or _lent:
		return
	if arts.is_busy():
		return
	if _busy:
		_next = true
		return
	_prone = _find_prone()
	if _prone != null:
		_finish(_prone)
		return
	_busy = true
	var way := _way
	var dash: bool = Skill.can(way.art, 4) and owner.sidestep.is_fresh()
	_combo = 0 if _since > 0.75 or dash else (_combo + 1) % _cuts().size()
	var cut: Dictionary = _cut_now()
	var weary := lerpf(1.55, 1.0, smoothstep(0.0, 0.45, breath)) / lerpf(1.0, _deft(), 0.5) / Gear.worth("sword", "quick") / _haste()      # 숨이 차면 느려진다
	var answering := _answer > 0.0
	if answering:                # 쳐 내자마자 되친다
		weary *= 0.55
		_answer = 0.0
	var round: bool = _combo == 2 and Skill.has("round") and way.art == "blade"
	var path: Array = Handling.ROUND if round else cut.path
	if dash:
		weary *= 0.6
		owner.sidestep.spend()
	var power: float = cut.power * (2.0 if answering else 1.0) * (DASH if dash else 1.0)
	var heavy: bool = cut.get("heavy", false) or dash
	var wide: float = -0.15 if round else -1.0 if cut.has("shove") and Skill.has("whirl") else cut.get("wide", 1.0)      # 이보다 앞쪽에 있으면 모두 맞는다. 1이면 하나만
	var hand := "left" if cut.has("left") else "both" if cut.has("both") else "right"
	if hand == "left" and not _second.visible:
		hand = "right"
	var charged := false
	owner.aim_help(_mark_out())
	await _move(path[0], cut.rise * weary, Tween.EASE_OUT, hand)
	if _pressing and out and await _gather():
		path = [way.gathered, way.finish[1], way.finish[2]]
		power = lerpf(way.heavy[0], way.heavy[1], _charge) * (1.0 + Skill.gift("heavy")) * knack.release()
		heavy = true
		charged = true
		wide = 1.0
		hand = "both"
		_combo = way.cuts.size() - 1
		_leap(_charge)
		struck_hard = true
	var full := _charge
	_charge = -1.0
	knack.idle()
	if not out or way != _way:
		_busy = false
		return
	breath = maxf(breath - TIRE * power * Gear.worth("sword", "tire") * Gear.worth("relic", "tire"), 0.0)
	_play(_swing_sound(power), -3.0)
	swung.emit()
	var turn: Vector2 = cut.turn if not charged else Vector2(0, -0.03)
	owner.jolt(Vector3(turn.y, 0.024 if round else turn.x, 0), Vector3.ZERO)
	if not charged and (dash or cut.has("leap")):
		owner.lunge(DASH_LEAP if dash else cut.leap)
	await _move(path[1], cut.fall * weary, Tween.EASE_IN, hand)
	if _gusts > 0:
		_gusts -= 1
		_send_gust(power)
	if _land(power, heavy, wide, charged or cut.has("pierce"), cut.get("shove", 0.0)):      # 닿으면 칼이 잠깐 멈춘다
		await get_tree().create_timer(0.03).timeout
	else:
		_streak = 0
	if charged and way.art == "great":
		_slam(full)
	if charged and full >= 1.0 and Skill.can(way.art, 5):
		_send_wave(power)
	if _bounced:                 # 튕긴 무기가 온 길로 되밀린다
		_bounced = false
		await _move(_blend(path[1], path[0], 0.45), cut.fall * 1.1, Tween.EASE_OUT, hand)
	else:
		await _move(path[2], cut.fall * (1.7 if round else 1.25), Tween.EASE_OUT, hand)
	_fury = 0.0
	_since = 0.0
	if _next and out:
		_next = false
		_busy = false
		strike()
		return
	if out:
		await _move(way.hold, 0.42 if power > 2.5 else 0.20 if way.art == "knife" else 0.30, Tween.EASE_IN_OUT, "both")
	_busy = false
	if _next and out:
		_next = false
		strike()


## 누르고 있는 동안 힘을 모은다. 충분히 누르지 않았으면 거짓
func _gather() -> bool:
	var from := _pose
	var held := 0.0
	while _pressing and out and not guarding:
		await get_tree().process_frame
		held += get_process_delta_time()
		if held < HELD:
			continue
		if _charge < 0.0:
			_play("charge", -4.0)
		var before := _charge
		_charge = clampf((held - HELD) / (_way.charge / _deft()), 0.0, 1.0)
		_pose = _blend(from, _way.gathered, smoothstep(0.0, 0.45, _charge))
		if _way.hand == "second":
			_left_pose = _blend(_left_pose, Handling.mirrored(_way.gathered), 1.0 - exp(-10.0 * get_process_delta_time()))
		if _charge >= 1.0 and before < 1.0:
			Input.vibrate_handheld(35)
			_play("ready", -7.0)
			knack.full()
	return _charge >= 0.0 and out


## 힘껏 벨 때는 한 걸음 내디딘다. 파고들어 베기를 익혔으면 멀리 뛰어든다
func _leap(charge: float) -> void:
	owner.lunge(lerpf(_way.leap[0], _way.leap[1], charge) if not Skill.has("lunge") or _way.art != "blade" else lerpf(4.4, 6.6, charge))


## 대검을 땅까지 내리친다. 땅 울리기를 익혔으면 둘레의 상대가 비틀거린다
func _slam(charge: float) -> void:
	owner.quake(0.02 + 0.03 * charge)
	_play("bash", 1.0)
	if not Skill.has("quake") or charge < 0.5:
		return
	var from: Vector3 = owner.global_position + Vector3(0, 0.6, 0)
	owner.quake(0.06)
	for beast: Node3D in get_tree().get_nodes_in_group("beasts"):
		if beast.visible and beast.has_method("shoved") and beast.chest().distance_to(from) - beast.girth() * 0.6 < QUAKE:
			beast.shoved(from, 1.2 * charge)


## 든 칼의 끝이 닿는 거리
func _reach() -> float:
	return REACH + stretch + _way.reach + Gear.worth("sword", "reach", 0.0)


## 벨 만한 상대 가운데 가장 앞에 있는 것. 없으면 null
func _mark_out() -> Node3D:
	var camera: Node3D = get_parent()
	var best: Node3D = null
	var most := 0.72
	for beast: Node3D in get_tree().get_nodes_in_group("beasts"):
		if not beast.visible or not beast.has_method("cut") or not beast.is_hunting():
			continue
		var gap: Vector3 = beast.chest() - camera.global_position
		var much: float = gap.normalized().dot(-camera.global_basis.z)
		if gap.length() < _reach() + 1.3 and much > most:
			most = much
			best = beast
	return best


## 솜씨와 장비와 별이 더해진 세기
func force(power: float) -> float:
	power *= Requests.edge() * Gear.worth("sword", "power") * Gear.worth("relic", "might") * _craft() * (1.0 + Skill.gift("power"))
	if _fury > 0.0:
		power *= 2.0 if Skill.has("shadow") and _way.art == "knife" else FURY
	if _flowing > 0.0:
		power *= FURY
	if _sting > 0.0:
		power *= 1.0 + Skill.gift("answer")
	if Skill.gift("night") > 0.0 and is_dark():
		power *= 1.0 + Skill.gift("night")
	if Skill.on_path("warrior", 2):
		power *= 1.0 + PRESS * mini(_streak, 5)
	return power


## 어두운 밤이거나 땅속인가
func is_dark() -> bool:
	return Day.night > 0.55 or Deep.holds(owner.global_position) or IceCave.holds(owner.global_position) or FenCrypt.inside


## 맞았다. 되갚는 손을 익혔으면 잠깐 더 세게 친다
func stung() -> void:
	_sting = 4.0


## 무기가 지나간 자리에 있는 것을 벤다. 앞쪽 wide 안의 모두를, heavy나 through면 앞에 겹쳐 선 것까지 벤다. shove면 뒤로 밀어낸다
func _land(power: float, heavy: bool, wide: float, through: bool, shove: float) -> bool:
	var camera: Node3D = get_parent()
	var from := camera.global_position
	var way := -camera.global_basis.z
	var sweeps := wide < 1.0
	var hits := 0
	var yielded := false             # 하나라도 살을 베었다
	var fells := 0
	var felt := 0.0                  # 손에 전해지는 만큼
	var raw := power
	get_tree().call_group("animals", "dread", from + way * 0.9)
	power = force(power)
	var near_by := get_tree().get_nodes_in_group("beasts").filter(func(one: Node3D) -> bool: return one.visible and one.has_method("cut") and one.chest().distance_to(from) < _reach() + one.girth() + 2.0)
	if not sweeps:                   # 하나만 베는 때에는 눈길 한가운데에 가장 가까운 것을 벤다
		var aside := func(one: Node3D) -> float: return -(one.chest() - from).normalized().dot(way) + 0.06 * from.distance_to(one.chest())
		near_by.sort_custom(func(a: Node3D, b: Node3D) -> bool: return aside.call(a) < aside.call(b))
	for beast: Node3D in near_by:
		if not is_instance_valid(beast):
			continue
		var chest: Vector3 = beast.chest()
		var gap := chest - from
		var ahead := gap.normalized().dot(way)
		var near: bool = gap.length() < 1.3 + beast.girth()      # 바로 앞에 붙은 것은 좁게 찔러도 맞는다
		if gap.length() - beast.girth() * 0.6 > _reach() + 0.25 * float(sweeps) or ahead < (wide if sweeps else 0.62 if near else _way.narrow) or _is_walled(from, chest, beast):
			continue
		var at: Vector3 = chest - gap.normalized() * beast.girth() * 0.55
		at.y = lerpf(at.y, from.y - 0.15, 0.35)
		hits += 1
		var was_out: bool = beast.has_method("is_out") and beast.is_out()
		if beast.has_method("aimed"):    # 어디를 어느 쪽으로 치는지 먼저 알린다
			beast.aimed(from, way, _push_way(power))
		var soft := _bite(beast, from, power, heavy)
		yielded = yielded or soft
		fells += int(not was_out and beast.has_method("is_out") and beast.is_out())
		_mark(at, soft, power, _stuff(beast))
		felt = maxf(felt, (0.5 if soft else 0.8) * (1.7 if power > 2.4 else 1.0))
		if shove > 0.0 or through and heavy and Skill.has("skewer") and _way.art == "spear":
			if beast.has_method("shoved"):
				beast.shoved(from, maxf(shove, 0.8))
		if not heavy and not sweeps and not through:
			break
	if hits > 0:
		_streak += 1
		_warm = COOLS
		_flowing = 0.0
		if not arts.is_busy():
			Arts.fill(0.09 + 0.03 * minf(raw, 4.0) + 0.02 * mini(hits - 1, 3))
	if hits > 1 and Skill.has("momentum") and _way.art == "great":
		breath = minf(breath + 0.30, 1.0)
	var hit := hits > 0
	if not hit:
		hit = _cut_person(from, way)
		felt = 0.4
	if not hit:
		hit = _knock(from, way)
		felt = 0.3
	if hit:
		var heft: float = _way.heft
		Input.vibrate_handheld(int((45 if felt < 0.7 else 90) * lerpf(1.0, heft, 0.6)))
		owner.stop_short((0.035 + 0.055 * felt) * heft)
		_bounced = hits > 0 and not yielded and not heavy
		if heft > 1.5:
			owner.quake(0.008 + 0.012 * felt)
		if fells > 0:                    # 쓰러뜨린 순간이 잠깐 늘어진다. 마지막 상대면 더 길게
			owner.slow(0.40, 0.16 if _is_beset() else 0.38)
		var side := signf(_cut_now().turn.x)
		owner.jolt(Vector3(-0.030, 0.022 * side, 0.012 * side) * felt * heft, Vector3.ZERO)
		owner.punch(felt * lerpf(1.0, heft, 0.5))
		cut_through.emit()
	return hit


## 상대가 무엇으로 되어 있는가: flesh 살, iron 쇠, stone 돌, shell 껍질
func _stuff(beast: Node3D) -> String:
	return beast.made_of() if beast.has_method("made_of") else "flesh"


func _swing_sound(power: float) -> String:
	match _way.sound:
		"blade": return "swing_heavy" if power > 2.0 else "swing_%d" % (_combo % 3 + 1)
		"knife": return "swing_knife_%d" % (_combo % 3 + 1)
	return "swing_%s_%d" % [_way.sound, _combo % 2 + 1]


## 무기가 지나가며 상대를 미는 쪽(세상 좌표). 길이는 미는 힘
func _push_way(power: float) -> Vector3:
	var camera: Node3D = get_parent()
	var turn: Vector2 = _cut_now().turn
	var way := -camera.global_basis.z * Vector3(1, 0, 1)
	if absf(turn.x) > 0.001:
		way = way * 0.45 - camera.global_basis.x * signf(turn.x)
	return way.normalized() * clampf(power * _way.heft * 0.5, 0.35, 2.2)


## 아직 노리는 것이 곁에 남아 있는가
func _is_beset() -> bool:
	return get_tree().get_nodes_in_group("beasts").any(func(one: Node3D) -> bool: return one.visible and one.is_hunting() and one.global_position.distance_to(owner.global_position) < 14.0)


# ---------------------------------------------------------------- 마무리 일격

## 비틀거리며 얼마 버티지 못할 상대 가운데 눈앞에 있는 것. 없으면 null
func _find_prone() -> Node3D:
	if not out or guarding or _lent or finishing or owner.riding.is_on() or owner.perch != null:
		return null
	var camera: Node3D = get_parent()
	var best: Node3D = null
	var most := 0.80
	for beast: Node3D in get_tree().get_nodes_in_group("beasts"):
		if not beast.visible or not beast.has_method("doomed") or not beast.doomed():
			continue
		var gap: Vector3 = beast.chest() - camera.global_position
		var much := (gap * Vector3(1, 0, 1)).normalized().dot((-camera.global_basis.z * Vector3(1, 0, 1)).normalized())
		if much > most and gap.length() - beast.girth() * 0.6 < _reach() + FINISH_REACH and not _is_walled(camera.global_position, beast.chest(), beast):
			most = much
			best = beast
	return best


func _show_prone() -> void:
	var ready_ := _prone != null and is_instance_valid(_prone)
	_cut_button.text = "마무리" if ready_ else "지금!" if knack.is_glinting() else "밀어 넣기" if owner.perch != null else _way.act
	_cut_button.add_theme_color_override("font_color", UiStyle.GOLD if ready_ or knack.is_glinting() else UiStyle.INK)


## 올라탄 짐승의 등에 무기를 곧게 내리꽂는다. 끝까지 들어간 순간에 돌아온다
func plunge() -> void:
	_busy = true
	_play(_swing_sound(2.5), 0.0)
	await _move(_way.gathered, 0.16, Tween.EASE_OUT)
	await _move(_way.finish[1], 0.09, Tween.EASE_IN)
	_play("slay", -1.0)
	_settle_blade()


func _settle_blade() -> void:
	await _move(_way.finish[2], 0.10, Tween.EASE_OUT)
	await get_tree().create_timer(0.12).timeout
	if out:
		await _move(_way.hold, 0.28, Tween.EASE_IN_OUT, "both")
	_busy = false


## 뛰어들어 끝낸다. 세상이 느려지고, 무기를 끝까지 밀어 넣는다
func _finish(beast: Node3D) -> void:
	var way := _way
	_busy = true
	finishing = true
	_next = false
	_combo = way.cuts.size() - 1
	if beast.has_method("pinned"):
		beast.pinned(1.6)
	owner.slow(0.45, 0.30)
	owner.look_to(beast.chest(), 0.16)
	await _move(way.gathered, 0.15, Tween.EASE_OUT)
	if is_instance_valid(beast) and beast.is_inside_tree() and out and way == _way:
		var gap: Vector3 = (beast.chest() - owner.global_position) * Vector3(1, 0, 1)
		owner.lunge(clampf((gap.length() - beast.girth() - 0.75) * 6.5, 0.8, 7.5))
		owner.look_to(beast.chest(), 0.10)
		_play("slay", 1.0)
		await _move(way.finish[1], 0.15, Tween.EASE_IN)
		if is_instance_valid(beast) and beast.is_inside_tree():
			_drive_home(beast)
		await _move(way.finish[2], 0.10, Tween.EASE_OUT)
		await get_tree().create_timer(0.16).timeout
	_since = 0.0
	if out:
		await _move(_way.hold, 0.32, Tween.EASE_IN_OUT, "both")
	finishing = false
	_prone = null
	_busy = false
	if _next and out:
		_next = false
		strike()


func _drive_home(beast: Node3D) -> void:
	var from: Vector3 = get_parent().global_position
	finished += 1
	if beast.has_method("aimed"):
		beast.aimed(from, -get_parent().global_basis.z, _push_way(3.0))
	beast.slain_by(from)
	Skill.practise(_way.art, 2.0, beast)
	Gear.rub("sword", 0.01)
	_on_felled()
	breath = minf(breath + 0.35, 1.0)
	_streak += 1
	_warm = COOLS
	Arts.fill(0.5)
	_mark(beast.chest() - (beast.chest() - from).normalized() * beast.girth() * 0.5, true, 4.0, _stuff(beast))
	owner.stop_short(0.13)
	owner.slow(0.30, 0.42 if _is_beset() else 0.75)
	owner.punch(1.3)
	owner.quake(0.022)
	owner.jolt(Vector3(-0.05, 0, 0), Vector3.ZERO)
	Input.vibrate_handheld(160)
	cut_through.emit()


## 상대를 벤다. 살을 베었으면 참
func _bite(beast: Node3D, from: Vector3, power: float, heavy: bool) -> bool:
	if Skill.has("finish") and beast.has_method("is_open") and beast.is_open():
		power *= OPEN
	var knife: bool = _way.art == "knife"
	var back := is_behind(beast, from)
	var open: bool = beast.has_method("is_open") and beast.is_open()
	if back:
		power *= (BEHIND if Skill.has("behind") else 1.0) * (BACKSTAB if knife else 1.0)
	if knife and Skill.has("vital") and (back or open):
		power *= 1.4
	power *= hunted(beast, from) * Foe.dealt(beast, Skill.level(_way.art))
	if not _touched.has(beast.get_instance_id()):
		_touched[beast.get_instance_id()] = true
		power *= 1.0 + Skill.gift("first")
	if Skill.gift("vital") > 0.0 and randf() < Skill.gift("vital"):
		power *= 2.0
		_play("slay", -9.0)
	if beast != _pressed:
		_pressed = beast
		_pressed_times = 0
	if Skill.has("press") and _way.art == "great":
		power *= 1.0 + 0.10 * mini(_pressed_times, 4)
	_pressed_times += 1
	if _ablaze > 0.0:
		power += 0.55 * Magic.power("fire")
		if beast.has_method("smoulder"):
			beast.smoulder()
	power *= knack.depth(beast, from)
	power *= Settings.might() * Chill.crack(beast)      # 얼어붙은 것은 깨지며 깊이 베인다
	var soft: bool = beast.cut(from, power, heavy)
	if _frosty > 0.0 and Chill.touch(beast, FROST_BITE * Magic.ease_of("ice")):
		Magic.practise("ice")
	var bitter := Gear.worth("sword", "chill", 0.0)
	if bitter > 0.0:
		Chill.touch(beast, bitter * (1.6 if heavy else 1.0))
	if beast.has_method("is_out") and beast.is_out():
		_on_felled()
	elif soft and knife:
		if Skill.has("bleed"):
			_bleed(beast, from)
		if knack.prick(beast, back or open):
			beast.cut(from, force(Knack.BURST) * Foe.dealt(beast, Skill.level("knife")) * Settings.might(), true)
			_mark(beast.chest(), true, 3.0, _stuff(beast))
	Gear.rub("sword", 0.007 if soft else 0.016)      # 돌을 치면 날이 빨리 상한다
	if soft:
		Skill.practise(_way.art, (1.5 if heavy else 1.0) * (0.6 if knife else 1.0), beast)
		if _ablaze > 0.0:
			Magic.practise("fire")
		if Skill.has("second_wind"):
			breath = minf(breath + 0.12, 1.0)
	return soft


## 상대의 옆이나 뒤에 섰는가
static func is_behind(beast: Node3D, from: Vector3) -> bool:
	if not beast.has_method("_ahead"):
		return false
	var side: Vector3 = (from - beast.global_position) * Vector3(1, 0, 1)
	return beast._ahead().dot(side.normalized()) < 0.35


## 사냥꾼의 길을 걷는 사람이 더 깊이 치는 만큼. 화살도 이것을 쓴다
static func hunted(beast: Node3D, from: Vector3) -> float:
	var much := 1.0
	if Skill.on_path("hunter", 1) and beast.has_method("is_hunting") and not beast.is_hunting():
		much *= SNEAK
	if Skill.on_path("hunter", 2) and (is_behind(beast, from) or beast.has_method("is_open") and beast.is_open()):
		much *= WEAK_SPOT
	return much


## 상대를 쓰러뜨렸다
func _on_felled() -> void:
	if Skill.gift("flow") > 0.0:
		_flowing = 4.0
	if Skill.on_path("warrior", 3):
		breath = 1.0
		owner.wounds.health = minf(owner.wounds.health + 0.10, 1.0)


## 벤 자리에서 피가 흐른다
func _bleed(beast: Node3D, from: Vector3) -> void:
	for i in 3:
		await get_tree().create_timer(0.7).timeout
		if not is_instance_valid(beast) or not beast.is_inside_tree() or beast.has_method("is_out") and beast.is_out():
			return
		beast.cut(from, 0.16 * _craft() * Settings.might(), false)
		_drops.global_position = beast.chest()
		_drops.restart()


## 막던 방패를 앞으로 내질러 비틀거리게 한다
func bash() -> void:
	if _pushing or not guarding or breath < 0.12:
		return
	_pushing = true
	breath = maxf(breath - 0.20, 0.0)
	_play("swing_3", -5.0)
	owner.lunge(2.4)
	await get_tree().create_timer(0.11).timeout
	var camera: Node3D = get_parent()
	var from := camera.global_position
	for beast: Node3D in get_tree().get_nodes_in_group("beasts"):
		if not beast.visible or not beast.has_method("shoved"):
			continue
		var gap: Vector3 = beast.chest() - from
		if gap.length() - beast.girth() * 0.6 < 1.9 and gap.normalized().dot(-camera.global_basis.z) > 0.5:
			beast.shoved(from, Skill.ease_of("shield"))
			Skill.practise("shield", 1.0, beast)
			_play("bash", 2.0)
			_sparks.global_position = from.lerp(beast.chest(), 0.55)
			_sparks.restart()
			owner.stop_short(0.07)
			owner.punch(0.7)
			Input.vibrate_handheld(80)
			break
	await get_tree().create_timer(0.24).timeout
	_pushing = false


## 칼끝에 실은 바람이 날아가 멀리 있는 것까지 벤다
func _send_gust(power: float) -> void:
	Magic.practise("wind")
	_fling(power * 0.8 * Magic.power("wind"), GUST_REACH, 1.0)


## 레벨 50: 마법 없이도 힘껏 휘두른 바람이 멀리까지 벤다
func _send_wave(power: float) -> void:
	_fling(power * 0.55 * _craft() * Gear.worth("sword", "power") * Settings.might(), WAVE_REACH, 1.9)
	owner.quake(0.03)
	Input.vibrate_handheld(90)


func _fling(power: float, far: float, wide: float) -> void:
	var camera: Node3D = get_parent()
	var from := camera.global_position
	var way := -camera.global_basis.z
	_sound_wind()
	_slash.global_transform = Transform3D(camera.global_basis * Basis(Vector3.BACK, [0.35, -0.35, 1.45, 1.45, 0.0][_combo]).scaled(Vector3.ONE * wide), from + way * 0.9 - Vector3(0, 0.15, 0))
	_slash.visible = true
	var fly := create_tween().set_parallel()
	fly.tween_property(_slash, "global_position", from + way * far, far / 19.0)
	fly.tween_method(func(t: float) -> void: _slash.set_instance_shader_parameter("front", t), 0.0, 1.0, far / 19.0)
	fly.chain().tween_callback(func() -> void: _slash.visible = false)
	for beast: Node3D in get_tree().get_nodes_in_group("beasts"):
		if not beast.visible or not beast.has_method("cut"):
			continue
		var gap: Vector3 = beast.chest() - from
		if gap.length() < _reach() or gap.length() > far or gap.normalized().dot(way) < 0.86 or _is_walled(from, beast.chest(), beast):
			continue
		get_tree().create_timer(gap.length() / 19.0).timeout.connect(func() -> void:
			if is_instance_valid(beast):
				_mark(beast.chest(), beast.cut(from, power * Foe.dealt(beast, Skill.level(_way.art)), false), power, _stuff(beast))
				if beast.has_method("blow"):
					beast.blow(from, 0.45))


func _sound_wind() -> void:
	_hit_sound.global_position = get_parent().global_position
	_hit_sound.stream = load("res://player/wind_gust.ogg")
	_hit_sound.pitch_scale = 1.35
	_hit_sound.volume_db = -4.0
	_hit_sound.play()


## 날아가는 바람의 모양: 가운데가 두껍고 끝이 가는 초승달
func _build_slash() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 33:
		var t := i / 32.0
		var angle := lerpf(-1.15, 1.15, t)
		var thick := 0.20 * sin(t * PI)
		for side in 2:
			tool.set_uv(Vector2(t, side))
			tool.add_vertex(Vector3(sin(angle), 0, -cos(angle) + 0.6) * (1.0 - thick * side) * Vector3(1.0, 1, 0.7))
	_slash.mesh = tool.commit()
	var material := ShaderMaterial.new()
	material.shader = load("res://player/slash.gdshader")
	_slash.material_override = material
	_slash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_slash.top_level = true
	_slash.visible = false
	add_child(_slash)


func _is_walled(from: Vector3, to: Vector3, beast: Node3D) -> bool:
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [owner.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return not hit.is_empty() and not beast.is_ancestor_of(hit.collider) and hit.position.distance_to(to) > beast.girth()


func _cut_person(from: Vector3, way: Vector3) -> bool:
	for person: PersonTalk in get_tree().get_nodes_in_group("talkers"):
		if not person.owner.visible or person.harm.state == "down" or Company.is_shielded(person) or Duel.is_with(person.harm._who):
			continue
		var gap: Vector3 = person.eyes() - Vector3(0, 0.35, 0) - from
		if gap.length() < _reach() - 0.3 and gap.normalized().dot(way) > 0.80:
			Memory.keep_before()
			person.harm.hit(PERSON, "player", from)
			_mark(from + gap * 0.85, true)
			return true
	var at := CityLaw.strike(from, way, _reach(), PERSON)      # 큰 도시의 사람
	if at.is_finite():
		_mark(at, true)
	return at.is_finite()


## 벽이나 나무, 바위에 부딪힌다
func _knock(from: Vector3, way: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(from, from + way * 1.35)
	query.exclude = [owner.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit:
		_mark(hit.position + hit.normal * 0.03, false)
		get_tree().call_group("listeners", "hear", hit.position, 7.0)
	return not hit.is_empty()


func _mark(at: Vector3, soft: bool, power := 1.0, stuff := "flesh") -> void:
	var hard := stuff != "flesh" or not soft
	_hit_sound.global_position = at
	_hit_sound.stream = load("res://guild/sounds/%s.ogg" % ("%s_%s" % [stuff if stuff != "flesh" else "stone", _way.dull] if hard else "flesh_%s_%d" % [_way.sound, randi_range(1, 2 if _way.sound in ["spear", "great"] else 3)]))
	_hit_sound.pitch_scale = randf_range(0.93, 1.07)
	_hit_sound.volume_db = 2.0 if soft else -2.0
	_hit_sound.play()
	if soft and (power > 1.5 or hard):       # 깊이 든 것은 몸이 울린다
		_weight_sound.global_position = at
		_weight_sound.stream = load("res://guild/sounds/body_%d.ogg" % randi_range(1, 2))
		_weight_sound.pitch_scale = clampf(1.25 - 0.09 * power, 0.75, 1.15)
		_weight_sound.volume_db = clampf(-6.0 + 2.0 * power, -6.0, 3.0)
		_weight_sound.play()
	var bits := _sparks if hard else _drops
	bits.global_position = at
	bits.restart()


## 맞기 바로 앞에 부른다. 막아 낸 만큼을 뺀 아픔을 돌려준다
func take(amount: float, from: Vector3, foe: Node = null) -> float:
	if not guarding:
		return amount
	var way: Vector3 = owner.global_basis.inverse() * (from - owner.global_position)
	if Vector2(way.x, -way.z).normalized().y < 0.25 and not Skill.can("shield", 5):      # 옆이나 뒤에서 오는 것은 못 막는다
		return amount
	_kick = 1.0
	Input.vibrate_handheld(70)
	if Menace.is_deadly(foe):        # 막을 수 없는 공격이다. 막은 팔이 튕겨 나간다
		Menace.teach(get_tree())
		_play("block_1", 4.0)
		breath = 0.0
		owner.jolt(Vector3(0.10, 0, 0.05), owner.global_position - from)
		owner.quake(0.04)
		return amount * 0.85
	if _raised < PERFECT * (1.6 if Skill.has("keen") else 1.0) * (1.25 if _way.art == "knife" else 1.0):
		_play("parry", 1.0)
		owner.stop_short(0.09)
		owner.slow(0.38, 0.30)
		owner.punch(0.8)
		Arts.fill(0.5)
		knack.bore(1.0)
		if foe != null:
			Skill.practise("shield", 2.0, foe)
		if Skill.has("riposte"):
			_answer = 1.5
		if Skill.can("shield", 3):
			_ring_out(foe)
		if Skill.can("shield", 4):
			breath = 1.0
			owner.wounds.heal(0.05)
		_sparks.global_position = get_parent().to_global(Vector3(-0.05, -0.05, -0.8))
		_sparks.restart()
		breath = minf(breath + 0.25, 1.0)
		if foe != null and foe.has_method("parried"):
			foe.parried()
		get_tree().call_group("light_spell", "flash", foe)
		return 0.0
	_play("block_%d" % randi_range(1, 3))
	knack.bore(0.5)
	var shielded: bool = _way.hand == "shield"
	Gear.rub("shield" if shielded else "sword", 0.03 * minf(amount, 1.0))
	if Skill.has("brace") and _way.art == "spear" and foe != null and foe.has_method("cut") and foe.global_position.distance_to(owner.global_position) < 3.4:
		foe.cut(owner.global_position, 0.9 * _craft() * Gear.worth("sword", "power"), true)
		_mark(foe.chest(), true)
	if shielded and Gear.worth("shield", "spikes", 0.0) and foe != null and foe.has_method("cut") and foe.global_position.distance_to(owner.global_position) < 2.6:
		foe.cut(owner.global_position, SPIKES, false)
	var numb := Gear.worth("shield", "chill", 0.0) if shielded else 0.0
	if numb > 0.0 and foe != null and foe.has_method("cut") and foe.global_position.distance_to(owner.global_position) < 3.0:
		Chill.touch(foe, numb)
	if foe != null:
		Skill.practise("shield", 0.6, foe)
	var weight: float = amount * 1.5 / (Gear.worth("shield", "stop") if shielded else _way.stop) / Skill.power("shield") * (0.5 if Skill.has("steady") else 1.0) * (1.0 - Skill.gift("guard")) * (1.0 - Gear.worth("relic", "brace", 0.0))
	var left: float = maxf(weight - breath, 0.0)      # 숨이 모자라면 방패가 밀려 그만큼 맞는다
	breath = maxf(breath - weight, 0.0)
	owner.jolt(Vector3(0.05, 0, 0), owner.global_position - from)
	if left > 0.0:
		_play("block_1", 3.0)
	return amount * clampf(left / weight, 0.0, 0.85) + amount * (0.12 if amount > 0.3 else 0.0)


## 쳐 낸 울림이 둘레의 상대를 비틀거리게 한다
func _ring_out(foe: Node) -> void:
	owner.quake(0.03)
	for beast: Node3D in get_tree().get_nodes_in_group("beasts"):
		if beast != foe and beast.visible and beast.has_method("shoved") and beast.chest().distance_to(owner.global_position) - beast.girth() * 0.6 < RING:
			beast.shoved(owner.global_position, 0.9)


func is_fighting() -> bool:
	return out


func is_striking() -> bool:
	return out and _busy and _charge < 0.0


func is_swinging_great() -> bool:
	return out and _busy and _way.art == "great"


## 막는 동안에는 천천히 걷는다
func pace() -> float:
	var quick: float = Gear.worth("armor", "pace") * Gear.worth("relic", "pace") * (1.12 if out and Skill.has("light") else 1.0) * (_way.pace if out else 1.0) * (1.10 if out and Skill.on_path("hunter", 3) else 1.0)
	if guarding:
		return Gear.worth("armor", "pace") * (0.62 if not Skill.has("steady") else 0.92)
	return quick * (0.6 if _charge >= 0.0 else 1.0)


func _process(delta: float) -> void:
	_time += delta
	_since += delta
	_raised += delta
	_kick = move_toward(_kick, 0.0, delta / 0.28)
	_answer = maxf(_answer - delta, 0.0)
	_warm -= delta
	if _warm < 0.0:
		_streak = 0
	_fury = maxf(_fury - delta, 0.0)
	_flowing = maxf(_flowing - delta, 0.0)
	_sting = maxf(_sting - delta, 0.0)
	_ablaze = maxf(_ablaze - delta * float(out), 0.0)
	_frosty = maxf(_frosty - delta * float(out), 0.0)
	if _charge < 0.0 and owner.perch == null:      # 매달린 동안에는 올라탄 짐승이 숨을 다룬다. 힘을 모으는 동안에는 숨을 고르지 못한다
		breath = minf(breath + delta * REST * Gear.worth("relic", "wind") * Skill.body() * (1.0 + Skill.gift("breath")) * (0.45 if guarding else 1.0), 1.0)
	_glow.fire = move_toward(_glow.fire, float(_ablaze > 0.0) * smoothstep(0.0, 1.5, _ablaze), delta * 3.0)
	_glow.ice = move_toward(_glow.ice, float(_frosty > 0.0) * smoothstep(0.0, 1.5, _frosty), delta * 3.0)
	_glow.wind = move_toward(_glow.wind, float(_gusts > 0), delta * 3.0)
	_show_breath()
	if knack.is_glinting():
		_show_prone()
		_glow.art = 1.0
	elif _charge >= 1.0:
		_glow.art = 0.0
	_seek -= delta
	if _seek < 0.0 and not finishing:
		_seek = 0.08
		_prone = _find_prone()
		_show_prone()
	if not _sword.visible:
		return
	if out and (owner.is_holding() or owner.is_working()):
		sheathe()
	if not _busy and out:
		var rest: Array = AWAY if _lent else _way.guard if guarding else _way.hold
		if _pushing and _way.hand != "shield":
			rest = [rest[0] + Vector3(0, 0.02, -0.30), rest[1], rest[2]]
		var soon := 1.0 - exp(-(30.0 if _pushing else 12.0 if _lent else 14.0 if guarding else 10.0) * delta)
		_pose = _blend(_pose, rest, soon)
		_left_pose = _blend(_left_pose, Handling.mirrored(_way.guard if guarding else _way.hold), soon)
	var goal: Array = SHIELD_AWAY if not out else SHIELD_PUSH if _pushing else SHIELD_UP if guarding else SHIELD_REST
	var quick := 1.0 - exp(-(30.0 if _pushing else 22.0 if guarding else 9.0) * delta)
	_shield_pose = [_shield_pose[0].lerp(goal[0], quick), _shield_pose[1].lerp(goal[1], quick)]
	var step: float = clampf(Vector2(owner.velocity.x, owner.velocity.z).length() / 3.4, 0.0, 1.0)
	var heave := (1.0 - breath) * 0.010
	var sway := Vector3(sin(_time * 1.1) * 0.003 + sin(_time * 5.2) * 0.006 * step, sin(_time * 1.7) * 0.003 + absf(sin(_time * 5.2)) * 0.008 * step + sin(_time * 4.4) * heave, 0)
	var raw := 1.0 - minf(Skill.level(_way.art) / 20.0, 1.0)      # 서툰 손은 무기 끝이 흔들리고, 익을수록 고요해진다
	sway += Vector3(sin(_time * 3.7) + 0.5 * sin(_time * 8.3), sin(_time * 4.9) + 0.5 * sin(_time * 9.7), 0) * 0.0030 * raw
	if _charge > 0.0:                # 힘을 다 모으면 팔이 떨린다
		sway += Vector3(sin(_time * 61.0), sin(_time * 53.0), 0) * 0.0022 * _charge
	var left: bool = _cut_now().has("left") and _second.visible
	var now := _left_pose if left else _pose
	if left != _drew_left:
		_drew_left = left
		_drawn = now
	if _busy and _charge < 0.0:
		var path: Array[Transform3D] = []
		for i in range(1, BladeGlow.BETWEEN + 1):
			var at := _stand(_blend(_drawn, now, i / float(BladeGlow.BETWEEN)))
			at.origin += sway
			path.append(at)
		if (path[-1] * Vector3(0, 0, -_glow.tip)).distance_to(_stand(_drawn) * Vector3(0, 0, -_glow.tip)) > 2.2 * delta:      # 빠르게 움직일 때만 자국이 남는다
			_glow.sweep(path)
	_drawn = now
	_sword.transform = _stand(_pose)
	_sword.position += sway
	if _way.hand == "two":
		_hold_shaft()
	_second.transform = _stand(_left_pose)
	if _way.hand == "second":
		_bend(0, _sword.transform)
		_bend(1, _second.transform)
	_second.position += sway * Vector3(-1, 1, 1)
	_shield.position = _shield_pose[0] + sway * Vector3(-0.8, 1.0, 1) + Vector3(0.0, -0.02, 0.11) * _kick * _kick
	_shield.rotation_degrees = _shield_pose[1] + Vector3(-9.0 * _kick, 0, 5.0 * _kick)


const ELBOWS := [Vector3(0.44, -0.62, 0.04), Vector3(-0.44, -0.62, 0.04), Vector3(-0.36, -0.62, -0.02)]
const ARM := 0.64      # 어깨에서 손까지, m


## 두 손으로 자루를 쥔다. 왼손은 팔이 닿는 데까지만 가고, 창이 더 나가면 자루가 손안에서 미끄러진다
func _hold_shaft() -> void:
	var shaft := -_sword.basis.z
	var far: float = _way.grip
	if far > 0.0:
		while far > 0.17 and (_sword.position + shaft * far).length() > ARM:
			far -= 0.02
	_helper.position.z = lerpf(_helper.position.z, -far, 0.5)
	_bend(0, _sword.transform)
	_bend(2, _sword.transform * _helper.transform)


## 손은 자루에 붙인 채 팔뚝을 팔꿈치 쪽으로 돌린다. 그래야 소매 끝이 화면 안에 떠 보이지 않는다
func _bend(which: int, held: Transform3D) -> void:
	var out_: Vector3 = (held.basis.inverse() * (ELBOWS[which] - held.origin)).normalized()
	var lean := clampf(asin(clampf(out_.z, -1.0, 1.0)), -0.55, 0.55)      # 손목이 꺾이는 만큼
	var side := Vector3(out_.x, out_.y, 0).normalized()
	var fore := side * cos(lean) + Vector3.BACK * sin(lean)
	var along := (Vector3.BACK - fore * fore.z).normalized()
	_arms[which].basis = Basis(along.cross(fore) * (1.0 if which == 0 else -1.0), along, fore)
	_arms[which].position = -(_arms[which].basis * GRIP)


## 숨이 찼을 때만 베기 단추 아래에 남은 숨을 보여 준다
func _show_breath() -> void:
	var on := out and breath < 0.995 and _cut_button.visible
	for bar: ColorRect in [_gauge_back, _gauge]:
		bar.visible = on
		bar.offset_left = -UiStyle.MARGIN - 192
	_gauge_back.offset_right = -UiStyle.MARGIN
	_gauge.offset_right = -UiStyle.MARGIN - 192.0 * (1.0 - breath)
	_gauge.color = UiStyle.GOLD if breath > 0.3 else Color(0.86, 0.30, 0.18)


func _stand(pose: Array) -> Transform3D:
	var tip: Vector3 = pose[1].normalized()
	var edge: Vector3 = (pose[2] - tip * tip.dot(pose[2])).normalized()
	return Transform3D(Basis((-edge).cross(-tip), -edge, -tip), pose[0])


func _blend(from: Array, to: Array, part: float) -> Array:
	return [from[0].lerp(to[0], part), _turn(from[1], to[1], part), _turn(from[2], to[2], part)]


## 두 방향이 거의 같으면 slerp가 돌릴 축을 못 찾아 잘못을 알린다. 그때는 곧게 잇는다
func _turn(from: Vector3, to: Vector3, part: float) -> Vector3:
	var a := from.normalized()
	var b := to.normalized()
	return a.lerp(b, part).normalized() if a.dot(b) > 0.9999 else a.slerp(b, part)


## hand는 움직일 손: right, left, both. 왼손은 오른손을 거울에 비춘 듯 움직인다
func _move(to: Array, time: float, ease := Tween.EASE_IN_OUT, hand := "both") -> void:
	var from := _pose
	var from_left := _left_pose
	var to_left := Handling.mirrored(to)
	var tween := create_tween()
	tween.tween_method(func(t: float) -> void:
		if hand != "left":
			_pose = _blend(from, to, t)
		if hand != "right":
			_left_pose = _blend(from_left, to_left, t), 0.0, 1.0, time).set_trans(Tween.TRANS_QUAD).set_ease(ease)
	await tween.finished


func _build_sparks() -> void:
	for bits: CPUParticles3D in [_sparks, _drops]:
		bits.top_level = true
		bits.emitting = false
		bits.one_shot = true
		bits.explosiveness = 0.95
		bits.direction = Vector3.UP
		bits.spread = 85.0
		add_child(bits)
	_sparks.amount = 18
	_sparks.lifetime = 0.42
	_sparks.initial_velocity_min = 1.0
	_sparks.initial_velocity_max = 3.6
	_sparks.gravity = Vector3(0, -8.0, 0)
	_sparks.scale_amount_min = 0.4
	_sparks.color = Color(1.0, 0.62, 0.24)
	_sparks.color_ramp = Speck.fade([[0.0, 1.0], [0.6, 0.8], [1.0, 0.0]])
	_sparks.mesh = Speck.mesh(0.022)
	_sparks.mesh.material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_drops.amount = 10
	_drops.lifetime = 0.5
	_drops.initial_velocity_min = 0.5
	_drops.initial_velocity_max = 1.8
	_drops.gravity = Vector3(0, -7.0, 0)
	_drops.scale_amount_min = 0.4
	_drops.scale_amount_max = 1.2
	_drops.color = Color(0.10, 0.03, 0.02)
	_drops.color_ramp = Speck.fade([[0.0, 0.85], [0.5, 0.6], [1.0, 0.0]])
	_drops.mesh = Speck.mesh(0.03)


func _play(sound: String, louder := 0.0) -> void:
	_sound.stream = load("res://guild/sounds/%s.ogg" % sound)
	_sound.volume_db = louder
	_sound.pitch_scale = randf_range(0.95, 1.05)
	_sound.play()
