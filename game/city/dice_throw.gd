class_name DiceThrow
extends Node3D
## 주사위 네 개. 앞의 둘은 플레이어가, 뒤의 둘은 에곤이 던진다. 상 위에서 두 번 튀고 정해진 눈을 위로 하고 멈춘다.

signal settled

const SIDE := 0.021
const STAY := 14.0               ## 던진 주사위가 상에 남아 있는 시간
## 눈마다 그 면이 보는 쪽. 마주 보는 면의 합은 7이다
const FACES := {1: Vector3.UP, 6: Vector3.DOWN, 2: Vector3.BACK, 5: Vector3.FORWARD, 3: Vector3.RIGHT, 4: Vector3.LEFT}
const PIPS := {1: [[1, 1]], 2: [[0, 0], [2, 2]], 3: [[0, 0], [1, 1], [2, 2]], 4: [[0, 0], [2, 0], [0, 2], [2, 2]], 5: [[0, 0], [2, 0], [1, 1], [0, 2], [2, 2]], 6: [[0, 0], [0, 1], [0, 2], [2, 0], [2, 1], [2, 2]]}
const TILE := 32

static var _mesh: ArrayMesh
static var _look: ShaderMaterial

var _voice := AudioStreamPlayer3D.new()


func _ready() -> void:
	_voice.stream = load("res://home/sounds/knock.ogg")
	_voice.unit_size = 1.2
	add_child(_voice)


## 네 눈과 두 사람의 자리
func throw(eyes: Array, mine: Vector3, his: Vector3) -> void:
	get_tree().call_group("dice", "queue_free")      # 앞 판의 주사위를 거둔다
	add_to_group("dice")
	if _mesh == null:
		_make()
	for i in 4:
		var die := MeshInstance3D.new()
		die.mesh = _mesh
		die.material_override = _look
		die.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(die)
		var from: Vector3 = (mine if i < 2 else his) - global_position
		from.y = 0.0
		from = from.normalized() * 0.26
		var side := Vector3(-from.z, 0, from.x).normalized()
		var to := from * 0.22 + side * ((i % 2) * 0.060 - 0.030 + randf_range(-0.012, 0.012))
		die.visible = false
		_roll(die, from + side * 0.02 * (i % 2) + Vector3.UP * 0.13, to + Vector3.UP * SIDE * 0.5, eyes[i], 0.0 if i < 2 else 0.9)
	await get_tree().create_timer(2.1).timeout
	settled.emit()
	await get_tree().create_timer(STAY).timeout
	queue_free()


func _roll(die: MeshInstance3D, from: Vector3, to: Vector3, eye: int, late: float) -> void:
	var rest := Basis(Vector3.UP, randf() * TAU) * _upward(FACES[eye])
	var axis := (Vector3.UP.cross(to - from).normalized() + Vector3(randf(), randf(), randf()) * 0.4).normalized()
	var tween := create_tween()
	tween.tween_interval(late + randf() * 0.06)
	tween.tween_callback(die.show)
	tween.tween_method(func(t: float) -> void:
		var flat := from.lerp(to, ease(t, 0.55))
		var hop := lerpf(from.y - to.y, 0.0, (t / 0.34) ** 2) if t < 0.34 else sin((t - 0.34) / 0.34 * PI) * 0.035 if t < 0.68 else sin((t - 0.68) / 0.32 * PI) * 0.008
		die.position = Vector3(flat.x, to.y + hop, flat.z)
		die.basis = Basis(axis, (1.0 - ease(t, 0.5)) * 15.0) * rest, 0.0, 1.0, 0.95)
	for beat: float in [0.34, 0.68]:
		get_tree().create_timer(late + beat * 0.95).timeout.connect(_knock.bind(1.9 if beat < 0.5 else 2.3))


func _knock(pitch: float) -> void:
	_voice.pitch_scale = pitch * randf_range(0.92, 1.08)
	_voice.volume_db = -10.0
	_voice.play()


## 그 면이 위를 보게 하는 돌림
static func _upward(face: Vector3) -> Basis:
	if face == Vector3.UP:
		return Basis.IDENTITY
	if face == Vector3.DOWN:
		return Basis(Vector3.RIGHT, PI)
	return Basis(face.cross(Vector3.UP).normalized(), PI / 2.0)


static func _make() -> void:
	var picture := Image.create_empty(TILE * 6, TILE, true, Image.FORMAT_RGB8)
	picture.fill(Color(0.80, 0.74, 0.60))      # 뼈로 깎은 주사위
	for eye: int in PIPS:
		for pip: Array in PIPS[eye]:
			var middle := Vector2(7.5 + pip[0] * 8.5, 7.5 + pip[1] * 8.5)
			for y in TILE:
				for x in TILE:
					var dark := smoothstep(3.6, 2.6, Vector2(x, y).distance_to(middle))
					if dark > 0.0:
						var at := Vector2i((eye - 1) * TILE + x, y)
						picture.set_pixelv(at, picture.get_pixelv(at).lerp(Color(0.10, 0.06, 0.04), dark))
	picture.generate_mipmaps()
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for eye: int in FACES:
		var out: Vector3 = FACES[eye]
		var u := Vector3.RIGHT if absf(out.x) < 0.5 else Vector3.BACK
		var v := out.cross(u)
		for corner: Vector2 in [Vector2(0, 0), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0), Vector2(0, 1), Vector2(1, 1)]:
			tool.set_normal(out)
			tool.set_uv(Vector2((eye - 1 + lerpf(0.02, 0.98, corner.x)) / 6.0, corner.y))
			tool.add_vertex((out + u * (corner.x * 2.0 - 1.0) + v * (corner.y * 2.0 - 1.0)) * SIDE * 0.5)
	tool.generate_tangents()
	_mesh = tool.commit()
	_look = ShaderMaterial.new()
	_look.shader = load("res://kitchen/shaders/prop.gdshader")
	_look.set_shader_parameter("albedo_tex", ImageTexture.create_from_image(picture))
	_look.set_shader_parameter("detail_tex", load("res://alley/textures/plaster_n.webp"))
	_look.set_shader_parameter("normal_depth", 0.1)
