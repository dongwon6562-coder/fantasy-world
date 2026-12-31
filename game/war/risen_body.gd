class_name RisenBody
extends BanditBody
## 묻힌 병사의 몸. 산적의 몸놀림(칼과 방패, 창, 활)을 빌려 쓰고, 흙으로 빚은 몸을 입는다. 모형은 art/war/risen.py가 만든다.
## 재질이 하나뿐이라 한 사람을 한 번에 그린다. 열여섯이 한꺼번에 싸워도 견디려는 것이다.

const SHAPES := {"shield": "city20", "spear": "bandit1", "bow": "bandit2", "horn": "bandit4", "knight": "bandit4"}      ## 직책: 자세를 빌려 온 사람
const HELD := "res://war/models/held.glb"
## 편의 빛깔: [옷, 불씨]
const SIDES := {"blue": [Color(0.026, 0.070, 0.190), Color(0.25, 0.58, 1.00)], "black": [Color(0.020, 0.018, 0.019), Color(1.00, 0.33, 0.07)]}
const AT_MOUTH := [Vector3(0.05, 1.50, 0.34), Vector3(0.02, 0.24, 0.97)]      ## 나팔을 부는 왼손의 자리와 나팔이 뻗는 쪽
const AT_HIP := [Vector3(0.29, 0.90, 0.13), Vector3(0.15, -0.55, 0.82)]

const MADE := ["risen_shield", "risen_spear", "risen_bow", "risen_horn", "risen_knight", "ogre", "gatekeeper"]

static var _pack: Node

var side := "blue"
var post := "shield"               ## 직책
var awake := 0.0
var hurt := 0.0
var sunk := 0.0                    ## 흙으로 되돌아간 정도
var blowing := 0.0                 ## 나팔을 부는 정도
var _skin: ShaderMaterial


func _shape_of(_look: float) -> String:
	shape = "risen_" + post
	return shape


func _poses(_shape: String) -> String:
	return SHAPES[post]


func _dress(model: Node3D, _shape: String) -> void:
	_skin = matter(side)
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = _skin
		mesh.lod_bias = 0.9
		mesh.visibility_range_end = 170.0


func _clad(_model: Node3D) -> void:
	pass


## 흙과 녹슨 쇠와 천이 한데 든 재질
static func matter(of: String, scale := 1.0) -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.shader = load("res://war/shaders/risen.gdshader")
	made.set_shader_parameter("mud_tex", load("res://alley/textures/mud.webp"))
	made.set_shader_parameter("weave_tex", load("res://bakery/textures/sack.webp"))
	made.set_shader_parameter("rock_tex", load("res://alley/textures/rock.webp"))
	var dye: Color = SIDES[of][0]
	var fire: Color = SIDES[of][1]
	made.set_shader_parameter("dye", Vector3(dye.r, dye.g, dye.b))
	made.set_shader_parameter("fire", Vector3(fire.r, fire.g, fire.b))
	made.set_shader_parameter("scale", scale)
	return made


## 미리 읽어 둘 것
static func needs(what: String) -> PackedStringArray:
	return PackedStringArray(["res://people/models/%s.glb" % what, HELD, "res://alley/textures/mud.webp", "res://bakery/textures/sack.webp", "res://alley/textures/rock.webp"])


## 손에 쥐는 것 하나
static func piece(what: String, skin: Material) -> Node3D:
	if _pack == null:
		_pack = load(HELD).instantiate()
	var out := Node3D.new()
	var part := MeshInstance3D.new()
	part.mesh = (_pack.get_node(what) as MeshInstance3D).mesh
	part.material_override = skin
	if what in ["trunk", "gatebar"]:
		part.set_instance_shader_parameter("lie", 1.0)
	out.add_child(part)
	return out


func _make_held() -> Node3D:
	return piece({"shield": "sword", "horn": "sword", "knight": "sword", "spear": "pike"}[post], _skin) if post != "bow" else Arms.make("arrow")


func _make_shield() -> Node3D:
	return piece("bugle" if post == "horn" else "kite", _skin)


func _hold_shield() -> void:
	if post != "horn":
		super()
		return
	var at: Vector3 = (AT_HIP[0] as Vector3).lerp(AT_MOUTH[0], smoothstep(0.0, 1.0, blowing))
	var way: Vector3 = (AT_HIP[1] as Vector3).normalized().slerp((AT_MOUTH[1] as Vector3).normalized(), smoothstep(0.0, 1.0, blowing))
	body.grasp.left = _kept({at = at, along = way, much = 1.0 - 0.5 * shaken})
	_shield.transform = Transform3D(Basis.looking_at(-way, Vector3.UP), body.grasp.left.held_at)


func _process(delta: float) -> void:
	super(delta)
	hurt = move_toward(hurt, 0.0, delta * 3.0)
	_skin.set_shader_parameter("awake", awake)
	_skin.set_shader_parameter("hurt", hurt)
	_skin.set_shader_parameter("sunk", sunk)
