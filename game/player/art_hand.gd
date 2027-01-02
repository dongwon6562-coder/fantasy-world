class_name ArtHand
extends Node3D
## 기술을 내는 손. 베기 단추 곁의 두 단추에 얹은 기술을 기세(Arts)를 써서 펼친다. Blade의 자식이고, 무기를 움직이는 일은 Blade의 손놀림을 빌린다.
## 기술마다 "_" + 이름표의 함수가 하나씩 있다. 휘두르는 도중에 누르면 그 한 번이 끝나자마자 이어서 나온다.

const WAITS := 0.75              ## 미리 누른 것을 이만큼 기억한다
const GOLD := Color(0.96, 0.78, 0.50)
const HEAR := 14.0

var active := ""                 ## 지금 펼치는 기술

var _slots: Array[Button] = []
var _pips := Control.new()
var _queued := -1
var _queue_left := 0.0
var _tough := 1.0                # 펼치는 동안 다치는 만큼
var _safe := 0.0                 # 맞지 않는 남은 시간
var _stance := 0.0               # 받아치려고 기다리는 남은 시간
var _met: Node3D                 # 받아칠 상대
var _met_from := Vector3.INF
var _borne := 0                  # 버티는 동안 맞은 횟수
var _seen := 0.0                 # 기세 눈금이 보이는 정도
var _flash := 0.0
var _shown := []
var _of := []                    # 단추가 보여 주는 무기와 아는 기술의 수
var _sound := AudioStreamPlayer.new()
@onready var _blade: Blade = get_parent()
@onready var _player: Node3D = _blade.owner


func _ready() -> void:
	add_child(_sound)
	var layer := CanvasLayer.new()
	layer.layer = 9
	for i in 2:
		var made := UiStyle.button("")
		made.add_theme_font_size_override("font_size", 15)
		for state in ["normal", "hover", "pressed"]:
			var look: StyleBoxFlat = UiStyle.panel(0.85 if state == "pressed" else 0.62)
			look.content_margin_left = 4
			look.content_margin_right = 4
			made.add_theme_stylebox_override(state, look)
		made.button_down.connect(press.bind(i))
		layer.add_child(made)
		_slots.append(made)
		made.visible = false
	UiStyle.place_corner(_slots[0], 192, 100, 258, 178)
	UiStyle.place_corner(_slots[1], 276, 200, 170, 82)
	Coach.mark(_slots[0], "art")
	_pips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiStyle.place_corner(_pips, 192, 100, 272, 262)
	_pips.draw.connect(_paint)
	_pips.visible = false
	layer.add_child(_pips)
	add_child(layer)
	Arts.filled.connect(func() -> void:
		_flash = 1.0
		if _slots[0].visible:
			_play("ready", -14.0, 1.0 + 0.12 * int(Arts.spirit)))


func make_room(on: bool) -> void:
	_refresh()
	for i in 2:
		_slots[i].visible = on and i < _shown.size() and not _player.riding.is_on() and _player.perch == null
	_pips.visible = _slots[0].visible
	if _player.bow != null and not _player.bow.out:
		_player.bow.step_aside(_slots[1].visible)


func _refresh() -> void:
	_of = [_blade._way.art, Arts.known(_blade._way.art).size()]
	_shown = Arts.slotted(_blade._way.art)
	for i in _shown.size():
		_slots[i].text = Arts.ALL[_shown[i]][4]


## 지금 누르면 나갈 기술이 있는가
func is_ready() -> bool:
	return _pips.visible and _shown.size() > 0 and Arts.spirit >= Arts.cost(_shown[0])


func is_busy() -> bool:
	return active != ""


func press(slot: int) -> void:
	_refresh()
	if slot >= _shown.size() or not _blade.out:
		return
	if Arts.spirit < Arts.cost(_shown[slot]) - 0.001:
		_flash = 1.0
		_play("block_1", -16.0, 1.5)
		return
	_queued = slot
	_queue_left = WAITS


## 맞을 참에 부른다. 참이면 맞지 않는다
func parries(from: Vector3, foe: Node) -> bool:
	if _stance > 0.0:
		_met = foe as Node3D
		_met_from = from
		_stance = 0.0
		return true
	return _safe > 0.0


## 펼치는 동안 덜 다치는 만큼. 맞을 때마다 부른다
func armor() -> float:
	if active == "bear":
		_borne += 1
		_player.quake(0.02)
	return _tough * _blade.knack.tough()


func _process(delta: float) -> void:
	_safe = maxf(_safe - delta, 0.0)
	_flash = move_toward(_flash, 0.0, delta * 2.2)
	if _queued >= 0:
		_queue_left -= delta
		if _queue_left < 0.0 or not _blade.out:
			_queued = -1
		elif not _blade._busy and not _blade.finishing:
			var id: String = _shown[_queued] if _queued < _shown.size() else ""
			_queued = -1
			if id:
				perform(id)
		else:
			_blade._next = false     # 이어 베기보다 기술이 먼저다
	if _blade.out and _of != [_blade._way.art, Arts.known(_blade._way.art).size()]:      # 무기를 바꿨거나 새 기술을 배웠다
		make_room(_blade._cut_button.visible)
	if _pips.visible:
		for i in _shown.size():
			_slots[i].modulate.a = 1.0 if Arts.spirit >= Arts.cost(_shown[i]) - 0.001 else 0.45
		_pips.queue_redraw()


## 기세 눈금: 칸마다 하나씩, 다 찬 칸은 금빛으로 빛난다
func _paint() -> void:
	paint_pips(_pips, _flash)


static func paint_pips(on: Control, flash: float) -> void:
	var room := Arts.room()
	var wide := (on.size.x - 4.0 * (room - 1)) / room
	for i in room:
		var box := Rect2(i * (wide + 4.0), 0, wide, 6)
		on.draw_rect(box, Color(0, 0, 0, 0.45))
		var much := clampf(Arts.spirit - i, 0.0, 1.0)
		if much > 0.0:
			on.draw_rect(Rect2(box.position, Vector2(wide * much, 6)), GOLD.lerp(Color.WHITE, 0.5 * flash) if much >= 1.0 else Color(GOLD, 0.45))


## 기술 하나를 펼친다
func perform(id: String) -> void:
	if active or not _blade.out or _blade.guarding or _player.riding.is_on() or _player.perch != null or not Arts.spend(id):
		return
	active = id
	_blade._busy = true
	_blade._next = false
	_blade._combo = 0
	_blade.breath = minf(_blade.breath + 0.15, 1.0)
	_blade._glow.art = 1.0
	_play("dash", -7.0, 1.15)
	Input.vibrate_handheld(35)
	await call("_" + id)
	_tough = 1.0
	_stance = 0.0
	_blade.stretch = 0.0
	_blade._glow.art = 0.0
	_blade._since = 0.0
	if _blade.out:
		await _blade._move(_blade._way.hold, 0.26, Tween.EASE_IN_OUT, "both")
	active = ""
	_blade._busy = false
	if _blade._next and _blade.out:
		_blade._next = false
		_blade.strike()


func _ok() -> bool:
	return _blade.out and not _player.wounds.fallen and _blade.is_inside_tree()


func _wait(time: float) -> void:
	await get_tree().create_timer(time).timeout


## 무기 기술의 세기
func _strong() -> float:
	return 1.0 + Skill.gift("art")


func _way() -> Vector3:
	return (-_blade.get_parent().global_basis.z * Vector3(1, 0, 1)).normalized()


## 바라보는 쪽
func _far() -> Vector3:
	return -_blade.get_parent().global_basis.z


## 한 번 휘두른다. how: heavy, wide, through, shove, hand, streak(찌른 끝에서 뻗는 빛줄기의 길이)
func _cut(path: Array, rise: float, fall: float, power: float, how := {}) -> void:
	var quick := 1.0 / lerpf(1.0, _blade._deft(), 0.4)
	var hand: String = how.get("hand", "both")
	_player.aim_help(_blade._mark_out())
	if path[0]:
		await _blade._move(path[0], rise * quick, Tween.EASE_OUT, hand)
	if not _ok():
		return
	_blade._play(_blade._swing_sound(power), -3.0)
	_player.jolt(Vector3(-0.012, how.get("turn", 0.012), 0), Vector3.ZERO)
	if how.has("lunge"):
		_player.lunge(how.lunge)
	await _blade._move(path[1], fall * quick, Tween.EASE_IN, hand)
	if not _ok():
		return
	if how.has("streak"):
		var tip := _blade._sword.global_transform * Vector3(0, 0, -_blade._glow.tip)
		Streak.line(_player.get_parent(), tip - _far() * 1.1, tip + _far() * float(how.streak), 0.035 if power < 1.5 else 0.07, 0.20)
	_blade._land(power * _strong(), how.get("heavy", false), how.get("wide", 1.0), how.get("through", false), how.get("shove", 0.0))
	_blade._bounced = false
	await _blade._move(path[2], fall * 1.2 * quick, Tween.EASE_OUT, hand)


## 그 자리 둘레의 모두를 친다
func _round(at: Vector3, wide: float, power: float, shove := 0.0) -> int:
	var hits := 0
	for beast: Node3D in get_tree().get_nodes_in_group("beasts"):
		if beast.visible and beast.has_method("cut") and _beside(beast, at) < wide:
			_strike(beast, power, shove)
			hits += 1
	if hits > 0:
		_player.stop_short(0.07)
	return hits


func _beside(beast: Node3D, at: Vector3) -> float:
	return beast.chest().distance_to(at) - beast.girth() * 0.8


func _strike(beast: Node3D, power: float, shove := 0.0) -> void:
	var from: Vector3 = _blade.get_parent().global_position
	if beast.has_method("aimed"):
		beast.aimed(from, _way(), _blade._push_way(power))
	var soft: bool = _blade._bite(beast, from, _blade.force(power * _strong()), true)
	_blade._mark(beast.chest() - (beast.chest() - from).normalized() * beast.girth() * 0.5, soft, power, _blade._stuff(beast))
	_blade._streak += 1
	_blade._warm = Blade.COOLS
	if shove > 0.0 and is_instance_valid(beast) and beast.has_method("shoved") and not (beast.has_method("is_out") and beast.is_out()):
		beast.shoved(from, shove)
	Input.vibrate_handheld(60)


## 앞으로 달려 나가며 스친 것마다 부른다
func _charge(way: Vector3, fast: float, time: float, wide: float, met: Callable) -> void:
	var touched := {}
	_player.drive(way, fast, time)
	var left := time
	while left > 0.0 and _ok():
		await get_tree().physics_frame
		left -= get_physics_process_delta_time()
		for beast: Node3D in get_tree().get_nodes_in_group("beasts"):
			if not touched.has(beast) and beast.visible and beast.has_method("cut") and _beside(beast, _player.global_position + Vector3(0, 1.0, 0)) < wide:
				touched[beast] = true
				met.call(beast)


## 뛰어올랐다가 땅에 닿을 때까지 기다린다
func _leap(up: float, ahead: float) -> void:
	_player.hop(up)
	_player.drive(_way(), ahead, up / 9.0)
	await _wait(0.12)
	var left := 1.6
	while left > 0.0 and _ok() and not _player.is_on_floor():
		await get_tree().physics_frame
		left -= get_physics_process_delta_time()


func _land_hard(much := 1.0) -> void:
	_player.quake(0.075 * much)
	_player._stamp = 1.0
	_player.punch(1.2)
	Input.vibrate_handheld(170)
	_blade._play("bash", 2.0)
	_play("slam", 0.0, 0.85)
	get_tree().call_group("listeners", "hear", _player.global_position, 14.0)


# ---------------------------------------------------------------- 칼

func _flow() -> void:
	await _cut(Handling.FROM_RIGHT, 0.09, 0.060, 1.3, {lunge = 3.6, wide = 0.35, turn = 0.018})
	await _cut(Handling.FROM_LEFT, 0.05, 0.055, 1.3, {lunge = 3.0, wide = 0.35, turn = -0.018})
	await _cut(Handling.FROM_ABOVE, 0.09, 0.060, 2.4, {lunge = 3.0, heavy = true, wide = 0.5})


func _pass() -> void:
	await _blade._move(Handling.ROUND[0], 0.14, Tween.EASE_OUT)
	if not _ok():
		return
	_safe = 0.55
	_blade._play("swing_heavy", 0.0)
	_blade._move(Handling.ROUND[1], 0.16, Tween.EASE_IN)
	await _charge(_way(), 17.0, 0.36, 1.25, func(beast: Node3D) -> void:
		_strike(beast, 3.4)
		_player.stop_short(0.04))
	await _blade._move(Handling.ROUND[2], 0.14, Tween.EASE_OUT)


func _counter() -> void:
	_met = null
	_met_from = Vector3.INF
	_stance = 1.25
	_blade._move([Vector3(0.05, -0.32, -0.46), Vector3(-0.92, -0.10, -0.38), Vector3(-0.1, -0.9, -0.3)], 0.12, Tween.EASE_OUT)
	while _stance > 0.0 and _ok():
		await get_tree().process_frame
		_stance -= get_process_delta_time()
	if not _met_from.is_finite() or not _ok():
		Arts.fill(0.5 / (1.0 + Skill.gift("spirit")))      # 헛되이 기다렸으면 절반을 돌려받는다
		return
	_safe = 0.8
	_play("parry", 2.0, 0.9)
	_player.slow(0.22, 0.55)
	_player.stop_short(0.10)
	_blade._sparks.global_position = _blade.get_parent().to_global(Vector3(0, -0.05, -0.8))
	_blade._sparks.restart()
	var foe: Node3D = _met if is_instance_valid(_met) and _met.has_method("chest") else null
	if foe != null:
		_player.look_to(foe.chest(), 0.10)
		if foe.has_method("parried"):
			foe.parried()
		var gap: Vector3 = (foe.global_position - _player.global_position) * Vector3(1, 0, 1)
		if gap.length() > foe.girth() + 1.5:
			_player.drive(gap, 9.0, clampf((gap.length() - foe.girth() - 1.2) / 9.0, 0.0, 0.3))
	await _blade._move(Handling.FROM_LEFT[0], 0.08, Tween.EASE_OUT)
	_blade._play("swing_heavy", 1.0)
	await _blade._move(Handling.FROM_LEFT[1], 0.07, Tween.EASE_IN)
	if foe != null and is_instance_valid(foe) and foe.has_method("cut") and _beside(foe, _player.global_position + Vector3(0, 1, 0)) < 3.4:
		_strike(foe, 6.2)
		_player.punch(1.3)
	await _blade._move(Handling.FROM_LEFT[2], 0.10, Tween.EASE_OUT)


func _sky() -> void:
	_blade._move(_blade._way.gathered, 0.24, Tween.EASE_OUT)
	_tough = 0.4
	await _leap(6.4, 5.0)
	if not _ok():
		return
	_blade._play("swing_heavy", 2.0)
	await _blade._move(Handling.FROM_ABOVE[1], 0.07, Tween.EASE_IN)
	_land_hard()
	_round(_player.global_position + _way() * 1.7 + Vector3(0, 0.8, 0), 3.3, 8.5, 1.0)
	_blade._combo = 2
	_blade._fling(_blade.force(4.0 * _strong()), 11.0, 2.2)
	await _blade._move(Handling.FROM_ABOVE[2], 0.10, Tween.EASE_OUT)
	await _wait(0.16)


# ---------------------------------------------------------------- 창

func _rain() -> void:
	var cuts: Array = Handling.WAYS.spear.cuts
	for i in 5:
		await _cut(cuts[i % 2].path, 0.055, 0.045, 0.75, {through = true, streak = 1.3, lunge = 1.0, turn = 0.008 * (1 - 2 * (i % 2))})
		if not _ok():
			return
	_blade.stretch = 0.4
	await _cut(Handling.FINALE.spear.path, 0.13, 0.065, 1.9, {through = true, streak = 2.4, heavy = true, lunge = 5.0})


func _broom() -> void:
	_blade.stretch = 0.35
	_safe = 0.35
	await _cut(Handling.WAYS.spear.cuts[2].path, 0.15, 0.10, 2.7, {heavy = true, wide = -1.0, shove = 1.5, turn = 0.05})
	await _cut([Handling.WAYS.spear.cuts[2].path[2], Handling.WAYS.spear.cuts[2].path[1], Handling.WAYS.spear.cuts[2].path[0]], 0.04, 0.10, 1.3, {heavy = true, wide = -1.0, shove = 1.0, turn = -0.04})


func _javelin() -> void:
	await _blade._move(_blade._way.gathered, 0.26, Tween.EASE_OUT)
	if not _ok():
		return
	var camera: Node3D = _blade.get_parent()
	_player.aim_help(_far_mark(24.0))
	_blade._play("swing_spear_1", 2.0)
	await _blade._move(Handling.FINALE.spear.path[1], 0.07, Tween.EASE_IN)
	var from := camera.global_position
	var way := -camera.global_basis.z
	var far := _open_way(from, way, 24.0)
	var held: Node3D = _blade._sword.get_node("Held")
	var flying := _copy(held)
	held.visible = false
	var hit := {}
	await _send(flying, from + way * 0.8, way, far, 34.0, func(at: Vector3) -> void:
		for beast: Node3D in get_tree().get_nodes_in_group("beasts"):
			if not hit.has(beast) and beast.visible and beast.has_method("cut") and _beside(beast, at) < 0.5:
				hit[beast] = true
				_strike(beast, 6.4, 1.0))
	await _wait(0.10)
	_play("swing_spear_2", -2.0, 0.8)
	var back := create_tween()
	back.tween_method(func(t: float) -> void:
		if is_instance_valid(flying):
			var hand := _blade._sword.global_position
			flying.global_position = (from + way * far).lerp(hand, t) + Vector3(0, sin(t * PI) * 0.5, 0), 0.0, 1.0, clampf(far / 44.0, 0.12, 0.5)).set_ease(Tween.EASE_IN)
	await back.finished
	flying.queue_free()
	if is_instance_valid(held):
		held.visible = true
	_blade._play("block_2", -8.0)


func _dragon() -> void:
	_blade._move(_blade._way.gathered, 0.24, Tween.EASE_OUT)
	_tough = 0.4
	var foe := _blade._mark_out() if _blade._mark_out() != null else _far_mark(7.0)
	var ahead := 5.0
	if foe != null:
		var gap: Vector3 = (foe.global_position - _player.global_position) * Vector3(1, 0, 1)
		_player.look_to(foe.chest(), 0.12)
		ahead = clampf((gap.length() - foe.girth() - 0.9) / 0.8, 0.0, 9.0)
	await _leap(7.2, ahead)
	if not _ok():
		return
	_blade._play("swing_spear_1", 3.0)
	await _blade._move([Vector3(0.08, -0.30, -0.62), Vector3(-0.03, -0.42, -0.90), Vector3(0, -1, 0)], 0.06, Tween.EASE_IN)
	_land_hard()
	var at := _player.global_position + _way() * 1.6 + Vector3(0, 0.8, 0)
	for i in 5:                      # 떨어진 길을 따라 내리꽂히는 빛줄기
		var off := Vector3(randf_range(-0.5, 0.5), 0, randf_range(-0.5, 0.5)) * float(i > 0)
		Streak.line(_player.get_parent(), at + off + Vector3(0, 3.6, 0) - _way() * 1.2, at + off - Vector3(0, 0.7, 0), 0.16 if i == 0 else 0.05, 0.30)
	var best: Node3D = null
	for beast: Node3D in get_tree().get_nodes_in_group("beasts"):
		if beast.visible and beast.has_method("cut") and _beside(beast, at) < 2.6 and (best == null or _beside(beast, at) < _beside(best, at)):
			best = beast
	if best != null:
		_strike(best, 12.0, 1.0)
		_player.stop_short(0.13)
	for beast: Node3D in get_tree().get_nodes_in_group("beasts"):
		if beast != best and beast.visible and beast.has_method("cut") and _beside(beast, at) < 2.8:
			_strike(beast, 4.5, 1.2)
	await _wait(0.22)


# ---------------------------------------------------------------- 대검

func _shoulder() -> void:
	_tough = 0.35
	await _blade._move(_blade._way.guard, 0.10, Tween.EASE_OUT)
	await _charge(_way(), 9.0, 0.40, 1.0, func(beast: Node3D) -> void:
		_strike(beast, 1.0, 1.5)
		_blade._play("bash", 1.0)
		_player.quake(0.03))
	await _cut(_blade._way.cuts[0].path, 0.18, 0.11, 3.6, {heavy = true, wide = 0.1, turn = 0.034})


func _whirl() -> void:
	_tough = 0.6
	var path: Array = Handling.FINALE.great.path
	for i in 3:
		_blade.stretch = 0.25 * i
		await _cut(path, 0.20 if i == 0 else 0.10, 0.13, 2.5, {heavy = true, wide = -1.0, shove = 0.6 if i == 2 else 0.0, turn = 0.06, lunge = 1.6})
		if not _ok():
			return


func _bear() -> void:
	_borne = 0
	_tough = 0.2
	_blade._play("charge", 0.0)
	await _blade._move(_blade._way.gathered, 0.75, Tween.EASE_OUT)
	if not _ok():
		return
	_blade._play("ready", -4.0)
	_blade._play(_blade._swing_sound(3.0), 1.0)
	_player.lunge(4.5)
	await _blade._move(_blade._way.finish[1], 0.09, Tween.EASE_IN)
	_land_hard(0.7)
	_round(_player.global_position + _way() * 1.7 + Vector3(0, 0.8, 0), 2.1, 7.0 * (1.0 + 0.35 * mini(_borne, 4)), 1.2)
	await _blade._move(_blade._way.finish[2], 0.10, Tween.EASE_OUT)
	await _wait(0.14)


func _rift() -> void:
	_tough = 0.5
	_blade._play("charge", 0.0)
	await _blade._move(_blade._way.gathered, 0.34, Tween.EASE_OUT)
	if not _ok():
		return
	_blade._play(_blade._swing_sound(3.0), 2.0)
	await _blade._move(_blade._way.finish[1], 0.09, Tween.EASE_IN)
	_land_hard()
	_burst("stone", 11, 1.25, 1.55, 11.0, func(beast: Node3D, power: float) -> void: _strike(beast, power, 1.4))
	await _blade._move(_blade._way.finish[2], 0.10, Tween.EASE_OUT)
	await _wait(0.28)


# ---------------------------------------------------------------- 단검

func _flurry() -> void:
	var cuts: Array = Handling.WAYS.knife.cuts
	for i in 7:
		await _cut(cuts[i % 3].path, 0.042, 0.036, 0.52, {hand = "left" if i % 2 else "right", lunge = 1.2, turn = 0.010 * (1 - 2 * (i % 2))})
		if not _ok():
			return
	await _cut(cuts[3].path, 0.08, 0.05, 1.7, {heavy = true, lunge = 3.0})


func _behind() -> void:
	var foe := _far_mark(8.5)
	if foe == null:
		await _cut(Handling.WAYS.knife.cuts[3].path, 0.09, 0.06, 2.2, {heavy = true, lunge = 7.0})
		return
	_safe = 0.6
	var girth: float = foe.girth() + 0.95
	var gap: Vector3 = (foe.global_position - _player.global_position) * Vector3(1, 0, 1)
	var side := gap.normalized().cross(Vector3.UP) * girth
	if not _is_open_ground(foe.global_position + side):
		side = -side
	for goal: Vector3 in [foe.global_position + side, foe.global_position - foe._ahead() * girth if foe.has_method("_ahead") else foe.global_position + gap.normalized() * girth]:
		if not is_instance_valid(foe) or not _is_open_ground(goal):
			break
		var step: Vector3 = (goal - _player.global_position) * Vector3(1, 0, 1)
		var time := clampf(step.length() / 32.0, 0.05, 0.22)
		_player.drive(step.normalized(), step.length() / time, time, true)
		_player.look_to(foe.chest(), time)
		while _player.is_driven():
			await get_tree().physics_frame
	if not _ok() or not is_instance_valid(foe):
		return
	var miss: Vector3 = (foe.global_position - _player.global_position) * Vector3(1, 0, 1)
	if miss.length() > girth + 0.4:            # 그 사이에 물러섰으면 한 걸음 더 따라붙는다
		_player.drive(miss.normalized(), (miss.length() - girth) / 0.08, 0.08, true)
	_player.look_to(foe.chest(), 0.06)
	await _blade._move(Handling.WAYS.knife.cuts[3].path[0], 0.07, Tween.EASE_OUT)
	_blade._play("swing_knife_1", 0.0)
	await _blade._move(Handling.WAYS.knife.cuts[3].path[1], 0.05, Tween.EASE_IN)
	if is_instance_valid(foe) and _beside(foe, _player.global_position + Vector3(0, 1, 0)) < 2.4:
		_strike(foe, 3.3)
		_player.punch(1.0)
		_player.stop_short(0.08)
	await _blade._move(Handling.WAYS.knife.cuts[3].path[2], 0.08, Tween.EASE_OUT)


func _fan() -> void:
	await _blade._move(Handling.WAYS.knife.cuts[0].path[0], 0.10, Tween.EASE_OUT)
	if not _ok():
		return
	var camera: Node3D = _blade.get_parent()
	_player.aim_help(_far_mark(18.0))
	_blade._play("swing_knife_2", 1.0)
	_blade._move(Handling.WAYS.knife.cuts[0].path[2], 0.10, Tween.EASE_IN)
	var from := camera.global_position - Vector3(0, 0.12, 0)
	for i in 3:
		var way := -camera.global_basis.z.rotated(Vector3.UP, (i - 1) * 0.085)
		_throw_knife(from, way)
	await _wait(0.30)


func _throw_knife(from: Vector3, way: Vector3) -> void:
	var one := _copy(_blade._sword.get_node("Held"))
	var far := _open_way(from, way, 18.0)
	var struck := [false]
	await _send(one, from + way * 0.6, way, far, 26.0, func(at: Vector3) -> void:
		if struck[0]:
			return
		for beast: Node3D in get_tree().get_nodes_in_group("beasts"):
			if beast.visible and beast.has_method("cut") and _beside(beast, at) < 0.35:
				struck[0] = true
				one.visible = false
				_strike(beast, 1.15)
				return, true)
	if is_instance_valid(one):
		get_tree().create_timer(1.2).timeout.connect(one.queue_free)


func _storm() -> void:
	_player.slow(0.36, 3.4)
	_blade.haste = 2.3
	_play("graze", 2.0, 0.7)
	_blade._busy = false             # 그동안 마음껏 벤다
	active = ""
	var until := Time.get_ticks_msec() + 3400
	while Time.get_ticks_msec() < until and _ok():
		_blade.breath = 1.0
		_blade._glow.art = 1.0
		await get_tree().process_frame
	_blade.haste = 1.0
	while _blade._busy and _ok():
		await get_tree().process_frame
	_blade._busy = true


# ---------------------------------------------------------------- 마법

func _spell(kind: String) -> void:
	Magic.practise(kind)
	get_tree().call_group("talkers", "see_magic", kind, _player.global_position, HEAR)
	get_tree().call_group("city", "see_fire", _player.global_position)
	get_tree().call_group("listeners", "hear", _player.global_position, 11.0)


func _wide() -> float:
	return 1.0 + Skill.gift("wide")


## 칼을 땅에 꽂듯 낮춘다
func _plant() -> void:
	await _blade._move([Vector3(0.10, -0.06, -0.52), Vector3(0.02, 0.96, -0.25), Vector3(0, -0.2, -1)], 0.16, Tween.EASE_OUT)
	if _ok():
		await _blade._move([Vector3(0.10, -0.34, -0.52), Vector3(0.02, 0.98, -0.18), Vector3(0, -0.2, -1)], 0.07, Tween.EASE_IN)


func _ring() -> void:
	_magic_sound("fire_gather")
	await _plant()
	if not _ok():
		return
	_spell("fire")
	_magic_sound("fire_burst")
	_player.quake(0.04)
	_player.punch(0.8)
	var at := _player.global_position
	var ring := FlameRing.burst(_player.get_parent(), at, 5.2 * _wide())
	_spread_fire(ring, at)
	get_tree().call_group("kindling", "kindle", at)
	await _wait(0.35)


func _spread_fire(ring: FlameRing, at: Vector3) -> void:
	var burnt := {}
	while is_instance_valid(ring) and ring.front() < ring.far:
		await get_tree().physics_frame
		if not is_instance_valid(ring):
			return
		for beast: Node3D in get_tree().get_nodes_in_group("beasts"):
			if not burnt.has(beast) and beast.visible and _beside(beast, at + Vector3(0, 0.8, 0)) < ring.front():
				burnt[beast] = true
				beast.burn(at)
				if beast.has_method("shoved"):
					beast.shoved(at, 0.7)
	await _wait(1.0)
	for beast: Variant in burnt:
		if is_instance_valid(beast) and beast.is_inside_tree() and beast.visible and not (beast.has_method("is_out") and beast.is_out()):
			beast.burn(at)


func _vortex() -> void:
	_magic_sound("wind_gather")
	await _plant()
	if not _ok():
		return
	_spell("wind")
	_magic_sound("wind_gust")
	var from: Vector3 = _blade.get_parent().global_position
	var far := minf(_open_way(from, _way(), 5.0), 5.0)
	_whirl_at(_player.global_position + _way() * far, 6.5 * _wide())
	await _wait(0.30)


func _whirl_at(at: Vector3, wide: float) -> void:
	var storm := Whirl.raise(_player.get_parent(), at, wide)
	for i in 8:
		for beast: Node3D in get_tree().get_nodes_in_group("beasts"):
			if not beast.visible or not beast.has_method("blow") or _beside(beast, at + Vector3(0, 1, 0)) > wide:
				continue
			var way := (at - beast.global_position) * Vector3(1, 0, 1)
			if way.length() > 0.9:
				beast.blow(beast.global_position - way.normalized() * 2.0, 0.55 * clampf(way.length() / 2.5, 0.3, 1.2))
		await _wait(0.16)
	if not _blade.is_inside_tree():
		return
	storm.burst()
	_magic_sound("wind_gust")
	_player.quake(0.03)
	for beast: Node3D in get_tree().get_nodes_in_group("beasts"):
		if beast.visible and beast.has_method("cut") and _beside(beast, at + Vector3(0, 1, 0)) < 2.8:
			beast.cut(at + Vector3(0, 1, 0), 3.2 * Magic.power("wind") * Settings.might() * Foe.dealt(beast, Magic.level("wind")), true)
			if beast.has_method("shoved"):
				beast.shoved(at, 1.4)


func _spikes() -> void:
	_magic_sound("ice_gather")
	await _plant()
	if not _ok():
		return
	_spell("ice")
	_player.quake(0.035)
	_burst("ice", int(9 * _wide()), 1.0, 1.35, 3.4, func(beast: Node3D, power: float) -> void:
		beast.cut(_player.global_position, power * Magic.power("ice") * Settings.might() * Foe.dealt(beast, Magic.level("ice")), true)
		Chill.touch(beast, 1.0))
	await _wait(0.30)


func _flare() -> void:
	await _plant()
	if not _ok():
		return
	_spell("light")
	_play("parry", 0.0, 0.6)
	_player.punch(1.0)
	Flash.burst(_player.get_parent(), _player.global_position + Vector3(0, 1.5, 0) + _way() * 0.8)
	for beast: Node3D in get_tree().get_nodes_in_group("beasts"):
		if beast.visible and _beside(beast, _player.global_position) < 9.0 * _wide():
			if beast.has_method("dazzled"):
				beast.dazzled(_player.global_position, 1.5 * Magic.ease_of("light"))
			if beast.has_method("shoved") and _beside(beast, _player.global_position) < 5.0:
				beast.shoved(_player.global_position, 0.8)
	await _wait(0.20)


func _mend() -> void:
	_magic_sound("heal")
	await _plant()
	if not _ok():
		return
	_spell("heal")
	Flash.burst(_player.get_parent(), _player.global_position + Vector3(0, 1.0, 0) + _way() * 0.7, HealSpell.COLOR, 0.35)
	_player.wounds.heal(0.34 * lerpf(1.0, Magic.ease_of("heal"), 0.4))
	await _wait(0.25)


# ---------------------------------------------------------------- 함께 쓰는 것

## 앞으로 줄지어 솟는 것. 솟는 자리마다 곁의 상대를 한 번씩만 친다
func _burst(kind: String, count: int, size: float, wide: float, power: float, met: Callable) -> void:
	var hit := {}
	var line := GroundBurst.line(_player.get_parent(), _player.global_position + _way() * 0.5, _way(), count, kind, size, [_player.get_rid()])
	line.struck.connect(func(at: Vector3) -> void:
		for beast: Node3D in get_tree().get_nodes_in_group("beasts"):
			var gap: Vector3 = (beast.chest() - at)
			if not hit.has(beast) and beast.visible and beast.has_method("cut") and Vector2(gap.x, gap.z).length() - beast.girth() * 0.7 < wide and absf(gap.y) < 2.6 + beast.girth():
				hit[beast] = true
				met.call(beast, power))


## 멀리서 겨눌 상대. 눈앞 가까운 쪽부터
func _far_mark(far: float) -> Node3D:
	var camera: Node3D = _blade.get_parent()
	var best: Node3D = null
	var most := 0.90
	for beast: Node3D in get_tree().get_nodes_in_group("beasts"):
		if not beast.visible or not beast.has_method("cut") or beast.has_method("is_out") and beast.is_out():
			continue
		var gap: Vector3 = beast.chest() - camera.global_position
		var much := gap.normalized().dot(-camera.global_basis.z) - 0.004 * gap.length()
		if gap.length() - beast.girth() < far and much > most and not _blade._is_walled(camera.global_position, beast.chest(), beast):
			most = much
			best = beast
	return best


## 벽에 닿기까지의 거리
func _open_way(from: Vector3, way: Vector3, far: float) -> float:
	var query := PhysicsRayQueryParameters3D.create(from, from + way * far, 1)
	query.exclude = [_player.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return far if hit.is_empty() or hit.collider.get_parent().is_in_group("beasts") else maxf(from.distance_to(hit.position) - 0.3, 0.5)


## 발을 디딜 만한 땅인가
func _is_open_ground(at: Vector3) -> bool:
	var from := _player.global_position + Vector3(0, 0.9, 0)
	if not _clear_between(from, at + Vector3(0, 0.9, 0)):
		return false
	var query := PhysicsRayQueryParameters3D.create(at + Vector3(0, 1.0, 0), at - Vector3(0, 1.4, 0), 1)
	query.exclude = [_player.get_rid()]
	return not get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _clear_between(from: Vector3, to: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(from, to, 1)
	query.exclude = [_player.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty() or hit.collider.get_parent().is_in_group("beasts")


## 손에 든 무기와 똑같은 것. 세상 속을 날아간다
func _copy(held: Node3D) -> Node3D:
	var made := Node3D.new()
	var thing: Node3D = held.duplicate()
	thing.visible = true
	for mesh: GeometryInstance3D in thing.find_children("*", "MeshInstance3D", true, false):
		mesh.layers = 1
	made.add_child(thing)
	_player.get_parent().add_child(made)
	return made


## 곧게 날려 보낸다. 지나가는 자리마다 pass_를 부른다
func _send(thing: Node3D, from: Vector3, way: Vector3, far: float, fast: float, pass_: Callable, spins := false) -> void:
	thing.global_transform = Transform3D(Basis.looking_at(way, Vector3.UP if absf(way.y) < 0.98 else Vector3.RIGHT), from)
	var gone := 0.0
	var side: Vector3 = (_blade.get_parent() as Node3D).global_basis * Vector3(0.34, -0.30, 0)      # 손에서 떠나 겨눈 줄로 모인다. 눈에서 곧게 가면 뒤꽁무니만 보인다
	var tail := Streak.line(_player.get_parent(), from + side, from + side + way * 0.1, 0.03 if spins else 0.05, 0.26)
	while gone < far and is_instance_valid(thing) and thing.is_inside_tree():
		await get_tree().physics_frame
		if not is_instance_valid(thing):
			return
		var step := minf(fast * get_physics_process_delta_time(), far - gone)
		gone += maxf(step, 0.001)
		for i in range(1, 4):        # 빨라서 건너뛰지 않게 나누어 본다
			pass_.call(from + way * (gone - step + step * i / 3.0))
		thing.global_position = from + way * gone + side * maxf(1.0 - gone / far, 0.0)
		if is_instance_valid(tail) and thing.visible:
			tail.reach(thing.global_position)
			tail.let_go()
		if spins:
			thing.rotate_object_local(Vector3.RIGHT, -26.0 * get_physics_process_delta_time())


func _magic_sound(sound: String) -> void:
	_sound.stream = load("res://player/%s.ogg" % sound)
	_sound.volume_db = 0.0
	_sound.pitch_scale = randf_range(0.94, 1.02)
	_sound.play()


func _play(sound: String, louder: float, pitch := 1.0) -> void:
	_sound.stream = load("res://guild/sounds/%s.ogg" % sound)
	_sound.volume_db = louder
	_sound.pitch_scale = pitch
	_sound.play()
