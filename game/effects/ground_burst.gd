class_name GroundBurst
extends Node3D
## 땅에서 줄지어 솟는 것들: 얼음 가시(ice), 돌기둥(stone), 푸른 돌(blue). 앞으로 하나씩 솟고, 솟는 순간에만 다치게 한다.
## 플레이어의 "얼음 가시"와 "땅 뒤엎기", 서리지네와 돌지기의 공격이 함께 쓴다.

const STEP := 1.05               ## 솟는 자리 사이
const EACH := 0.055              ## 다음 자리가 솟을 때까지
const RISE := 0.13
const LAST := 1.5
const SINK := 0.7

signal struck(at: Vector3)       ## 한 자리가 솟았다

var kind := "ice"
var wide := 1.3                  ## 솟은 자리에서 이만큼 안에 있으면 맞는다
var tall := 1.0

var _spots: Array[Vector3] = []
var _made := 0
var _time := 0.0
var _groups: Array[Node3D] = []
var _dust := CPUParticles3D.new()
var _sound := AudioStreamPlayer3D.new()

static var _shapes := {}
static var _looks := {}


## from에서 way 쪽으로 count개를 세운다. 벽을 만나면 거기서 그친다
static func line(parent: Node, from: Vector3, way: Vector3, count: int, what: String, size := 1.0, but: Array[RID] = []) -> GroundBurst:
	var made := GroundBurst.new()
	var skip := but.duplicate()
	made.kind = what
	made.tall = size
	parent.add_child(made)
	way = (way * Vector3(1, 0, 1)).normalized()
	for beast: Node3D in made.get_tree().get_nodes_in_group("beasts"):      # 상대의 몸은 벽이 아니다
		if beast.visible and beast.global_position.distance_to(from) < count * STEP + 5.0:
			for body: CollisionObject3D in beast.find_children("*", "CollisionObject3D", true, false):
				skip.append(body.get_rid())
	var space := made.get_world_3d().direct_space_state
	var at := from
	for i in count:
		var next := at + way * STEP * (1.35 if i == 0 else 1.0)
		var wall := PhysicsRayQueryParameters3D.create(at + Vector3(0, 0.7, 0), next + Vector3(0, 0.7, 0), 1)
		wall.exclude = skip
		if space.intersect_ray(wall):
			break
		var down := PhysicsRayQueryParameters3D.create(next + Vector3(0, 1.4, 0), next - Vector3(0, 2.2, 0), 1)
		down.exclude = skip
		var hit := space.intersect_ray(down)
		if hit.is_empty():
			break
		at = hit.position
		made._spots.append(at + way.cross(Vector3.UP) * randf_range(-0.22, 0.22))
	made.global_position = from
	return made


## 솟는 자리에 서 있던 사람을 한 번 다치게 한다. 적이 보낸 것에만 쓴다
func catches(player: Node3D, much: float, by: String, foe: Node3D) -> void:
	var done := [false]
	struck.connect(func(at: Vector3) -> void:
		var gap := player.global_position - at
		player.quake(0.018 * clampf(1.4 - gap.length() / 8.0, 0.0, 1.0))
		if not done[0] and Vector2(gap.x, gap.z).length() < wide * 0.72 and absf(gap.y) < 1.1:
			done[0] = true
			player.wounds.hurt(much, at + Vector3(0, 0.6, 0), by, foe if is_instance_valid(foe) else null)
			player.throw_self((gap * Vector3(1, 0, 1)).normalized(), 5.0))


func _ready() -> void:
	_sound.unit_size = 7.0
	_sound.max_distance = 50.0
	add_child(_sound)
	_dust.emitting = false
	_dust.one_shot = false
	_dust.amount = 48
	_dust.angle_max = 360.0
	_dust.lifetime = 0.9
	_dust.local_coords = false
	_dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_dust.emission_sphere_radius = 0.5
	_dust.direction = Vector3.UP
	_dust.spread = 50.0
	_dust.gravity = Vector3(0, -5.0, 0)
	_dust.initial_velocity_min = 1.5
	_dust.initial_velocity_max = 4.5
	_dust.scale_amount_min = 0.4
	_dust.scale_amount_max = 1.6
	_dust.color = Color(0.82, 0.93, 1.0) if kind == "ice" else Color(0.50, 0.46, 0.40)
	_dust.color_ramp = Speck.fade([[0.0, 0.0], [0.08, 0.50], [1.0, 0.0]])
	_dust.mesh = Speck.puff(0.62)
	add_child(_dust)


func _process(delta: float) -> void:
	_time += delta
	while _made < _spots.size() and _time > _made * EACH:
		_rise(_spots[_made], _made)
		_made += 1
	_dust.emitting = _made < _spots.size()
	for i in _groups.size():
		var age := _time - i * EACH
		var group := _groups[i]
		var up := smoothstep(0.0, RISE, age) + 0.12 * sin(clampf(age / RISE, 0.0, 2.0) * PI * 0.5) * exp(-age * 9.0)
		var gone := smoothstep(LAST, LAST + SINK, age)
		group.scale = Vector3(1.0, maxf(up * (1.0 - gone), 0.01), 1.0)
		group.visible = gone < 1.0
	if _time > _spots.size() * EACH + LAST + SINK + 0.6:
		queue_free()


func _rise(at: Vector3, nth: int) -> void:
	var group := Node3D.new()
	add_child(group)
	group.global_position = at - Vector3(0, 0.06, 0)
	group.rotation.y = randf() * TAU
	group.scale.y = 0.01
	var size := tall * lerpf(0.75, 1.25, clampf(nth / 7.0, 0.0, 1.0))
	for i in 5:
		var one := MeshInstance3D.new()
		one.mesh = shape(kind, i % 3)
		one.material_override = look(kind)
		var turn := i * 1.31
		one.position = Vector3(cos(turn), 0, sin(turn)) * (0.0 if i == 0 else 0.26) * size - Vector3(0, 0.16 * size * float(i > 0), 0)
		one.rotation = Vector3(sin(turn) * 0.42, turn, -cos(turn) * 0.42) * float(i > 0)
		one.scale = Vector3.ONE * size * (1.0 if i == 0 else randf_range(0.45, 0.70))
		one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		group.add_child(one)
	_groups.append(group)
	_dust.global_position = at + Vector3(0, 0.3, 0)
	if nth % 2 == 0:
		_sound.global_position = at
		_sound.stream = load("res://player/ice_burst.ogg" if kind == "ice" else "res://guild/sounds/slam.ogg")
		_sound.pitch_scale = randf_range(1.15, 1.45)
		_sound.volume_db = -5.0
		_sound.play()
	struck.emit(at)


## 솟는 것 하나. 얼음은 여섯모 결정, 돌은 모난 기둥이다
static func shape(what: String, nth: int) -> Mesh:
	var key := "%s%d" % [what if what in ["ice", "root"] else "stone", nth]
	if _shapes.has(key):
		return _shapes[key]
	var dice := RandomNumberGenerator.new()
	dice.seed = 31 + nth
	var sharp := what == "ice"
	var sides := 6 if sharp else 5
	var rings := [[0.0, 0.17], [0.55, 0.135], [0.98, 0.05], [1.18, 0.0]] if sharp else [[0.0, 0.26], [0.42, 0.24], [0.86, 0.17], [1.02, 0.05], [1.04, 0.0]]
	if what == "root":                # 땅을 뚫고 나온 뿌리: 가늘고 끝이 휘었다
		sides = 7
		rings = [[0.0, 0.20], [0.3, 0.17], [0.62, 0.135], [0.92, 0.095], [1.18, 0.058], [1.36, 0.022], [1.42, 0.0]]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var last: Array[Vector3] = []
	for ring: Array in rings:
		var now: Array[Vector3] = []
		for k in sides:
			var a := TAU * k / sides
			var rough := dice.randf_range(0.82, 1.18)
			now.append(Vector3(cos(a) * ring[1] * rough, ring[0] + (0.0 if ring[0] == 0.0 else dice.randf_range(-0.05, 0.05)), sin(a) * ring[1] * rough) + (Vector3(sin(ring[0] * 2.4 + nth) - sin(float(nth)), 0, cos(ring[0] * 2.0 + nth * 2.0) - cos(nth * 2.0)) * 0.16 if what == "root" else Vector3.ZERO))
		if last:
			for k in sides:
				var n := (k + 1) % sides
				for face: Array in [[last[k], now[k], now[n]], [last[k], now[n], last[n]]]:
					var normal: Vector3 = (face[2] - face[0]).cross(face[1] - face[0])
					if normal.length() < 0.00001:
						continue
					for corner: Vector3 in face:
						tool.set_normal(normal.normalized())
						tool.set_uv(Vector2(atan2(corner.x, corner.z) / TAU, corner.y) * 1.5)
						tool.set_color(Color(corner.y, 0, 0))
						tool.add_vertex(corner)
		last = now
	tool.generate_tangents()
	_shapes[key] = tool.commit()
	return _shapes[key]


static func look(what: String) -> Material:
	if _looks.has(what):
		return _looks[what]
	var made := ShaderMaterial.new()
	if what == "ice":
		made.shader = load("res://effects/ice_spike.gdshader")
	else:
		made = ThrownStone.skin().duplicate()
		if what == "root":
			made.set_shader_parameter("color_tex", load("res://wilds/textures/oak.webp"))
			made.set_shader_parameter("normal_tex", load("res://wilds/textures/oak_n.webp"))
			made.set_shader_parameter("tint", Vector3(0.20, 0.155, 0.12))
		if what == "blue":
			made.set_shader_parameter("tint", Vector3(0.40, 0.52, 0.66))
	_looks[what] = made
	return made
