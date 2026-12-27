class_name Dummy
extends Node3D
## 길드 앞의 허수아비. 다칠 걱정 없이 칼과 마법을 휘둘러 볼 수 있다. 맞은 쪽으로 기울었다가 삐걱거리며 되돌아온다.
## 여기서도 솜씨가 조금 늘지만, 되풀이하면 금세 배울 것이 없어진다.

const STIFF := 95.0              ## 되돌아오는 힘
const TIRED := 3.6               ## 흔들림이 잦아드는 빠르기
const MOST := 0.62               ## 이보다 더 기울지 않는다(라디안)
const FOOT := 0.10               ## 휘어지는 자리의 높이

var _body := Node3D.new()
var _lean := Vector2.ZERO        # 기운 정도(x, z)
var _speed := Vector2.ZERO
var _turn := 0.0                 # 맞아서 돌아간 정도
var _spin := 0.0
var _bits := CPUParticles3D.new()
var _smoke := CPUParticles3D.new()
var _sound := AudioStreamPlayer3D.new()
var _creak := 0.0


func _ready() -> void:
	name = "Dummy"
	add_to_group("beasts")
	add_to_group("dummy")
	add_to_group("windblown")
	_stand(Arms.make("post"), self)
	_body.position.y = FOOT
	add_child(_body)
	var straw := Arms.make("dummy")
	straw.position.y = -FOOT
	_stand(straw, _body)
	var solid := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var post := CylinderShape3D.new()
	post.radius = 0.24
	post.height = 1.9
	shape.shape = post
	shape.position.y = 0.95
	solid.add_child(shape)
	add_child(solid)
	_sound.unit_size = 4.0
	_sound.max_distance = 25.0
	_sound.stream = load("res://guild/sounds/block_1.ogg")
	add_child(_sound)
	_build_bits()


## 모형은 +z로 뻗는다. 위로 세운다
func _stand(thing: Node3D, under: Node3D) -> void:
	thing.rotation.x = -PI / 2.0
	under.add_child(thing)
	for mesh: GeometryInstance3D in thing.find_children("*", "MeshInstance3D", true, false):
		mesh.layers |= 2
		mesh.visibility_range_end = 40.0


func chest() -> Vector3:
	return global_position + Vector3(0, 1.18, 0)


func girth() -> float:
	return 0.36


func might() -> float:
	return 0.3


func is_hunting() -> bool:
	return false


func wind_at() -> Vector3:
	return chest()


func cut(from: Vector3, power: float, heavy: bool) -> bool:
	_push(from, 1.6 + 1.5 * power)
	_spin += randf_range(-1.0, 1.0) * power * (2.2 if heavy else 1.2)
	_bits.amount = 14 if power < 2.0 else 34
	_bits.global_position = chest()
	_bits.restart()
	return true


func shoved(from: Vector3, power: float) -> void:
	_push(from, 5.0 * power)


func blow(from: Vector3, power: float) -> void:
	_push(from, 4.4 * power)


func burn(from: Vector3, _fire := true) -> void:
	_push(from, 2.4)
	smoulder()


func smoulder() -> void:
	_smoke.global_position = chest()
	_smoke.restart()


func _push(from: Vector3, much: float) -> void:
	var way := (global_position - from) * Vector3(1, 0, 1)
	_speed += Vector2(way.x, way.z).normalized() * much
	_creak = 0.0


func _process(delta: float) -> void:
	if _speed.length() + _lean.length() + absf(_spin) + absf(_turn) < 0.002:
		return
	delta = minf(delta, 0.03)
	_speed += (-_lean * STIFF - _speed * TIRED) * delta
	_lean = (_lean + _speed * delta).limit_length(MOST)
	_spin += (-_turn * 26.0 - _spin * 2.6) * delta
	_turn = clampf(_turn + _spin * delta, -1.2, 1.2)
	_body.basis = Basis(Vector3(_lean.y, 0, -_lean.x).normalized(), _lean.length()) * Basis(Vector3.UP, _turn) if _lean.length() > 0.0001 else Basis(Vector3.UP, _turn)
	_creak -= delta
	if _creak <= 0.0 and _lean.length() > 0.06:      # 기둥이 삐걱거린다
		_creak = 0.62
		_sound.pitch_scale = randf_range(0.55, 0.7)
		_sound.volume_db = lerpf(-26.0, -10.0, clampf(_lean.length() / 0.4, 0.0, 1.0))
		_sound.play()


func _build_bits() -> void:
	for bits: CPUParticles3D in [_bits, _smoke]:
		bits.top_level = true
		bits.emitting = false
		bits.one_shot = true
		bits.explosiveness = 0.9
		bits.direction = Vector3.UP
		bits.spread = 85.0
		bits.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		bits.emission_sphere_radius = 0.16
		add_child(bits)
	_bits.lifetime = 1.3
	_bits.initial_velocity_min = 0.6
	_bits.initial_velocity_max = 2.4
	_bits.gravity = Vector3(0, -5.0, 0)
	_bits.damping_max = 2.5
	_bits.angle_max = 360.0
	_bits.angular_velocity_max = 400.0
	_bits.scale_amount_min = 0.5
	_bits.color = Color(0.72, 0.56, 0.28)
	_bits.color_ramp = Speck.fade([[0.0, 1.0], [0.7, 1.0], [1.0, 0.0]])
	var straw := QuadMesh.new()
	straw.size = Vector2(0.006, 0.075)
	var look := StandardMaterial3D.new()
	look.vertex_color_use_as_albedo = true
	look.vertex_color_is_srgb = true
	look.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.cull_mode = BaseMaterial3D.CULL_DISABLED
	straw.material = look
	_bits.mesh = straw
	_smoke.amount = 10
	_smoke.lifetime = 1.6
	_smoke.gravity = Vector3(0, 0.5, 0)
	_smoke.initial_velocity_max = 0.5
	_smoke.color = Color(0.22, 0.19, 0.18)
	_smoke.color_ramp = Speck.fade([[0.0, 0.0], [0.15, 0.4], [1.0, 0.0]])
	_smoke.mesh = Speck.mesh(0.3)
