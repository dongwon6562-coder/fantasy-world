class_name FlameRing
extends Node3D
## 둘레로 퍼져 나가는 불의 고리. 땅을 따라 불길이 솟고, 지나간 자리에는 불씨가 남는다.

const COUNT := 26
const FAST := 7.5

var far := 4.5

var _time := 0.0
var _tongues: Array[MeshInstance3D] = []
var _ground: Array[float] = []
var _lamp := OmniLight3D.new()
var _embers := CPUParticles3D.new()


static func burst(parent: Node, at: Vector3, wide: float) -> FlameRing:
	var made := FlameRing.new()
	made.far = wide
	parent.add_child(made)
	made.global_position = at
	return made


func _ready() -> void:
	var quad := QuadMesh.new()
	quad.center_offset = Vector3(0, 0.5, 0)
	var flame := ShaderMaterial.new()
	flame.shader = load("res://bakery/shaders/flame.gdshader")
	flame.set_shader_parameter("speed", 2.0)
	flame.set_shader_parameter("strength", 2.6)
	for i in COUNT:
		var tongue := MeshInstance3D.new()
		tongue.mesh = quad
		tongue.material_override = flame
		tongue.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(tongue)
		_tongues.append(tongue)
		_ground.append(0.0)
	_lamp.light_color = Color(1.0, 0.46, 0.14)
	_lamp.omni_range = far * 2.2
	_lamp.position.y = 1.3
	add_child(_lamp)
	_embers.one_shot = true
	_embers.explosiveness = 0.8
	_embers.amount = 90
	_embers.lifetime = 1.6
	_embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_embers.emission_ring_axis = Vector3.UP
	_embers.emission_ring_radius = 1.6
	_embers.emission_ring_inner_radius = 0.6
	_embers.emission_ring_height = 0.2
	_embers.direction = Vector3.UP
	_embers.spread = 60.0
	_embers.gravity = Vector3(0, -1.6, 0)
	_embers.initial_velocity_min = 1.5
	_embers.initial_velocity_max = 5.0
	_embers.damping_max = 2.0
	_embers.scale_amount_min = 0.4
	_embers.color = Color(1.0, 0.50, 0.14)
	_embers.color_ramp = Speck.fade([[0.0, 1.0], [0.5, 0.7], [1.0, 0.0]])
	_embers.mesh = Speck.mesh(0.022)
	_embers.mesh.material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	add_child(_embers)
	_embers.emitting = true


## 불길이 지금 닿은 데까지의 거리
func front() -> float:
	return minf(0.7 + _time * FAST, far)


func _process(delta: float) -> void:
	_time += delta
	var life := smoothstep(0.0, 0.08, _time) * (1.0 - smoothstep(far / FAST, far / FAST + 0.75, _time))
	var space := get_world_3d().direct_space_state
	for i in COUNT:
		var turn := TAU * (i + 0.35 * sin(i * 7.1)) / COUNT
		var reach := front() * (0.90 + 0.12 * sin(i * 3.7))
		var at := global_position + Vector3(cos(turn), 0, sin(turn)) * reach
		if (Engine.get_process_frames() + i) % 4 == 0 or _time < delta * 1.5:
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3(0, 1.2, 0), at - Vector3(0, 1.8, 0), 1))
			_ground[i] = hit.position.y - global_position.y if hit else 0.0
		_tongues[i].position = Vector3(cos(turn) * reach, _ground[i] - 0.08, sin(turn) * reach)
		_tongues[i].scale = Vector3(1.05, 1.25 + 0.4 * sin(i * 5.3 + _time * 9.0), 1.0) * maxf(life, 0.01)
		_tongues[i].visible = life > 0.01
	_lamp.light_energy = 5.0 * life * (0.85 + 0.2 * sin(_time * 31.0))
	if _time > 2.4:
		queue_free()
