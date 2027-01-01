class_name GiantBody
extends BanditBody
## 언덕 거인과 무덤의 거인의 몸. 사람의 뼈대와 몸놀림을 그대로 쓰되 통째로 키우고, 시간을 늦춰 무겁게 움직인다.
## 거인이 걸친 것과 뼈는 art/windfolk/giant_wear.py가 만든다.

const SLOW := 1.9                ## 휘두르기가 사람보다 이만큼 느리다
const MAKES := {
	"hill": {model = "hillgiant", big = 4.0, arm = "log", grip = -0.16},
	"barrow": {model = "barrow", big = 4.55, arm = "maul", grip = -0.20},
}
const ROCK := 2.7

static var _arms: Node

var stomp := 0.0
var awake := 1.0                 ## 무덤의 거인: 뼈 속의 불
var hurt := 0.0
var _make := {}
var _skin: ShaderMaterial
var _stomping := -1.0


func _init(kind := "hill") -> void:
	_make = MAKES[kind]


func big() -> float:
	return _make.big


func _book() -> Dictionary:
	var made: Dictionary = BANDITS.chief.duplicate(true)
	made.erase("big")
	made.shapes = [_make.model]
	made.off = _make.grip
	made.quick = 1.0
	made.stout = 6.0
	made.unit = 20.0
	made.far = 220.0
	made.low = 0.03
	made.swings["pound"] = made.swings.leap.duplicate(true)
	made.hits["pound"] = made.hits.leap
	made.twist["pound"] = made.twist.leap
	made.swings["throw"] = [[0.0, READY_GREAT[0], READY_GREAT[1]], [0.5, Vector3(-0.34, 0.98, 0.16), Vector3(-0.30, 0.35, 0.88)], [0.76, Vector3(-0.34, 0.98, 0.16), Vector3(-0.30, 0.35, 0.88)], [0.9, Vector3(-0.38, 0.94, 0.06), Vector3(-0.40, 0.25, 0.88)], [1.1, Vector3(-0.38, 0.94, 0.06), Vector3(-0.40, 0.25, 0.88)], [1.5, READY_GREAT[0], READY_GREAT[1]]]
	made.hits["throw"] = 0.86
	made.twist["throw"] = Vector3(24, -20, 0)
	made.swings["stomp"] = [[0.0, READY_GREAT[0], READY_GREAT[1]], [0.35, Vector3(-0.30, 1.22, 0.22), Vector3(-0.55, 0.72, 0.30)], [0.55, Vector3(-0.31, 1.24, 0.20), Vector3(-0.55, 0.72, 0.28)], [0.70, Vector3(-0.28, 1.06, 0.30), Vector3(-0.50, 0.66, 0.50)], [0.9, Vector3(-0.28, 1.06, 0.30), Vector3(-0.50, 0.66, 0.50)], [1.3, READY_GREAT[0], READY_GREAT[1]]]
	made.hits["stomp"] = 0.68
	made.twist["stomp"] = Vector3(10, 0, 0)
	for kind: String in made.swings:
		made.hits[kind] *= SLOW if kind != "throw" else 1.0
		if kind != "throw":                 # 던지는 왼팔의 시각은 GoblinBody에 적혀 있다
			for beat: Array in made.swings[kind]:
				beat[0] *= SLOW
	return {"chief": made}


func _shape_of(_look: float) -> String:
	shape = _make.model
	return shape


func _poses(_shape: String) -> String:
	return "hillgiant"


func _dress(model: Node3D, name_: String) -> void:
	_skin = RisenBody.matter("blue", 0.42)
	if _make.model == "barrow":
		_skin.set_shader_parameter("dye", Vector3(0.060, 0.030, 0.024))
		_skin.set_shader_parameter("fire", Vector3(0.20, 0.85, 0.62))
		_skin.set_shader_parameter("awake", 1.0)
		for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			mesh.material_override = _skin
			mesh.visibility_range_end = 420.0
		return
	_skin.set_shader_parameter("pelt", Vector3(3.6, 3.5, 3.4))
	PersonLook.dress(model, name_)
	var skeleton: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
	var worn: Node3D = load("res://wind/models/hillgear.glb").instantiate()
	var gear: MeshInstance3D = worn.find_children("gear", "MeshInstance3D", true, false)[0]
	gear.owner = null
	gear.get_parent().remove_child(gear)
	worn.free()
	skeleton.add_child(gear)
	gear.skeleton = NodePath("..")
	gear.material_override = _skin
	gear.set_meta("gear", true)


func _clad(model: Node3D) -> void:
	if _make.model == "barrow":
		return
	PersonLook.lighten(model, shape)
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):       # 몸집만큼 멀리서도 보인다
		mesh.visibility_range_begin *= big()
		mesh.visibility_range_end *= big()
		mesh.visibility_range_begin_margin *= big()
		mesh.visibility_range_end_margin *= big()
		if mesh.has_meta("gear"):
			mesh.visibility_range_end = 420.0


func _make_held() -> Node3D:
	if _arms == null:
		_arms = load("res://wind/models/giantarms.glb").instantiate()
	var out := Node3D.new()
	var part := MeshInstance3D.new()
	part.mesh = (_arms.get_node(_make.arm) as MeshInstance3D).mesh
	part.material_override = _skin
	part.set_instance_shader_parameter("lie", 1.0)
	out.add_child(part)
	return out


func setup(_kind_: String, _holds: String, look: float) -> void:
	super("chief", "great", look)
	scale = Vector3.ONE * big()
	body.walk = GiantWalk.new(get_parent(), body, PersonPoses.of("hillgiant"), big(), 0.52)
	body.walk.quick = _kind.quick
	if _make.model == "hillgiant":          # 몸에 견주어 머리가 작고 손발이 크다
		var bones := body.skeleton
		for part: Array in [["head", 0.86], ["left_hand", 1.16], ["right_hand", 1.16], ["left_foot", 1.12], ["right_foot", 1.12]]:
			bones.set_bone_pose_scale(bones.find_bone(part[0]), Vector3.ONE * part[1])
	for mesh: GeometryInstance3D in _held.find_children("*", "MeshInstance3D", true, false):
		mesh.visibility_range_end = 420.0


func giant_walk() -> GiantWalk:
	return body.walk as GiantWalk


func _process(delta: float) -> void:
	super(delta)
	hurt = move_toward(hurt, 0.0, delta * 3.0)
	_skin.set_shader_parameter("hurt", hurt)
	if _make.model == "barrow":
		_skin.set_shader_parameter("awake", awake)
	if _stone != null:
		_stone.scale = Vector3.ONE * ROCK
	var up := 0.0
	var ahead := 0.0
	if _swing == "stomp":
		var beat: float = _kind.hits.stomp
		up = smoothstep(0.10 * beat, 0.62 * beat, _time) * (1.0 - smoothstep(0.84 * beat, beat, _time))
		ahead = smoothstep(0.3 * beat, 0.9 * beat, _time) * (1.0 - smoothstep(beat * 1.25, beat * 1.8, _time))
	if giant_walk() != null:
		giant_walk().stomp = up
		giant_walk().stomp_ahead = ahead
	if _swing == "throw":
		body.grasp.erase("left")


func lean() -> void:
	super()
	var rest: Dictionary = body._rest_pose
	rest.neck += Vector3(13.0 * guard, 0, 0)        # 작은 사람을 내려다본다
	body.walk.low += 0.30 * _knelt                  # 무릎이 꺾이면 머리가 사람의 칼이 닿는 데까지 내려온다
	rest.spine_1 += Vector3(34.0 * _knelt, 0, 0)
	rest.neck -= Vector3(20.0 * _knelt, 0, 0)


func study(kind: String, time: float, ready := 1.0) -> void:
	guard = ready
	if kind != "stand":
		_swing = kind
		_time = time
		_hit = time > _kind.hits[kind]
