class_name Bread
extends Food
## 둥근 빵. 베어 문 만큼 모형이 바뀐다.

const BITES := 3   ## 세 번 베어 물면 다 먹는다
const PALE := 0.72         ## 이보다 덜 구우면 속이 덜 익었다
const BURNT := 1.40        ## 이보다 더 구우면 탔다

static var _materials := {}

## 구운 정도. 0은 반죽, 1은 노릇하게 구운 빵, 2는 숯
var baked := 1.0:
	set(value):
		baked = value
		for node: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
			node.set_instance_shader_parameter("baked", value)
		_model.scale = Vector3(1.0, lerpf(0.74, 1.0, smoothstep(0.05, 0.6, value)), 1.0)

var craft := 0                   ## 구운 사람의 솜씨: 레벨 10마다 1. 남이 구운 빵은 0

## origin은 gift 받은 빵, stolen 훔친 빵, baked 직접 구운 빵, dough 아직 굽지 않은 반죽
var _model: Node3D = preload("res://people/models/bread.glb").instantiate()


func _init() -> void:
	add_child(_model)
	_model.find_child("cloth__table", true, false).free()
	for node: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		for i in node.mesh.get_surface_count():
			node.set_surface_override_material(i, _material(node.mesh.surface_get_material(i).resource_name))
	eaten = 0


func _show_eaten() -> void:
	for i in BITES:
		var node: Node3D = _model.find_child("loaf_%d" % i, true, false)
		node.visible = i == eaten


func bites() -> int:
	return BITES


func filling() -> float:
	return 0.05 if baked > BURNT else 0.09 if baked < PALE else 0.14 * (1.4 if craft >= 2 else 1.0)


func remember() -> Dictionary:
	return {kind = "bread", eaten = eaten, baked = baked, origin = origin, craft = craft}


## 기억해 둔 빵을 되살린다
static func revive(kept: Dictionary) -> Bread:
	var bread := Bread.new()
	bread.eaten = clampi(int(kept.get("eaten", 0)), 0, BITES - 1)
	bread.baked = kept.get("baked", 1.0)
	bread.origin = kept.get("origin", "gift")
	bread.craft = int(kept.get("craft", 0))
	return bread


func is_food() -> bool:
	return origin != "dough"


## 다 먹으면 부른다. 겉바속촉을 익힌 사람이 노릇하게 구운 빵은 한동안 든든하다
func leave_in(eater: Node3D) -> void:
	super(eater)
	if craft >= 4 and baked >= PALE and baked <= BURNT:
		eater.hunger.hearty = maxf(eater.hunger.hearty, 260.0)


## 첫 입에 드는 생각. 잘 구운 빵이면 빈 글
func taste() -> String:
	if baked < PALE:
		return "속이 아직 질척하다."
	return "쓰다. 숯을 씹는 것 같다." if baked > BURNT else ""


static func _material(kind: String) -> ShaderMaterial:
	if not _materials.has(kind):
		var material := ShaderMaterial.new()
		material.shader = preload("res://people/shaders/bread.gdshader")
		material.set_shader_parameter("color_tex", load("res://people/textures/%s.webp" % kind))
		material.set_shader_parameter("normal_tex", load("res://people/textures/%s_normal.webp" % kind))
		material.set_shader_parameter("soft", 1.0 if kind == "crumb" else 0.0)
		_materials[kind] = material
	return _materials[kind]
