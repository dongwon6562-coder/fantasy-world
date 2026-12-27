class_name Tack
extends Node3D
## 말의 안장과 굴레와 고삐, 그 위에 앉은 사람의 다리와 고삐 쥔 두 손. 말 모형의 뼈대 밑에 단다.
## 모형은 art/beasts/tack.py가 만든다. 좌표는 말 모형의 것(머리가 +z, 사람의 오른쪽이 -x)이다.

const RING := Vector3(0.0959, 1.3626, 1.5654)      ## 고삐가 묶이는 재갈 고리(왼쪽)
const HORN := Vector3(0.0, 1.765, 0.43)            ## 아무도 타지 않았을 때 고삐를 걸쳐 두는 앞테
const HANDS := Vector3(0.090, 2.05, 0.64)          ## 고삐를 쥔 왼손의 자리
const ELBOW := Vector3(0.26, 1.93, 0.05)
const GRIP := Vector3(0.0, -0.034, -0.008)         ## 팔 모형에서 손아귀의 자리
const ON_HEAD := ["leather__bridle", "steel__bit"]
const RIDER := ["cloth__ridertrousers", "leather__riderboots"]

var pull := 0.0                  ## 고삐를 당기는 정도
var steer := 0.0                 ## 왼쪽 +, 오른쪽 -로 고삐를 끄는 정도
var one_hand := false            ## 오른손은 칼이나 마법을 쥐어 왼손만 고삐를 쥔다

var _body: FourBody
var _hooks: Array[Node] = []
var _size := 1.0
var _rider: Array[Node3D] = []
var _hands: Array[Node3D] = []   # 왼손, 오른손
var _reins: Array[MeshInstance3D] = []
var _ridden := false
var _held := 0.0                 # 고삐가 손에 들린 정도
var _free := 0.0                 # 오른손이 고삐를 놓은 정도


static func make(body: FourBody) -> Tack:
	var made := Tack.new()
	made._body = body
	made._size = body.size
	body.skeleton.add_child(made)
	made._dress()
	return made


func _dress() -> void:
	var all: Node3D = load("res://beasts/models/tack.glb").instantiate()
	PersonLook.dress(all)
	var on := {}
	for bone: String in ["spine_2", "head"]:
		var hook := BoneAttachment3D.new()
		hook.bone_name = bone
		_body.skeleton.add_child(hook)
		_hooks.append(hook)
		on[bone] = Node3D.new()
		on[bone].basis = _body.frame().inverse()
		hook.add_child(on[bone])
	var sleeve: MeshInstance3D = all.find_child("cloth__ridersleeve", true, false)
	for part: MeshInstance3D in all.find_children("*", "MeshInstance3D", true, false):
		if part == sleeve:
			continue
		part.owner = null
		part.get_parent().remove_child(part)
		on["head" if String(part.name) in ON_HEAD else "spine_2"].add_child(part)
		part.layers |= 2
		part.visibility_range_end = 40.0
		if String(part.name) in RIDER:
			_rider.append(part)
			part.visible = false
	for i in 2:
		var hand := Node3D.new()
		var arm: Node3D = load("res://people/models/arm_grip.glb").instantiate()
		PersonLook.dress(arm)
		Gear.keep_dressed(arm, "grip")
		arm.position = -GRIP
		var was: MeshInstance3D = arm.find_child("cloth__sleeve", true, false)      # 가까이 보이는 팔이라 소매를 고운 것으로 바꾼다
		was.mesh = sleeve.mesh
		was.material_override = sleeve.material_override
		hand.add_child(arm)
		hand.visible = false
		add_child(hand)
		_hands.append(hand)
	for i in 3:                      # 왼쪽, 오른쪽, 두 손 사이로 늘어진 끝
		var rein := MeshInstance3D.new()
		rein.mesh = _strip()
		rein.material_override = _leather()
		rein.custom_aabb = AABB(Vector3(-0.8, 1.0, 0.0), Vector3(1.6, 1.4, 2.2))
		rein.layers |= 2
		add_child(rein)
		_reins.append(rein)
	all.free()


## 고삐 한 가닥. 길을 따라 구부리는 일은 셰이더가 한다. UV.x가 길 위의 자리, UV.y가 너비
func _strip() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 41:
		for side in 2:
			tool.set_normal(Vector3.UP)
			tool.set_uv(Vector2(i / 40.0, side))
			tool.add_vertex(Vector3(side * 0.02, 0, i * 0.03))
	return tool.commit()


static var _rein_material: ShaderMaterial


func _leather() -> ShaderMaterial:
	if _rein_material == null:
		_rein_material = ShaderMaterial.new()
		_rein_material.shader = load("res://beasts/shaders/rein.gdshader")
		_rein_material.set_shader_parameter("weave_tex", load("res://people/textures/leather.webp"))
	return _rein_material


func remove() -> void:
	for hook in _hooks:
		hook.queue_free()
	queue_free()


## 사람이 올라타거나 내렸다
func ride(on: bool) -> void:
	_ridden = on
	for part in _rider:
		part.visible = on
	for hand in _hands:
		hand.visible = on
	if not on:
		pull = 0.0
		steer = 0.0


## 앉은 사람의 눈이 있을 자리(세계 좌표). high는 앉는 자리에서 눈까지의 높이(m)
func eye(high: float) -> Vector3:
	return _body.spot("spine_2") + _body.global_basis * (Vector3(0, 1.622 - 1.40, 0.02) * _size + Vector3(0, high, 0))


## 뼈가 움직인 다음에 부른다
func follow(delta: float) -> void:
	_held = lerpf(_held, float(_ridden), 1.0 - exp(-7.0 * delta))
	_free = lerpf(_free, float(one_hand), 1.0 - exp(-9.0 * delta))
	var sway := _body.shift("chest")
	var ends: Array[Vector3] = []
	for i in 2:
		var s := 1.0 if i == 0 else -1.0
		var side := Vector3(s, 1, 1)
		var at := HANDS * side + sway + Vector3(steer * 0.05, 0.035 * absf(steer), -0.05 * maxf(steer * s, 0.0)) + Vector3(0, 0.02, -0.15) * pull
		if i == 0:
			at.x -= 0.06 * _free
		var ring := _body.carried("head", RING * side)
		var hand := _hands[i]
		if _ridden:
			hand.visible = i == 0 or _free < 0.5
			var elbow := ELBOW * side + sway * 0.5
			var back := (elbow - at).normalized()
			var up := Vector3(-0.52 * s, -0.85, 0.0)        # 손바닥은 안쪽 아래를 본다
			up = (up - back * up.dot(back)).normalized()
			hand.transform = Transform3D(Basis(up.cross(back) * s, up, back) * Basis.from_scale(Vector3.ONE / _size), at)
		var hold := at + Vector3(0.0, -0.004, 0.012)
		if i == 1:                   # 칼을 뽑으면 오른쪽 고삐도 왼손으로 넘긴다
			hold = hold.lerp(_hands[0].position + Vector3(-0.02, -0.02, 0.03), _free)
		var end := (HORN + sway + Vector3(0.03 * s, 0, 0)).lerp(hold, _held)
		var slack := lerpf(0.20, lerpf(0.10, 0.03, pull), _held)
		var mid := ring.lerp(end, 0.46)
		mid = Vector3((0.52 - 0.06 * _held) * s + mid.x * 0.2, mid.y - slack, mid.z)
		ends.append(end)
		_reins[i].set_instance_shader_parameter("from", ring)
		_reins[i].set_instance_shader_parameter("mid", mid)
		_reins[i].set_instance_shader_parameter("to", end)
	_reins[2].set_instance_shader_parameter("from", ends[0])
	_reins[2].set_instance_shader_parameter("mid", (ends[0] + ends[1]) / 2.0 + Vector3(0.012, -0.20, -0.10) * maxf(_held, 0.15))
	_reins[2].set_instance_shader_parameter("to", ends[1])


## 고삐를 쥔 손을 감추거나 드러낸다
func show_hands(on: bool) -> void:
	for hand in _hands:
		hand.visible = on and _ridden
