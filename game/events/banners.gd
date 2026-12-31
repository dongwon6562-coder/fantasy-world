class_name Banners
extends Node3D
## 정해진 깃발을 마을에 건다. 종탑의 큰 깃발과 문마다의 작은 깃발, 공작의 깃발이면 병사들까지.
## 깃발이 바뀌면 큰 깃발은 땅에서 줄을 타고 올라간다.

const LOOKS := {
	"blue": [Color(0.030, 0.060, 0.170), Color(0.62, 0.40, 0.10), 0, 0.15],
	"red": [Color(0.190, 0.016, 0.014), Color(0.60, 0.46, 0.22), 1, 0.05],
	"green": [Color(0.040, 0.092, 0.034), Color(0.60, 0.50, 0.24), 2, 0.75],
	"white": [Color(0.52, 0.50, 0.45), Color(0.020, 0.020, 0.024), 3, 0.05],      # 오르덴하임의 기사단
}
## 종탑 앞의 큰 깃발: 막대의 가운데, 너비, 길이
const TOWER := [Vector3(-5.6, 8.05, 30.50), 1.5, 3.95]
## 작은 깃발: [막대의 가운데, 보는 쪽(라디안), 너비, 길이]
const SMALL := [[Vector3(-1.86, 2.30, 8.86), 0.0, 0.36, 1.2], [Vector3(1.86, 2.30, 8.86), 0.0, 0.36, 1.2], [Vector3(-3.27, 3.05, -25.55), PI, 0.50, 1.55], [Vector3(0.92, 3.05, -25.55), PI, 0.50, 1.55], [Vector3(-3.27, 3.05, -24.44), 0.0, 0.50, 1.55]]
const SENTRIES := [["city25", Vector3(-2.35, 0, 9.35), Vector3(0, 0, 20.0)], ["city27", Vector3(2.35, 0, 9.35), Vector3(0, 0, 20.0)]]
const RISE := 7.0

static var here: Banners

var _big: Node3D
var _cloths: Array[Node3D] = []
var _guards: Array[Sentry] = []
var _side := ""
var _spear: Polearm
var _check := 0.0


func _ready() -> void:
	name = "Banners"
	here = self
	Flags.changed.connect(_keep)
	_keep()


func _exit_tree() -> void:
	if here == self:
		here = null


## 병사들은 깃발이 걸린 다음 날부터 선다
func _process(delta: float) -> void:
	_check -= delta
	if _check > 0.0:
		return
	_check = 2.0
	if _side == "red" and _guards.is_empty() and Day.count > Flags.hung:
		_post_guards()


func _keep() -> void:
	if not is_inside_tree():
		return
	_arm_kaspar()
	for vote: Vote in get_tree().get_nodes_in_group("vote"):
		if vote.holds_flag:            # 다 모인 앞에서 올릴 때까지 기다린다
			return
	var now: String = Flags.side if Flags.stage == "done" else ""
	if now == _side:
		return
	_side = now
	for cloth in _cloths:
		cloth.queue_free()
	_cloths.clear()
	for guard in _guards:
		guard.queue_free()
	_guards.clear()
	if _big != null:
		_big.queue_free()
		_big = null
	if now == "":
		return
	_big = hang(now, TOWER[1], TOWER[2])
	add_child(_big)
	_big.position = TOWER[0]
	for one: Array in SMALL:
		var cloth := hang(now, one[2], one[3])
		add_child(cloth)
		cloth.position = one[0]
		cloth.rotation.y = one[1]
		_cloths.append(cloth)


func _post_guards() -> void:
	for one: Array in SENTRIES:
		var guard := Sentry.new(one[0], one[1], one[2])
		_guards.append(guard)
		add_child(guard)


## 깃발 하나와 그것을 매단 막대. 막대의 가운데가 원점이고 +z를 본다
static func hang(side: String, wide: float, long: float) -> Node3D:
	var look: Array = LOOKS[side]
	var root := Node3D.new()
	var cloth := MeshInstance3D.new()
	cloth.name = "cloth"
	cloth.mesh = _sheet(wide, long)
	var paint := ShaderMaterial.new()
	paint.shader = load("res://events/shaders/banner.gdshader")
	paint.set_shader_parameter("weave", load("res://inn/textures/linen.webp"))
	paint.set_shader_parameter("field", Vector3(look[0].r, look[0].g, look[0].b))
	paint.set_shader_parameter("thread", Vector3(look[1].r, look[1].g, look[1].b))
	paint.set_shader_parameter("crest", look[2])
	paint.set_shader_parameter("worn", look[3])
	paint.set_shader_parameter("tall", long / wide)
	cloth.material_override = paint
	cloth.extra_cull_margin = 0.6
	root.add_child(cloth)
	var pole := MeshInstance3D.new()
	var wood := CylinderMesh.new()
	wood.top_radius = 0.030
	wood.bottom_radius = 0.030
	wood.height = wide + 0.30
	wood.radial_segments = 8
	wood.rings = 1
	pole.mesh = wood
	pole.material_override = Banners.wood(Vector3(0.05, wood.height, 0.05), wide)
	pole.rotation.z = PI / 2
	root.add_child(pole)
	return root


## 결이 긴 쪽으로 뻗은 나무
static func wood(size: Vector3, seed: float) -> ShaderMaterial:
	var paint := ShaderMaterial.new()
	paint.shader = load("res://events/shaders/prop.gdshader")
	var way := size.max_axis_index()
	var stretch := Vector3.ONE * 70.0
	stretch[way] = 3.5
	paint.set_shader_parameter("stretch", stretch)
	paint.set_shader_parameter("seed", seed)
	return paint


static func _sheet(wide: float, long: float) -> ArrayMesh:
	var made := SurfaceTool.new()
	made.begin(Mesh.PRIMITIVE_TRIANGLES)
	var across := 14
	var down := 20
	for j in down + 1:
		for i in across + 1:
			var uv := Vector2(float(i) / across, float(j) / down)
			made.set_uv(uv)
			made.set_normal(Vector3.BACK)
			made.add_vertex(Vector3((uv.x - 0.5) * wide, -uv.y * long, 0.035))
	for j in down:
		for i in across:
			var a := j * (across + 1) + i
			for k: int in [a, a + 1, a + across + 1, a + 1, a + across + 2, a + across + 1]:
				made.add_index(k)
	return made.commit()


## 다 모인 앞에서 깃발을 줄로 끌어 올린다
func raise() -> void:
	_keep()
	if _big == null:
		return
	var top: Vector3 = TOWER[0]
	var cloth: MeshInstance3D = _big.get_node("cloth")
	_big.position.y = float(TOWER[2]) + 0.35
	cloth.material_override.set_shader_parameter("hoist", 1.0)
	var climb := create_tween()
	climb.tween_property(_big, "position:y", top.y, RISE).set_trans(Tween.TRANS_SINE)
	climb.tween_method(func(much: float) -> void: cloth.material_override.set_shader_parameter("hoist", much), 1.0, 0.0, 2.5)


## 붉은 깃발 아래서 카스파는 창을 들고 종탑 밑에 선다
func _arm_kaspar() -> void:
	var talk := get_tree().get_first_node_in_group("kaspar") as PersonTalk
	if talk == null:
		get_tree().create_timer(1.0).timeout.connect(_arm_kaspar)
		return
	var errand := talk.owner.get_node("Errand") as ResidentErrand
	if errand == null or not errand.is_set():
		get_tree().create_timer(1.0).timeout.connect(_arm_kaspar)
		return
	var day: Array = Flags.day_of("kaspar", Resident.spec("kaspar").day)
	if errand.day != day:
		errand.day = day
		errand._index = 0
		if errand.doing == "day" and errand.guest == null:
			errand._visit(0)
	if Flags.is_red() and _spear == null:
		_spear = Polearm.new()
		_spear.setup(errand._body)
		_spear.when = func() -> bool: return (errand.guest is Defender or errand.doing == "day" and not errand._going) and not errand._talk.harm.is_out()
		errand._body.add_child(_spear)
	elif not Flags.is_red() and _spear != null:
		_spear.queue_free()
		_spear = null
