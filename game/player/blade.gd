class_name Blade
extends Node3D
## 칼과 방패. 뽑아 들면 "베기"와 "막기" 단추가 나온다. 카메라에 붙어 있다.
## 잇달아 베면 오른쪽에서, 왼쪽에서, 위에서 내려친다. 누르고 있다가 놓으면 힘껏 벤다. 맞기 바로 전에 막으면 상대가 비틀거린다.
## 베이는 것은 "beasts" 그룹의 cut(from, power, heavy)로 응한다. 쳐 낸 상대는 parried()로 비틀거린다.
## 칼을 든 채 불, 바람, 얼음을 길게 누르면 칼에 실린다. 솜씨와 기술은 Skill이 기억한다.

signal cut_through
signal imbued(kind: String)      ## 칼에 불, 바람, 얼음을 실었다

const ARM_LAYER := 4
const REACH := 2.15              ## 칼끝이 닿는 거리
const WIDE := 0.62               ## 바라보는 쪽에서 이만큼 안에 있어야 벤다
const POWER := [1.0, 1.0, 1.7]
const PERFECT := 0.24            ## 막기를 시작하고 이 안에 맞으면 쳐 낸다
const TIRE := 0.13               ## 한 번 벨 때 차는 숨
const REST := 0.42               ## 1초에 고르는 숨
const SPIKES := 0.35             ## 뿔 달린 방패로 막았을 때 찔리는 만큼
const PERSON := 0.6              ## 사람이 한 번 베였을 때 다치는 만큼
const GRIP := Vector3(0.0, -0.034, -0.008)
## 자세: [손의 자리, 칼끝이 가리키는 쪽, 날이 향하는 쪽]
const HOLD := [Vector3(0.25, -0.25, -0.52), Vector3(-0.30, 0.62, -0.72), Vector3(-0.35, -0.75, -0.55)]
const AWAY := [Vector3(0.30, -0.70, -0.30), Vector3(-0.10, 0.10, -1.0), Vector3(0, -1, 0)]
const GUARD := [Vector3(0.31, -0.27, -0.44), Vector3(0.10, 0.80, -0.58), Vector3(-0.35, -0.60, -0.70)]
## 힘을 모으는 자세와, 방패로 밀치는 자세
const GATHERED := [Vector3(0.26, 0.10, -0.30), Vector3(0.30, 0.62, 0.72), Vector3(0, 0.60, -0.80)]
const SHIELD_PUSH := [Vector3(-0.04, -0.12, -0.80), Vector3(-6, 4, -4)]
## 크게 돌려 베기: 오른쪽 뒤에서 왼쪽 뒤까지 옆으로 휩쓴다
const ROUND := [[Vector3(0.42, -0.10, -0.36), Vector3(0.86, 0.18, 0.48), Vector3(-0.50, 0.10, -0.86)], [Vector3(0.05, -0.16, -0.70), Vector3(-0.05, 0.02, -1.0), Vector3(-1.0, -0.10, 0)], [Vector3(-0.34, -0.20, -0.40), Vector3(-0.92, -0.05, 0.38), Vector3(-0.35, -0.30, 0.86)]]
const CHARGE := 0.75             ## 힘을 다 모으는 데 걸리는 시간
const HEAVY := [1.7, 3.1]        ## 힘껏 베기의 세기: 바로 놓았을 때와 다 모았을 때
const HELD := 0.12               ## 치켜들고도 이만큼 더 누르고 있으면 힘을 모은다
const ABLAZE := 11.0             ## 칼에 붙은 불이 가는 시간
const FROSTY := 12.0             ## 칼에 앉은 서리가 가는 시간
const FROST_BITE := 0.36         ## 서리 앉은 칼로 한 번 벨 때 스미는 냉기
const GUSTS := 3                 ## 바람을 한 번 실으면 이만큼 벤다
const GUST_REACH := 6.5
const OPEN := 1.7                ## 빈틈 가르기, 뒤로 돌아들기로 더 깊이 베는 만큼
const BEHIND := 1.5
const FURY := 1.7
## 베기: [치켜든 자세, 스치는 자세, 휘두른 끝], 걸리는 시간
const CUTS := [
	[[Vector3(0.38, -0.05, -0.42), Vector3(0.42, 0.88, 0.12), Vector3(-0.75, 0.05, -0.65)], [Vector3(0.06, -0.12, -0.66), Vector3(-0.10, 0.12, -1.0), Vector3(-1.0, -0.35, 0)], [Vector3(-0.20, -0.27, -0.50), Vector3(-0.88, -0.32, -0.34), Vector3(-0.35, -0.80, 0.30)]],
	[[Vector3(-0.16, -0.10, -0.46), Vector3(-0.82, 0.50, 0.05), Vector3(-0.45, -0.80, 0.10)], [Vector3(0.10, -0.14, -0.66), Vector3(0.02, 0.05, -1.0), Vector3(-0.90, -0.45, 0)], [Vector3(0.40, -0.22, -0.48), Vector3(0.90, 0.08, -0.40), Vector3(-0.40, -0.60, -0.70)]],
	[[Vector3(0.18, 0.07, -0.38), Vector3(0.10, 0.80, 0.58), Vector3(0, 0.55, -0.85)], [Vector3(0.08, -0.13, -0.68), Vector3(-0.03, 0.10, -1.0), Vector3(0, -1, -0.1)], [Vector3(0.05, -0.38, -0.60), Vector3(-0.08, -0.72, -0.68), Vector3(0, -0.7, 0.7)]],
]
const RISE := [0.17, 0.15, 0.27]
const FALL := 0.085
const SHIELD_REST := [Vector3(-0.35, -0.38, -0.56), Vector3(-14, 34, 10)]
const SHIELD_UP := [Vector3(-0.15, -0.17, -0.55), Vector3(4, 8, 3)]
const SHIELD_AWAY := [Vector3(-0.45, -0.85, -0.40), Vector3(-30, 50, 20)]

var out := false                 ## 뽑아 들었다
var guarding := false
var struck_hard := false         ## 힘껏 베어 본 적이 있다
var breath := 1.0                ## 남은 숨 0~1

var _sword := Node3D.new()
var _shield := Node3D.new()
var _pose: Array = AWAY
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
var _sparks := CPUParticles3D.new()
var _drops := CPUParticles3D.new()
var _glow := BladeGlow.new()
var _pressing := false           # 베기 단추를 누르고 있다
var _charge := -1.0              # 모은 힘 0~1. 모으지 않을 때는 -1
var _ablaze := 0.0               # 칼에 붙은 불이 남은 시간
var _frosty := 0.0               # 칼에 앉은 서리가 남은 시간
var _gusts := 0                  # 칼에 실린 바람이 남은 횟수
var _answer := 0.0               # 되치기를 할 수 있는 시간
var _fury := 0.0                 # 스치며 비킨 뒤 한 칼이 세지는 시간
var _pushing := false            # 방패로 밀치는 중
var _slash := MeshInstance3D.new()     # 칼끝에서 날아가는 바람
var _gauge := ColorRect.new()    # 남은 숨
var _gauge_back := ColorRect.new()


func _ready() -> void:
	add_to_group("blade")
	add_to_group("beside_choices")
	var arm := _arm()
	arm.basis = Basis(Vector3.UP, deg_to_rad(-12)) * Basis(Vector3.BACK, deg_to_rad(62)) * Basis(Vector3.RIGHT, PI / 2.0)
	arm.position = -(arm.basis * GRIP)
	_sword.add_child(arm)
	var left := _arm()
	var down := Vector3(-0.42, -0.70, 0.58).normalized()
	var along := (Vector3(0.0, -1.0, -0.2) - down * down.dot(Vector3(0.0, -1.0, -0.2))).normalized()
	left.basis = Basis(-along.cross(down), along, down) * Basis.from_scale(Vector3(1, 1, 1))
	left.position = Vector3(0, 0, 0.036) - left.basis * GRIP
	_shield.add_child(left)
	for tool: Node3D in [_sword, _shield]:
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
	add_child(_sound)
	_hit_sound.top_level = true
	_hit_sound.unit_size = 6.0
	_hit_sound.max_distance = 50.0
	add_child(_hit_sound)
	_build_sparks()
	_build_buttons()
	make_room(false)


## 갖춘 칼과 방패를 손에 쥔다
func _take_up() -> void:
	for tool: Array in [[_sword, "sword", 1.0], [_shield, "shield", 0.82]]:
		var what: String = Gear.worn[tool[1]]
		if tool[0].get_meta("what", "") == what:
			continue
		tool[0].set_meta("what", what)
		if tool[0].has_node("Held"):
			var old: Node = tool[0].get_node("Held")
			tool[0].remove_child(old)
			old.queue_free()
		var thing := _turned(Arms.make(what))
		thing.name = "Held"
		thing.scale = Vector3.ONE * tool[2]
		if tool[1] == "sword":
			_glow.tip = Gear.KINDS[what].get("long", 0.80)
		for mesh: GeometryInstance3D in thing.find_children("*", "MeshInstance3D", true, false):
			mesh.layers = ARM_LAYER
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tool[0].add_child(thing)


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
	_draw_button = UiStyle.button("칼")
	UiStyle.place_corner(_draw_button, 284, 212, 72, 16)
	_draw_button.pressed.connect(_switch)
	_cut_button = UiStyle.button("베기")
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
	_gauge_back.color = Color(0, 0, 0, 0.45)
	_gauge.color = UiStyle.GOLD
	add_child(layer)


## 대화 선택지가 떠 있는 동안에는 단추를 감춘다
func make_room(choosing: bool) -> void:
	var has: bool = Requests.armed and not choosing
	_draw_button.visible = has
	_cut_button.visible = has and out
	_guard_button.visible = has and out and not owner.riding.is_on()      # 말 위에서는 왼손이 고삐를 쥔다
	if choosing and out:
		sheathe()


func draw() -> void:
	if out or _busy or not Requests.armed or owner.is_holding() or owner.is_working():
		return
	owner.bow.put_away()
	out = true
	_busy = true
	breath = 1.0
	_draw_button.text = "넣기"
	_sword.visible = true
	_shield.visible = not owner.riding.is_on()
	_pose = AWAY
	_shield_pose = SHIELD_AWAY
	_play("draw")
	get_tree().call_group("talkers", "see_blade")
	get_tree().call_group("city", "see_blade")
	await _move(HOLD, 0.42)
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
	_draw_button.text = "칼"
	_cut_button.visible = false
	_guard_button.visible = false
	_play("sheathe")
	await _move(AWAY, 0.40)
	if not out:
		_sword.visible = false
		_shield.visible = false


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
	if kind == "fire":
		_ablaze = ABLAZE * Magic.power("fire")
		_gusts = 0
		_frosty = 0.0
	elif kind == "ice":
		_frosty = FROSTY * Magic.power("ice")
		_gusts = 0
		_ablaze = 0.0
	else:
		_gusts = GUSTS + Magic.level("wind")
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


## 벤다. 베는 동안 누르면 이어서 벤다. 치켜든 채로 누르고 있으면 힘을 모은다
func strike() -> void:
	if not out or guarding or _lent:
		return
	if _busy:
		_next = true
		return
	_busy = true
	_combo = 0 if _since > 0.75 else (_combo + 1) % CUTS.size()
	var weary := lerpf(1.55, 1.0, smoothstep(0.0, 0.45, breath)) / lerpf(1.0, Skill.power("blade"), 0.5) / Gear.worth("sword", "quick")      # 숨이 차면 느려진다
	var answering := _answer > 0.0
	if answering:                # 쳐 내자마자 되친다
		weary *= 0.55
		_answer = 0.0
	var wide := _combo == 2 and Skill.has("round")
	var path: Array = ROUND if wide else CUTS[_combo]
	var power: float = POWER[_combo] * (2.0 if answering else 1.0)
	var heavy := _combo == 2
	owner.aim_help(_mark_out())
	await _move(path[0], RISE[_combo] * weary, Tween.EASE_OUT)
	if _pressing and out and await _gather():
		path = [GATHERED, CUTS[2][1], CUTS[2][2]]
		power = lerpf(HEAVY[0], HEAVY[1], _charge)
		heavy = true
		wide = false
		_combo = 2
		_leap(_charge)
		struck_hard = true
		_charge = -1.0
	_charge = -1.0
	if not out:
		_busy = false
		return
	breath = maxf(breath - TIRE * power * Gear.worth("sword", "tire"), 0.0)
	_play("swing_heavy" if power > 2.0 else "swing_%d" % (_combo + 1), -3.0)
	owner.jolt(Vector3(0, 0.024 if wide else [0.018, -0.018, 0.0][_combo], 0) + Vector3(-0.02 * float(heavy and not wide), 0, 0), Vector3.ZERO)
	await _move(path[1], FALL * weary, Tween.EASE_IN)
	if _gusts > 0:
		_gusts -= 1
		_send_gust(power)
	if _land(power, heavy, wide):      # 닿으면 칼이 잠깐 멈춘다
		await get_tree().create_timer(0.03).timeout
	await _move(path[2], FALL * (1.7 if wide else 1.25), Tween.EASE_OUT)
	_fury = 0.0
	_since = 0.0
	if _next and out:
		_next = false
		_busy = false
		strike()
		return
	if out:
		await _move(HOLD, 0.30 if power < 2.5 else 0.42)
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
		_charge = clampf((held - HELD) / (CHARGE / Skill.power("blade")), 0.0, 1.0)
		_pose = _blend(from, GATHERED, smoothstep(0.0, 0.45, _charge))
		if _charge >= 1.0 and before < 1.0:
			Input.vibrate_handheld(35)
			_play("ready", -7.0)
	return _charge >= 0.0 and out


## 힘껏 벨 때는 한 걸음 내디딘다. 파고들어 베기를 익혔으면 멀리 뛰어든다
func _leap(charge: float) -> void:
	owner.lunge(lerpf(1.6, 2.6, charge) if not Skill.has("lunge") else lerpf(4.4, 6.6, charge))


## 든 칼의 끝이 닿는 거리
func _reach() -> float:
	return REACH + Gear.worth("sword", "reach", 0.0)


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


## 칼이 지나간 자리에 있는 것을 벤다. wide면 앞쪽의 모두를, heavy면 앞에 겹쳐 선 것까지 벤다
func _land(power: float, heavy: bool, wide: bool) -> bool:
	var camera: Node3D = get_parent()
	var from := camera.global_position
	var way := -camera.global_basis.z
	var hit := false
	var felt := 0.0                  # 손에 전해지는 만큼
	get_tree().call_group("animals", "dread", from + way * 0.9)
	power *= Requests.edge() * Gear.worth("sword", "power") * Skill.power("blade") * (FURY if _fury > 0.0 else 1.0)
	for beast: Node3D in get_tree().get_nodes_in_group("beasts"):
		if not beast.visible or not beast.has_method("cut"):
			continue
		var chest: Vector3 = beast.chest()
		var gap := chest - from
		var ahead := gap.normalized().dot(way)
		if gap.length() - beast.girth() * 0.6 > _reach() + 0.25 * float(wide) or ahead < (-0.15 if wide else WIDE) or _is_walled(from, chest, beast):
			continue
		var at: Vector3 = chest - gap.normalized() * beast.girth() * 0.55
		at.y = lerpf(at.y, from.y - 0.15, 0.35)
		hit = true
		var soft := _bite(beast, from, power, heavy)
		_mark(at, soft and not beast.has_method("is_hollow"), power)
		felt = maxf(felt, (0.5 if soft else 0.8) * (1.7 if power > 2.4 else 1.0))
		if not heavy and not wide:
			break
	if not hit:
		hit = _cut_person(from, way)
		felt = 0.4
	if not hit:
		hit = _knock(from, way)
		felt = 0.3
	if hit:
		Input.vibrate_handheld(45 if felt < 0.7 else 90)
		owner.stop_short(0.035 + 0.055 * felt)
		owner.jolt(Vector3(-0.030, [0.022, -0.022, 0.0][_combo], [0.012, -0.012, 0.0][_combo]) * felt, Vector3.ZERO)
		owner.punch(felt)
		cut_through.emit()
	return hit


## 상대를 벤다. 살을 베었으면 참
func _bite(beast: Node3D, from: Vector3, power: float, heavy: bool) -> bool:
	if Skill.has("finish") and beast.has_method("is_open") and beast.is_open():
		power *= OPEN
	if Skill.has("behind") and beast.has_method("_ahead"):
		var side: Vector3 = (from - beast.global_position) * Vector3(1, 0, 1)
		if beast._ahead().dot(side.normalized()) < 0.35:
			power *= BEHIND
	if _ablaze > 0.0:
		power += 0.55 * Magic.power("fire")
		if beast.has_method("smoulder"):
			beast.smoulder()
	power *= Settings.might() * Chill.crack(beast)      # 얼어붙은 것은 깨지며 깊이 베인다
	var soft: bool = beast.cut(from, power, heavy)
	if _frosty > 0.0 and Chill.touch(beast, FROST_BITE * Magic.power("ice")):
		Magic.practise("ice")
	var bitter := Gear.worth("sword", "chill", 0.0)
	if bitter > 0.0:
		Chill.touch(beast, bitter * (1.6 if heavy else 1.0))
	Gear.rub("sword", 0.007 if soft else 0.016)      # 돌을 치면 날이 빨리 상한다
	if soft:
		Skill.practise("blade", 1.5 if heavy else 1.0, beast)
		if _ablaze > 0.0:
			Magic.practise("fire")
		if Skill.has("second_wind"):
			breath = minf(breath + 0.12, 1.0)
	return soft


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
			beast.shoved(from, Skill.power("shield"))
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


## 칼끝에서 바람이 날아가 멀리 있는 것까지 벤다
func _send_gust(power: float) -> void:
	var camera: Node3D = get_parent()
	var from := camera.global_position
	var way := -camera.global_basis.z
	Magic.practise("wind")
	_sound_wind()
	_slash.global_transform = Transform3D(camera.global_basis * Basis(Vector3.BACK, [0.35, -0.35, 1.45][_combo]), from + way * 0.9 - Vector3(0, 0.15, 0))
	_slash.visible = true
	var fly := create_tween().set_parallel()
	fly.tween_property(_slash, "global_position", from + way * GUST_REACH, 0.34)
	fly.tween_method(func(t: float) -> void: _slash.set_instance_shader_parameter("front", t), 0.0, 1.0, 0.34)
	fly.chain().tween_callback(func() -> void: _slash.visible = false)
	for beast: Node3D in get_tree().get_nodes_in_group("beasts"):
		if not beast.visible or not beast.has_method("cut"):
			continue
		var gap: Vector3 = beast.chest() - from
		if gap.length() < _reach() or gap.length() > GUST_REACH or gap.normalized().dot(way) < 0.86 or _is_walled(from, beast.chest(), beast):
			continue
		get_tree().create_timer(gap.length() / 19.0).timeout.connect(func() -> void:
			if is_instance_valid(beast):
				_mark(beast.chest(), beast.cut(from, power * 0.8 * Magic.power("wind"), false) and not beast.has_method("is_hollow"))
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
		if not person.owner.visible or person.harm.state == "down" or Company.is_shielded(person):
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


func _mark(at: Vector3, soft: bool, power := 1.0) -> void:
	_hit_sound.global_position = at
	_hit_sound.stream = load("res://guild/sounds/" + ("cut_heavy.ogg" if soft and power > 2.4 else "%s_%d.ogg" % (["cut", randi_range(1, 3)] if soft else ["clang", randi_range(1, 2)])))
	_hit_sound.pitch_scale = randf_range(0.94, 1.06)
	_hit_sound.volume_db = 2.0 if soft else -3.0
	_hit_sound.play()
	var bits := _drops if soft else _sparks
	bits.global_position = at
	bits.restart()


## 맞기 바로 앞에 부른다. 막아 낸 만큼을 뺀 아픔을 돌려준다
func take(amount: float, from: Vector3, foe: Node = null) -> float:
	if not guarding:
		return amount
	var way: Vector3 = owner.global_basis.inverse() * (from - owner.global_position)
	if Vector2(way.x, -way.z).normalized().y < 0.25:      # 옆이나 뒤에서 오는 것은 못 막는다
		return amount
	_kick = 1.0
	Input.vibrate_handheld(70)
	if _raised < PERFECT * (1.6 if Skill.has("keen") else 1.0):
		_play("parry", 1.0)
		owner.stop_short(0.09)
		owner.slow(0.38, 0.30)
		owner.punch(0.8)
		if foe != null:
			Skill.practise("shield", 2.0, foe)
		if Skill.has("riposte"):
			_answer = 1.5
		_sparks.global_position = get_parent().to_global(Vector3(-0.05, -0.05, -0.8))
		_sparks.restart()
		breath = minf(breath + 0.25, 1.0)
		if foe != null and foe.has_method("parried"):
			foe.parried()
		get_tree().call_group("light_spell", "flash", foe)
		return 0.0
	_play("block_%d" % randi_range(1, 3))
	Gear.rub("shield", 0.03 * minf(amount, 1.0))
	if Gear.worth("shield", "spikes", 0.0) and foe != null and foe.has_method("cut") and foe.global_position.distance_to(owner.global_position) < 2.6:
		foe.cut(owner.global_position, SPIKES, false)
	var numb := Gear.worth("shield", "chill", 0.0)
	if numb > 0.0 and foe != null and foe.has_method("cut") and foe.global_position.distance_to(owner.global_position) < 3.0:
		Chill.touch(foe, numb)
	if foe != null:
		Skill.practise("shield", 0.6, foe)
	var weight := amount * 1.5 / Gear.worth("shield", "stop") / Skill.power("shield") * (0.5 if Skill.has("steady") else 1.0)
	var left := maxf(weight - breath, 0.0)      # 숨이 모자라면 방패가 밀려 그만큼 맞는다
	breath = maxf(breath - weight, 0.0)
	owner.jolt(Vector3(0.05, 0, 0), owner.global_position - from)
	if left > 0.0:
		_play("block_1", 3.0)
	return amount * clampf(left / weight, 0.0, 0.85) + amount * (0.12 if amount > 0.3 else 0.0)


func is_fighting() -> bool:
	return out


func is_striking() -> bool:
	return out and _busy and _charge < 0.0


## 막는 동안에는 천천히 걷는다
func pace() -> float:
	var quick: float = Gear.worth("armor", "pace") * (1.12 if out and Skill.has("light") else 1.0)
	if guarding:
		return Gear.worth("armor", "pace") * (0.62 if not Skill.has("steady") else 0.92)
	return quick * (0.6 if _charge >= 0.0 else 1.0)


func _process(delta: float) -> void:
	_time += delta
	_since += delta
	_raised += delta
	_kick = move_toward(_kick, 0.0, delta / 0.28)
	_answer = maxf(_answer - delta, 0.0)
	_fury = maxf(_fury - delta, 0.0)
	_ablaze = maxf(_ablaze - delta * float(out), 0.0)
	_frosty = maxf(_frosty - delta * float(out), 0.0)
	if _charge < 0.0:                # 힘을 모으는 동안에는 숨을 고르지 못한다
		breath = minf(breath + delta * REST * (0.45 if guarding else 1.0), 1.0)
	_glow.fire = move_toward(_glow.fire, float(_ablaze > 0.0) * smoothstep(0.0, 1.5, _ablaze), delta * 3.0)
	_glow.ice = move_toward(_glow.ice, float(_frosty > 0.0) * smoothstep(0.0, 1.5, _frosty), delta * 3.0)
	_glow.wind = move_toward(_glow.wind, float(_gusts > 0), delta * 3.0)
	_show_breath()
	if not _sword.visible:
		return
	if out and (owner.is_holding() or owner.is_working()):
		sheathe()
	if _lent and out and not _busy:
		_pose = _blend(_pose, AWAY, 1.0 - exp(-12.0 * delta))
	elif guarding and not _busy and out:
		_pose = _blend(_pose, GUARD, 1.0 - exp(-14.0 * delta))
	elif out and not _busy:
		_pose = _blend(_pose, HOLD, 1.0 - exp(-10.0 * delta))
	var goal: Array = SHIELD_AWAY if not out else SHIELD_PUSH if _pushing else SHIELD_UP if guarding else SHIELD_REST
	var quick := 1.0 - exp(-(30.0 if _pushing else 22.0 if guarding else 9.0) * delta)
	_shield_pose = [_shield_pose[0].lerp(goal[0], quick), _shield_pose[1].lerp(goal[1], quick)]
	var step: float = clampf(Vector2(owner.velocity.x, owner.velocity.z).length() / 3.4, 0.0, 1.0)
	var heave := (1.0 - breath) * 0.010
	var sway := Vector3(sin(_time * 1.1) * 0.003 + sin(_time * 5.2) * 0.006 * step, sin(_time * 1.7) * 0.003 + absf(sin(_time * 5.2)) * 0.008 * step + sin(_time * 4.4) * heave, 0)
	if _charge > 0.0:                # 힘을 다 모으면 팔이 떨린다
		sway += Vector3(sin(_time * 61.0), sin(_time * 53.0), 0) * 0.0022 * _charge
	if _busy and _charge < 0.0:
		var path: Array[Transform3D] = []
		for i in range(1, BladeGlow.BETWEEN + 1):
			var at := _stand(_blend(_drawn, _pose, i / float(BladeGlow.BETWEEN)))
			at.origin += sway
			path.append(at)
		if (path[-1] * Vector3(0, 0, -0.8)).distance_to(_stand(_drawn) * Vector3(0, 0, -0.8)) > 2.2 * delta:      # 빠르게 움직일 때만 자국이 남는다
			_glow.sweep(path)
	_drawn = _pose
	_sword.transform = _stand(_pose)
	_sword.position += sway
	_shield.position = _shield_pose[0] + sway * Vector3(-0.8, 1.0, 1) + Vector3(0.0, -0.02, 0.11) * _kick * _kick
	_shield.rotation_degrees = _shield_pose[1] + Vector3(-9.0 * _kick, 0, 5.0 * _kick)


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
	return [from[0].lerp(to[0], part), from[1].normalized().slerp(to[1].normalized(), part), from[2].normalized().slerp(to[2].normalized(), part)]


func _move(to: Array, time: float, ease := Tween.EASE_IN_OUT) -> void:
	var from := _pose
	var tween := create_tween()
	tween.tween_method(func(t: float) -> void: _pose = _blend(from, to, t), 0.0, 1.0, time).set_trans(Tween.TRANS_QUAD).set_ease(ease)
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
