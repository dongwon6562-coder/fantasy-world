class_name RockBody
extends WolfBody
## 바위등의 몸짓. 늑대와 뼈의 이름이 같아 걸음새의 계산을 함께 쓴다. 웅크리면 돌무더기처럼 보이고, 뒤집히면 배가 드러난다.

const HEAVY := 1.42

var curl := 0.0                  ## 웅크려 돌무더기가 된 정도
var ram := 0.0                   ## 고개를 숙이고 들이받는 정도
var tip := 0.0                   ## 옆으로 넘어가 뒤집힌 정도
var listen := 0.0                ## 고개를 들고 소리를 듣는 정도
var heat := 0.0                  ## 돌판 틈에서 새어 나오는 열
var scorch := 0.0

var _tilted: Node3D
var _meshes: Array[MeshInstance3D] = []


func _init() -> void:
	size = HEAVY


func _model() -> Node3D:
	_tilted = load("res://beasts/models/rockback.glb").instantiate()
	for node: MeshInstance3D in _tilted.find_children("*", "MeshInstance3D", true, false):
		var material := ShaderMaterial.new()
		var stone := String(node.name).begins_with("rock")
		material.shader = load("res://beasts/shaders/rockback.gdshader")
		material.set_shader_parameter("plate", stone)
		var picture := "res://forest/textures/rock_moss_set_02" if stone else "res://ruin/textures/stone"
		material.set_shader_parameter("albedo_tex", load(picture + ".webp"))
		material.set_shader_parameter("detail_tex", load(picture + "_n.webp"))
		node.material_override = material
		_meshes.append(node)
	return _tilted


func _finish_model(_model_: Node3D) -> void:
	pass


func _glow() -> void:
	for mesh in _meshes:
		mesh.set_instance_shader_parameter("heat", heat)
		mesh.set_instance_shader_parameter("scorch", scorch)


## 무거운 몸이라 늑대보다 느린 박자로 걷고, 뛸 때도 네 발을 번갈아 디딘다
func _gait() -> Dictionary:
	var k := clampf(speed / 5.0, 0.0, 1.0)
	return {time = lerpf(1.35, 0.50, sqrt(k)), duty = lerpf(0.68, 0.42, k), lift = lerpf(0.05, 0.12, k), order = [0.0, lerpf(0.25, 0.45, k), 0.5, lerpf(0.75, 0.95, k)], bound = 0.45 * k}


func study(kind: String, time: float) -> void:
	set_process(false)
	speed = {walk = 0.9, ram = 5.2}.get(kind, 0.0)
	curl = 1.0 if kind == "heap" else 0.0
	ram = 1.0 if kind == "ram" else 0.0
	tip = time if kind == "tip" else 0.0
	listen = 1.0 if kind == "listen" else 0.0
	growl = 1.0 if kind == "roar" else 0.0
	heat = {ram = 1.0, tip = 0.8, listen = 0.35, roar = 1.0, walk = 0.25}.get(kind, 0.0)
	_time = time * 3.0
	_phase = fposmod(time, 1.0)
	_going = 1.0 if speed > 0.0 else 0.0
	_pose(_gait())


func _pose(gait: Dictionary) -> void:
	var wave := TAU * _phase
	var step := _going * (1.0 - curl)
	var breath := sin(_time * TAU * lerpf(0.16, 0.7, clampf(speed / 5.0 + tip * 0.8 + growl * 0.5, 0.0, 1.0)))
	var kick := tip * sin(_time * 11.0)
	_bound = gait.bound * _going
	var root_at: Vector3 = _rest.root + Vector3(sin(wave) * 0.022 * step, 0, 0)
	root_at.y += cos(wave * 2.0) * 0.016 * step + 0.006 * breath - 0.335 * curl - 0.05 * ram + 0.05 * growl
	root_at.z += 0.05 * curl
	_at.clear()
	_spin.clear()
	_place("root", root_at, _turned(0.05 * ram - 0.22 * growl - 0.06 * curl, sin(wave) * 0.05 * step + 0.12 * kick, cos(wave) * 0.06 * step))
	_bend("spine_1", 0.004 * breath + 0.10 * curl, turn * 0.05, 0.0)
	_bend("spine_2", 0.10 * curl, turn * 0.07 - sin(wave) * 0.03 * step, 0.0)
	_bend("chest", 0.12 * curl + 0.06 * ram, turn * 0.07 - sin(wave) * 0.03 * step, -cos(wave) * 0.07 * step)
	var sniff := sin(_time * 5.2) * 0.035 * listen
	var low := 0.10 * step + 0.42 * ram + 0.62 * curl - 0.30 * listen - 0.25 * growl
	_bend("neck_1", low * 0.7 - gaze.y * 0.2 + cos(wave * 2.0) * 0.03 * step, gaze.x * 0.3 + turn * 0.08, 0.0)
	_bend("neck_2", low * 0.4 - gaze.y * 0.3, gaze.x * 0.35 + turn * 0.08, 0.0)
	_bend("head", 0.10 * ram + 0.55 * curl - 0.14 * listen - 0.12 * growl + sniff - gaze.y * 0.5, gaze.x * 0.35 + 0.18 * kick, 0.14 * sin(_time * 0.8) * listen)
	_bend("jaw", 0.05 * step + 0.46 * growl + 0.20 * tip * (0.6 + 0.4 * breath) + sin(_time * 41.0) * 0.010 * growl, 0.0, 0.0)
	for side in ["l", "r"]:
		_bend("ear_" + side, 0.0, 0.0, 0.0)
	for i in TAIL:
		_bend("tail_%d" % i, -0.05 + 0.16 * curl * (0.4 if i == 0 else 1.0) - 0.10 * ram + 0.05 * growl, sin(wave - i * 0.6) * 0.06 * step + 0.42 * curl * float(i > 0) + 0.10 * kick, 0.0)
	for k in 4:
		var part := fposmod(_phase - gait.order[k], 1.0)
		var foot := _foot(part, gait)
		var side: String = LEGS[k]
		if tip > 0.01:         # 뒤집혀 허우적거리는 다리
			var paddle := sin(_time * 9.0 + k * 1.7) * tip
			foot = [lerpf(foot[0], 0.10 * paddle, tip), lerpf(foot[1], 0.07 + 0.05 * cos(_time * 9.0 + k * 1.7), tip), -0.35 * tip, false]
		if k % 2 == 0:
			_hind(side, foot)
		else:
			_fore(side, foot)
		if foot[3] and not _down[k] and _going > 0.5 and tip < 0.1:
			stepped.emit(global_transform * (size * _at[("htoe_" if k % 2 == 0 else "ftoe_") + side]))
		_down[k] = foot[3]
	for bone: String in _bones:
		if not _spin.has(bone):
			_bend(bone, 0.0, 0.0, 0.0)
	_apply()
	_glow()
	# 옆으로 구르며 뒤집힌다. 등이 둥글어 구르는 동안 몸이 들린다
	var roll := tip * 2.72
	_tilted.basis = Basis(Vector3.BACK, roll).scaled(Vector3.ONE * size)
	_tilted.position = Vector3(-sin(roll) * 0.42, (1.0 - cos(roll)) * 0.40 + sin(roll) * 0.14, 0) * size


func _planted(bone: String, foot: Array) -> Vector3:
	var at: Vector3 = _rest[bone]
	var way := 1.0 if _going > 0.0 or tip > 0.0 else 0.0
	at.z += foot[0] * way
	at.y += foot[1] * way + maxf(-foot[2], 0.0) * 0.03 * _going
	at.x *= 1.0 - 0.10 * _going + 0.12 * curl
	at.z -= 0.10 * curl * signf(at.z)
	return at
