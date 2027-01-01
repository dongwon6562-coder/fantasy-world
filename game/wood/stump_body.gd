class_name StumpBody
extends CrawlerBody
## 걷는 그루터기의 몸짓. 뿌리 여섯으로 기고, 가지 두 팔을 휘두른다. 잠들면 뿌리를 땅에 묻어 여느 그루터기처럼 보인다.

const ARM := 0.80
const FORE := 0.86
const SHOULDER := Vector3(0.62, 1.60, 0.03)

static var _meshes := {}
static var _looks := {}

var sleep := 0.0                 ## 뿌리를 묻고 눈을 감은 정도
var glow := 1.0
var raise := 0.0                 ## 두 팔을 머리 위로 치켜든 정도
var smash := 0.0                 ## 치켜든 팔을 내리친 정도
var sweep := 0.0                 ## 한 팔을 크게 휘두른다. +왼팔 -오른팔, 0에서 1까지 지나간다
var burning := 0.0

var _eyes: StandardMaterial3D
var _arms: Array = []            # [윗팔, 아래팔, 손]


## 썩은 숲의 나무라 살아 있는 나무보다 검고, 남은 잎도 누렇게 말랐다
static func look(stuff: String) -> Material:
	if not _looks.has(stuff):
		if stuff == "dark":
			var dark := StandardMaterial3D.new()
			dark.albedo_color = Color(0.010, 0.008, 0.006)
			dark.roughness = 0.35
			_looks[stuff] = dark
		else:
			var made: ShaderMaterial = WildPlaces.look(stuff).duplicate()
			if stuff == "mossbark":
				made.set_shader_parameter("tint", Vector3(0.66, 0.58, 0.48))
				made.set_shader_parameter("moss", 0.45)
			elif stuff == "bigleaf":
				made.set_shader_parameter("tint", Vector3(1.25, 0.78, 0.34))
				made.set_shader_parameter("ambient", 1.0)
			_looks[stuff] = made
	return _looks[stuff]


static func part(key: String) -> Array:
	if _meshes.is_empty():
		var model: Node = load("res://beasts/models/stump.glb").instantiate()
		for node: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			_meshes[String(node.name).get_slice("__", 0)] = [node.mesh, String(node.name).get_slice("__", 1)]
		model.free()
	return _meshes[key]


func _init() -> void:
	_bones = [0.55, 0.62, 0.62]
	_stand = 0.42
	_stride = 0.50
	_ankle = Vector2(0.62, 0.78)
	_quick = 3.4


func _build() -> void:
	for i in 6:
		var s := 1.0 if i % 2 == 0 else -1.0
		var a: float = [0.55, 1.57, 2.55][i / 2]
		_hips.append(Vector3(s * sin(a) * 0.40, 0.08, cos(a) * 0.38))
		_rests.append(Vector3(s * sin(a) * 1.28, 0, cos(a) * 1.22))
	_eyes = StandardMaterial3D.new()
	_eyes.albedo_color = Color(0.02, 0.02, 0.01)
	_eyes.emission_enabled = true
	_eyes.emission = Color(1.0, 0.56, 0.14)
	for key: String in ["trunk", "eye", "maw", "shelf", "leaf"]:
		_piece(key, _trunk)
	for key: String in ["femur", "tibia", "foot"]:
		_pack(key, part(key)[0], look(part(key)[1]))
	for s in 2:
		var three := []
		for key: String in ["arm", "fore", "hand"]:
			three.append(_piece(key, self))
		_arms.append(three)


func _piece(key: String, where: Node3D) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = part(key)[0]
	node.material_override = _eyes if part(key)[1] == "glow" else look(part(key)[1])
	node.layers |= 2
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if key in ["eye", "maw"] else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	where.add_child(node)
	return node


func _team(i: int) -> int:
	return (i / 2 + i % 2) % 2


func _place_trunk(speed: float) -> void:
	var creak := sin(_time * 0.8) * 0.02
	var roll := sin(_time * 3.1) * 0.05 * clampf(speed, 0.0, 1.0)
	var lean := 0.10 * clampf(speed, 0.0, 1.0) - 0.20 * raise * (1.0 - smash) + 0.42 * smash + 0.10 * crouch + 0.10 * absf(sin(PI * sweep)) + 1.15 * smoothstep(0.1, 1.0, limp)
	var twist := -sweep * 0.0 + signf(sweep) * 0.55 * (smoothstep(0.0, 0.35, absf(sweep)) - 1.7 * smoothstep(0.38, 0.68, absf(sweep)) + 0.7 * smoothstep(0.75, 1.0, absf(sweep)))
	var basis_ := Basis(Vector3.UP, twist) * Basis(Vector3.RIGHT, lean + creak * (1.0 - sleep)) * Basis(Vector3.BACK, roll + 0.12 * shake * sin(_time * 19.0))
	var high := lerpf(_stand - 0.10 * crouch, 0.06, sleep) * (1.0 - 0.75 * limp)
	_trunk.transform = Transform3D((tilt * basis_).scaled(Vector3.ONE * big), Vector3(0, high, 0.10 * lunge) * big)
	_eyes.emission_energy_multiplier = 2.6 * glow * (1.0 - sleep) * (1.0 - limp) * (0.9 + 0.1 * sin(_time * 5.0))
	for k in 2:
		_arm(k, 1.0 if k == 0 else -1.0)


func _arm(k: int, s: float) -> void:
	var root := _trunk.transform * Vector3(SHOULDER.x * s, SHOULDER.y, SHOULDER.z)
	var sway := Vector3(0.05 * sin(_time * 1.1 + k), 0.04 * sin(_time * 0.9 + k * 2.0), 0.07 * sin(_time * 1.3 + k * 1.5))
	var hand := Vector3(0.80 * s, 0.62, 0.72) + sway          # 늘어뜨려 앞을 더듬는다
	hand = hand.lerp(Vector3(0.52 * s, 2.95, -0.15), raise * (1.0 - smash))
	hand = hand.lerp(Vector3(0.28 * s, 0.25, 1.75), smash)
	var mine := sweep * s
	if mine > 0.0:
		var back := smoothstep(0.0, 0.35, mine)
		var through := smoothstep(0.38, 0.68, mine)
		var turn := lerpf(2.0, -1.0, through) * s
		hand = hand.lerp(Vector3(sin(turn) * 1.75, lerpf(1.55, 0.85, through), cos(turn) * 1.75), back * (1.0 - smoothstep(0.75, 1.0, mine)))
	hand = hand.lerp(Vector3(0.52 * s, 0.10, 0.12), sleep)
	hand = hand.lerp(Vector3(0.9 * s, 0.10, 0.9), limp)
	hand *= big
	var a := ARM * big
	var b := FORE * big
	var line := hand - root
	var far := clampf(line.length(), absf(a - b) + 0.02, (a + b) * 0.995)
	var along := line.normalized()
	var out := (Vector3(s, 0.35, -0.5) - along * along.dot(Vector3(s, 0.35, -0.5))).normalized()
	var c := (a * a + far * far - b * b) / (2.0 * far)
	var elbow := root + along * c + out * sqrt(maxf(a * a - c * c, 0.0))
	hand = root + along * far
	_arms[k][0].transform = rod(root, elbow, big)
	_arms[k][1].transform = rod(elbow, hand, big)
	_arms[k][2].transform = rod(hand, hand + (hand - elbow).normalized().lerp(Vector3(0, -0.25, 1), 0.35), big)


func _reach(i: int, foot: Vector3) -> Vector3:
	var s := 1.0 if i % 2 == 0 else -1.0
	var a: float = [0.55, 1.57, 2.55][i / 2]
	foot = foot.lerp(Vector3(s * sin(a) * 0.95, -0.28, cos(a) * 0.95) * big, sleep)      # 땅속에 묻는다
	return foot.lerp(Vector3(s * sin(a) * 1.5, 0.05, cos(a) * 1.3) * big, limp)


func study(kind: String) -> void:
	sleep = float(kind == "sleep")
	raise = float(kind in ["raise", "smash"])
	smash = float(kind == "smash")
	sweep = {sweep = 0.35, sweep2 = -0.62}.get(kind, 0.0)
	limp = float(kind == "dead")
	_time = 0.7
	settle()
