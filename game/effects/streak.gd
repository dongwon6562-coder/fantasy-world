class_name Streak
extends MeshInstance3D
## 곧게 지나간 자리에 남는 빛줄기. 찌르는 창끝과 던진 무기의 뒤에 그린다.

var _from := Vector3.ZERO
var _thick := 0.06
var _last := 0.16
var _time := 0.0
var _held := false               # 아직 나아가는 중
var _look := ShaderMaterial.new()

static var _shape: ArrayMesh


## from에서 to까지 한 번에 긋는다
static func line(parent: Node, from: Vector3, to: Vector3, thick := 0.06, last := 0.16) -> Streak:
	var made := Streak.new()
	made._from = from
	made._thick = thick
	made._last = last
	parent.add_child(made)
	made.reach(to)
	made._held = false
	return made


## 머리가 여기까지 왔다. 이것을 부르는 동안에는 옅어지지 않는다
func reach(to: Vector3) -> void:
	var way := to - _from
	visible = way.length() > 0.05
	if visible:
		var basis_ := Basis.looking_at(way, Vector3.UP if absf(way.normalized().y) < 0.98 else Vector3.RIGHT)
		global_transform = Transform3D(basis_.scaled_local(Vector3(_thick, _thick, way.length())), _from)
	_held = true
	_time = 0.0


func let_go() -> void:
	_held = false


func _ready() -> void:
	mesh = _cross()
	_look.shader = load("res://effects/streak.gdshader")
	material_override = _look
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _process(delta: float) -> void:
	if not _held:
		_time += delta
	_look.set_shader_parameter("left", clampf(1.0 - _time / _last, 0.0, 1.0))
	if _time > _last:
		queue_free()


## 앞(-z)으로 1만큼 뻗은 열십자
static func _cross() -> ArrayMesh:
	if _shape != null:
		return _shape
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: Vector3 in [Vector3.RIGHT, Vector3.UP]:
		for corner: Vector2 in [Vector2(0, -1), Vector2(0, 1), Vector2(1, 1), Vector2(0, -1), Vector2(1, 1), Vector2(1, -1)]:
			tool.set_uv(Vector2(corner.x, corner.y * 0.5 + 0.5))
			tool.add_vertex(side * corner.y + Vector3(0, 0, -corner.x))
	_shape = tool.commit()
	return _shape
