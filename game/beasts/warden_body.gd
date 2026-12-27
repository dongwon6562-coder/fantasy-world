class_name WardenBody
extends GoblinBody
## 돌지기와 빈 갑옷의 몸. 돌트롤의 뼈대를 키우거나 줄이고, 뼈마다 붙는 굳은 갑옷을 한 덩어리로 이어 입힌다. 모형은 art/guild/warden.py가 만든다.

const ARMOR := "res://guild/models/warden.res"
const PLAIN := ["horn", "core", "rag"]      ## 빈 갑옷에는 없는 것
const METALS := {
	"dark": {metal = Color(0.105, 0.105, 0.108), patina = Color(0.082, 0.098, 0.086), green = 0.80, moss = 0.55},
	"brass": {metal = Color(0.235, 0.165, 0.080), patina = Color(0.075, 0.190, 0.160), green = 1.15, moss = 0.42},
	"horn": {kind = 1.0, tint = Color(0.21, 0.195, 0.18), moss = 0.30, depth = 1.6, tiling = 2.0},
	"rag": {kind = 1.0, tint = Color(0.105, 0.052, 0.046), moss = 0.14, depth = 1.2, tiling = 1.3, sway = 1.0},
	"stone": {kind = 1.0, tint = Color(0.30, 0.30, 0.285), moss = 0.62, depth = 1.8, tiling = 1.6},
	"leather": {kind = 1.0, tint = Color(0.075, 0.050, 0.034), moss = 0.12, depth = 1.0},
	"mail": {kind = 1.0, tint = Color(0.13, 0.125, 0.115), moss = 0.0, depth = 1.6, tiling = 7.0},
}

## 푸른 돌이 깨어난 정도 0~1
var awake := 0.0
## 맞은 자리가 하얗게 튀는 정도. 스스로 잦아든다
var hurt := 0.0
var _glows: Array[ShaderMaterial] = []

func _clad(model: Node3D) -> void:
	var grown: float = _kind.grown
	var skeleton: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mesh.free()
	var skin := Skin.new()
	for bone in skeleton.get_bone_count():
		skin.add_bind(bone, Transform3D(Basis.from_scale(Vector3.ONE * grown), Vector3.ZERO) * skeleton.get_bone_global_rest(bone).affine_inverse())
	var armor: Dictionary = load(ARMOR).get_meta("armor")
	for stuff: String in armor:
		if who != "warden" and stuff in PLAIN:
			continue
		var node := _dressed(armor[stuff], stuff)
		node.name = "armor_" + stuff
		node.skin = skin
		skeleton.add_child(node)
		node.skeleton = NodePath("..")
	if who == "warden":
		_halo(skeleton, "spine_3", armor.core, 1.0, 0.42)
	_halo(skeleton, "head", armor.eye, 0.28 * grown, 0.7)
	for bone in skeleton.get_bone_count():
		var rest := skeleton.get_bone_rest(bone)
		rest.origin *= grown
		skeleton.set_bone_rest(bone, rest)
		skeleton.set_bone_pose_position(bone, rest.origin)


## 푸른 돌과 눈 둘레에 번지는 빛
func _halo(skeleton: Skeleton3D, bone: String, mesh: Mesh, size: float, much: float) -> void:
	var knot := BoneAttachment3D.new()
	knot.bone_name = bone
	skeleton.add_child(knot)
	var rest := skeleton.get_bone_global_rest(skeleton.find_bone(bone)).affine_inverse()
	var box := mesh.get_aabb()
	var spots: Array[Vector3] = [box.get_center()]
	if bone == "head":
		spots = [box.position + box.size * Vector3(0.12, 0.5, 0.8), box.position + box.size * Vector3(0.88, 0.5, 0.8)]
	for spot in spots:
		var puff := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE * size
		puff.mesh = quad
		var made := ShaderMaterial.new()
		made.shader = load("res://guild/shaders/warden_halo.gdshader")
		made.set_shader_parameter("much", much)
		_glows.append(made)
		puff.material_override = made
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		puff.position = rest * spot * (_kind.grown as float)
		knot.add_child(puff)


func _make_held() -> Node3D:
	var held := Node3D.new()
	var blade: Dictionary = load(ARMOR).get_meta("blade")
	for stuff: String in blade:
		held.add_child(_dressed(blade[stuff], stuff))
	if who != "warden":                # 빈 갑옷의 칼은 한 손에 맞는 크기다
		for part: Node3D in held.get_children():
			part.scale = Vector3.ONE * 0.64
	return held


func _dressed(mesh: Mesh, stuff: String) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = _surface(stuff)
	node.layers |= 2
	if who != "warden":
		node.lod_bias = 0.45           # 여럿이 서 있으므로 가볍게 그린다
	if stuff in ["rune", "core", "eye", "hollow", "mail"]:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


func _process(delta: float) -> void:
	super(delta)
	hurt = move_toward(hurt, 0.0, delta * 3.0)
	for glow in _glows:
		glow.set_shader_parameter("awake", awake)
		glow.set_shader_parameter("hurt", hurt)


func _surface(stuff: String) -> Material:
	var made := ShaderMaterial.new()
	if stuff == "hollow":
		var black := StandardMaterial3D.new()
		black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		black.albedo_color = Color.BLACK
		black.cull_mode = BaseMaterial3D.CULL_DISABLED
		return black
	if stuff in ["rune", "core", "eye"]:
		made.shader = load("res://guild/shaders/warden_glow.gdshader")
		made.set_shader_parameter("strength", {"rune": 0.75, "core": 1.0, "eye": 1.9}[stuff])
		_glows.append(made)
		return made
	made.shader = load("res://guild/shaders/warden.gdshader")
	var file := "res://people/textures/leather" if stuff in ["leather", "mail"] else "res://bakery/textures/sack" if stuff == "rag" else "res://alley/textures/rock"
	made.set_shader_parameter("color_tex", load(file + ".webp"))
	made.set_shader_parameter("normal_tex", load(file + ("_normal.webp" if stuff in ["leather", "mail"] else "_n.webp")))
	for name: String in METALS[stuff]:
		var value: Variant = METALS[stuff][name]
		made.set_shader_parameter(name, Vector3(value.r, value.g, value.b) if value is Color else value)
	return made
