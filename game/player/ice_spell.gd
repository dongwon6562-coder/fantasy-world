class_name IceSpell
extends Node3D
## 얼음 마법. 손끝에서 서리를 뿜어 바라보는 쪽을 얼린다. 물에 닿으면 밟고 건널 수 있는 얼음이 되고, 짐승은 얼어붙는다.
## 숲의 마법사 이르마에게 배운 뒤에야 쓸 수 있다.

const GATHER := 0.42
const REST := 1.0
const REACH := 7.5
const SPEED := 13.0              ## 서리가 뻗어 나가는 빠르기
const NARROW := 0.86             ## 바라보는 쪽에서 이만큼 안에 있어야 맞는다
const PALM := Vector3(0.12, -0.13, -0.42)
const ARM_LAYER := 4
const COLOR := Color(0.62, 0.86, 1.0)
const HEAR := 12.0
const WATER := 1.25              ## 한 번에 어는 물의 반지름

var _button: Button
var _busy := false
var _blowing := false
var _front := 0.0
var _from := Vector3.ZERO
var _way := Vector3.FORWARD
var _reach := REACH
var _struck := {}
var _gathered := 0.0
var _seed := MeshInstance3D.new()        # 손 위에 자라는 얼음 결정
var _lamp := OmniLight3D.new()
var _breath := CPUParticles3D.new()
var _glint := CPUParticles3D.new()
var _sound := AudioStreamPlayer.new()


func _ready() -> void:
	_build()
	add_child(_sound)
	var layer := CanvasLayer.new()
	layer.layer = 9
	_button = UiStyle.button("얼음")
	_button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_button.offset_left = -UiStyle.MARGIN - 364
	_button.offset_right = -UiStyle.MARGIN - 296
	_button.offset_top = -72
	_button.offset_bottom = -16
	SpellHold.new(_button, cast, func() -> void: _load_blade())
	add_to_group("beside_choices")
	add_to_group("new_magic")
	layer.add_child(_button)
	Coach.mark(_button, "ice")
	add_child(layer)
	make_room(false)


## 대화 선택지가 떠 있는 동안에는 단추를 감춘다
func make_room(choosing: bool) -> void:
	_button.visible = Magic.knows_ice and not choosing and not Castle.is_calm()


func cast() -> void:
	if _busy or not Magic.knows_ice:
		return
	_busy = true
	_button.modulate.a = 0.4
	var hand: Node3D = get_parent().get_node("Hand")
	var bare: bool = not hand.is_holding()
	_play("ice_gather")
	if bare:
		hand.reach(GATHER)
	_seed.visible = true
	var grow := create_tween()
	grow.tween_property(self, "_gathered", 1.0, GATHER / Magic.ease_of("ice")).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	await grow.finished
	_release()
	_seed.visible = false
	_gathered = 0.0
	await get_tree().create_timer(0.45).timeout
	if bare and not hand.is_holding():
		hand.lower()
	await get_tree().create_timer(REST * (1.0 - Skill.gift("rest")) / Magic.ease_of("ice") * (0.5 if Magic.can("ice", 4) else 1.0)).timeout
	_button.modulate.a = 1.0
	_busy = false


## 칼을 든 채 길게 누르면 칼에 서리를 입힌다
func _load_blade() -> void:
	if _busy or not Magic.knows_ice:
		return
	if not owner.blade.imbue("ice"):
		cast()
		return
	_busy = true
	_button.modulate.a = 0.4
	_play("ice_gather")
	Magic.practise("ice")
	await get_tree().create_timer(REST * 2.0 / Magic.ease_of("ice")).timeout
	_button.modulate.a = 1.0
	_busy = false


func _release() -> void:
	var camera: Node3D = get_parent()
	Magic.practise("ice")
	_play("ice_burst")
	_from = camera.to_global(PALM)
	_way = -camera.global_basis.z
	_reach = REACH * lerpf(1.0, Magic.ease_of("ice"), 0.5) * (1.15 if Magic.can("ice", 1) else 1.0)
	_front = 0.0
	_blowing = true
	_struck.clear()
	for mist: CPUParticles3D in [_breath, _glint]:
		mist.global_transform = Transform3D(camera.global_basis.orthonormalized(), _from + _way * 0.25)
		mist.scale = Vector3.ONE * lerpf(1.0, Magic.size("ice"), 0.7)
		mist.restart()
	owner.jolt(Vector3(0.012, 0, 0), Vector3.ZERO)
	Input.vibrate_handheld(35)
	get_tree().call_group("talkers", "see_magic", "ice", _from, HEAR)
	get_tree().call_group("city", "see_fire", _from)
	get_tree().call_group("listeners", "hear", _from, 6.0)
	get_tree().call_group("animals", "dread", _from + _way * 1.5)
	var water := water_ahead(camera.global_position, _way, _reach + 1.0)
	if water.is_finite():
		get_tree().create_timer(water.distance_to(_from) / SPEED).timeout.connect(func() -> void:
			IcePatch.freeze(owner.get_parent(), water, WATER * lerpf(1.0, Magic.ease_of("ice"), 0.5))
			get_tree().call_group("irma", "see_ice", water))


## 바라보는 곳에서 처음 만나는 물. 숲의 개울과 빈터의 연못을 안다
func water_ahead(from: Vector3, way: Vector3, far: float) -> Vector3:
	var forest: Forest = get_tree().get_first_node_in_group("forest")
	var query := PhysicsRayQueryParameters3D.create(from, from + way * far, 1)
	query.exclude = [owner.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	var stop := far if hit.is_empty() else from.distance_to(hit.position) + 1.1      # 얕은 물은 바닥에 먼저 닿는다
	var step := 0.12
	while step < stop:
		var at := from + way * step
		step += 0.12
		if Hollow.is_built() and at.y <= Hollow.here.pond.y and at.y > Hollow.here.pond.y - 0.6 and Hollow.here.is_water(at):
			return Vector3(at.x, Hollow.here.pond.y, at.z)
		if Hollow.is_built() and at.y <= Hollow.here.pond.y and at.y > Hollow.here.pond.y - 0.6 and Vector2(at.x - Hollow.here.isle.x, at.z - Hollow.here.isle.z).length() <= Hollow.ISLE:
			var back := ((from - Hollow.here.isle) * Vector3(1, 0, 1)).normalized() * (Hollow.ISLE + 0.55)      # 섬을 보면 그 앞의 물이 언다
			return Vector3(Hollow.here.isle.x + back.x, Hollow.here.pond.y, Hollow.here.isle.z + back.z)
		if forest != null and Vector2(at.x, at.z).distance_to(Vector2(from.x, from.z)) < far:
			var stream := forest.on_stream(at)
			if at.x > forest.plan.stream[0] and stream.x == at.x and at.y <= stream.y and at.y > stream.y - 0.7 and absf(stream.z - at.z) < 0.35:
				return Vector3(at.x, stream.y, at.z)
	return Vector3.INF


func _physics_process(delta: float) -> void:
	if not _blowing:
		return
	_front += SPEED * delta
	for beast: Node3D in get_tree().get_nodes_in_group("beasts"):
		if _struck.has(beast) or not beast.visible or not _is_in_way(beast.chest(), beast.girth(), Magic.can("ice", 5)):
			continue
		_struck[beast] = true
		if beast.has_method("is_flying") and beast.is_flying():
			beast.dazzled(_from, 0.7 * Magic.ease_of("ice"))       # 날개에 서리가 앉아 휘청인다
		elif not Chill.touch(beast, 1.0) and beast.has_method("notice"):
			beast.notice()
	for person: PersonTalk in get_tree().get_nodes_in_group("talkers"):
		if not _struck.has(person) and person.owner.visible and not person.harm.is_out() and _is_in_way(person.eyes() - Vector3(0, 0.3, 0), 0.3) and person.eyes().distance_to(_from) < 4.5:
			_struck[person] = true
			person.chilled()
	if _front > _reach * 1.3:
		_blowing = false


## 서리가 가는 길에 있고 벽에 가리지 않았는가
func _is_in_way(at: Vector3, wide: float, ring := false) -> bool:
	var gap := at - _from
	if gap.length() - wide > minf(_front, _reach) or gap.length() > 1.3 and gap.normalized().dot(_way) < (-1.0 if ring else NARROW - (0.18 if Magic.can("ice", 2) else 0.0) - 0.10 * wide):
		return false
	var query := PhysicsRayQueryParameters3D.create(_from, at, 1)
	query.exclude = [owner.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return not hit or hit.position.distance_to(at) < maxf(wide * 1.3, 1.0)


func _process(_delta: float) -> void:
	if not _seed.visible:
		return
	_seed.position = PALM + Vector3(0, 0.03, 0)
	_seed.scale = Vector3.ONE * maxf(_gathered, 0.01)
	_seed.rotation.y = _gathered * 2.4
	_lamp.light_energy = 0.5 * _gathered


func _build() -> void:
	_seed.mesh = _crystal()
	var ice := ShaderMaterial.new()
	ice.shader = load("res://player/crystal.gdshader")
	_seed.material_override = ice
	_seed.layers = ARM_LAYER
	_seed.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_seed.visible = false
	add_child(_seed)
	_lamp.light_color = COLOR
	_lamp.omni_range = 3.2
	_lamp.light_specular = 0.0
	_lamp.light_cull_mask = 0xFFFFF & ~ARM_LAYER      # 결정에 너무 가까워 손과 결정은 비추지 않는다
	_lamp.position = Vector3(0, 0.12, -0.25)
	_seed.add_child(_lamp)
	var puff := QuadMesh.new()
	puff.size = Vector2(0.5, 0.5)
	var cold := ShaderMaterial.new()
	cold.shader = load("res://player/breath.gdshader")
	puff.material = cold
	_shape_breath(_breath, 60, puff, Color(0.80, 0.90, 0.96), 0.24, 1.15)
	_shape_breath(_glint, 90, Speck.mesh(0.016), Color(0.86, 0.96, 1.0), 1.0, 1.3)
	_glint.mesh.material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD


func _shape_breath(mist: CPUParticles3D, count: int, mesh: Mesh, tint: Color, thick: float, time: float) -> void:
	mist.top_level = true
	mist.emitting = false
	mist.one_shot = true
	mist.explosiveness = 0.70
	mist.amount = count
	mist.lifetime = time
	mist.local_coords = false
	mist.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	mist.emission_sphere_radius = 0.07
	mist.direction = Vector3.FORWARD
	mist.spread = 11.0
	mist.gravity = Vector3(0, -0.9, 0)
	mist.initial_velocity_min = 5.0
	mist.initial_velocity_max = 13.0
	mist.damping_min = 6.0
	mist.damping_max = 9.0
	mist.scale_amount_min = 0.5
	mist.scale_amount_max = 1.7
	var swell := Curve.new()
	swell.add_point(Vector2(0, 0.16))
	swell.add_point(Vector2(1, 1.0))
	mist.scale_amount_curve = swell if thick < 0.5 else null
	mist.color = tint
	mist.color_ramp = Speck.fade([[0.0, 0.0], [0.08, thick], [0.45, thick * 0.6], [1.0, 0.0]])
	mist.mesh = mesh
	add_child(mist)


## 깨진 얼음 조각이 튀는 모양
static func shape_shards(bits: CPUParticles3D, count: int, fast: float) -> void:
	var shard := PrismMesh.new()
	shard.size = Vector3(0.05, 0.10, 0.022)
	var look := StandardMaterial3D.new()
	look.albedo_color = Color(0.74, 0.88, 0.95, 0.75)
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.roughness = 0.12
	shard.material = look
	bits.mesh = shard
	bits.emitting = false
	bits.one_shot = true
	bits.explosiveness = 0.97
	bits.amount = count
	bits.lifetime = 1.0
	bits.local_coords = false
	bits.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	bits.emission_sphere_radius = 0.32
	bits.direction = Vector3.UP
	bits.spread = 95.0
	bits.gravity = Vector3(0, -8.5, 0)
	bits.initial_velocity_min = fast * 0.3
	bits.initial_velocity_max = fast
	bits.angle_max = 360.0
	bits.angular_velocity_min = -500.0
	bits.angular_velocity_max = 500.0
	bits.scale_amount_min = 0.4
	bits.scale_amount_max = 1.5


## 한 점에서 뻗은 육각 결정 여럿
func _crystal() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var dice := RandomNumberGenerator.new()
	dice.seed = 11
	for s in 9:
		var axis := Vector3(dice.randf_range(-1, 1), dice.randf_range(0.1, 1.3), dice.randf_range(-1, 1)).normalized() if s > 0 else Vector3(0.05, 1, 0.1).normalized()
		var long := (0.075 if s == 0 else dice.randf_range(0.026, 0.055))
		var thick := long * dice.randf_range(0.13, 0.20)
		var side := axis.cross(Vector3(0.3, 0.2, 0.9)).normalized()
		var other := axis.cross(side)
		for k in 6:
			var a := k * TAU / 6.0
			var b := (k + 1) * TAU / 6.0
			var p := (side * cos(a) + other * sin(a)) * thick
			var q := (side * cos(b) + other * sin(b)) * thick
			var normal := (p + q).normalized()
			for corner: Vector3 in [p * 0.5, p + axis * long * 0.72, q + axis * long * 0.72, p * 0.5, q + axis * long * 0.72, q * 0.5, p + axis * long * 0.72, axis * long, q + axis * long * 0.72]:
				tool.set_normal(normal)
				tool.set_color(Color(corner.length() / 0.075, 0, 0))
				tool.add_vertex(corner)
	return tool.commit()


func _play(sound: String) -> void:
	_sound.stream = load("res://player/%s.ogg" % sound)
	_sound.pitch_scale = randf_range(0.96, 1.05)
	_sound.play()
