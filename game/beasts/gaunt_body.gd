class_name GauntBody
extends WolfBody
## 서리귀의 몸짓. 늑대와 뼈의 이름이 같아 걸음새를 함께 쓴다. 눈이 없어 귀를 세우고 고개를 갸웃거리며 소리를 찾는다.

const TALL := 1.32

var listen := 0.0                ## 멈춰 서서 귀를 기울이는 정도
var scream := 0.0                ## 고개를 들고 찢어지게 우는 정도
var leap := 0.0                  ## 뛰어올라 덮치는 정도
var limp := 0.0                  ## 쓰러진 정도
var ears := Vector2.ZERO         ## 귀가 향한 쪽(왼쪽 귀, 오른쪽 귀)
var lit := 0.4
var scorch := 0.0
var struck := 0.0

var _meshes: Array[MeshInstance3D] = []
var _root: Node3D


func _init() -> void:
	size = TALL


func _model() -> Node3D:
	_root = load("res://beasts/models/gaunt.glb").instantiate()
	for node: MeshInstance3D in _root.find_children("*", "MeshInstance3D", true, false):
		var material := ShaderMaterial.new()
		material.shader = load("res://beasts/shaders/gaunt.gdshader")
		material.set_shader_parameter("ice_detail", load("res://icecave/textures/ice_n.webp"))
		material.set_shader_parameter("part", {skin = 0.0, ear = 1.0, horn = 2.0}[String(node.name)])
		node.material_override = material
		node.custom_aabb = AABB(Vector3(-1.2, -1.2, -1.6), Vector3(2.4, 3.2, 3.2))
		_meshes.append(node)
	return _root


func _finish_model(_model_: Node3D) -> void:
	pass


func _glow() -> void:
	for mesh in _meshes:
		mesh.set_instance_shader_parameter("lit", lit)
		mesh.set_instance_shader_parameter("scorch", scorch)
		mesh.set_instance_shader_parameter("struck", struck)


func study(kind: String, time: float) -> void:
	set_process(false)
	speed = {walk = 1.0, run = 6.0}.get(kind, 0.0)
	listen = 1.0 if kind == "listen" else 0.0
	scream = 1.0 if kind == "scream" else 0.0
	leap = time if kind == "leap" else 0.0
	stalk = 0.6 if kind == "stalk" else 0.0
	limp = 1.0 if kind == "dead" else 0.0
	_time = time * 3.0
	_phase = fposmod(time, 1.0)
	_going = 1.0 if speed > 0.0 else 0.0
	_pose(_gait())


func _pose(gait: Dictionary) -> void:
	var wave := TAU * _phase
	var bound: float = gait.bound * _going * 0.8
	_bound = bound
	var walk := _going * (1.0 - bound)
	var breath := sin(_time * TAU * lerpf(0.30, 1.1, clampf(speed / 6.0 + scream, 0.0, 1.0)))
	var curl := sin(wave - 3.8) * bound
	var hop := sin(PI * leap)
	var root_at: Vector3 = _rest.root + Vector3(sin(wave) * 0.014 * walk, 0, 0)
	root_at.y += cos(wave * 2.0) * 0.012 * walk + sin(wave + 1.2) * 0.045 * bound - 0.13 * stalk - 0.05 * _going + 0.004 * breath - 0.04 * scream
	var pitch := sin(wave - 2.5) * 0.12 * bound - 0.10 * scream - 0.42 * hop + 0.05 * stalk
	_at.clear()
	_spin.clear()
	_place("root", root_at, _turned(pitch * 0.8 - curl * 0.12, sin(wave) * 0.06 * walk, cos(wave) * 0.05 * walk))
	_bend("spine_1", curl * 0.17 + 0.05 * scream, turn * 0.05, 0.0)
	_bend("spine_2", curl * 0.17 - 0.008 * breath, turn * 0.07 - sin(wave) * 0.05 * walk, 0.0)
	_bend("chest", curl * 0.10 - pitch * 0.4, turn * 0.07 - sin(wave) * 0.05 * walk, -cos(wave) * 0.07 * walk)
	# 소리를 찾는 고개: 새처럼 뚝뚝 끊어 움직인다
	var tick := floorf(_time * 1.6)
	var ease := smoothstep(0.0, 0.16, fposmod(_time * 1.6, 1.0))
	var a := lerpf(sin((tick - 1.0) * 12.9), sin(tick * 12.9), ease)
	var b := lerpf(sin((tick - 1.0) * 7.3), sin(tick * 7.3), ease)
	var low := 0.16 * walk + 0.05 * bound + 0.55 * stalk - 0.16 * listen - 0.42 * scream - 0.30 * hop
	_bend("neck_1", low * 0.6 - gaze.y * 0.2 - curl * 0.25, gaze.x * 0.25 + turn * 0.08 + a * 0.16 * listen, 0.0)
	_bend("neck_2", low * 0.4 - gaze.y * 0.25, gaze.x * 0.30 + turn * 0.08 + a * 0.16 * listen, 0.0)
	_bend("head", -low * 0.75 - gaze.y * 0.5 - 0.20 * scream, gaze.x * 0.42 + a * 0.22 * listen + sin(_time * 31.0) * 0.03 * scream, b * 0.42 * listen + 0.10 * sin(_time * 0.7))
	_bend("jaw", 0.05 + 0.04 * breath * _going + (0.80 + sin(_time * 53.0) * 0.03) * scream + 0.75 * hop + 0.05 * listen + growl * 0.30, 0.0, 0.0)
	for side in ["l", "r"]:
		var s := 1.0 if side == "l" else -1.0
		var turn_to: float = ears.x if side == "l" else ears.y
		var flick := sin(_time * 23.0 + s) * maxf(sin(_time * 1.9 + s * 1.3) - 0.86, 0.0) * 2.2
		var flat := maxf(bound * 0.8, maxf(hop, scream * 0.7))
		_bend("ear_" + side, -0.15 + 0.35 * listen - 0.85 * flat + flick * 0.3, turn_to * 0.7 + s * 0.35 * flat, -s * (0.10 + 0.25 * flat) + flick * 0.2)
	for i in TAIL:
		_bend("tail_%d" % i, 0.08 - curl * 0.10 + 0.25 * bound, sin(wave - i * 0.55) * 0.08 * walk + sin(_time * 1.1 - i * 0.5) * 0.05, 0.0)
	for k in 4:
		var part := fposmod(_phase - gait.order[k], 1.0)
		var foot := _foot(part, gait)
		var side: String = LEGS[k]
		if hop > 0.0:
			foot = [lerpf(foot[0], 0.42 if k % 2 == 1 else -0.22, hop), lerpf(foot[1], 0.30 if k % 2 == 1 else 0.05, hop), -0.5 * hop, false]
		if k % 2 == 0:
			_hind(side, foot)
		else:
			_fore(side, foot)
		if foot[3] and not _down[k] and _going > 0.5:
			stepped.emit(global_transform * (size * _at[("htoe_" if k % 2 == 0 else "ftoe_") + side]))
		_down[k] = foot[3]
	for bone: String in _bones:
		if not _spin.has(bone):
			_bend(bone, 0.0, 0.0, 0.0)
	_apply()
	_glow()
	_root.basis = Basis(Vector3.BACK, limp * 1.42).scaled(Vector3.ONE * size)
	_root.position = Vector3(-0.52 * limp, 0.16 * limp + 0.10 * sin(PI * limp), 0) * size


func _planted(bone: String, foot: Array) -> Vector3:
	var at: Vector3 = super(bone, foot)
	if foot[1] > 0.0 and _going <= 0.0:          # 뛰어오를 때는 걷지 않아도 발이 뜬다
		at.z += foot[0]
		at.y += foot[1]
	return at
