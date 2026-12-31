class_name OgreBody
extends GoblinBody
## 오우거의 몸. 돌트롤의 몸놀림을 키워 쓴다. 모형은 art/war/giants.py가 만든다.

const GROWN := 1.30
const FAR := 260.0
const ROCK := 5.5                ## 고블린의 돌보다 큰 만큼

var _skin: ShaderMaterial


func _book() -> Dictionary:
	var made: Dictionary = KINDS.troll.duplicate(true)
	made.grown = _size()
	made.shape = _model_name()
	made.quick = 0.62
	made.unit = 13.0
	made.far = 130.0
	made.swings.throw = [[0.0, made.ready[0], made.ready[1]], [0.55, Vector3(-0.92, 1.02, 0.20), Vector3(-0.40, 0.30, 0.86)], [0.80, Vector3(-0.92, 1.02, 0.20), Vector3(-0.40, 0.30, 0.86)],
		[0.98, Vector3(-1.00, 0.98, -0.10), Vector3(-0.60, 0.10, 0.79)], [1.45, Vector3(-0.90, 1.02, 0.10), Vector3(-0.50, 0.30, 0.81)], [2.10, made.ready[0], made.ready[1]]]
	made.hits.throw = 0.86
	made.twist.throw = Vector3(26, -22, 0)
	return {"troll": made}


func _size() -> float:
	return GROWN


func _model_name() -> String:
	return "ogre"


func _poses(_shape: String) -> String:
	return "troll"


func _dress(model: Node3D, _shape: String) -> void:
	_skin = _matter()
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = _skin
		mesh.visibility_range_end = FAR


func _matter() -> ShaderMaterial:
	var made := RisenBody.matter("blue", GROWN)
	made.set_shader_parameter("hide", Vector3(0.235, 0.165, 0.112))
	return made


func _make_held() -> Node3D:
	return RisenBody.piece("trunk", _skin)


func _process(delta: float) -> void:
	super(delta)
	if _stone != null:
		_stone.scale = Vector3.ONE * ROCK


## 키가 커서 언제나 내려다본다
func lean() -> void:
	super()
	body._rest_pose.neck += Vector3(20.0, 0, 0)
