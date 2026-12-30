class_name HealSpell
extends Node3D
## 치유 마법. 다친 사람, 시든 풀, 캐낸 자리, 그리고 내 몸을 낫게 한다. 제 힘을 나누어 주는 것이라 쓰고 나면 배가 고프다.
## 이르마에게 배운 뒤에야 쓸 수 있다. 낫게 할 수 있는 것은 "healable" 그룹에 heal_at(from, way)로 {at, do, word}를 돌려준다.

const GATHER := 0.55
const GIVE := 1.15               ## 빛이 흘러드는 시간
const REST := 1.4
const COST := 0.085              ## 한 번에 드는 배부름
const LEAST := 0.07              ## 배가 이보다 고프면 쓸 수 없다
const SELF := 0.34               ## 내 몸이 한 번에 낫는 만큼
const REACH := 3.6
const FACING := 0.86
const HEAR := 11.0
const ARM_LAYER := 4
const PALM := Vector3(0.13, -0.15, -0.46)
const COLOR := Color(0.72, 1.0, 0.58)

var _button: Button
var _busy := false
var _glow := MeshInstance3D.new()
var _look := ShaderMaterial.new()
var _hand_lamp := OmniLight3D.new()
var _lamp := OmniLight3D.new()
var _motes := CPUParticles3D.new()
var _sound := AudioStreamPlayer.new()
var _power := 0.0
var _goal := Vector3.INF
var _flow := 0.0


func _ready() -> void:
	_build()
	add_child(_sound)
	var layer := CanvasLayer.new()
	layer.layer = 9
	_button = UiStyle.button("치유")
	_button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_button.offset_left = -UiStyle.MARGIN - 444
	_button.offset_right = -UiStyle.MARGIN - 376
	_button.offset_top = -72
	_button.offset_bottom = -16
	_button.pressed.connect(cast)
	add_to_group("beside_choices")
	add_to_group("new_magic")
	layer.add_child(_button)
	Coach.mark(_button, "heal")
	add_child(layer)
	make_room(false)


func make_room(choosing: bool) -> void:
	_button.visible = Magic.knows_heal and not choosing and not Castle.is_calm()


## 바라보는 데 있는 낫게 할 것. 없으면 내 몸, 그마저 성하면 빈 사전
func target() -> Dictionary:
	var camera: Node3D = get_parent()
	var from := camera.global_position
	var way := -camera.global_basis.z
	for harm: PersonHarm in get_tree().get_nodes_in_group("harm"):
		if harm.state not in ["down", "hurt"] or not harm.owner_node().visible:
			continue
		var gap := harm.chest() - from
		if gap.length() < REACH and gap.normalized().dot(way) > FACING - 0.10:
			return {at = harm.chest(), do = harm.mend_by_magic, word = ""}
	if City.is_built():
		var stranger := CityLaw.patient()
		if stranger:
			return stranger
	for thing: Node in get_tree().get_nodes_in_group("healable"):
		var found: Dictionary = thing.heal_at(from, way)
		if found:
			return found
	if owner.wounds.health < 0.985:
		return {at = Vector3.INF, do = func(power: float) -> void: owner.wounds.heal(SELF * power), word = "따뜻한 기운이 몸속을 돈다."}
	return {}


func cast() -> void:
	if _busy or not Magic.knows_heal:
		return
	var what := target()
	if what.is_empty():
		_tell("낫게 할 것이 없다. 다친 사람이나 시든 풀을 바라보자.")
		return
	if owner.hunger.full < LEAST:
		_tell("배가 너무 고파 힘이 모이지 않는다. 무엇이든 먹어야겠다.")
		return
	_busy = true
	_button.modulate.a = 0.4
	var hand: Node3D = get_parent().get_node("Hand")
	var bare: bool = not hand.is_holding()
	if bare:
		hand.reach(GATHER)
	_play("heal")
	_glow.visible = true
	await create_tween().tween_property(self, "_power", 1.0, GATHER).finished
	_goal = what.at
	_flow = 0.0
	_motes.emitting = true
	_lamp.visible = true
	get_tree().call_group("talkers", "see_magic", "heal", global_position, HEAR)
	await create_tween().tween_property(self, "_flow", 1.0, GIVE / Magic.ease_of("heal")).finished
	owner.hunger.full = maxf(owner.hunger.full - COST * (0.5 if Magic.can("heal", 2) else 1.0), 0.0)
	what.do.call(Magic.power("heal") * (1.2 if Magic.can("heal", 1) else 1.0))
	if what.at.is_finite() and Magic.can("heal", 3):
		owner.wounds.heal(SELF * 0.6)
	elif not what.at.is_finite() and Magic.can("heal", 5):
		owner.wounds.heal(1.0)
	Magic.practise("heal")
	Input.vibrate_handheld(30)
	if what.word:
		_tell(what.word)
	_motes.emitting = false
	await create_tween().tween_property(self, "_power", 0.0, 0.6).finished
	_glow.visible = false
	_lamp.visible = false
	if bare and not hand.is_holding():
		hand.lower()
	await get_tree().create_timer(REST * (1.0 - Skill.gift("rest")) / Magic.ease_of("heal") * (0.5 if Magic.can("heal", 4) else 1.0)).timeout
	_button.modulate.a = 1.0
	_busy = false


func _process(delta: float) -> void:
	if not _glow.visible:
		return
	var beat := 0.92 + 0.08 * sin(Time.get_ticks_msec() * 0.006)
	_look.set_shader_parameter("power", _power * beat)
	_glow.scale = Vector3.ONE * lerpf(0.05, 0.24, _power) * lerpf(1.0, Magic.size("heal"), 0.6)
	_hand_lamp.light_energy = 0.16 * _power * beat
	var palm: Vector3 = get_parent().to_global(PALM)
	var to: Vector3 = _goal if _goal.is_finite() else get_parent().global_position - get_parent().global_basis.z * 0.5 - Vector3(0, 0.45, 0)
	_lamp.global_position = palm.lerp(to + Vector3(0, 0.25, 0), smoothstep(0.0, 0.5, _flow))
	_lamp.light_energy = 1.1 * _power * beat * Magic.size("heal")
	# 빛 알갱이가 손에서 건너가 둘레를 감돈다
	_motes.global_position = palm.lerp(to, smoothstep(0.0, 0.35, _flow))
	_motes.emission_sphere_radius = lerpf(0.05, 0.42 if _goal.is_finite() else 0.26, smoothstep(0.2, 0.6, _flow))
	_motes.rotate_y(delta * 2.0)


func _build() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(1.6, 1.6)
	_glow.mesh = quad
	_look.shader = load("res://player/heal_glow.gdshader")
	_glow.material_override = _look
	_glow.position = PALM + Vector3(0, 0.015, 0)
	_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_glow.visible = false
	add_child(_glow)
	_hand_lamp.light_color = COLOR.lerp(Color(1, 0.95, 0.85), 0.75)
	_hand_lamp.omni_range = 1.8
	_hand_lamp.light_cull_mask = ARM_LAYER
	_hand_lamp.position = Vector3(0, 0.3, 0.05)
	_glow.add_child(_hand_lamp)
	_lamp.top_level = true
	_lamp.visible = false
	_lamp.light_color = COLOR
	_lamp.omni_range = 4.0
	_lamp.omni_attenuation = 1.3
	_lamp.light_cull_mask = 0xFFFFF & ~ARM_LAYER
	add_child(_lamp)
	_motes.top_level = true
	_motes.emitting = false
	_motes.amount = 64
	_motes.lifetime = 1.5
	_motes.local_coords = false
	_motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_motes.gravity = Vector3(0, 0.35, 0)
	_motes.spread = 180.0
	_motes.initial_velocity_min = 0.03
	_motes.initial_velocity_max = 0.22
	_motes.orbit_velocity_min = 0.0
	_motes.scale_amount_min = 0.4
	_motes.scale_amount_max = 1.4
	_motes.color = Color(0.80, 1.0, 0.55)
	_motes.color_ramp = Speck.fade([[0.0, 0.0], [0.2, 0.9], [0.6, 0.6], [1.0, 0.0]])
	_motes.mesh = Speck.mesh(0.018)
	_motes.mesh.material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	add_child(_motes)


func _tell(words: String) -> void:
	get_tree().call_group("notice", "tell", words)


func _play(sound: String) -> void:
	_sound.stream = load("res://player/%s.ogg" % sound)
	_sound.play()
