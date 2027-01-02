class_name LightSpell
extends Node3D
## 빛 마법. 손바닥 위에 작은 빛을 틔워 어깨 앞에 띄운다. 빛은 조금 늦게 따라오며 둘레를 실제로 비춘다.
## 카메라에 붙어 있지만, 빛 구슬은 세상 좌표로 움직인다.

const PALM := Vector3(0.13, -0.17, -0.44)       ## 틔우는 자리: 손바닥 바로 위
const FLOAT := Vector3(-0.42, 0.10, -1.05)      ## 떠 있는 자리
const ARM_LAYER := 4             ## 손은 빛과 너무 가까워 따로 약하게 비춘다
const PRACTICE := 20.0           ## 어두운 곳에서 이만큼 켜 둘 때마다 는다
const COLOR := Color(1.0, 0.86, 0.62)

static var now := Vector4.ZERO    ## 빛의 자리와 세기. 켜지 않았으면 0

var lit := false

var _orb := Node3D.new()
var _lamp := OmniLight3D.new()
var _palm_lamp := OmniLight3D.new()
var _core := MeshInstance3D.new()
var _small: Array[MeshInstance3D] = []      # 둘레를 도는 작은 빛
var _motes := CPUParticles3D.new()
var _button: Button
var _power := 0.0
var _place := PALM
var _time := 0.0
var _busy := false
var _sound := AudioStreamPlayer.new()
var _burst := 0.0                # 터진 빛
var _blown := 0.0                # 바람에 날려 간 정도
var _lit_time := 0.0             # 어두운 곳에서 켜 둔 시간
var _deep := 0.0                 # 지하에 들어온 정도


func _ready() -> void:
	_orb.top_level = true
	_orb.visible = false
	add_child(_orb)
	var quad := QuadMesh.new()
	quad.size = Vector2(0.34, 0.34)
	_core.mesh = quad
	var material := ShaderMaterial.new()
	material.shader = load("res://player/orb.gdshader")
	_core.material_override = material
	_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_orb.add_child(_core)
	_lamp.light_color = COLOR
	_lamp.omni_range = 7.5
	_lamp.omni_attenuation = 1.25
	_lamp.light_specular = 0.6
	_lamp.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
	_lamp.light_cull_mask = 0xFFFFF & ~ARM_LAYER
	_orb.add_child(_lamp)
	_palm_lamp.light_color = COLOR
	_palm_lamp.omni_range = 1.2
	_palm_lamp.light_cull_mask = ARM_LAYER
	_orb.add_child(_palm_lamp)
	_add_motes()
	add_child(_sound)
	var layer := CanvasLayer.new()
	layer.layer = 9
	_button = UiStyle.button("빛")
	_button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_button.offset_left = -UiStyle.MARGIN - 56
	_button.offset_right = -UiStyle.MARGIN
	_button.offset_top = -72
	_button.offset_bottom = -16
	_button.pressed.connect(_toggle)
	add_to_group("beside_choices")
	add_to_group("light_spell")
	layer.add_child(_button)
	Coach.mark(_button, "light")
	add_child(layer)


## 방패로 쳐 낸 순간 빛을 터뜨려 앞에 있는 것들의 눈을 멀게 한다. 빛을 켜 두었을 때만 된다
func flash(_foe: Node) -> void:
	if not lit or _busy:
		return
	Magic.practise("light")
	_blind()


func _blind() -> void:
	_burst = 1.0
	var far := 9.0 if Magic.can("light", 4) else 5.5
	var camera: Node3D = get_parent()
	for beast: Node3D in get_tree().get_nodes_in_group("beasts"):
		if not beast.visible or not beast.has_method("dazzled"):
			continue
		var gap: Vector3 = beast.chest() - camera.global_position
		if gap.length() < far and gap.normalized().dot(-camera.global_basis.z) > 0.2:
			beast.dazzled(camera.global_position, Magic.ease_of("light"))


## 바람에 앞으로 날려 갔다가 돌아온다
func push() -> void:
	_blown = 1.0


## 대화 선택지가 떠 있는 동안에는 단추를 감춘다
func make_room(choosing: bool) -> void:
	_button.visible = not choosing and not Castle.is_calm()


func _toggle() -> void:
	if _busy:
		return
	_busy = true
	lit = not lit
	if lit:
		await _cast()
	else:
		_play("spell_off")
		var fade := create_tween()
		fade.tween_property(self, "_power", 0.0, 0.7).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		await fade.finished
		_orb.visible = false
		_motes.emitting = false
	_busy = false


func _cast() -> void:
	var hand: Node3D = get_parent().get_node("Hand")
	var bare: bool = not hand.is_holding()
	if bare:
		await hand.reach(0.45)
	Magic.practise("light")
	_play("spell_on")
	_place = PALM
	_orb.global_position = get_parent().to_global(PALM)
	_orb.visible = true
	_motes.emitting = true
	var grow := create_tween()
	grow.tween_property(self, "_power", 1.0, 0.8).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	await grow.finished
	if Magic.can("light", 2):
		_blind()
	var rise := create_tween()
	rise.tween_property(self, "_place", FLOAT, 1.1).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	if bare:
		hand.lower()
	await rise.finished


func _process(delta: float) -> void:
	if not _orb.visible:
		now = Vector4.ZERO
		RenderingServer.global_shader_parameter_set("orb", Vector4.ZERO)
		return
	_time += delta
	var bob := Vector3(sin(_time * 0.9) * 0.05, sin(_time * 1.5) * 0.035, cos(_time * 0.7) * 0.04) * float(_place != PALM)
	_blown = move_toward(_blown, 0.0, delta * 0.7)
	var goal := _clear(get_parent().to_global(_place + bob + Vector3(0.3, 0, -4.5) * _blown * _blown))
	if lit and (_deep > 0.5 or Day.night > 0.5):
		_lit_time += delta
		if _lit_time > PRACTICE:
			_lit_time = 0.0
			Magic.practise("light")
	_deep = move_toward(_deep, float(Ruin.is_under(goal) or IceCave.holds(goal) or FenCrypt.holds(goal)), delta * 1.5)
	_orb.global_position = _orb.global_position.lerp(goal, 1.0 - exp(-(4.5 if lit and not _busy else 14.0) * delta))
	_burst = move_toward(_burst, 0.0, delta * 2.6)
	var shimmer := 1.0 + 7.0 * _burst * _burst + sin(_time * 5.1) * 0.03 + sin(_time * 8.7) * 0.02
	_palm_lamp.light_energy = lerpf(0.05, 0.11, _deep) * _power
	_palm_lamp.position = _palm_lamp.position.lerp(_orb.to_local(get_parent().to_global(Vector3(-0.16, 0.12, -0.12))) if _deep > 0.5 and _place != PALM else Vector3.ZERO, 1.0 - exp(-8.0 * delta))      # 캄캄한 데서는 빛을 등진 손바닥이 새까맣게 보이지 않게 앞에서 비춘다
	_lamp.light_energy = lerpf(2.1 * lerpf(0.55, 1.0, Day.night), 3.3, _deep) * _power * shimmer * lerpf(1.0, Magic.ease_of("light"), 0.5)
	_lamp.shadow_enabled = _deep > 0.5 and Quality.level < 3       # 기둥의 그림자가 벽을 따라 움직인다
	_lamp.omni_range = lerpf(7.5, 13.0, _deep) * lerpf(1.0, Magic.ease_of("light"), 0.6) * (1.3 if Magic.can("light", 5) else 1.0)       # 캄캄한 지하에서는 눈이 익어 더 멀리 보인다
	_core.scale = Vector3.ONE * maxf(_power, 0.01) * Magic.size("light")
	_circle()
	_core.material_override.set_shader_parameter("power", _power * shimmer)
	var at := _orb.global_position
	now = Vector4(at.x, at.y, at.z, _power * shimmer)
	RenderingServer.global_shader_parameter_set("orb", now)


## 레벨 30부터 작은 빛 둘이 큰 빛의 둘레를 돈다
func _circle() -> void:
	if _small.is_empty() and Magic.can("light", 3):
		for i in 2:
			var one := MeshInstance3D.new()
			one.mesh = _core.mesh
			one.material_override = _core.material_override
			one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_orb.add_child(one)
			_small.append(one)
	for i in _small.size():
		var turn := _time * 1.7 + PI * i
		_small[i].visible = Magic.can("light", 3)
		_small[i].position = Vector3(cos(turn), 0.45 * sin(turn * 0.8 + i), sin(turn)) * 0.17 * Magic.size("light")
		_small[i].scale = Vector3.ONE * maxf(_power, 0.01) * 0.42


## 벽 너머로 들어가지 않게 앞으로 당긴다
func _clear(goal: Vector3) -> Vector3:
	var eye := global_position
	var query := PhysicsRayQueryParameters3D.create(eye, goal + (goal - eye).normalized() * 0.34)
	query.exclude = [owner.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.position - (goal - eye).normalized() * 0.34 if hit else goal


func _add_motes() -> void:
	_motes.emitting = false
	_motes.amount = 22
	_motes.lifetime = 1.8
	_motes.local_coords = false
	_motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_motes.emission_sphere_radius = 0.03
	_motes.spread = 180.0
	_motes.gravity = Vector3(0, -0.05, 0)
	_motes.initial_velocity_min = 0.03
	_motes.initial_velocity_max = 0.16
	_motes.scale_amount_min = 0.4
	_motes.color = Color(2.4, 1.8, 0.95)
	_motes.color_ramp = Speck.fade([[0.0, 0.0], [0.15, 1.0], [1.0, 0.0]])
	_motes.mesh = Speck.mesh(0.0065)
	_motes.mesh.material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_motes.mesh.material.disable_fog = true
	_orb.add_child(_motes)


func _play(sound: String) -> void:
	_sound.stream = load("res://player/%s.ogg" % sound)
	_sound.play()
