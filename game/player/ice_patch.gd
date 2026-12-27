class_name IcePatch
extends Node3D
## 얼어붙은 물 한 자락. 밟고 건널 수 있고, 얼마 뒤 녹아 사라진다. 위에 사람이 서 있는 동안에는 녹지 않는다.

const LASTS := 38.0
const MELT := 4.0
const MOST := 16                 ## 한꺼번에 얼려 둘 수 있는 수
const THICK := 0.10

static var all: Array[IcePatch] = []

var radius := 1.0
var _time := 0.0
var _limit := LASTS
var _look := ShaderMaterial.new()
var _body := StaticBody3D.new()


## at 둘레의 물을 얼린다
static func freeze(parent: Node, at: Vector3, wide: float) -> IcePatch:
	for old in all:                  # 언 데를 다시 얼리면 새로 단단해진다
		if old.global_position.distance_to(at) < 0.45:
			old._time = minf(old._time, 1.0)
			return old
	while all.size() >= MOST:
		all.pop_front().queue_free()
	var made := IcePatch.new()
	made.radius = wide
	made.position = at
	parent.add_child(made)
	return made


## 그 자리의 물이 밟아도 될 만큼 얼어 있는가
static func covers(at: Vector3) -> bool:
	for one in all:
		if one.is_firm() and Vector2(at.x - one.global_position.x, at.z - one.global_position.z).length() < one.radius * 0.94 and absf(at.y - one.global_position.y) < 0.8:
			return true
	return false


func is_firm() -> bool:
	return _time > 0.25 and _time < _limit - 0.6


func _ready() -> void:
	all.append(self)
	var sheet := MeshInstance3D.new()
	sheet.mesh = _sheet()
	_look.shader = load("res://player/ice_sheet.gdshader")
	_look.set_shader_parameter("grown", 0.0)
	_look.set_shader_parameter("around", radius)
	_look.render_priority = 1         # 물보다 나중에 그린다
	sheet.material_override = _look
	sheet.position.y = 0.018
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sheet)
	var shape := CylinderShape3D.new()
	shape.radius = radius * 0.95
	shape.height = THICK
	var node := CollisionShape3D.new()
	node.shape = shape
	node.position.y = 0.018 - THICK * 0.5
	_body.add_child(node)
	add_child(_body)


func _exit_tree() -> void:
	all.erase(self)


func _process(delta: float) -> void:
	_time += delta
	var player: Node3D = get_tree().get_first_node_in_group("player")
	if player != null and _time > _limit - 2.0 and Vector2(player.global_position.x - global_position.x, player.global_position.z - global_position.z).length() < radius + 0.4:
		_limit = _time + 2.0
	_look.set_shader_parameter("grown", smoothstep(0.0, 0.7, _time))
	_look.set_shader_parameter("melt", smoothstep(_limit - MELT, _limit, _time))
	if _time > _limit:
		queue_free()


## 둥근 얼음판. 들쭉날쭉한 가장자리는 셰이더가 깎는다
func _sheet() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.UP)
	var rim: Array[Vector3] = []
	for i in 40:
		var a := TAU * i / 40.0
		rim.append(Vector3(cos(a), 0, sin(a)) * radius * 1.08)
	for i in 40:
		for corner: Vector3 in [Vector3.ZERO, rim[i], rim[(i + 1) % 40]]:
			tool.set_normal(Vector3.UP)
			tool.set_uv(Vector2(corner.length() / radius, 0))
			tool.add_vertex(corner)
	return tool.commit()
