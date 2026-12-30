class_name WindSpell
extends Node3D
## 바람 마법. 손을 뻗어 바라보는 쪽으로 바람을 내보낸다. 짐승과 사람을 밀어내고, 불길을 키우고, 느슨하게 쌓인 것을 날린다.
## 유적의 새긴 돌에서 배운 뒤에야 쓸 수 있다. 바람을 맞는 것은 "windblown" 그룹에 wind_at()과 blow(from, power)로 응한다.

const GATHER := 0.32
const REST := 1.0
const REACH := 8.5
const SPEED := 17.0              ## 바람이 퍼져 나가는 빠르기
const NARROW := 0.80             ## 바라보는 쪽에서 이만큼 안에 있어야 맞는다
const PALM := Vector3(0.12, -0.13, -0.42)
const LOUD := 9.0                ## 이 안의 짐승이 듣는다
const RIBBONS := 15

var _button: Button
var _busy := false
var _blowing := false
var _front := 0.0
var _from := Vector3.ZERO
var _way := Vector3.FORWARD
var _reach := REACH
var _struck := {}                # 이번 바람에 이미 맞은 것
var _gust := MeshInstance3D.new()
var _dust := CPUParticles3D.new()
var _sound := AudioStreamPlayer.new()


func _ready() -> void:
	_build_gust()
	_build_dust()
	add_child(_sound)
	var layer := CanvasLayer.new()
	layer.layer = 9
	_button = UiStyle.button("바람")
	_button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_button.offset_left = -UiStyle.MARGIN - 204
	_button.offset_right = -UiStyle.MARGIN - 136
	_button.offset_top = -72
	_button.offset_bottom = -16
	SpellHold.new(_button, cast, func() -> void: _load_blade())
	add_to_group("beside_choices")
	add_to_group("wind_spell")
	layer.add_child(_button)
	Coach.mark(_button, "wind")
	add_child(layer)
	make_room(false)


## 대화 선택지가 떠 있는 동안에는 단추를 감춘다
func make_room(choosing: bool) -> void:
	_button.visible = Magic.knows_wind and not choosing and not Castle.is_calm()


func cast() -> void:
	if _busy or not Magic.knows_wind:
		return
	_busy = true
	_button.modulate.a = 0.4
	var hand: Node3D = get_parent().get_node("Hand")
	var bare: bool = not hand.is_holding()
	_play("wind_gather")
	if bare:
		hand.reach(GATHER)
	await get_tree().create_timer(GATHER).timeout
	_release()
	await get_tree().create_timer(0.45).timeout
	if bare and not hand.is_holding():
		hand.lower()
	await get_tree().create_timer(maxf(REST * (1.0 - Skill.gift("rest")) / Magic.ease_of("wind") * (0.5 if Magic.can("wind", 4) else 1.0) - 0.3, 0.05)).timeout
	_button.modulate.a = 1.0
	_busy = false


## 칼을 든 채 길게 누르면 칼에 바람을 싣는다
func _load_blade() -> void:
	if _busy:
		return
	if not owner.blade.imbue("wind"):
		cast()
		return
	_busy = true
	_button.modulate.a = 0.4
	_play("wind_gather")
	await get_tree().create_timer(REST * 2.0 / Magic.ease_of("wind")).timeout
	_button.modulate.a = 1.0
	_busy = false


func _release() -> void:
	var camera: Node3D = get_parent()
	Magic.practise("wind")
	_play("wind_gust")
	_from = camera.to_global(PALM)
	_way = -camera.global_basis.z
	_reach = REACH * lerpf(1.0, Magic.ease_of("wind"), 0.6) * (1.15 if Magic.can("wind", 1) else 1.0)
	_front = 0.0
	_blowing = true
	_struck.clear()
	_gust.global_transform = Transform3D(camera.global_basis.orthonormalized().scaled(Vector3.ONE * _reach), _from)
	_gust.visible = true
	_dust.global_transform = Transform3D(camera.global_basis.orthonormalized(), _from + _way * 0.8)
	_dust.restart()
	owner.jolt(Vector3(0.022, 0, 0), Vector3.ZERO)
	Input.vibrate_handheld(40)
	get_tree().call_group("listeners", "hear", _from, LOUD)
	get_tree().call_group("gale", "part")
	get_parent().get_node("LightSpell").push()


func _physics_process(delta: float) -> void:
	if not _blowing:
		return
	_front += SPEED * delta
	_gust.set_instance_shader_parameter("front", _front / _reach)
	for thing: Node in get_tree().get_nodes_in_group("windblown"):
		if _struck.has(thing):
			continue
		var at: Vector3 = thing.wind_at()
		if at.is_finite() and at.distance_to(_from) < minf(_front, _reach) and _is_in_wind(at):
			_struck[thing] = true
			thing.blow(_from, Magic.ease_of("wind") * (1.0 - 0.35 * at.distance_to(_from) / _reach))
			if Magic.can("wind", 3) and thing.has_method("shoved"):
				thing.shoved(_from, 0.8)
	if _front > _reach * 1.5:
		_blowing = false
		_gust.visible = false


## 바람이 가는 길에 있고 벽에 가리지 않았는가
func _is_in_wind(at: Vector3) -> bool:
	var gap := at - _from
	if gap.length() > 1.3 and gap.normalized().dot(_way) < (-1.0 if Magic.can("wind", 5) else NARROW - (0.18 if Magic.can("wind", 2) else 0.0)):
		return false
	var query := PhysicsRayQueryParameters3D.create(_from, at)
	query.exclude = [owner.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return not hit or hit.position.distance_to(at) < 1.3


## 손에서 퍼져 나가며 휘감기는 바람결: 앞으로 갈수록 벌어지는 띠
func _build_gust() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var dice := RandomNumberGenerator.new()
	dice.seed = 5
	for i in RIBBONS:
		var turn := TAU * i / RIBBONS + dice.randf_range(-0.3, 0.3)
		var twist := dice.randf_range(0.9, 1.9)
		var wide := dice.randf_range(0.10, 0.34)
		var thick := dice.randf_range(0.006, 0.020)
		var start := dice.randf_range(0.0, 0.25)
		var last: Array = []
		for k in 25:
			var t := lerpf(start, 1.0, k / 24.0)
			var angle := turn + twist * t
			var ring := 0.012 + wide * pow(t, 0.8)
			var middle := Vector3(cos(angle) * ring, sin(angle) * ring * 0.8, -t)
			var side := Vector3(-sin(angle), cos(angle), 0) * thick * (0.3 + t)
			var pair := [middle - side, middle + side, t]
			if k > 0:
				for corner: Array in [[last[0], 0, last[2]], [pair[0], 0, t], [pair[1], 1, t], [last[0], 0, last[2]], [pair[1], 1, t], [last[1], 1, last[2]]]:
					tool.set_uv(Vector2(corner[2], corner[1]))
					tool.set_color(Color(i / float(RIBBONS), 0, 0))
					tool.add_vertex(corner[0])
			last = pair
	_gust.mesh = tool.commit()
	var material := ShaderMaterial.new()
	material.shader = load("res://player/gust.gdshader")
	_gust.material_override = material
	_gust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_gust.top_level = true
	_gust.visible = false
	add_child(_gust)


func _build_dust() -> void:
	_dust.top_level = true
	_dust.emitting = false
	_dust.one_shot = true
	_dust.explosiveness = 0.75
	_dust.amount = 46
	_dust.lifetime = 1.1
	_dust.local_coords = false
	_dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_dust.emission_sphere_radius = 0.35
	_dust.direction = Vector3.FORWARD
	_dust.spread = 16.0
	_dust.gravity = Vector3(0, -0.5, 0)
	_dust.initial_velocity_min = 5.0
	_dust.initial_velocity_max = 14.0
	_dust.damping_min = 5.0
	_dust.damping_max = 9.0
	_dust.scale_amount_min = 0.4
	_dust.scale_amount_max = 1.5
	_dust.color = Color(0.62, 0.60, 0.52)
	_dust.color_ramp = Speck.fade([[0.0, 0.0], [0.1, 0.55], [1.0, 0.0]])
	_dust.mesh = Speck.mesh(0.022)
	add_child(_dust)


func _play(sound: String) -> void:
	_sound.stream = load("res://player/%s.ogg" % sound)
	_sound.pitch_scale = randf_range(0.95, 1.05)
	_sound.play()
