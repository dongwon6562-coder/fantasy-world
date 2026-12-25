class_name Memorials
extends Node3D
## 떠난 사람이 늘 서 있던 자리에 이웃들이 꽃과 초를 놓는다. 밤이면 촛불이 켜진다.

const PLACES := {
	"baker": Vector3(-1.05, 0, -8.75), "neighbor": Vector3(1.05, 0, -3.3), "innkeeper": Vector3(-2.75, 0, -34.2), "helga": Vector3(5.0, 0, 12.6),
	"linet": Vector3(5.75, 0, 17.5), "gunter": Vector3(5.2, 0, 24.45), "finn": Vector3(-1.9, 0, 28.6), "berta": Vector3(-5.7, 0, 21.5), "lothar": Vector3(-3.2, 0, 28.9),
}
const WORDS := {
	"baker": "오토를 기리는 꽃이다. 누군가 빵 한 조각을 곁에 두고 갔다.", "neighbor": "마르타를 기리는 꽃이다. 저녁마다 여기서 쉬곤 했다.", "innkeeper": "브루노를 기리는 꽃이다. 촛농이 아직 따뜻하다.",
	"helga": "헬가를 기리는 꽃이다. 가판은 조용하다.", "linet": "리네트를 기리는 꽃이다. 꽃을 묶은 끈의 매듭이 곱다.", "gunter": "군터를 기리는 꽃이다. 아무 말도 적혀 있지 않다.",
	"finn": "핀을 기리는 꽃이다. 가장 키가 작은 초가 끝까지 타고 있다.", "berta": "베르타 할머니를 기리는 꽃이다. 약초 냄새가 난다.", "lothar": "로타르를 기리는 꽃이다. 종탑 앞이 비어 있다.",
}
const WICKS := [Vector3(0.19, 0.139, -0.10), Vector3(0.245, 0.094, -0.03), Vector3(0.135, 0.069, -0.155)]
const LIT := 0.25                ## 이만큼 어두우면 초를 켠다

var _flames: Array[Node3D] = []
var _laid := {}


func _ready() -> void:
	Village.buried.connect(_lay_all)
	_lay_all.call_deferred()


func _process(_delta: float) -> void:
	for flame in _flames:
		flame.visible = Day.night > LIT


func _lay_all() -> void:
	await get_tree().physics_frame   # 땅이 놓인 다음에 높이를 잰다
	if not is_inside_tree():
		return
	for who: String in Village.graves:
		if not _laid.has(who):
			_lay(who)


func _lay(who: String) -> void:
	_laid[who] = true
	var at: Vector3 = PLACES[who]
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3(0, 0.9, 0), at + Vector3(0, -4, 0)))
	var gift: Node3D = load("res://people/models/memorial.glb").instantiate()
	add_child(gift)
	PersonLook.dress(gift, "memorial")
	gift.global_position = (hit.position if hit else at) + Vector3(0, 0.004, 0)
	gift.rotation.y = float(hash(who) % 628) / 100.0
	if hit:   # 돌바닥의 기울기를 따른다
		gift.global_basis = Basis(Quaternion(Vector3.UP, hit.normal)) * gift.global_basis
	var material := ShaderMaterial.new()
	material.shader = load("res://bakery/shaders/flame.gdshader")
	material.set_shader_parameter("speed", 0.8)
	material.set_shader_parameter("strength", 2.0)
	var quad := QuadMesh.new()
	quad.center_offset = Vector3(0, 0.5, 0)
	for wick: Vector3 in WICKS:
		var flame := MeshInstance3D.new()
		flame.mesh = quad
		flame.material_override = material
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		flame.position = wick
		flame.scale = Vector3(0.020, 0.042, 0.020)
		gift.add_child(flame)
		_flames.append(flame)
	var glow := OmniLight3D.new()    # 촛불이 꽃과 돌바닥을 비춘다
	glow.position = Vector3(0.10, 0.24, -0.02)
	glow.light_color = Color(1.0, 0.60, 0.27)
	glow.light_energy = 0.55
	glow.omni_range = 1.9
	glow.omni_attenuation = 1.3
	glow.distance_fade_enabled = true
	glow.distance_fade_begin = 14.0
	glow.distance_fade_length = 4.0
	gift.add_child(glow)
	_flames.append(glow)
	for mesh: GeometryInstance3D in gift.find_children("*", "MeshInstance3D", true, false):
		mesh.visibility_range_end = 26.0
	var spot := Spot.new(Vector3(0, 0.1, 0), 2.2, func() -> String: return "꽃 살펴보기")
	spot.used.connect(func() -> void: get_tree().call_group("notice", "tell", WORDS[who]))
	gift.add_child(spot)
