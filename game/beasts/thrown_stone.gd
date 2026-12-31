class_name ThrownStone
extends MeshInstance3D
## 고블린이 던진 돌. 포물선으로 날아와 맞거나, 막히거나, 땅에 튀어 구르다 사라진다.

const FAST := 11.5
const DROP := 9.0

var wide := 0.34                 ## 이만큼 가까이 지나가면 맞는다

var _speed := Vector3.ZERO
var _hurt := 0.0
var _by: Node3D
var _player: Node3D
var _time := 0.0
var _landed := false
var _sound := AudioStreamPlayer3D.new()

static var _shape: Mesh
static var _look: ShaderMaterial


func _init() -> void:
	mesh = cobble()
	material_override = skin()
	add_child(_sound)
	_sound.unit_size = 5.0
	_sound.max_distance = 30.0


static func skin() -> ShaderMaterial:
	if _look == null:
		_look = ShaderMaterial.new()
		_look.shader = load(Arms.SHADER)
		var look := {kind = 1.0, color_tex = load("res://alley/textures/rock.webp"), normal_tex = load("res://alley/textures/rock_n.webp"), tint = Vector3(0.62, 0.60, 0.56), tiling = 3.0, depth = 1.4, polish = 0.0, shade = 1.0}
		for what: String in look:
			_look.set_shader_parameter(what, look[what])
	return _look


## 모난 돌멩이
static func cobble() -> Mesh:
	if _shape != null:
		return _shape
	var ball := SphereMesh.new()
	ball.radius = 0.055
	ball.height = 0.095
	ball.radial_segments = 9
	ball.rings = 5
	var tool := MeshDataTool.new()
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ball.get_mesh_arrays())
	tool.create_from_surface(made, 0)
	for i in tool.get_vertex_count():
		var at := tool.get_vertex(i)
		tool.set_vertex(i, at * (1.0 + 0.22 * sin(at.x * 90.0 + 1.0) * cos(at.y * 70.0) + 0.14 * sin(at.z * 120.0)))
	made.clear_surfaces()
	tool.commit_to_surface(made)
	_shape = made
	return made


func fly(from: Vector3, goal: Vector3, much: float, by: Node3D, player: Node3D) -> void:
	global_position = from
	_hurt = much
	_by = by
	_player = player
	var time := from.distance_to(goal) / FAST
	_speed = (goal - from) / time + Vector3(0, DROP * time * 0.5, 0)
	_say("stone_throw", 0.0)


func _physics_process(delta: float) -> void:
	_time += delta
	if _landed:
		if _time > 5.0:
			queue_free()
		return
	var from := global_position
	_speed.y -= DROP * delta
	var to := from + _speed * delta
	rotate_x(delta * 9.0)
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [_player.get_rid()] + ([_by._solid.get_rid()] if is_instance_valid(_by) else [])
	var wall := get_world_3d().direct_space_state.intersect_ray(query)
	var body := Geometry3D.get_closest_point_to_segment(_player.global_position + Vector3(0, 1.0, 0), from, to)
	var off := body - _player.global_position
	if Vector2(off.x, off.z).length() < wide and off.y > 0.0 and off.y < 1.8 and not wall:
		_player.wounds.hurt(_hurt, from, "tusker" if _by is Tusker else _by.title() if _by is Brute else "goblin", null)
		_say("stone_land", 2.0)
		_speed = -_speed * 0.12
		global_position = body - (to - from).normalized() * 0.3
		return
	if wall:
		_say("stone_land", 0.0)
		global_position = wall.position + wall.normal * 0.045
		if wall.normal.y > 0.6 or _speed.length() < 1.5:
			_landed = true
			_time = 0.0
		else:
			_speed = _speed.bounce(wall.normal) * 0.25
		return
	global_position = to
	if _time > 6.0:
		queue_free()


func _say(sound: String, louder: float) -> void:
	_sound.stream = load("res://guild/sounds/%s.ogg" % sound)
	_sound.volume_db = louder
	_sound.pitch_scale = randf_range(0.9, 1.12)
	_sound.play()
