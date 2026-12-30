class_name FireSpell
extends Node3D
## 불 마법. 손바닥 위에 불길을 모아 바라보는 쪽으로 던진다. 짐승을 물러나게 하고, 본 사람을 놀라게 한다.
## 사람도 맞으면 다친다. 두 번 맞으면 쓰러진다.

const PALM := Vector3(0.13, -0.155, -0.46)
const GATHER := 0.5              ## 모으는 시간
const REST := 1.1                ## 다시 모을 때까지
const SPEED := 15.0
const DROP := 1.6                ## 날아가며 처지는 빠르기
const RANGE := 34.0
const AIM := 0.955               ## 짐승이 화면 가운데에서 이만큼 안에 있으면 그쪽으로 날아간다
const COLOR := Color(1.0, 0.46, 0.14)
const ARM_LAYER := 4
const BURN := 0.55               ## 사람이 한 번 맞았을 때 다치는 만큼
const TOUCH := 0.36              ## 사람의 몸에서 이만큼 안을 지나면 맞는다
const CLOSE := 1.0               ## 이만큼 가까이 스치면 놀란다
const BLAST := [0.0, 0.0, 2.6, 2.6, 2.6, 5.0]      ## 레벨 10마다, 터진 불이 곁의 몬스터까지 태우는 거리
const AGAIN := 1.3               ## 꺼지지 않는 불이 한 번 더 타기까지
const HEAR := 14.0               ## 이 안에 있는 사람은 불을 본다

var _button: Button
var _busy := false
var _handful := Node3D.new()     # 손 위의 불길
var _palm_lamp := OmniLight3D.new()
var _glare := OmniLight3D.new()       # 손의 불길이 둘레를 비추는 빛
var _ball := Node3D.new()
var _core := MeshInstance3D.new()
var _lamp := OmniLight3D.new()
var _trail := CPUParticles3D.new()
var _embers := CPUParticles3D.new()
var _puff := CPUParticles3D.new()
var _sound := AudioStreamPlayer.new()
var _burst := AudioStreamPlayer3D.new()
var _velocity := Vector3.ZERO
var _flying := false
var _flown := 0.0
var _power := 0.0
var _flash := 0.0
var _time := 0.0
var _fanned := 0.0               # 바람을 받아 커진 정도
var _dodged := {}                # 이번 불에 이미 놀란 사람


func _ready() -> void:
	_build_handful()
	_build_ball()
	add_child(_sound)
	_burst.top_level = true
	_burst.unit_size = 7.0
	_burst.max_distance = 60.0
	add_child(_burst)
	var layer := CanvasLayer.new()
	layer.layer = 9
	_button = UiStyle.button("불")
	_button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_button.offset_left = -UiStyle.MARGIN - 124
	_button.offset_right = -UiStyle.MARGIN - 68
	_button.offset_top = -72
	_button.offset_bottom = -16
	SpellHold.new(_button, cast, func() -> void: _light_blade())
	add_to_group("beside_choices")
	add_to_group("windblown")
	layer.add_child(_button)
	Coach.mark(_button, "fire")
	add_child(layer)


## 대화 선택지가 떠 있는 동안에는 단추를 감춘다
func make_room(choosing: bool) -> void:
	_button.visible = not choosing and not Castle.is_calm()


func cast() -> void:
	if _busy:
		return
	_busy = true
	_button.modulate.a = 0.4
	var hand: Node3D = get_parent().get_node("Hand")
	var bare: bool = not hand.is_holding()
	if bare:
		hand.reach(GATHER * 0.7)
	_play("fire_gather")
	_handful.visible = true
	var grow := create_tween()
	grow.tween_property(self, "_power", 1.0, GATHER / Magic.ease_of("fire")).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	await grow.finished
	_throw()
	_handful.visible = false
	if bare and not hand.is_holding():
		hand.lower()
	await get_tree().create_timer(REST * (1.0 - Skill.gift("rest")) / Magic.ease_of("fire") * (0.5 if Magic.can("fire", 4) else 1.0)).timeout
	_button.modulate.a = 1.0
	_busy = false


## 칼을 든 채 길게 누르면 칼에 불을 붙인다
func _light_blade() -> void:
	if _busy:
		return
	if not owner.blade.imbue("fire"):
		cast()
		return
	_busy = true
	_button.modulate.a = 0.4
	_play("fire_gather")
	Magic.practise("fire")
	get_tree().call_group("talkers", "see_fire", global_position, HEAR)
	get_tree().call_group("city", "see_fire", global_position)
	await get_tree().create_timer(REST * 2.0 / Magic.ease_of("fire")).timeout
	_button.modulate.a = 1.0
	_busy = false


func _throw() -> void:
	_play("fire_throw")
	Magic.practise("fire")
	_fanned = 0.0
	var camera: Node3D = get_parent()
	var from := camera.to_global(PALM + Vector3(0, 0.03, -0.12))
	var way := -camera.global_basis.z
	var goal := camera.global_position + way * 12.0
	var best := AIM
	for beast: Node3D in get_tree().get_nodes_in_group("beasts"):
		var gap: Vector3 = beast.chest() - camera.global_position
		if beast.visible and gap.normalized().dot(way) > best and gap.length() < 22.0:
			best = gap.normalized().dot(way)
			goal = beast.chest() + Vector3(0, DROP * 0.5 * (gap.length() / SPEED) ** 2, 0)
	_velocity = (goal - from).normalized() * SPEED
	_ball.global_position = from
	_ball.visible = true
	_flying = true
	_flown = 0.0
	_flash = 0.0
	_dodged.clear()
	_trail.emitting = true
	get_tree().call_group("talkers", "see_fire", from, HEAR)
	get_tree().call_group("city", "see_fire", from)


func _physics_process(delta: float) -> void:
	if not _flying:
		return
	var from := _ball.global_position
	_velocity.y -= DROP * delta
	var to := from + _velocity * delta
	_flown += _velocity.length() * delta
	for beast: Node3D in get_tree().get_nodes_in_group("beasts"):
		var chest: Vector3 = beast.chest()
		if beast.visible and Geometry3D.get_closest_point_to_segment(chest, from, to).distance_to(chest) < beast.girth():
			Chill.crack(beast)       # 얼어 있던 것은 불에 녹는다
			_explode(chest - _velocity.normalized() * (beast.girth() - 0.07), beast)   # 짐승의 앞쪽에서 터져야 불길이 보인다
			_burn(beast, from)
			return
	for person: PersonTalk in get_tree().get_nodes_in_group("talkers"):
		if not person.owner.visible or Company.is_shielded(person):
			continue
		var near := Geometry3D.get_closest_points_between_segments(from, to, person.owner.global_position + Vector3(0, 0.2, 0), person.eyes())
		var gap := near[0].distance_to(near[1])
		if gap < TOUCH:
			_explode(near[1] - _velocity.normalized() * 0.4)
			_scorch(person.harm, from)
			return
		if gap < CLOSE and not _dodged.has(person):
			_dodged[person] = true
			person.dodge_fire()
	var burnt := CityLaw.strike(from, _velocity.normalized(), maxf(from.distance_to(to), 0.55), BURN)      # 큰 도시의 사람
	if burnt.is_finite():
		_explode(burnt)
		return
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [owner.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit:
		var struck: Node = hit.collider.get_parent()      # 몸이 긴 짐승은 끝에 맞기도 한다
		_explode(hit.position + hit.normal * 0.08, struck)
		if struck.is_in_group("beasts"):
			_burn(struck, from)
		for harm: PersonHarm in get_tree().get_nodes_in_group("harm"):   # 쓰러져 있는 사람
			if harm.state == "down" and harm.chest().distance_to(hit.position) < 0.8:
				_scorch(harm, from)
				break
	elif _flown > RANGE or to.y < -24.0:
		_fizzle()
	else:
		_ball.global_position = to


## 날아가는 불이 바람을 받으면 커지고 빨라진다
func wind_at() -> Vector3:
	return _ball.global_position if _flying else Vector3.INF


func blow(_from: Vector3, power: float) -> void:
	_fanned = power
	_velocity *= 1.5


## 되돌리고 싶을 때를 위해 맞기 바로 전을 남겨 두고 다치게 한다
func _scorch(harm: PersonHarm, from: Vector3) -> void:
	if harm.state != "down":
		Memory.keep_before()
	harm.hit(BURN, "player", from)


func _process(delta: float) -> void:
	_time += delta
	var flicker := 0.85 + 0.25 * sin(_time * 23.0) * sin(_time * 13.7) + 0.1 * sin(_time * 41.0)
	if _handful.visible:
		_handful.scale = Vector3.ONE * maxf(_power, 0.01) * 0.115 * lerpf(1.0, Magic.size("fire"), 0.45)
		_handful.position = PALM + Vector3(0, -0.018, 0.015)
		_palm_lamp.light_energy = 0.11 * _power * flicker
		_glare.light_energy = 1.7 * _power * flicker
	if _flying:
		_lamp.light_energy = 3.2 * flicker * (1.0 + _fanned)
		_core.scale = Vector3.ONE * (1.0 + _fanned * 1.3) * Magic.size("fire")
	elif _flash > 0.0:
		_flash = maxf(_flash - delta * 1.6, 0.0)
		_lamp.light_energy = 9.0 * _flash * _flash * flicker * lerpf(1.0, Magic.size("fire"), 0.6)
		_core.scale = Vector3.ONE * lerpf(2.6, 0.9, _flash) * (1.0 + 0.5 * _fanned) * Magic.size("fire")
		_core.material_override.set_shader_parameter("power", _flash * _flash * 1.4)
		if _flash == 0.0:
			_ball.visible = false


## 맞은 것을 태운다. 꺼지지 않는 불을 익혔으면 잠시 뒤 한 번 더 탄다
func _burn(beast: Node3D, from: Vector3) -> void:
	beast.burn(from)
	if not Magic.can("fire", 3):
		return
	await get_tree().create_timer(AGAIN).timeout
	if is_instance_valid(beast) and beast.is_inside_tree() and beast.visible and not (beast.has_method("is_out") and beast.is_out()):
		beast.burn(from)


## struck은 바로 맞은 것. 그것 말고 곁에 있는 몬스터도 불길에 닿으면 탄다
func _explode(at: Vector3, struck: Node = null) -> void:
	_land(at)
	var wide: float = BLAST[mini(Magic.tier("fire"), 5)]
	for beast: Node3D in get_tree().get_nodes_in_group("beasts"):
		if wide > 0.0 and beast != struck and beast.visible and not (beast.has_method("is_out") and beast.is_out()) and beast.chest().distance_to(at) - beast.girth() * 0.6 < wide:
			_burn(beast, at)
	for sparks: CPUParticles3D in [_embers, _puff]:
		sparks.scale = Vector3.ONE * Magic.size("fire")
	_flash = 1.0
	_embers.global_position = at
	_embers.restart()
	_puff.global_position = at
	_puff.restart()
	get_tree().call_group("kindling", "kindle", at)
	get_tree().call_group("listeners", "hear", at, 11.0)
	_burst.global_position = at
	_burst.stream = load("res://player/fire_burst.ogg")
	_burst.pitch_scale = randf_range(0.92, 1.06)
	_burst.play()


## 아무것도 태우지 않고 꺼진다
func _fizzle() -> void:
	_land(_ball.global_position)
	_flash = 0.45


func _land(at: Vector3) -> void:
	_flying = false
	_power = 0.0
	_ball.global_position = at
	_trail.emitting = false


func _build_handful() -> void:
	var quad := QuadMesh.new()
	quad.center_offset = Vector3(0, 0.5, 0)
	var flame := ShaderMaterial.new()
	flame.shader = load("res://bakery/shaders/flame.gdshader")
	flame.set_shader_parameter("speed", 1.7)
	flame.set_shader_parameter("strength", 2.4)
	for i in 3:
		var tongue := MeshInstance3D.new()
		tongue.mesh = quad
		tongue.material_override = flame
		tongue.position = [Vector3.ZERO, Vector3(-0.22, -0.02, 0.1), Vector3(0.2, -0.03, 0.06)][i]
		tongue.scale = Vector3.ONE * [1.0, 0.7, 0.75][i]
		tongue.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_handful.add_child(tongue)
	_palm_lamp.light_color = COLOR
	_palm_lamp.omni_range = 9.0
	_palm_lamp.position = Vector3(0, 0.6, 0)
	_palm_lamp.light_cull_mask = ARM_LAYER
	_handful.add_child(_palm_lamp)
	_glare.light_color = COLOR
	_glare.omni_range = 7.0
	_glare.position = Vector3(-1.5, 1.6, -2.5)   # 손에서 조금 떨어져야 눈앞의 벽만 타오르지 않는다
	_glare.light_cull_mask = 0xFFFFF & ~ARM_LAYER
	_handful.add_child(_glare)
	_handful.visible = false
	add_child(_handful)


func _build_ball() -> void:
	_ball.top_level = true
	_ball.visible = false
	add_child(_ball)
	var quad := QuadMesh.new()
	quad.size = Vector2(0.62, 0.62)
	_core.mesh = quad
	var material := ShaderMaterial.new()
	material.shader = load("res://player/fireball.gdshader")
	_core.material_override = material
	_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ball.add_child(_core)
	_lamp.light_color = COLOR
	_lamp.omni_range = 9.0
	_lamp.omni_attenuation = 1.2
	_lamp.light_cull_mask = 0xFFFFF & ~ARM_LAYER
	_ball.add_child(_lamp)
	_trail.emitting = false
	_trail.amount = 56
	_trail.lifetime = 0.42
	_trail.local_coords = false
	_trail.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_trail.emission_sphere_radius = 0.07
	_trail.spread = 180.0
	_trail.gravity = Vector3(0, 1.2, 0)
	_trail.initial_velocity_max = 0.7
	_trail.scale_amount_min = 0.4
	_trail.scale_amount_max = 1.3
	_trail.scale_amount_curve = _shrinking()
	_trail.color = Color(1.0, 0.36, 0.07)
	_trail.color_ramp = Speck.fade([[0.0, 0.75], [0.4, 0.3], [1.0, 0.0]])
	_trail.mesh = _glow(0.085)
	_ball.add_child(_trail)
	_embers.top_level = true
	_embers.emitting = false
	_embers.one_shot = true
	_embers.explosiveness = 0.95
	_embers.amount = 60
	_embers.lifetime = 1.5
	_embers.randomness = 0.5
	_embers.local_coords = false
	_embers.direction = Vector3.UP
	_embers.spread = 100.0
	_embers.gravity = Vector3(0, -4.5, 0)
	_embers.initial_velocity_min = 0.8
	_embers.initial_velocity_max = 4.2
	_embers.damping_min = 0.6
	_embers.damping_max = 2.0
	_embers.scale_amount_min = 0.4
	_embers.scale_amount_max = 1.5
	_embers.color = Color(1.0, 0.52, 0.14)
	_embers.color_ramp = Speck.fade([[0.0, 1.0], [0.5, 0.8], [1.0, 0.0]])
	_embers.mesh = _glow(0.022)
	add_child(_embers)
	_puff.top_level = true
	_puff.emitting = false
	_puff.one_shot = true
	_puff.explosiveness = 0.9
	_puff.amount = 12
	_puff.lifetime = 2.2
	_puff.local_coords = false
	_puff.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_puff.emission_sphere_radius = 0.15
	_puff.direction = Vector3.UP
	_puff.spread = 70.0
	_puff.gravity = Vector3(0, 0.35, 0)
	_puff.initial_velocity_min = 0.2
	_puff.initial_velocity_max = 0.8
	_puff.damping_max = 0.6
	_puff.scale_amount_min = 0.7
	_puff.scale_amount_max = 1.6
	_puff.color = Color(0.17, 0.14, 0.13)
	_puff.color_ramp = Speck.fade([[0.0, 0.0], [0.12, 0.42], [1.0, 0.0]])
	_puff.mesh = Speck.puff(0.5)
	add_child(_puff)


func _glow(size: float) -> QuadMesh:
	var mesh := Speck.mesh(size)
	mesh.material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mesh.material.disable_fog = true
	return mesh


func _shrinking() -> Curve:
	var curve := Curve.new()
	curve.add_point(Vector2(0, 1))
	curve.add_point(Vector2(1, 0.2))
	return curve


func _play(sound: String) -> void:
	_sound.stream = load("res://player/%s.ogg" % sound)
	_sound.play()
