class_name CrabBody
extends CrawlerBody
## 바위집게의 몸짓. 숨으면 이끼 낀 바위로만 보인다. 집게는 어깨와 손의 자리로 팔꿈치를 찾아 놓는다.

const LOW := 0.42
const SHOULDER := Vector3(0.62, -0.03, 0.70)
const ARM := 0.62
const FORE := 0.42

var hide := 0.0                  ## 바위로 숨은 정도
var guard := 0.0                 ## 두 집게로 앞을 가린 정도
var lift := Vector2.ZERO         ## 왼쪽, 오른쪽 집게를 치켜든 정도
var slam := Vector2.ZERO         ## 왼쪽, 오른쪽 집게를 내리찍은 정도
var open := Vector2(0.35, 0.35)  ## 집게를 벌린 정도
var hurt := 0.0
var spew := 0.0                  ## 거품을 무는 정도

var _skin: ShaderMaterial
var _stone: ShaderMaterial
var _stalks: Array[Node3D] = []
var _claws := []                 # [팔, 팔뚝, 손, 손가락]


static func make(size: float) -> CrabBody:
	var made := CrabBody.new()
	made.big = size
	return made


func _build() -> void:
	_bones = [0.74, 0.62, 0.64]
	_stand = 0.74
	_stride = 0.42
	_ankle = Vector2(0.90, 0.44)
	_quick = 6.0
	for k in 4:
		for s: float in [1.0, -1.0]:
			_hips.append(Vector3(0.80 * s, -0.04, [0.34, 0.08, -0.18, -0.42][k]))
			_rests.append(Vector3([1.62, 1.86, 1.84, 1.52][k] * s, 0, [0.80, 0.26, -0.36, -0.92][k]))
	_skin = RiverLook.look(6.0, 0.0, Color(0.20, 0.20, 0.18))
	_stone = RiverLook.look(5.0, 0.0, Color(0.10, 0.11, 0.10))
	for one: Array in [[_skin, 0.55], [_stone, 1.0]]:
		one[0].set_shader_parameter("stone_tex", load("res://alley/textures/rock.webp"))
		one[0].set_shader_parameter("stony", one[1])
	for key: String in ["shell", "belly", "barnacles"]:
		var node := RiverLook.node("crab", key, _stone if key == "shell" else _skin, 140.0 if key == "shell" else 50.0, key == "shell")
		node.position.y = -LOW
		_trunk.add_child(node)
	for s: float in [1.0, -1.0]:
		var stalk := Node3D.new()
		stalk.position = Vector3(0.20 * s, 0.08, 0.84)
		stalk.scale.x = s
		_trunk.add_child(stalk)
		stalk.add_child(RiverLook.node("crab", "stalk", _skin, 40.0, false))
		stalk.add_child(RiverLook.node("crab", "eye", _skin, 40.0, false))
		_stalks.append(stalk)
		var claw := []
		for key: String in ["arm", "fore", "hand", "finger"]:
			var node := RiverLook.node("crab", key, _skin, 120.0)
			_trunk.add_child(node)
			claw.append(node)
		_claws.append(claw)
	for key: String in ["femur", "tibia", "foot"]:
		_pack(key, RiverLook.part("crab", key), _skin, key != "foot")


func _place_trunk(speed: float) -> void:
	super(speed)
	var t := smoothstep(0.0, 1.0, limp)
	_trunk.position.y = lerpf(_trunk.position.y, -0.10 * big, hide) * (1.0 - 0.45 * t)
	_trunk.basis = _trunk.basis * Basis(Vector3.BACK, 0.30 * t + 0.04 * sin(_time * 5.0) * clampf(speed, 0.0, 1.0))
	for i in 2:
		var s := 1.0 if i == 0 else -1.0
		_stalks[i].rotation = Vector3(0.9 * hide + 0.12 * sin(_time * 1.7 + i * 2.0) + 0.8 * t, 0, -s * (0.16 + 0.10 * sin(_time * 1.1 + i)))
		_stalks[i].position.y = 0.08 - 0.22 * hide
		_claw(i, s, t)
	_skin.set_shader_parameter("hurt", hurt)
	_stone.set_shader_parameter("hurt", hurt * 0.4)


func _claw(i: int, s: float, t: float) -> void:
	var up: float = lift[i]
	var hit: float = slam[i]
	var idle := Vector3(0.05 * sin(_time * 1.3 + i * 2.0), 0.05 * sin(_time * 1.9 + i), 0)
	var wrist := Vector3(1.02 * s, -0.02, 1.16) + idle
	var along := Vector3(-0.52 * s, 0.05, 0.85)
	wrist = wrist.lerp(Vector3(0.78 * s, 0.10, 1.10), guard)
	along = along.lerp(Vector3(-0.96 * s, 0.16, 0.16), guard)
	wrist = wrist.lerp(Vector3(1.06 * s, 0.86, 0.96), up)
	along = along.lerp(Vector3(-0.16 * s, 0.88, 0.34), up)
	wrist = wrist.lerp(Vector3(0.52 * s, -0.10, 1.48), hit)
	along = along.lerp(Vector3(-0.16 * s, -0.34, 0.92), hit)
	wrist = wrist.lerp(Vector3(0.66 * s, -0.42, 0.62), hide)
	along = along.lerp(Vector3(-0.98 * s, -0.05, 0.10), hide)
	wrist = wrist.lerp(Vector3(1.05 * s, -0.30, 1.10), t)
	var hip := Vector3(SHOULDER.x * s, SHOULDER.y, SHOULDER.z)
	var line := wrist - hip
	var far := clampf(line.length(), 0.24, (ARM + FORE) * 0.995)
	var run := line.normalized()
	wrist = hip + run * far
	var out := Vector3(s, 0.35, -0.15).lerp(Vector3(0.2 * s, -1, 0), hide)
	out = (out - run * out.dot(run)).normalized()
	var c := (ARM * ARM + far * far - FORE * FORE) / (2.0 * far)
	var elbow := hip + run * c + out * sqrt(maxf(ARM * ARM - c * c, 0.0))
	along = along.normalized()
	_claws[i][0].transform = rod(hip, elbow, 1.0)
	_claws[i][1].transform = rod(elbow, wrist, 1.0)
	# 손은 움직이는 손가락이 위로 오게 쥔다
	var z := along.cross(Vector3.UP if absf(along.y) < 0.8 else Vector3(0, 0, -1)).normalized()
	var hand := Transform3D(Basis(along, z.cross(along), z), wrist)
	_claws[i][2].transform = hand
	_claws[i][3].transform = hand * Transform3D(Basis(Vector3.BACK, 0.75 * open[i]), Vector3(0.58, 0.14, 0.0))
	var tuck := 1.0 - 0.6 * smoothstep(0.55, 1.0, hide)       # 바위 행세를 할 때는 집게를 껍질 밑에 접어 넣는다
	if tuck < 1.0:
		for part: Node3D in _claws[i]:
			part.transform = Transform3D(Basis.from_scale(Vector3.ONE * tuck), hip * (1.0 - tuck) + Vector3(-0.25 * s, -0.25, -0.15) * (1.0 - tuck)) * part.transform


## 집게 끝(세상)
func tip(i: int) -> Vector3:
	return _claws[i][2].global_transform * Vector3(1.2, 0, 0)


func _reach(i: int, foot: Vector3) -> Vector3:
	var s := 1.0 if i % 2 == 0 else -1.0
	if hide > 0.0:
		foot = foot.lerp(Vector3(_rests[i].x * 0.45, -1.9, _rests[i].z * 0.5) * big, hide)
	if limp > 0.0:
		foot = foot.lerp(Vector3(s * 1.15, 0.05, _rests[i].z * 0.7) * big, limp)
	return foot


func study(kind: String) -> void:
	hide = float(kind == "rock")
	guard = float(kind == "guard")
	lift = Vector2(1, 0.25) if kind == "threat" else Vector2.ZERO
	slam = Vector2(0, 1) if kind == "slam" else Vector2.ZERO
	open = Vector2(1, 0.7) if kind == "threat" else Vector2(0.35, 0.35)
	limp = float(kind == "dead")
	_time = 0.7
	settle()
