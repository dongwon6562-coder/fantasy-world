class_name HollowBody
extends RisenBody
## 서쪽 영주의 땅에서 사람 꼴로 움직이는 세 가지: 밤의 허수아비, 뜰의 돌 기사, 말에서 내린 검은 기수. 모형은 art/lord/foes.py가 만든다.
## 묻힌 병사의 몸(재질 하나, 한 번에 그림)을 빌려 쓰고 빛깔과 무기만 바꾼다.

const PACK := "res://lord/models/held.glb"
## 종류: [몸놀림(BanditBody.BANDITS), 무기, 자세를 빌려 온 사람]
const WAYS := {"scarecrow": ["pike", "spear", "bandit1"], "stoneknight": ["bandit", "sword", "bandit4"], "blackrider": ["chief", "great", "bandit4"], "joustman": ["bandit", "sword", "bandit4"]}

static var _mine: Node

var kind := "scarecrow"


func begin(look: float) -> void:
	setup(WAYS[kind][0], WAYS[kind][1], look)


func _shape_of(look: float) -> String:
	super(look)
	if _kind.has("big"):
		_kind = _kind.duplicate(true)
	shape = kind
	return shape


func _poses(_shape: String) -> String:
	return WAYS[kind][2]


func _dress(model: Node3D, of: String) -> void:
	super(model, of)
	paint(_skin, kind)
	if kind == "scarecrow":
		_skin.set_shader_parameter("dye", [Vector3(0.055, 0.030, 0.018), Vector3(0.030, 0.036, 0.022), Vector3(0.060, 0.018, 0.014)][int(_dye * 97.0) % 3])


## 다른 재질로 갈아입힌다(말에서 떨어진 시합의 기사)
func wear_cloth(skin: ShaderMaterial) -> void:
	_skin = skin
	for mesh: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = skin
	_held.visible = false
	if _shield != null:
		_shield.visible = false


static func paint(skin: ShaderMaterial, what: String) -> void:
	match what:
		"scarecrow":
			skin.set_shader_parameter("fire", Vector3(1.0, 0.40, 0.05))
		"stoneknight":
			skin.set_shader_parameter("stone_all", 1.0)
			skin.set_shader_parameter("fire", Vector3(0.35, 0.68, 1.0))
		_:
			skin.set_shader_parameter("black", 1.0)
			skin.set_shader_parameter("dye", Vector3(0.012, 0.010, 0.012))
			skin.set_shader_parameter("pelt", Vector3(0.10, 0.09, 0.10))
			skin.set_shader_parameter("fire", Vector3(1.0, 0.20, 0.045))


static func needs_of(what: String) -> PackedStringArray:
	return PackedStringArray(["res://lord/models/nightmare.glb" if what == "nightmare" else "res://people/models/%s.glb" % what, PACK, HELD, "res://alley/textures/mud.webp", "res://bakery/textures/sack.webp", "res://alley/textures/rock.webp"])


static func tool(what: String, skin: Material) -> Node3D:
	if _mine == null:
		_mine = load(PACK).instantiate()
	var out := Node3D.new()
	var part := MeshInstance3D.new()
	part.mesh = (_mine.get_node(what) as MeshInstance3D).mesh
	part.material_override = skin
	out.add_child(part)
	return out


func _make_held() -> Node3D:
	return piece("sword", _skin) if kind == "stoneknight" else tool("pitchfork" if kind == "scarecrow" else "blackblade", _skin)
