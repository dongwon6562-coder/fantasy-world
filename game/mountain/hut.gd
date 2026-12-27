class_name MountainHut
extends Node3D
## 목동의 산막. 바람을 피하고, 불을 피우고, 짚자리에서 잘 수 있다. 좌표는 산막에서 본 자리다.

const HEARTH := Vector3(0, 0.10, 0.15)
const WALL := 0.62               ## 안에서 바람 소리가 막히는 정도
const BURNS := 420.0             ## 불이 타는 시간(초)

var _left := 0.0
var _time := 0.0
var _inside := false
var _flames := Node3D.new()
var _lamp := OmniLight3D.new()
var _crackle := AudioStreamPlayer3D.new()


func _ready() -> void:
	transform = Transform3D(Basis(Vector3.UP, MountainThings.HUT_WAY), MountainThings.HUT)
	var bed := Room.new()
	bed.pillow = Vector3(-1.52, 0.02, -0.93)
	bed.bedside = Vector3(-1.05, 0.08, -0.12)
	bed.window = Vector3(0, 1.3, 1.9)
	bed.middle = Vector3(-0.95, 0.40, -0.93)
	bed.gaze = Vector3(0.9, 0.30, 0.5)
	bed.lying = 0.58
	bed.is_inn = false
	bed.words = "짚자리에서 자기"
	add_child(bed)
	var spot := Spot.new(HEARTH + Vector3(0, 0.25, 0), 2.0, func() -> String: return "장작에 불 붙이기" if _left <= 0.0 else "")
	spot.used.connect(kindle)
	add_child(spot)
	_build_fire()


static func holds(at: Vector3) -> bool:
	if absf(at.x - MountainThings.HUT.x) > 4.0 or absf(at.z - MountainThings.HUT.z) > 4.0:
		return false
	var own := Transform3D(Basis(Vector3.UP, MountainThings.HUT_WAY), MountainThings.HUT).affine_inverse() * at
	return absf(own.x) < 1.95 and own.z > -1.5 and own.z < 1.55 and own.y > -0.8 and own.y < 2.4


func kindle() -> void:
	_left = BURNS
	_crackle.play()
	get_tree().call_group("notice", "tell", "마른 장작에 불이 붙었다. 손끝이 녹는다.")


func is_lit() -> bool:
	return _left > 0.0


func _process(delta: float) -> void:
	var player: Node3D = get_tree().get_first_node_in_group("player")
	if player == null:
		return
	var inside := holds(player.global_position)
	if inside != _inside:
		_inside = inside
		get_tree().call_group("outside", "tell", "hut", false, WALL if inside else 0.0)
	_time += delta
	_left = maxf(_left - delta * Day.hurry, 0.0)
	var strong := smoothstep(0.0, 40.0, _left)
	_flames.visible = strong > 0.0
	_lamp.visible = strong > 0.0
	if strong <= 0.0:
		_crackle.stop()
		return
	_flames.scale = Vector3.ONE * lerpf(0.4, 1.0, strong)
	_lamp.light_energy = 1.5 * strong * (0.88 + 0.14 * sin(_time * 17.0) * sin(_time * 9.3))
	if inside:                       # 불가에 있으면 몸이 빨리 낫는다
		player.wounds.heal(delta / 90.0)


func _build_fire() -> void:
	_flames.position = HEARTH
	add_child(_flames)
	var quad := QuadMesh.new()
	quad.center_offset = Vector3(0, 0.5, 0)
	var flame := ShaderMaterial.new()
	flame.shader = load("res://bakery/shaders/flame.gdshader")
	flame.set_shader_parameter("speed", 1.1)
	flame.set_shader_parameter("strength", 2.4)
	for i in 3:
		var tongue := MeshInstance3D.new()
		tongue.mesh = quad
		tongue.material_override = flame
		tongue.position = [Vector3.ZERO, Vector3(-0.11, -0.02, 0.07), Vector3(0.10, -0.02, -0.06)][i]
		tongue.scale = Vector3(0.40, 0.58, 1.0) * [1.0, 0.72, 0.78][i]
		tongue.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_flames.add_child(tongue)
	_lamp.light_color = Color(1.0, 0.56, 0.24)
	_lamp.omni_range = 5.0
	_lamp.omni_attenuation = 1.2
	_lamp.position = HEARTH + Vector3(0, 0.75, 0)
	add_child(_lamp)
	_crackle.stream = load("res://bakery/sounds/fire.ogg")
	(_crackle.stream as AudioStreamOggVorbis).loop = true
	_crackle.unit_size = 2.2
	_crackle.max_distance = 16.0
	_crackle.position = HEARTH + Vector3(0, 0.3, 0)
	add_child(_crackle)
