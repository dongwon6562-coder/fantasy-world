class_name CreeperBody
extends Node3D
## 서리지네의 몸. 머리가 지나온 길을 마디들이 그대로 따라가고, 다리는 물결치듯 차례로 디딘다. 조각은 art/beasts/creeper_parts.py가 만든다.
## 좌표는 모두 세상 좌표다. 조각이 많아 같은 것끼리 한 번에 그린다.

const MODEL := "res://beasts/models/creeper.glb"
const SIZE := 1.5
const MANY := 17                 ## 마디의 수(끝마디는 따로)
const GAP := 0.545 * SIZE         ## 마디 사이의 거리
const UPPER := 0.66
const LOWER := 0.66
const CLAW := 0.52
const NOTE := 0.12               ## 지나온 길을 적는 간격
const STAND := 0.40 * SIZE       ## 몸 가운데가 땅에서 뜬 높이
const FRONT := 6                 ## 들어 올릴 수 있는 앞마디의 수

var speed := 0.0                 ## 앞으로 가는 빠르기
var raised := 0.0                ## 앞몸을 세운 정도 0~1
var strike := 0.0                ## 세운 앞몸을 내리찍는 정도 0~1
var gape := 0.0                  ## 독턱을 벌린 정도
var pulse := 0.0                 ## 살 속의 빛
var lit := 0.4
var limp := 0.0                  ## 죽어서 늘어진 정도
var look := Vector2.ZERO         ## 세운 앞몸을 돌리는 각(왼쪽 +, 위 +)
var hurts: PackedFloat32Array    ## 마디마다 방금 맞은 정도
var soft: PackedFloat32Array     ## 마디마다 불에 달아 무른 정도

var joints: Array[Transform3D] = []      ## 마디마다의 자리. 0이 목 바로 뒤
var head := Transform3D.IDENTITY

var _trail: Array[Transform3D] = []      # 머리가 지나온 자리. 앞이 새것
var _far := 0.0                  # 마지막으로 적은 뒤 간 거리
var _walk := 0.0
var _time := 0.0
var _packs := {}                 # 조각: MultiMesh
var _ones := {}                  # 낱개 조각: MeshInstance3D
var _looks: Array[ShaderMaterial] = []
var _single: Array[ShaderMaterial] = []


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	hurts.resize(MANY + 1)
	soft.resize(MANY + 1)
	joints.resize(MANY)
	var meshes := {}
	var model: Node = load(MODEL).instantiate()
	for node: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		meshes[String(node.name)] = node.mesh
	model.free()
	for key: String in ["shell0", "shell1", "shell2", "core", "femur", "tibia", "claw", "feeler"]:
		var pack := MultiMesh.new()
		pack.transform_format = MultiMesh.TRANSFORM_3D
		pack.use_custom_data = true
		pack.mesh = meshes[key]
		pack.instance_count = {core = MANY, femur = MANY * 2, tibia = MANY * 2, claw = MANY * 2, feeler = 18}.get(key, (MANY + 2 - int(key.right(1))) / 3)
		var node := MultiMeshInstance3D.new()
		node.multimesh = pack
		node.material_override = _look(key in ["femur", "tibia", "claw", "feeler"], false)
		node.custom_aabb = AABB(Vector3(-300, 40, -130), Vector3(110, 50, 110))
		add_child(node)
		_packs[key] = pack
	for key: String in ["head", "eyes", "jaws", "hook", "rump"]:
		for side: float in ([1.0, -1.0] if key in ["jaws", "hook"] else [1.0]):
			var node := MeshInstance3D.new()
			node.mesh = meshes[key]
			node.material_override = _look(key in ["jaws", "hook"], true)
			add_child(node)
			_ones[key + ("_r" if side < 0 else "")] = node


func _look(pale: bool, single: bool) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = load("res://beasts/shaders/creeper.gdshader")
	material.set_shader_parameter("ice_detail", load("res://icecave/textures/ice_n.webp"))
	material.set_shader_parameter("pale", 0.75 if pale else 0.0)
	material.set_shader_parameter("single", single)
	_looks.append(material)
	if single:
		_single.append(material)
	return material


## 눈은 늘 어렴풋이 빛난다
func _light_eyes() -> void:
	var own: ShaderMaterial = _ones.eyes.material_override
	own.set_shader_parameter("pulse", (0.9 + 1.4 * pulse) * (1.0 - limp))


## 머리를 그 자리에 놓고 몸은 뒤로 곧게, 또는 주어진 길로 편다
func settle(at: Transform3D, path: Array[Transform3D] = []) -> void:
	_trail = path.duplicate()
	if _trail.is_empty():
		for i in 130:
			_trail.append(Transform3D(at.basis, at.origin - at.basis.z * NOTE * i))
	_far = 0.0
	head = at


## 머리를 옮긴다. up은 디딘 면의 위쪽
func go(at: Vector3, way: Vector3, up: Vector3) -> void:
	var z := way.normalized()
	var x := up.cross(z).normalized()
	var next := Transform3D(Basis(x, z.cross(x), z), at)
	var moved := next.origin.distance_to(head.origin)
	head = next
	_far += moved
	_walk += moved
	while _far >= NOTE:
		_far -= NOTE
		_trail.push_front(next)
	if _trail.size() > 140:
		_trail.resize(140)


## 머리에서 뒤로 그만큼 떨어진 길의 자리
func back_at(away: float) -> Transform3D:
	var k := (away - _far) / NOTE
	if k <= 0.0:
		return head.interpolate_with(_trail[0], clampf(away / maxf(_far, 0.001), 0.0, 1.0)) if _far > 0.001 else head
	var i := mini(int(k), _trail.size() - 2)
	return _trail[i].interpolate_with(_trail[i + 1], clampf(k - i, 0.0, 1.0))


static func scale_of(i: int) -> float:
	return SIZE * (0.90 + 0.10 * smoothstep(0.0, 2.0, i)) * lerpf(1.0, 0.66, smoothstep(9.0, 17.0, i))


func pose(delta: float) -> void:
	_time += delta
	var sway := sin(_time * 1.3)
	# 땅에 붙은 몸
	for i in MANY:
		joints[i] = back_at(0.42 * SIZE + GAP * (i + 0.5))
	var skull := back_at(0.0)
	# 앞몸을 세운다: 여섯째 마디에서 휘어 올라간다
	if raised > 0.001:
		var base := joints[FRONT]
		var bend := raised * (1.0 - strike)
		var at := base.origin
		var turn := base.basis
		for i in range(FRONT - 1, -2, -1):
			var u := 1.0 - (i + 1.0) / FRONT          # 0 뿌리, 1 머리
			var lift := bend * (0.52 * sin(minf(u * 1.5, 1.0) * PI) + (0.10 if u < 0.6 else -0.62 * bend)) + strike * raised * (0.10 - 0.16 * u)
			turn = turn * Basis(Vector3.UP, look.x / FRONT + 0.030 * sway * bend) * Basis(Vector3.RIGHT, -lift - look.y / FRONT)
			at += turn.z * GAP
			var own := Transform3D(turn, at - turn.z * GAP * 0.5)
			if i >= 0:
				joints[i] = joints[i].interpolate_with(own, smoothstep(0.0, 0.25, raised))
			else:
				skull = skull.interpolate_with(Transform3D(turn, at - turn.z * GAP * 0.62), smoothstep(0.0, 0.25, raised))
	var thirds := [0, 0, 0]
	for i in MANY:
		var s := scale_of(i)
		var one := joints[i]
		var ripple := 0.012 * sin(_walk * 5.0 - i * 0.9) * minf(speed, 1.0)
		one.origin += one.basis.y * ripple
		var data := Color(hurts[i], soft[i], fposmod(i * 0.377, 1.0), 0.0)
		var placed := Transform3D(one.basis.scaled_local(Vector3(s, s, SIZE)), one.origin)
		var kind := i % 3
		_put("shell%d" % kind, thirds[kind], placed, data)
		thirds[kind] += 1
		_put("core", i, placed, data)
		_legs(i, one, s, data)
	_place_head(skull)
	var last := joints[MANY - 1]
	_ones.rump.global_transform = Transform3D(last.basis.scaled_local(Vector3.ONE * SIZE * 0.80), last.origin - last.basis.z * GAP * 0.55)
	for material in _looks:
		material.set_shader_parameter("pulse", pulse)
		material.set_shader_parameter("lit", lit)
	_light_eyes()
	for material in _single:
		material.set_shader_parameter("state", Color(hurts[0], soft[0], 0.4, 0.0))


func _put(key: String, i: int, at: Transform3D, data: Color) -> void:
	_packs[key].set_instance_transform(i, at)
	_packs[key].set_instance_custom_data(i, data)


func _place_head(at: Transform3D) -> void:
	var open := gape
	var chew := 0.05 * sin(_time * 9.0) * (0.3 + 0.7 * gape)
	_ones.head.global_transform = Transform3D(at.basis.scaled_local(Vector3.ONE * SIZE), at.origin)
	_ones.eyes.global_transform = _ones.head.global_transform
	for side: float in [1.0, -1.0]:
		var tail := "" if side > 0 else "_r"
		var flip := Vector3(side, 1, 1) * SIZE
		_ones["jaws" + tail].global_transform = at * Transform3D(Basis(Vector3.UP, side * (0.05 + 0.22 * open + chew)).scaled_local(flip), Vector3(side * 0.02 * open, -0.01, 0.0))
		_ones["hook" + tail].global_transform = at * Transform3D((Basis(Vector3.UP, side * (-0.12 + 0.62 * open + chew * 0.6)) * Basis(Vector3.RIGHT, 0.12)).scaled_local(flip * 1.12), Vector3(side * 0.30, -0.15, 0.10) * SIZE)
		# 더듬이: 끝으로 갈수록 크게 일렁인다
		var turn := at.basis * Basis(Vector3.UP, side * (0.42 + 0.10 * sin(_time * 1.7 + side))) * Basis(Vector3.RIGHT, -0.42)
		var from := at * (Vector3(side * 0.205, 0.045, 0.86) * SIZE)
		for k in 9:
			var s := SIZE * lerpf(1.0, 0.45, k / 8.0)
			_put("feeler", k + (0 if side > 0 else 9), Transform3D(turn.scaled_local(Vector3(s, s, SIZE)), from), Color(hurts[0], soft[0], k * 0.1, 0))
			from += turn.z * 0.198 * SIZE
			turn = turn * Basis(Vector3.UP, side * 0.05 + 0.10 * sin(_time * 2.3 + k * 0.7 + side)) * Basis(Vector3.RIGHT, 0.10 + 0.11 * sin(_time * 3.1 + k * 0.55 + side * 2.0) * (1.0 - limp))


## 다리 한 쌍. 디딘 발은 땅에 두고, 들린 마디의 다리는 허공을 젓는다
func _legs(i: int, one: Transform3D, s: float, data: Color) -> void:
	var air := smoothstep(FRONT - 0.5, FRONT - 3.0, i) * raised * (1.0 - strike * 0.7)
	var last := smoothstep(MANY - 3.0, MANY - 1.0, i)          # 맨 뒷다리는 길게 끌린다
	for side: float in [1.0, -1.0]:
		var phase := fposmod(_walk * 0.62 - i * 0.145 + (0.5 if side < 0 else 0.0), 1.0)
		var reach := 0.30 * clampf(speed * 0.6, 0.0, 1.0)
		var fore := 0.0
		var lift := 0.0
		if phase < 0.64:
			fore = lerpf(reach, -reach, phase / 0.64)
		else:
			var t := (phase - 0.64) / 0.36
			fore = lerpf(-reach, reach, t * t * (3.0 - 2.0 * t))
			lift = 0.26 * sin(PI * t) * clampf(speed, 0.0, 1.0)
		var hip := Vector3(side * 0.44, -0.075, 0.02) * s
		var spread := 1.06 + 0.10 * sin(i * 2.4 + side)
		var foot := Vector3(side * spread, -0.0, fore + 0.18 * cos(i * 1.9) - 0.75 * last) * s
		foot.y = lift * s - STAND + 0.02
		if air > 0.0:
			var paddle := sin(_time * 7.0 - i * 0.8 + side * 0.8)
			foot = foot.lerp(Vector3(side * (0.98 + 0.10 * paddle), -0.42 + 0.16 * paddle, 0.34 + 0.22 * cos(_time * 7.0 - i * 0.8)) * s, air)
		if limp > 0.0:
			foot = foot.lerp(Vector3(side * 0.42, -0.42, 0.10 * sin(i * 3.0)) * s, limp * 0.85)
		_leg(i * 2 + int(side < 0), one, hip, foot, s, data)


func _leg(k: int, one: Transform3D, hip: Vector3, foot: Vector3, s: float, data: Color) -> void:
	# 발톱은 거의 서 있고, 나머지 두 마디로 그 위에 닿는다
	var out := Vector3(foot.x - hip.x, 0, foot.z - hip.z).normalized()
	var ankle := foot + (Vector3.UP * 0.86 - out * 0.50).normalized() * CLAW * s * 0.96
	var line := ankle - hip
	var a := UPPER * s
	var b := LOWER * s
	var far := clampf(line.length(), absf(a - b) + 0.02, (a + b) * 0.995)
	var along := line.normalized()
	var up := (Vector3.UP - along * along.y).normalized()
	var c := (a * a + far * far - b * b) / (2.0 * far)
	var knee := hip + along * c + up * sqrt(maxf(a * a - c * c, 0.0))
	ankle = hip + along * far
	_put("femur", k, one * _rod(hip, knee, s), data)
	_put("tibia", k, one * _rod(knee, ankle, s), data)
	_put("claw", k, one * _rod(ankle, foot, s), data)


## +x가 그쪽을 보게 한 조각의 자리
static func _rod(from: Vector3, to: Vector3, s: float) -> Transform3D:
	var x := (to - from).normalized()
	var z := x.cross(Vector3.UP).normalized()
	return Transform3D(Basis(x, z.cross(x), z).scaled_local(Vector3.ONE * s), from)
