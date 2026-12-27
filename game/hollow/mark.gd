class_name HollowMark
extends Node3D
## 전나무 줄기에 새겨진 소용돌이 표식. 빛 마법의 구슬이 가까이 오면 빛을 머금고, 다시 꺼지지 않는다.

signal woke

const HIGH := 1.45

var awake := false

var _look := ShaderMaterial.new()
var _glow := 0.0
var _near := 0.0
var _at: Vector3
var _sound := AudioStreamPlayer3D.new()


## tree는 나무의 자리와 크기, front는 표식이 바라보는 쪽에 있는 곳
func _init(tree: Array, front: Vector3) -> void:
	_at = Vector3(tree[0], tree[1] + HIGH, tree[2])
	position = _at
	var way := Vector3(front.x - tree[0], 0, front.z - tree[2])
	rotation.y = atan2(way.x, way.z)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var radius: float = 0.275 * tree[3]
	for i in 12:
		for corner: Array in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
			var u: float = (i + corner[0]) / 12.0
			var a := (u - 0.5) * 1.75
			tool.set_uv(Vector2(u, 1.0 - corner[1]))
			tool.set_normal(Vector3(sin(a), 0, cos(a)))
			tool.add_vertex(Vector3(sin(a) * radius, (corner[1] - 0.5) * 0.52, cos(a) * radius))
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	_look.shader = load("res://hollow/shaders/mark.gdshader")
	node.material_override = _look
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = 45.0
	add_child(node)
	_sound.stream = load("res://player/spell_on.ogg")
	_sound.pitch_scale = 0.72
	_sound.unit_size = 5.0
	add_child(_sound)


func wake(on: bool, quietly := false) -> void:
	awake = on
	if quietly:
		_glow = float(on)
	elif on:
		_sound.play()
		Input.vibrate_handheld(30)
		woke.emit()


func _process(delta: float) -> void:
	var orb: Vector4 = LightSpell.now
	var gap := Vector3(orb.x, orb.y, orb.z).distance_to(global_position) if orb.w > 0.5 else INF
	_near = move_toward(_near, smoothstep(9.0, 3.0, gap), delta * 1.2)
	if not awake and gap < Hollow.WAKES:
		wake(true)
	_glow = move_toward(_glow, float(awake), delta * 0.7)
	_look.set_shader_parameter("glow", _glow)
	_look.set_shader_parameter("near", _near)
