class_name SerpentBody
extends Node3D
## 강의 큰 뱀의 몸. 머리와 물에서 솟는 목은 시키는 자리에 놓이고, 나머지 몸은 밧줄처럼 끌려오며 물낯을 들락거린다.
## 등뼈의 점을 셰이더(scale.gdshader)에 넘긴다. 점은 모두 이 마디에서 잰 자리다.

const COUNT := 36
const LONG := 34.0
const SEG := LONG / (COUNT - 1)
const NECK := 10                 ## 물 위로 솟는 등뼈 점의 수
const JAW := Vector3(0, -0.16, 0.28)

var level := 0.0                 ## 물낯의 높이(세상)
var head_at := Vector3.ZERO      ## 머리의 자리(세상)
var aim := Vector3.BACK          ## 머리가 보는 쪽(세상)
var base := Vector3.ZERO         ## 목이 물에서 솟는 자리(세상)
var gape := 0.0
var hump := 1.0                  ## 등이 물 위로 솟는 정도
var hurt := 0.0
var glow := 0.3
var limp := 0.0
var big := 1.55                  ## 모형을 이만큼 키운다
var file := "serpent"            ## 어느 모형인가(머리 셋 달린 물뱀은 머리마다 다르다)
var skull := 1.22                ## 머리만 더 키우는 정도
var tint := Color(0.10, 0.13, 0.08)
var deep := 2.4                  ## 목의 밑동이 물 밑으로 내려간 깊이

var tall := 1.0                  ## 목을 얼마나 꼿꼿이 세우는가

var _skin: ShaderMaterial
var _rigid: ShaderMaterial
var _eye: ShaderMaterial
var _head := Node3D.new()
var _jaw := Node3D.new()
var _tongue: Node3D
var _at := PackedVector3Array()          # 등뼈의 점(세상)
var _p := PackedVector3Array()
var _r := PackedVector3Array()
var _time := 0.0


func _ready() -> void:
	_skin = RiverLook.look(5.5, 1.0, tint)
	_rigid = RiverLook.look(7.0, 0.8, tint)
	_eye = RiverLook.look(1.0, 0.0)
	_skin.set_shader_parameter("bent", 1.0)
	_skin.set_shader_parameter("count", COUNT)
	_skin.set_shader_parameter("seg", SEG)
	for key: String in ["serpent", "fin"]:
		var node := RiverLook.node(file, key, _skin, 600.0, key == "serpent")
		node.custom_aabb = AABB(Vector3(-40, -14, -40), Vector3(80, 34, 80))
		add_child(node)
	add_child(_head)
	for key: String in ["head", "teeth", "eyes"]:
		_head.add_child(RiverLook.node(file, key, _eye if key == "eyes" else _rigid, 600.0 if key == "head" else 120.0, key == "head"))
	_jaw.position = JAW
	_head.add_child(_jaw)
	for key: String in ["jaw", "teeth_low", "tongue"]:
		var node := RiverLook.node(file, key, _rigid, 600.0 if key == "jaw" else 120.0, false)
		_jaw.add_child(node)
		if key == "tongue":
			_tongue = node
	_at.resize(COUNT)
	_p.resize(40)
	_r.resize(40)


## 몸을 한 번에 늘어놓는다. 꼬리는 back 쪽으로 뻗는다
func lay(back: Vector3) -> void:
	for i in COUNT:
		_at[i] = base + back * SEG * big * maxi(i - NECK, 0) + back.cross(Vector3.UP) * sin(i * 0.5) * 1.6
	pose(0.0)
	for k in 20:
		pose(0.016)


func pose(delta: float) -> void:
	_time += delta
	global_transform = Transform3D(Basis().scaled(Vector3.ONE * big), Vector3(base.x, level, base.z))
	var run := aim.normalized()
	# 목: 머리에서 물속의 밑동까지 부드러운 굽이
	var a := head_at
	var b := head_at - run * 3.6 * tall + Vector3.UP * 1.3 * tall
	var d := base + Vector3.DOWN * deep
	var c := d + Vector3.UP * maxf(head_at.y - level, 0.0) * 0.72 - (run * Vector3(1, 0, 1)) * 2.4 * tall
	for i in NECK:
		var t := float(i) / (NECK - 1)
		var u := 1.0 - t
		_at[i] = a * u * u * u + b * 3.0 * u * u * t + c * 3.0 * u * t * t + d * t * t * t
		_at[i] += run.cross(Vector3.UP) * (0.18 * sin(_time * 1.3 - i * 0.55) * sin(PI * t) + 0.75 * tall * sin(TAU * t))
	for i in range(NECK, COUNT):
		var gap := _at[i] - _at[i - 1]
		gap.y = 0.0 if i > NECK else gap.y
		if gap.length() < 0.05:
			gap = -run * Vector3(1, 0, 1) + Vector3(0.01, 0, 0)
		var far := float(i - NECK) / (COUNT - 1 - NECK)
		var side := gap.normalized().cross(Vector3.UP)
		var to := _at[i - 1] + gap.normalized() * SEG * big + side * 0.05 * big * sin(_time * 1.1 - i * 0.7)
		var wave := sin(i * 0.78 - _time * 1.15)
		to.y = level - 1.70 - 0.7 * far + hump * 2.5 * maxf(wave, -0.3) * (1.0 - 0.6 * far) * smoothstep(0.0, 0.12, far) * (1.0 - limp)
		to.y = lerpf(_at[i].y, to.y, 1.0 if delta == 0.0 else 1.0 - exp(-4.0 * delta))
		_at[i] = to
	var x := Vector3.UP.cross(run).normalized()
	for i in COUNT:
		_p[i] = (_at[i] - global_position) / big
		var way := (_at[maxi(i - 1, 0)] - _at[mini(i + 1, COUNT - 1)]).normalized()
		var flat := Vector3.UP.cross(way)
		_r[i] = x if flat.length() < 0.35 or i < NECK - 2 else flat.normalized()
		if i > 0 and _r[i].dot(_r[i - 1]) < 0.0 and i < NECK + 2:
			_r[i] = _r[i - 1]
	_skin.set_shader_parameter("spine", _p)
	_skin.set_shader_parameter("flank", _r)
	for one: ShaderMaterial in [_skin, _rigid]:
		one.set_shader_parameter("hurt", hurt)
	_eye.set_shader_parameter("glow", glow)
	_head.transform = Transform3D(Basis(x, run.cross(x), run).scaled(Vector3.ONE * skull), _p[0])
	_jaw.rotation.x = 0.03 + 0.95 * gape + 0.02 * sin(_time * 1.4)
	_tongue.scale = Vector3(1, 1, 0.55 + 0.55 * gape)
	_tongue.rotation.x = -0.25 * gape + 0.10 * sin(_time * 5.0) * gape


func head() -> Node3D:
	return _head


## 물 위에서 벨 수 있는 몸의 점들(세상)
func knots() -> PackedVector3Array:
	return _at
