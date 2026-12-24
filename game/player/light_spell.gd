extends Node3D
## 빛 마법. 손바닥 위에 작은 빛을 틔워 어깨 앞에 띄운다. 빛은 조금 늦게 따라오며 둘레를 실제로 비춘다.
## 카메라에 붙어 있지만, 빛 구슬은 세상 좌표로 움직인다.

const PALM := Vector3(0.13, -0.17, -0.44)       ## 틔우는 자리: 손바닥 바로 위
const FLOAT := Vector3(-0.42, 0.10, -1.05)      ## 떠 있는 자리
const ARM_LAYER := 4             ## 손은 빛과 너무 가까워 따로 약하게 비춘다
const COLOR := Color(1.0, 0.86, 0.62)

var lit := false

var _orb := Node3D.new()
var _lamp := OmniLight3D.new()
var _palm_lamp := OmniLight3D.new()
var _core := MeshInstance3D.new()
var _motes := CPUParticles3D.new()
var _button: Button
var _power := 0.0
var _place := PALM
var _time := 0.0
var _busy := false
var _sound := AudioStreamPlayer.new()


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
	layer.add_child(_button)
	add_child(layer)


## 대화 선택지가 떠 있는 동안에는 단추를 감춘다
func make_room(choosing: bool) -> void:
	_button.visible = not choosing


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
	_play("spell_on")
	_place = PALM
	_orb.global_position = get_parent().to_global(PALM)
	_orb.visible = true
	_motes.emitting = true
	var grow := create_tween()
	grow.tween_property(self, "_power", 1.0, 0.8).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	await grow.finished
	var rise := create_tween()
	rise.tween_property(self, "_place", FLOAT, 1.1).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	if bare:
		hand.lower()
	await rise.finished


func _process(delta: float) -> void:
	if not _orb.visible:
		RenderingServer.global_shader_parameter_set("orb", Vector4.ZERO)
		return
	_time += delta
	var bob := Vector3(sin(_time * 0.9) * 0.05, sin(_time * 1.5) * 0.035, cos(_time * 0.7) * 0.04) * float(_place != PALM)
	var goal: Vector3 = get_parent().to_global(_place + bob)
	_orb.global_position = _orb.global_position.lerp(goal, 1.0 - exp(-(4.5 if lit and not _busy else 14.0) * delta))
	var shimmer := 1.0 + sin(_time * 5.1) * 0.03 + sin(_time * 8.7) * 0.02
	_palm_lamp.light_energy = 0.05 * _power
	_lamp.light_energy = 2.1 * _power * shimmer * lerpf(0.55, 1.0, Day.night)
	_core.scale = Vector3.ONE * maxf(_power, 0.01)
	_core.material_override.set_shader_parameter("power", _power * shimmer)
	var at := _orb.global_position
	RenderingServer.global_shader_parameter_set("orb", Vector4(at.x, at.y, at.z, _power * shimmer))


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
	_orb.add_child(_motes)


func _play(sound: String) -> void:
	_sound.stream = load("res://player/%s.ogg" % sound)
	_sound.play()
