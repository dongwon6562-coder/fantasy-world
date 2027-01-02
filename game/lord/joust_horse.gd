class_name JoustHorse
extends FourBody
## 시합에 나선 말. 여느 말의 몸에 두 빛깔의 마갑 천과 얼굴쇠를 입힌다. knight면 갑옷 입은 기사가 안장에 앉아 창을 겨눈다(모형은 art/lord/joust.py).

const HAND := Vector3(-0.312, 2.036, 0.08)      ## 창을 쥔 손(모형 좌표)
const SHIELD := Vector3(0.262, 2.16, 0.36)      ## 방패의 한가운데
const HELM := Vector3(0.0, 2.44, 0.03)
const CHEST := Vector3(0.0, 2.08, 0.06)
const PACK := "res://lord/models/joustheld.glb"
## 빛깔 둘: 천의 바탕과 덧빛
const COLORS := {
	"gold": [Color(0.50, 0.30, 0.045), Color(0.045, 0.085, 0.24)],
	"green": [Color(0.035, 0.145, 0.055), Color(0.66, 0.62, 0.52)],
	"blue": [Color(0.035, 0.075, 0.27), Color(0.64, 0.62, 0.56)],
	"red": [Color(0.34, 0.018, 0.020), Color(0.62, 0.42, 0.10)],
}

static var _pack: Node

var side := "blue"
var knight := true
var couch := 0.0                   ## 창을 눕혀 겨눈 정도
var aim := Vector3(0.28, 0.0, 1.0)         ## 겨눈 쪽(말의 좌표)
var sway := Vector2.ZERO           ## 안장 위에서 기운 정도(옆, 뒤)
var broken := false
var rider: MeshInstance3D
var _skin: ShaderMaterial
var _lance: Node3D
var _held := ""


func _init() -> void:
	who = "horse"


static func cloth(of: String) -> ShaderMaterial:
	var made := RisenBody.matter("black")
	var two: Array = COLORS[of]
	made.set_shader_parameter("clean", 1.0)
	made.set_shader_parameter("dye", Vector3(two[0].r, two[0].g, two[0].b))
	made.set_shader_parameter("dye_b", Vector3(two[1].r, two[1].g, two[1].b))
	return made


static func needs() -> PackedStringArray:
	return PackedStringArray(["res://beasts/models/horse.glb", "res://lord/models/caparison.glb", "res://lord/models/jouster.glb", PACK, "res://alley/textures/mud.webp", "res://bakery/textures/sack.webp", "res://alley/textures/rock.webp"])


## 창이나 부러진 토막 하나. 쥔 자리가 원점이고 +z로 뻗는다
static func piece(what: String, skin: Material) -> MeshInstance3D:
	if _pack == null:
		_pack = load(PACK).instantiate()
	var part := MeshInstance3D.new()
	part.mesh = (_pack.get_node(what) as MeshInstance3D).mesh
	part.material_override = skin
	part.layers |= 2
	return part


func _finish_model(model: Node3D) -> void:
	super(model)
	_skin = cloth(side)
	_wear("caparison")
	if knight:
		rider = _wear("jouster")
		_lance = Node3D.new()
		add_child(_lance)


## 같은 뼈대로 빚은 옷을 말의 뼈대에 옮겨 단다
func _wear(what: String) -> MeshInstance3D:
	var root: Node3D = load("res://lord/models/%s.glb" % what).instantiate()
	var part: MeshInstance3D = root.find_children("*", "MeshInstance3D", true, false)[0]
	part.owner = null
	part.get_parent().remove_child(part)
	skeleton.add_child(part)
	part.skeleton = NodePath("..")
	part.material_override = _skin
	part.layers |= 2
	part.visibility_range_end = 260.0
	root.free()
	return part


func move(delta: float) -> void:
	super(delta)
	if _lance == null:
		return
	var want := "brokenlance" if broken else "joustlance"
	if want != _held:
		_held = want
		for old in _lance.get_children():
			old.queue_free()
		_lance.add_child(piece(want, _skin))
	_lance.visible = rider.visible
	var turned: Basis = _spin.get("spine_2", Basis())
	var way := Vector3(-0.06, 0.97, 0.24).normalized().slerp(aim.normalized(), smoothstep(0.0, 1.0, couch))
	_lance.transform = Transform3D((turned * Basis.looking_at(-way, Vector3.UP if absf(way.y) < 0.95 else Vector3.BACK)).scaled(Vector3.ONE * size), carried("spine_2", HAND) * size)


## 기사에 붙은 점의 자리(세계 좌표)
func mark(at: Vector3) -> Vector3:
	return to_global(carried("spine_2", at) * size)
