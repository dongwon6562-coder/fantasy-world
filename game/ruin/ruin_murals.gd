class_name RuinMurals
extends Node3D
## 홀의 남쪽 벽에 새긴 돋을새김 세 폭. 사람과 고블린과 트롤이 함께 살던 나라가 있었다는, 아무도 기억하지 않는 이야기다.
## 불을 비추고 가까이서 보면 한마디 떠올리고 수첩에 적는다. 만드는 법은 art/lore/README.md

const WIDE := Vector2(2.7, 1.8)
const WALL := -108.55            ## 벽 앞에서 조금 나온 자리의 z
const TALL := -8.62              ## 가운데의 높이
## [이름, 가운데의 x, 떠올리는 말]. 벽을 보고 서면 왼쪽부터 차례다
const SCENES := [
	["build", -31.35, "사람과 고블린과 트롤이 함께 돌을 들어 올린다. 이곳을 지은 이들일까?"],
	["feast", -34.95, "뿔 있는 이와 뿔 없는 이가 한 상에서 잔을 부딪친다. 웃고 있다."],
	["erased", -38.55, "손을 잡고 선 다섯. 누군가 얼굴만 골라 정으로 쪼아 냈다."],
]

var _ruin: Ruin
var _wait := 0.0


func _init(ruin: Ruin) -> void:
	_ruin = ruin


func _ready() -> void:
	name = "Murals"
	var sheet := PlaneMesh.new()
	sheet.size = WIDE
	sheet.orientation = PlaneMesh.FACE_Z
	sheet.subdivide_width = 118
	sheet.subdivide_depth = 78
	for i in SCENES.size():
		var stone := _ruin.surface("stone").duplicate() as ShaderMaterial
		stone.shader = load("res://ruin/shaders/relief.gdshader")
		stone.set_shader_parameter("relief_tex", load("res://ruin/textures/relief.webp"))
		stone.set_shader_parameter("scene", float(i))
		var node := MeshInstance3D.new()
		node.mesh = sheet
		node.material_override = stone
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.position = Vector3(SCENES[i][1], TALL, WALL)
		node.rotation.y = PI
		node.visibility_range_end = 30.0
		add_child(node)


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 0.4
	var player := get_tree().get_first_node_in_group("player")
	if player == null or not Ruin.holds(player.global_position):
		return
	for scene: Array in SCENES:
		var at := Vector3(scene[1], TALL, WALL)
		if player.global_position.distance_to(at) < 4.2 and player.facing(at) > 0.88 and _is_lit(at) and Lore.read_wall(scene[0]):
			get_tree().call_group("notice", "tell", scene[2])
			_wait = 6.0
			return


## 빛 마법이나 켜진 화로가 가까이 있는가
func _is_lit(at: Vector3) -> bool:
	var finds: RuinFinds = get_node("../Finds")
	for i in finds.lit.size():
		var fire: Array = _ruin.plan.braziers[i]
		if finds.lit[i] and Vector3(fire[0], fire[1] + 1.0, fire[2]).distance_to(at) < 5.0:
			return true
	var orb := LightSpell.now
	return orb.w > 0.1 and Vector3(orb.x, orb.y, orb.z).distance_to(at) < 6.0
