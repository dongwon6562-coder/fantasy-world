class_name Blade
extends Node3D
## 칼과 방패. 뽑아 들면 "베기"와 "막기" 단추가 나온다. 카메라에 붙어 있다.
## 잇달아 베면 오른쪽에서, 왼쪽에서, 위에서 내려친다. 맞기 바로 전에 막으면 상대가 비틀거린다.
## 베이는 것은 "beasts" 그룹의 cut(from, power, heavy)로 응한다. 쳐 낸 상대는 parried()로 비틀거린다.

signal cut_through

const ARM_LAYER := 4
const REACH := 2.15              ## 칼끝이 닿는 거리
const WIDE := 0.62               ## 바라보는 쪽에서 이만큼 안에 있어야 벤다
const POWER := [1.0, 1.0, 1.7]
const PERFECT := 0.24            ## 막기를 시작하고 이 안에 맞으면 쳐 낸다
const TIRE := 0.13               ## 한 번 벨 때 차는 숨
const REST := 0.42               ## 1초에 고르는 숨
const PERSON := 0.6              ## 사람이 한 번 베였을 때 다치는 만큼
const GRIP := Vector3(0.0, -0.034, -0.008)
## 자세: [손의 자리, 칼끝이 가리키는 쪽, 날이 향하는 쪽]
const HOLD := [Vector3(0.25, -0.25, -0.52), Vector3(-0.30, 0.62, -0.72), Vector3(-0.35, -0.75, -0.55)]
const AWAY := [Vector3(0.30, -0.70, -0.30), Vector3(-0.10, 0.10, -1.0), Vector3(0, -1, 0)]
const GUARD := [Vector3(0.31, -0.27, -0.44), Vector3(0.10, 0.80, -0.58), Vector3(-0.35, -0.60, -0.70)]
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
var breath := 1.0                ## 남은 숨 0~1

var _sword := Node3D.new()
var _shield := Node3D.new()
var _pose: Array = AWAY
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


func _ready() -> void:
	add_to_group("blade")
	add_to_group("beside_choices")
	_sword.add_child(_turned(Arms.make("sword")))
	var arm := _arm()
	arm.basis = Basis(Vector3.UP, deg_to_rad(-12)) * Basis(Vector3.BACK, deg_to_rad(62)) * Basis(Vector3.RIGHT, PI / 2.0)
	arm.position = -(arm.basis * GRIP)
	_sword.add_child(arm)
	var board := _turned(Arms.make("shield"))
	board.scale = Vector3.ONE * 0.82
	_shield.add_child(board)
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
	add_child(_sound)
	_hit_sound.top_level = true
	_hit_sound.unit_size = 6.0
	_hit_sound.max_distance = 50.0
	add_child(_hit_sound)
	_build_sparks()
	_build_buttons()
	make_room(false)


func _arm() -> Node3D:
	var arm: Node3D = load("res://people/models/arm_grip.glb").instantiate()
	PersonLook.dress(arm)
	return arm


## 모형은 +z로 뻗는다. 카메라는 -z를 본다
func _turned(thing: Node3D) -> Node3D:
	thing.rotation.y = PI
	return thing


func _build_buttons() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 9
	_draw_button = UiStyle.button("칼")
	_place(_draw_button, 284, 212, 72, 16)
	_draw_button.pressed.connect(func() -> void: sheathe() if out else draw())
	_cut_button = UiStyle.button("베기")
	_place(_cut_button, 92, 0, 170, 82)
	_cut_button.pressed.connect(strike)
	_guard_button = UiStyle.button("막기")
	_place(_guard_button, 192, 100, 170, 82)
	_guard_button.button_down.connect(func() -> void: guard(true))
	_guard_button.button_up.connect(func() -> void: guard(false))
	for made: Button in [_draw_button, _cut_button, _guard_button]:
		layer.add_child(made)
	add_child(layer)


func _place(made: Button, left: float, right: float, top: float, bottom: float) -> void:
	made.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	made.offset_left = -UiStyle.MARGIN - left
	made.offset_right = -UiStyle.MARGIN - right
	made.offset_top = -top
	made.offset_bottom = -bottom


## 대화 선택지가 떠 있는 동안에는 단추를 감춘다
func make_room(choosing: bool) -> void:
	var has: bool = Requests.armed and not choosing
	_draw_button.visible = has
	_cut_button.visible = has and out
	_guard_button.visible = has and out
	if choosing and out:
		sheathe()


func draw() -> void:
	if out or _busy or not Requests.armed or owner.is_holding() or owner.is_working():
		return
	out = true
	_busy = true
	breath = 1.0
	_draw_button.text = "넣기"
	_sword.visible = true
	_shield.visible = true
	_pose = AWAY
	_shield_pose = SHIELD_AWAY
	_play("draw")
	get_tree().call_group("talkers", "see_blade")
	get_tree().call_group("city", "see_blade")
	await _move(HOLD, 0.42)
	_busy = false
	make_room(false)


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


func guard(on: bool) -> void:
	if on and not out:
		return
	guarding = on
	_raised = 0.0


## 벤다. 베는 동안 누르면 이어서 벤다
func strike() -> void:
	if not out or guarding or _lent:
		return
	if _busy:
		_next = true
		return
	_busy = true
	_combo = 0 if _since > 0.75 else (_combo + 1) % CUTS.size()
	var path: Array = CUTS[_combo]
	var weary := lerpf(1.55, 1.0, smoothstep(0.0, 0.45, breath))      # 숨이 차면 느려진다
	breath = maxf(breath - TIRE * POWER[_combo], 0.0)
	await _move(path[0], RISE[_combo] * weary, Tween.EASE_OUT)
	if not out:
		_busy = false
		return
	_play("swing_%d" % (_combo + 1), -3.0)
	owner.jolt(Vector3(0, [0.018, -0.018, 0.0][_combo], 0) + Vector3(-0.02 * float(_combo == 2), 0, 0), Vector3.ZERO)
	await _move(path[1], FALL * weary, Tween.EASE_IN)
	if _land():      # 닿으면 칼이 잠깐 멈춘다
		await get_tree().create_timer(0.055).timeout
	await _move(path[2], FALL * 1.25, Tween.EASE_OUT)
	_since = 0.0
	if _next and out:
		_next = false
		_busy = false
		strike()
		return
	if out:
		await _move(HOLD, 0.30)
	_busy = false
	if _next and out:
		_next = false
		strike()


## 칼이 지나간 자리에 있는 것을 벤다
func _land() -> bool:
	var camera: Node3D = get_parent()
	var from := camera.global_position
	var way := -camera.global_basis.z
	var hit := false
	get_tree().call_group("animals", "dread", from + way * 0.9)
	var power: float = POWER[_combo] * Requests.edge()
	for beast: Node3D in get_tree().get_nodes_in_group("beasts"):
		if not beast.visible or not beast.has_method("cut"):
			continue
		var chest: Vector3 = beast.chest()
		var gap := chest - from
		if gap.length() - beast.girth() * 0.6 > REACH or gap.normalized().dot(way) < WIDE or _is_walled(from, chest, beast):
			continue
		var at: Vector3 = chest - gap.normalized() * beast.girth() * 0.55
		at.y = lerpf(at.y, from.y - 0.15, 0.35)
		hit = true
		var soft: bool = beast.cut(from, power, _combo == 2)
		_mark(at, soft)
		if _combo != 2:
			break
	if not hit:
		hit = _cut_person(from, way)
	if not hit:
		hit = _knock(from, way)
	if hit:
		Input.vibrate_handheld(45)
		cut_through.emit()
	return hit


func _is_walled(from: Vector3, to: Vector3, beast: Node3D) -> bool:
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [owner.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return not hit.is_empty() and not beast.is_ancestor_of(hit.collider) and hit.position.distance_to(to) > beast.girth()


func _cut_person(from: Vector3, way: Vector3) -> bool:
	for person: PersonTalk in get_tree().get_nodes_in_group("talkers"):
		if not person.owner.visible or person.harm.state == "down":
			continue
		var gap: Vector3 = person.eyes() - Vector3(0, 0.35, 0) - from
		if gap.length() < REACH - 0.3 and gap.normalized().dot(way) > 0.80:
			Memory.keep_before()
			person.harm.hit(PERSON, "player", from)
			_mark(from + gap * 0.85, true)
			return true
	var at := CityLaw.strike(from, way, REACH, PERSON)      # 큰 도시의 사람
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


func _mark(at: Vector3, soft: bool) -> void:
	_hit_sound.global_position = at
	_hit_sound.stream = load("res://guild/sounds/%s_%d.ogg" % (["cut", randi_range(1, 3)] if soft else ["clang", randi_range(1, 2)]))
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
	if _raised < PERFECT:
		_play("parry", 1.0)
		_sparks.global_position = get_parent().to_global(Vector3(-0.05, -0.05, -0.8))
		_sparks.restart()
		breath = minf(breath + 0.25, 1.0)
		if foe != null and foe.has_method("parried"):
			foe.parried()
		return 0.0
	_play("block_%d" % randi_range(1, 3))
	var weight := amount * 1.5
	var left := maxf(weight - breath, 0.0)      # 숨이 모자라면 방패가 밀려 그만큼 맞는다
	breath = maxf(breath - weight, 0.0)
	owner.jolt(Vector3(0.05, 0, 0), owner.global_position - from)
	return amount * clampf(left / weight, 0.0, 0.85) + amount * (0.12 if amount > 0.3 else 0.0)


func is_fighting() -> bool:
	return out


func is_striking() -> bool:
	return out and _busy


## 막는 동안에는 천천히 걷는다
func pace() -> float:
	return 0.62 if guarding else 1.0


func _process(delta: float) -> void:
	_time += delta
	_since += delta
	_raised += delta
	_kick = move_toward(_kick, 0.0, delta / 0.28)
	breath = minf(breath + delta * REST * (0.45 if guarding else 1.0), 1.0)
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
	var goal: Array = SHIELD_AWAY if not out else SHIELD_UP if guarding else SHIELD_REST
	var quick := 1.0 - exp(-(22.0 if guarding else 9.0) * delta)
	_shield_pose = [_shield_pose[0].lerp(goal[0], quick), _shield_pose[1].lerp(goal[1], quick)]
	var step: float = clampf(Vector2(owner.velocity.x, owner.velocity.z).length() / 3.4, 0.0, 1.0)
	var heave := (1.0 - breath) * 0.010
	var sway := Vector3(sin(_time * 1.1) * 0.003 + sin(_time * 5.2) * 0.006 * step, sin(_time * 1.7) * 0.003 + absf(sin(_time * 5.2)) * 0.008 * step + sin(_time * 4.4) * heave, 0)
	_sword.transform = _stand(_pose)
	_sword.position += sway
	_shield.position = _shield_pose[0] + sway * Vector3(-0.8, 1.0, 1) + Vector3(0.0, -0.02, 0.11) * _kick * _kick
	_shield.rotation_degrees = _shield_pose[1] + Vector3(-9.0 * _kick, 0, 5.0 * _kick)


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
