class_name Joust
extends Node3D
## 마상 창 시합. 가름대를 사이에 두고 마주 달려 창끝을 상대의 방패나 투구에 맞춘다. 말은 스스로 달리고, 나는 창끝과 버티는 때만 정한다.
## 방패에 맞으면 창이 부러지며 1점, 투구는 2점, 한가운데를 맞히면서 제때 버티면 상대가 말에서 떨어져 바로 이긴다. 세 판을 달린다. 내기는 없다.
## 달리는 동안에는 player.perch가 이것을 가리킨다.

signal finished(how: String)

const MID := Vector2(-3070, 905)
const LANE := 1.05               ## 가름대에서 말까지
const END := 40.0
const PACE := 10.6
const REACH := 2.45              ## 창끝이 닿는 앞쪽 거리
const LONG := 3.16               ## 쥔 손에서 창끝까지
const SHIELD_R := 0.28
const HELM_R := 0.17
const HEART := 0.095             ## 이보다 가까우면 한가운데
const BRACE := 0.50              ## 부딪치기 전 이 안에 눌러야 버틴다(초)
const WIDE := 0.24
const OUT := Vector3(-3070, 0, 925)        ## 끝나고 서는 자리
## 상대: 이름, 옷 빛깔, 맞히는 몫, 투구를 노리는 몫, 내 창끝의 흔들림, 이긴 상금
const FOES := [
	{name = "종자 퀴린", side = "green", hit = 0.45, high = 0.05, sway = 0.75, prize = 6},
	{name = "이웃 땅의 기사", side = "blue", hit = 0.66, high = 0.18, sway = 1.0, prize = 12},
	{name = "로데리크", side = "red", hit = 0.84, high = 0.34, sway = 1.2, prize = 25},
]

static var here: Joust

var beaten := 0                  ## 이긴 상대의 수. 다음 상대가 이 차례다
var last := ""                   ## 마지막 시합의 끝: won, lost, drawn, thrown(내가 떨어짐), felled(상대를 떨어뜨림)
var paid := -1                   ## 상금을 받은 마지막 날
var running := false
var phase := ""                  ## set 서서 기다림, ride 달림, past 지나침
var tier := 0
var round_ := 0
var mine := 0
var theirs := 0
var along := 0.0                 ## 내가 달려온 거리
var foe_along := 0.0
var speed := 0.0
var aim := Vector2.ZERO          ## 방패 한가운데에서 벗어난 각도(왼쪽 +, 위 +)
var braced := INF                ## 버티기를 누르고 지난 시간
var steady := false              ## 시험용: 흔들리지 않는다
var me: JoustHorse
var foe: JoustHorse

var _to := Vector2.ZERO
var _time := 0.0
var _seed := Vector2.ZERO
var _couch := 0.0
var _yaw := 0.0
var _pitch := 0.0
var _jar := Vector2.ZERO         # 부딪친 뒤의 흔들림
var _lance: Node3D
var _arm: Node3D
var _skin: ShaderMaterial
var _bits: Array = []
var _fallen: HollowBody
var _button := UiStyle.button("버티기")
var _board := Label.new()
var _layer := CanvasLayer.new()
var _dark := ColorRect.new()
var _hoof := 0.0
var _player: CharacterBody3D


func _ready() -> void:
	here = self
	name = "Joust"
	process_priority = -20           # 눈보다 먼저 말을 옮긴다
	Memory.keep(self, "joust")
	_layer.layer = 9
	_layer.visible = false
	_button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_button.offset_left = -UiStyle.MARGIN - 190
	_button.offset_right = -UiStyle.MARGIN - 50
	_button.offset_top = -190
	_button.offset_bottom = -90
	_button.pressed.connect(brace)
	_dark.color = Color(0, 0, 0, 0)
	_dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_dark)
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
	return {beaten = beaten, last = last, paid = paid}


func recall(kept: Dictionary) -> void:
	beaten = kept.get("beaten", 0)
	last = kept.get("last", "")
	paid = kept.get("paid", -1)


## 지금 시합을 할 수 있는가
func can_begin() -> bool:
	var player: CharacterBody3D = get_tree().get_first_node_in_group("player")
	return not running and player != null and player.perch == null and not player.riding.is_on() and not player.wounds.fallen and player.held_load() == null


func begin(level: int) -> void:
	if not can_begin():
		return
	if Village.locking:
		return
	running = true
	tier = clampi(level, 0, FOES.size() - 1)
	Village.black_out(_call_out(), take_places)


func _call_out() -> String:
	return ["빌린 말에 올라 창을 받아 들었다. 건너편에서 종자 퀴린이 투구를 고쳐 쓴다.", "빌린 말에 올라 창을 받아 들었다. 건너편에 푸른 옷의 기사가 서 있다.", "빌린 말에 올라 창을 받아 들었다. 건너편의 붉은 기사는 로데리크다."][tier]


## 화면이 어두운 동안 두 말을 세운다
func take_places() -> void:
	running = true
	_player = get_tree().get_first_node_in_group("player")
	_player.blade.sheathe()
	_player.velocity = Vector3.ZERO
	_player.perch = self
	round_ = 0
	mine = 0
	theirs = 0
	last = ""
	_clear()
	me = _horse("gold", false)
	me.saddle_up()
	me.tack.ride(true)
	me.tack.show_hands(true)
	me.tack.one_hand = true
	foe = _horse(FOES[tier].side, true)
	_skin = JoustHorse.cloth("gold")
	_lance = Node3D.new()
	add_child(_lance)
	_arm = Node3D.new()
	var arm: Node3D = load("res://people/models/arm_grip.glb").instantiate()
	PersonLook.dress(arm)
	Gear.keep_dressed(arm, "grip")
	arm.position = -Tack.GRIP
	_arm.add_child(arm)
	add_child(_arm)
	_layer.visible = true
	_line_up()


func _horse(side: String, knight: bool) -> JoustHorse:
	var made := JoustHorse.new()
	made.side = side
	made.knight = knight
	made.set_process(false)
	add_child(made)
	return made


func _line_up() -> void:
	round_ += 1
	phase = "set"
	along = 0.0
	foe_along = 0.0
	speed = 0.0
	_time = 0.0
	_couch = 0.0
	_to = Vector2(randf_range(-0.10, 0.10), randf_range(0.03, 0.12))
	aim = _to
	_seed = Vector2(randf() * TAU, randf() * TAU)
	_jar = Vector2.ZERO
	braced = INF
	foe.broken = false
	foe.rider.visible = true
	_swap("joustlance")
	_board.text = "%d판   나 %d : %d %s" % [round_, mine, theirs, FOES[tier].name]
	_place(0.0)
	_yaw = PI * 1.5
	_pitch = 0.0
	_player._yaw = _yaw
	_player._pitch = _pitch
	if round_ == 1:
		get_tree().call_group("notice", "tell", "화면을 밀어 창끝을 상대의 방패에 맞추고, 부딪치기 바로 전에 '버티기'를 누르자.")


func _swap(what: String) -> void:
	for old in _lance.get_children():
		old.free()
	_lance.add_child(JoustHorse.piece(what, _skin))


func brace() -> void:
	if phase == "ride" and braced == INF:
		braced = 0.0
		_play("res://beasts/sounds/tack_%d.ogg" % randi_range(1, 2), -2.0)
		Input.vibrate_handheld(25)


func _process(delta: float) -> void:
	if not running or me == null:
		return
	if _player.wounds.fallen:
		_leave()
		return
	delta = minf(delta, 0.05)
	_time += delta
	match phase:
		"set":
			if _time > 2.4:
				phase = "ride"
				_time = 0.0
				Memory.risky = true          # 달리는 동안에는 저장하지 않는다
				_play("res://wilds/sounds/horn_1.ogg", -8.0)
				me_say("snort_1")
		"ride":
			speed = move_toward(speed, PACE, delta * 4.2)
			_couch = smoothstep(0.9, 2.1, _time)
			if braced < INF:
				braced += delta
			if left() < 0.62:
				_player.slow(0.42, 0.05)
			if gap() <= REACH:
				_meet()
		"past":
			speed = move_toward(speed, 0.0, delta * (2.6 if along > END else 0.9))
			_couch = move_toward(_couch, 0.0, delta * 0.7)
			if _time > 3.6:
				phase = "wait"
				_after()
	along += speed * delta
	foe_along += speed * delta * (0.98 if foe.rider.visible else 0.9)
	_place(delta)
	_steer(delta)
	_fly(delta)
	_hoof -= speed * delta
	if _hoof <= 0.0 and speed > 1.0:
		_hoof = 2.3
		_play("res://beasts/sounds/hoof_earth_%d.ogg" % randi_range(1, 4), -9.0)


## 내 눈에서 상대까지 앞쪽으로 남은 거리
func gap() -> float:
	return 2.0 * END - along - foe_along


## 부딪치기까지 남은 시간
func left() -> float:
	return (gap() - REACH) / maxf(speed * 2.0, 0.5)


func _spot(way: float, far: float) -> Vector3:
	var x := MID.x + way * (far - END)
	var z := MID.y + way * LANE
	return Vector3(x, Wilds.height(x, z), z)


func _place(delta: float) -> void:
	me.global_position = _spot(1.0, along)
	me.rotation.y = PI / 2.0
	foe.global_position = _spot(-1.0, foe_along)
	foe.rotation.y = -PI / 2.0
	for one: JoustHorse in [me, foe]:
		one.speed = speed
	foe.couch = _couch
	var goal := eye() + Vector3(0, -0.34, 0)
	foe.aim = foe.global_basis.inverse() * (goal - foe.mark(JoustHorse.HAND)) if foe.is_inside_tree() and gap() > 0.5 else foe.aim
	me.move(delta)
	foe.move(delta)
	_player.global_position = me.global_position + Vector3(0, 0.02, 0)
	_player.velocity = Vector3.ZERO


## 상대의 방패를 눈으로 좇고, 손가락이 민 만큼 창끝을 옮긴다
func _steer(delta: float) -> void:
	var moved := Vector2(angle_difference(_yaw, _player._yaw), _player._pitch - _pitch)
	var stick: Vector2 = _player._stick_value + _player._keyboard()
	_to += moved * 0.62 + Vector2(-stick.x, -stick.y) * delta * 0.34
	_to = _to.clamp(Vector2(-WIDE, -WIDE), Vector2(WIDE, WIDE))
	aim = aim.lerp(_to, 1.0 - exp(-9.0 * delta))
	var see := foe.mark(JoustHorse.SHIELD) - eye()
	var ahead := Vector3(1, -0.03, 0)
	if phase in ["past", "wait"]:
		see = ahead
	else:
		see = ahead.slerp(see.normalized(), smoothstep(0.0, 1.0, minf(_couch * 1.4 + 0.25, 1.0))) if see.length() > 0.1 else ahead
	see = see.normalized()
	var turn := 1.0 if phase == "ride" and _couch > 0.98 else 1.0 - exp(-(12.0 if phase == "ride" else 4.0) * delta)      # 겨눈 뒤에는 눈이 방패를 놓치지 않는다
	_yaw = lerp_angle(_yaw, atan2(-see.x, -see.z), turn)
	_pitch = lerpf(_pitch, asin(see.y), turn)
	_player._yaw = _yaw
	_player._pitch = _pitch
	_player._follow = 400.0
	_jar = _jar.lerp(Vector2.ZERO, 1.0 - exp(-3.0 * delta))
	var hand := me.mark(Vector3(JoustHorse.HAND.x - 0.02, JoustHorse.HAND.y + 0.10, 0.30))
	var tip := eye() + _ray() * LONG
	var up_way := Basis(Vector3.UP, me.rotation.y) * Vector3(-0.05, 0.96, 0.26)
	var way := up_way.normalized().slerp((tip - hand).normalized(), smoothstep(0.0, 1.0, _couch)).normalized()
	_lance.global_transform = Transform3D(Basis.looking_at(-way, Vector3.UP if absf(way.y) < 0.95 else Vector3.LEFT), hand)
	var back := (me.mark(Vector3(-0.34, 1.90, -0.30)) - hand).normalized()
	_arm.global_transform = Transform3D(Basis.looking_at(-back, Vector3(0, -0.8, -0.5)) * Basis(Vector3.BACK, 0.0), hand)
	var near := phase == "ride" and left() < BRACE + 0.15 and braced == INF
	_button.modulate = Color(1.35, 1.15, 0.7) if near else Color(1, 1, 1, 1.0 if phase == "ride" and braced == INF else 0.45)


## 창끝이 가리키는 쪽. 말의 걸음과 팔의 무게로 흔들린다
func _ray() -> Vector3:
	var off := aim + _jar
	if not steady:
		var much: float = FOES[tier].sway * smoothstep(0.0, 8.0, speed) * (1.0 - 0.3 * Life.ease_of("ride"))
		off += Vector2(sin(_time * 6.2 + 0.5) * 0.016, sin(_time * 12.6) * 0.022) * much
		off += Vector2(sin(_time * 1.25 + _seed.x), sin(_time * 1.55 + _seed.y)) * 0.060 * much
	return Basis.from_euler(Vector3(_pitch + off.y, _yaw + off.x, 0.0)) * Vector3.FORWARD


## 창끝이 가리킨 선에서 그 점까지의 거리
func _miss(at: Vector3) -> float:
	var to := at - eye()
	return (to - _ray() * to.dot(_ray())).length()


func _meet() -> void:
	phase = "past"
	_time = 0.0
	var one: Dictionary = FOES[tier]
	var high := _miss(foe.mark(JoustHorse.HELM))
	var wide := _miss(foe.mark(JoustHorse.SHIELD))
	var held := braced <= BRACE
	var points := 2 if high < HELM_R else 1 if wide < SHIELD_R else 0
	var felled := held and (high < HEART or wide < HEART)
	var words := ""
	if points > 0:
		mine += points
		words = "창이 투구에 부서졌다! 2점." if points == 2 else "창이 방패에 부러졌다! 1점."
		_shatter(foe.mark(JoustHorse.HELM if points == 2 else JoustHorse.SHIELD))
		Life.practise("ride", 1.0)
	else:
		words = "창끝이 어깨를 스쳤다." if wide < 0.5 else "창끝이 빗나갔다."
	var thrown := false
	if felled:
		_unhorse()
		words = "한가운데다! %s 안장에서 날아갔다!" % ["퀴린이", "푸른 기사가", "로데리크가"][tier]
	elif randf() < one.hit:
		var to_head: bool = randf() < one.high
		theirs += 2 if to_head else 1
		foe.broken = true
		_jar = Vector2(0.10, 0.12) * (0.35 if held else 1.0)
		_player.jolt(Vector3(0.10, -0.06, 0.05) * (0.5 if held else 1.4), Vector3.ZERO)
		_player.quake(0.12 if held else 0.4)
		_play("res://guild/sounds/clang_%d.ogg" % randi_range(1, 2), 0.0)
		thrown = to_head and not held
		words += "\n" + ("상대의 창이 투구를 때렸다. 2점을 내주었다." if to_head else "상대의 창도 내 방패를 때렸다. 1점을 내주었다.")
	_play("res://lord/sounds/cheer_%d.ogg" % (2 if felled else 1), 2.0 if points > 0 else -8.0)
	Input.vibrate_handheld(120 if points > 0 or foe.broken else 30)
	if points > 0:
		_player.quake(0.16)
	_board.text = "%d판   나 %d : %d %s" % [round_, mine, theirs, one.name]
	get_tree().call_group("notice", "tell", words)
	last = "felled" if felled else "thrown" if thrown else ""
	if thrown:
		_time = 2.9


func _shatter(at: Vector3) -> void:
	_swap("brokenlance")
	_play("res://lord/sounds/splinter.ogg", 3.0)
	_play("res://guild/sounds/clang_1.ogg", -6.0)
	var way := _ray()
	for i in 18:
		var what: String = ["lancetip", "lancebit"][i] if i < 2 else "splint"
		var bit := JoustHorse.piece(what, _skin)
		var pivot := Node3D.new()
		add_child(pivot)
		bit.position.z = [-2.85, -2.2][i] if i < 2 else 0.0
		pivot.add_child(bit)
		pivot.global_position = at - way * (0.15 + 0.5 * float(i == 1))
		pivot.global_basis = Basis.looking_at(-way, Vector3.UP) * Basis(Vector3.RIGHT, randf() * 0.6)
		if i >= 2:
			pivot.scale = Vector3.ONE * randf_range(0.7, 1.7)
		_bits.append([pivot, -way * randf_range(0.5, 3.0) + Vector3(speed * 0.5 * randf(), randf_range(1.5, 5.5), randf_range(-2.5, 2.5)), Vector3(randf(), randf(), randf()).normalized(), randf_range(4.0, 16.0)])


func _fly(delta: float) -> void:
	for one: Array in _bits:
		var node: Node3D = one[0]
		if one[3] <= 0.0:
			continue
		one[1].y -= 9.8 * delta
		node.global_position += one[1] * delta
		node.rotate(one[2], one[3] * delta)
		if node.global_position.y < Wilds.height(node.global_position.x, node.global_position.z) + 0.03:
			one[3] = 0.0
	if _fallen != null and _fallen.has_meta("air"):
		var air: Vector3 = _fallen.get_meta("air")
		air.y -= 9.8 * delta
		_fallen.global_position += air * delta
		_fallen.set_meta("air", air)
		var low := Wilds.height(_fallen.global_position.x, _fallen.global_position.z)
		if _fallen.global_position.y < low:
			_fallen.global_position.y = low
			_fallen.remove_meta("air")
			_play("res://home/sounds/thud.ogg", 2.0)


func _unhorse() -> void:
	foe.rider.visible = false
	_fallen = HollowBody.new()
	_fallen.kind = "joustman"
	_fallen.side = "blue"
	add_child(_fallen)
	_fallen.global_position = foe.global_position + Vector3(0.3, 1.15, -0.3)
	_fallen.rotation.y = -PI / 2.0
	_fallen.begin(0.3)
	_fallen.wear_cloth(JoustHorse.cloth(FOES[tier].side))
	_fallen.body.fall()
	_fallen.set_meta("air", Vector3(speed * 0.28, 1.9, -0.9))


func me_say(what: String) -> void:
	_play("res://beasts/sounds/%s.ogg" % what, -3.0)


func _after() -> void:
	var done: bool = last in ["felled", "thrown"] or round_ >= 3 and mine != theirs or round_ >= 5 or absi(mine - theirs) > (3 - round_) * 2
	if not done:
		_blink()
		return
	if last == "":
		last = "won" if mine > theirs else "lost" if theirs > mine else "drawn"
	var won := last in ["won", "felled"]
	var words: String = {"won": "%d대 %d. 이겼다!", "lost": "%d대 %d. 졌다.", "drawn": "%d대 %d. 비겼다."}.get(last, "") 
	words = words % [mine, theirs] if words else "말에서 떨어뜨렸다. 더 볼 것도 없이 이겼다!" if won else "하늘이 보인다. 안장에서 떨어져 졌다."
	Village.black_out(words, func() -> void:
		_leave()
		if won:
			_reward())


## 판 사이에는 잠깐만 어두워진다
func _blink() -> void:
	var fall := create_tween()
	fall.tween_property(_dark, "color:a", 1.0, 0.4)
	await fall.finished
	_line_up()
	_time = -0.3
	create_tween().tween_property(_dark, "color:a", 0.0, 0.5)


func _reward() -> void:
	var first := tier >= beaten
	beaten = maxi(beaten, tier + 1)
	if first or paid != Day.count:
		paid = Day.count
		Purse.gain(FOES[tier].prize if first else 3)
	if first:
		Deeds.add(["joust_first", "joust_second", "joust_won"][tier])


func _leave() -> void:
	running = false
	phase = ""
	_layer.visible = false
	Memory.risky = false
	_player.perch = null
	_player._follow = 5.0
	var health: float = _player.wounds.health
	_player.release(Wilds.on(OUT.x, OUT.z, 0.1), Wilds.on(OUT.x, OUT.z - 8.0, 1.5))
	_player.wounds.health = health
	_clear()
	finished.emit(last)


func _clear() -> void:
	for one: Node in [me, foe, _lance, _arm, _fallen]:
		if is_instance_valid(one):
			one.queue_free()
	for one: Array in _bits:
		one[0].queue_free()
	_bits.clear()
	me = null
	foe = null
	_lance = null
	_arm = null
	_fallen = null


## 말 위의 눈
func eye() -> Vector3:
	return me.global_position + Vector3(0, 0, 0) if me.tack == null else (me.global_position + Vector3(0, 1.49 + Riding.EYE, 0) + me.global_basis * Vector3(0, 0, 0.02)).lerp(me.tack.eye(Riding.EYE), 0.4)


func drive() -> void:
	pass


func _play(path: String, louder: float) -> void:
	var sound := AudioStreamPlayer.new()
	sound.stream = load(path)
	sound.volume_db = louder
	sound.pitch_scale = randf_range(0.95, 1.05)
	sound.finished.connect(sound.queue_free)
	add_child(sound)
	sound.play()
