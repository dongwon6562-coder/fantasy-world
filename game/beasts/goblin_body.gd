class_name GoblinBody
extends Node3D
## 고블린과 트롤의 몸. 사람의 몸놀림(PersonBody)을 빌려 쓰고, 손에 쥔 것을 휘두르고 맞고 비틀거리는 움직임을 더한다.
## 부모가 자리의 임자다. 부모를 옮기면 발이 따라 디딘다.

signal struck                      ## 휘두른 것이 닿을 순간

## 종류마다: 휘두르기 [시각, 오른손의 자리, 무기가 뻗는 쪽](모형의 좌표. x 왼손 쪽, z 앞), 닿는 시각, 허리가 돌아가는 양,
## 쉴 때와 싸울 때의 손, 몸놀림의 재빠름, 낮추는 몸, 목소리의 자리와 들리는 거리
const KINDS := {
	"goblin": {
		swings = {
			"chop": [[0.0, Vector3(-0.22, 0.74, 0.20), Vector3(-0.10, 0.90, 0.42)], [0.46, Vector3(-0.20, 1.10, 0.02), Vector3(-0.05, 0.62, -0.78)], [0.62, Vector3(-0.19, 1.13, 0.00), Vector3(-0.05, 0.50, -0.86)],
				[0.76, Vector3(-0.06, 0.62, 0.46), Vector3(0.10, -0.30, 0.95)], [0.92, Vector3(0.02, 0.42, 0.40), Vector3(0.22, -0.72, 0.66)], [1.35, Vector3(-0.22, 0.74, 0.20), Vector3(-0.10, 0.90, 0.42)]],
			"sweep": [[0.0, Vector3(-0.22, 0.74, 0.20), Vector3(-0.10, 0.90, 0.42)], [0.40, Vector3(-0.42, 0.86, 0.02), Vector3(-0.72, 0.30, -0.62)], [0.54, Vector3(-0.44, 0.86, -0.02), Vector3(-0.70, 0.22, -0.68)],
				[0.68, Vector3(-0.10, 0.74, 0.48), Vector3(0.05, 0.02, 1.0)], [0.80, Vector3(0.18, 0.68, 0.32), Vector3(0.86, -0.05, 0.50)], [1.25, Vector3(-0.22, 0.74, 0.20), Vector3(-0.10, 0.90, 0.42)]],
		},
		hits = {"chop": 0.75, "sweep": 0.67}, twist = {"chop": Vector3(18, 16, 0), "sweep": Vector3(6, 34, 0)},
		relaxed = [Vector3(-0.21, 0.52, 0.10), Vector3(-0.12, -0.30, 0.95)], ready = [Vector3(-0.22, 0.74, 0.20), Vector3(-0.10, 0.90, 0.42)],
		quick = 1.7, low = 0.055, mouth = 1.0, unit = 4.0, far = 45.0,
	},
	"troll": {
		swings = {
			"chop": [[0.0, Vector3(-0.72, 1.28, 0.52), Vector3(-0.22, 0.78, 0.58)], [0.95, Vector3(-0.52, 2.18, 0.30), Vector3(-0.05, 0.72, -0.69)], [1.25, Vector3(-0.50, 2.24, 0.24), Vector3(-0.05, 0.60, -0.80)],
				[1.52, Vector3(-0.22, 1.05, 1.18), Vector3(0.10, -0.42, 0.90)], [1.90, Vector3(-0.20, 0.98, 1.15), Vector3(0.10, -0.46, 0.88)], [2.90, Vector3(-0.72, 1.28, 0.52), Vector3(-0.22, 0.78, 0.58)]],
			"sweep": [[0.0, Vector3(-0.72, 1.28, 0.52), Vector3(-0.22, 0.78, 0.58)], [0.80, Vector3(-1.02, 1.35, 0.10), Vector3(-0.88, 0.06, -0.47)], [1.02, Vector3(-1.04, 1.32, 0.02), Vector3(-0.84, 0.02, -0.54)],
				[1.30, Vector3(-0.32, 1.10, 1.12), Vector3(0.02, -0.16, 0.99)], [1.50, Vector3(0.26, 1.12, 0.86), Vector3(0.86, -0.12, 0.50)], [2.50, Vector3(-0.72, 1.28, 0.52), Vector3(-0.22, 0.78, 0.58)]],
		},
		hits = {"chop": 1.50, "sweep": 1.28}, twist = {"chop": Vector3(20, 10, 0), "sweep": Vector3(6, 32, 0)},
		relaxed = [Vector3(-0.72, 0.98, 0.42), Vector3(-0.20, -0.42, 0.88)], ready = [Vector3(-0.72, 1.28, 0.52), Vector3(-0.22, 0.78, 0.58)],
		quick = 0.75, low = 0.05, mouth = 2.2, unit = 9.0, far = 90.0,
	},
	# 돌지기와 빈 갑옷은 돌트롤의 뼈대를 키우거나 줄여 쓴다. 자리는 돌트롤의 크기로 적고 setup에서 grown을 곱한다
	"warden": {
		shape = "troll", grown = 1.2,
		swings = {
			"chop": [[0.0, Vector3(-0.72, 1.28, 0.52), Vector3(-0.22, 0.78, 0.58)], [0.90, Vector3(-0.52, 2.18, 0.30), Vector3(-0.05, 0.72, -0.69)], [1.22, Vector3(-0.50, 2.24, 0.24), Vector3(-0.05, 0.60, -0.80)],
				[1.46, Vector3(-0.22, 1.05, 1.18), Vector3(0.10, -0.42, 0.90)], [2.75, Vector3(-0.20, 0.98, 1.15), Vector3(0.10, -0.46, 0.88)], [3.45, Vector3(-0.72, 1.28, 0.52), Vector3(-0.22, 0.78, 0.58)]],
			"sweep": [[0.0, Vector3(-0.72, 1.28, 0.52), Vector3(-0.22, 0.78, 0.58)], [0.72, Vector3(-1.02, 1.35, 0.10), Vector3(-0.88, 0.06, -0.47)], [0.92, Vector3(-1.04, 1.32, 0.02), Vector3(-0.84, 0.02, -0.54)],
				[1.18, Vector3(-0.32, 1.10, 1.12), Vector3(0.02, -0.16, 0.99)], [1.36, Vector3(0.26, 1.12, 0.86), Vector3(0.86, -0.12, 0.50)], [2.10, Vector3(-0.72, 1.28, 0.52), Vector3(-0.22, 0.78, 0.58)]],
			"back": [[0.0, Vector3(0.20, 1.20, 0.80), Vector3(0.84, 0.10, 0.53)], [0.40, Vector3(0.24, 1.38, 0.62), Vector3(0.88, 0.32, -0.34)], [0.60, Vector3(0.24, 1.40, 0.60), Vector3(0.86, 0.34, -0.40)],
				[0.84, Vector3(-0.22, 1.12, 1.12), Vector3(0.05, -0.14, 0.99)], [1.02, Vector3(-0.84, 1.16, 0.72), Vector3(-0.86, -0.10, 0.50)], [1.80, Vector3(-0.72, 1.28, 0.52), Vector3(-0.22, 0.78, 0.58)]],
			"stab": [[0.0, Vector3(-0.72, 1.28, 0.52), Vector3(-0.22, 0.78, 0.58)], [0.62, Vector3(-0.80, 1.34, 0.02), Vector3(0.12, 0.02, 0.99)], [0.94, Vector3(-0.82, 1.35, -0.08), Vector3(0.14, 0.02, 0.99)],
				[1.12, Vector3(-0.22, 1.24, 1.22), Vector3(0.04, -0.10, 0.99)], [1.50, Vector3(-0.22, 1.20, 1.18), Vector3(0.04, -0.14, 0.99)], [2.30, Vector3(-0.72, 1.28, 0.52), Vector3(-0.22, 0.78, 0.58)]],
		},
		hits = {"chop": 1.44, "sweep": 1.16, "back": 0.82, "stab": 1.10}, twist = {"chop": Vector3(22, 10, 0), "sweep": Vector3(6, 34, 0), "back": Vector3(5, -34, 0), "stab": Vector3(12, 26, 0)},
		relaxed = [Vector3(-0.72, 0.98, 0.42), Vector3(-0.20, -0.42, 0.88)], ready = [Vector3(-0.72, 1.28, 0.52), Vector3(-0.22, 0.78, 0.58)],
		quick = 0.75, low = 0.05, mouth = 2.2, unit = 9.0, far = 90.0,
	},
	"husk": {
		shape = "troll", grown = 0.80,
		swings = {
			"chop": [[0.0, Vector3(-0.72, 1.28, 0.52), Vector3(-0.22, 0.78, 0.58)], [0.72, Vector3(-0.52, 2.18, 0.30), Vector3(-0.05, 0.72, -0.69)], [0.96, Vector3(-0.50, 2.24, 0.24), Vector3(-0.05, 0.60, -0.80)],
				[1.16, Vector3(-0.22, 1.05, 1.18), Vector3(0.10, -0.42, 0.90)], [1.50, Vector3(-0.20, 0.98, 1.15), Vector3(0.10, -0.46, 0.88)], [2.20, Vector3(-0.72, 1.28, 0.52), Vector3(-0.22, 0.78, 0.58)]],
			"sweep": [[0.0, Vector3(-0.72, 1.28, 0.52), Vector3(-0.22, 0.78, 0.58)], [0.60, Vector3(-1.02, 1.35, 0.10), Vector3(-0.88, 0.06, -0.47)], [0.80, Vector3(-1.04, 1.32, 0.02), Vector3(-0.84, 0.02, -0.54)],
				[1.00, Vector3(-0.32, 1.10, 1.12), Vector3(0.02, -0.16, 0.99)], [1.16, Vector3(0.26, 1.12, 0.86), Vector3(0.86, -0.12, 0.50)], [1.90, Vector3(-0.72, 1.28, 0.52), Vector3(-0.22, 0.78, 0.58)]],
		},
		hits = {"chop": 1.14, "sweep": 0.98}, twist = {"chop": Vector3(20, 10, 0), "sweep": Vector3(6, 32, 0)},
		relaxed = [Vector3(-0.66, 0.92, 0.46), Vector3(0.10, -0.62, 0.78)], ready = [Vector3(-0.72, 1.28, 0.52), Vector3(-0.22, 0.78, 0.58)],
		quick = 1.0, low = 0.04, mouth = 2.0, unit = 5.0, far = 50.0,
	},
}
## 저마다 다른 옷의 빛깔: [조끼, 셔츠, 바지]
const RAGS := [
	[Color(0.075, 0.045, 0.025), Color(0.100, 0.085, 0.060), Color(0.050, 0.040, 0.030)], [Color(0.110, 0.038, 0.026), Color(0.150, 0.125, 0.085), Color(0.055, 0.052, 0.045)],
	[Color(0.050, 0.056, 0.034), Color(0.080, 0.062, 0.044), Color(0.090, 0.062, 0.036)], [Color(0.130, 0.095, 0.055), Color(0.070, 0.068, 0.062), Color(0.040, 0.034, 0.032)],
]

var body := PersonBody.new()
var who := "goblin"
var weapon := "club"
## 싸울 자세 0~1
var guard := 0.0
## 비틀거림 0~1. 스스로 잦아든다
var shaken := 0.0
var shaken_from := Vector3.BACK    ## 맞은 쪽(모형의 좌표)
var _kind: Dictionary
var _held: Node3D
var _voice := AudioStreamPlayer3D.new()
var _swing := ""
var _time := 0.0
var _hit := false
var _grip: Variant                 # 손에서 본 무기의 자리. 쓰러져 있을 때만 쓴다


## 몸을 입는다. look은 0~1의 수로 살갗의 빛깔을 조금씩 다르게 한다
func setup(kind: String, holds: String, look: float) -> void:
	who = kind
	_kind = _grown(KINDS[who])
	weapon = holds
	var shape: String = _kind.get("shape", who)      # 몸을 빌려 온 짐승
	var model: Node3D = load("res://people/models/%s.glb" % shape).instantiate()
	model.name = "Model"
	add_child(model)
	PersonLook.dress(model, shape)
	var tint := Vector3(0.86, 0.85, 0.83) * Vector3(lerpf(0.80, 1.18, look), lerpf(0.86, 1.02, fmod(look * 7.0, 1.0)), lerpf(0.72, 1.10, fmod(look * 3.0, 1.0)))
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mesh.layers |= 2
		if mesh.name.begins_with("skin"):
			mesh.material_override = mesh.material_override.duplicate()
			mesh.material_override.set_shader_parameter("tint", tint)
		elif who == "goblin" and mesh.name.begins_with("cloth"):
			var rag: Color = RAGS[int(look * 97.0) % RAGS.size()][["cloth__vest", "cloth__shirt", "cloth__trousers"].find(String(mesh.name))]
			mesh.material_override = mesh.material_override.duplicate()
			mesh.material_override.set_shader_parameter("tint", Vector3(rag.r, rag.g, rag.b))
		elif mesh.name == "leather__buttons":
			mesh.visible = false
	_clad(model)
	if shape == who:
		PersonLook.lighten(model, who)
	_voice.position = Vector3(0, _kind.mouth, 0.1)
	_voice.unit_size = _kind.unit
	_voice.max_distance = _kind.far
	add_child(_voice)
	body.name = "Body"
	get_parent().add_child(body)
	body.owner = get_parent()
	body.setup(model, _voice, shape, true)
	body.ease = 0.10
	body.walk.quick = _kind.quick
	_held = _make_held()
	add_child(_held)
	for mesh: GeometryInstance3D in _held.find_children("*", "MeshInstance3D", true, false):
		mesh.layers |= 2
		mesh.visibility_range_end = 45.0
	_held.name = "Held"


## 빌린 몸을 키우거나 줄이는 만큼 손의 자리도 옮긴다
static func _grown(from: Dictionary) -> Dictionary:
	if not from.has("grown"):
		return from
	var out := from.duplicate(true)
	var by: float = from.grown
	for swing: String in out.swings:
		for beat: Array in out.swings[swing]:
			beat[1] *= by
	for pose: Array in [out.relaxed, out.ready]:
		pose[0] *= by
	out.mouth *= by
	out.low *= by
	return out


func _make_held() -> Node3D:
	return Arms.make(weapon)


## 몸 위에 더 입을 것이 있으면 여기서 입힌다
func _clad(_model: Node3D) -> void:
	pass


func _process(delta: float) -> void:
	if not is_visible_in_tree() or body.skeleton == null:
		return
	var spot: Array = [(_kind.relaxed[0] as Vector3).lerp(_kind.ready[0], guard), (_kind.relaxed[1] as Vector3).normalized().slerp((_kind.ready[1] as Vector3).normalized(), guard)]
	if _swing:
		_time += delta
		spot = _along(_kind.swings[_swing])
		if not _hit and _time >= _kind.hits[_swing]:
			_hit = true
			struck.emit()
		if _swing and _time >= _kind.swings[_swing][-1][0]:
			_swing = ""
	if body.fallen or body.is_lying():
		body.grasp.erase("right")
		if _held.get_parent() == self:       # 나가떨어져도 무기는 손에 쥐고 있다
			var hand := _hand()
			if _grip == null:
				_grip = hand.affine_inverse() * _held.global_transform
			_held.global_transform = hand * (_grip as Transform3D)
	else:
		_grip = null
		body.grasp.right = {at = spot[0], along = (spot[1] as Vector3).normalized(), much = 1.0 - 0.7 * shaken, held_at = body.grasp.get("right", {}).get("held_at", spot[0]), held_along = body.grasp.get("right", {}).get("held_along", spot[1])}
		var ahead: Vector3 = body.grasp.right.held_along
		_held.transform = Transform3D(Basis.looking_at(-ahead, Vector3.UP if absf(ahead.normalized().y) < 0.95 else Vector3.BACK), body.grasp.right.held_at)
	shaken = move_toward(shaken, 0.0, delta / 0.55)
	body.bare = move_toward(body.bare, clampf(guard * 0.55 + float(_swing != "") * 0.45, 0.0, 1.0), delta * 5.0)


## 사람의 몸놀림이 뼈를 정하기 바로 앞에 끼어들 수 없으므로, 허리의 돌아감은 쉬는 자세에 얹어 준다
func lean() -> void:
	var rest: Dictionary = body._rest_pose
	var turn := Vector3(10.0 * guard, 0, 0)
	if _swing:
		var beat: float = _kind.hits[_swing]
		var back := smoothstep(0.0, beat * 0.7, _time) * (1.0 - smoothstep(beat * 0.80, beat, _time))
		var through := smoothstep(beat * 0.80, beat * 1.05, _time) * (1.0 - smoothstep(beat * 1.2, _kind.swings[_swing][-1][0], _time))
		var twist: Vector3 = _kind.twist[_swing]
		turn += Vector3(-0.5 * twist.x, -twist.y, 0) * back + twist * through
	var push := shaken * shaken
	body.walk.low = _kind.low * guard + 0.05 * push
	rest.spine_1 = turn * 0.40 + Vector3(-18.0 * shaken_from.z, 0, 16.0 * shaken_from.x) * push
	rest.spine_2 = turn * 0.35 + Vector3(-12.0 * shaken_from.z, 0, 10.0 * shaken_from.x) * push
	rest.spine_3 = turn * 0.25
	rest.neck = -turn * Vector3(0.35, 0.45, 0) + Vector3(-16.0 * shaken_from.z, 0, 0) * push
	rest.left_arm = Vector3(2.0 - 26.0 * guard, 0, 1.0 + 16.0 * guard + 24.0 * push)
	rest.left_elbow = Vector3(-52.0 * guard, 0, 0)


func swing(kind: String) -> void:
	_swing = kind
	_time = 0.0
	_hit = false


func is_swinging() -> bool:
	return _swing != ""


## 휘두르기를 시작해 닿기까지의 어디쯤인가 0~1. 휘두르지 않으면 0
func windup() -> float:
	return clampf(_time / _kind.hits[_swing], 0.0, 1.0) if _swing and not _hit else 0.0


## 맞아서 비틀거린다. from은 맞은 자리에서 본 세상 좌표
func stagger(from: Vector3, much := 1.0) -> void:
	_swing = ""
	shaken = much
	shaken_from = (global_basis.inverse() * (from - global_position) * Vector3(1, 0, 1)).normalized()


func _along(path: Array) -> Array:
	var k := 0
	while k < path.size() - 2 and path[k + 1][0] < _time:
		k += 1
	var part := clampf(inverse_lerp(path[k][0], path[k + 1][0], _time), 0.0, 1.0)
	part = part * part if k == 2 else smoothstep(0.0, 1.0, part)
	return [path[k][1].lerp(path[k + 1][1], part), path[k][2].normalized().slerp(path[k + 1][2].normalized(), part)]


func _hand() -> Transform3D:
	return body.skeleton.global_transform * body.skeleton.get_bone_global_pose(body.skeleton.find_bone("right_hand"))


## 쓰러지며 무기를 놓친다
func drop() -> void:
	_swing = ""
	var at := _held.global_transform
	remove_child(_held)
	get_parent().add_child(_held)
	_held.top_level = true
	_held.global_transform = at
	var ground := global_position.y + 0.025
	var tween := create_tween().set_parallel()
	tween.tween_property(_held, "global_position", Vector3(at.origin.x, ground, at.origin.z) - global_basis.x * 0.25, 0.42).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(_held, "quaternion", Quaternion(Basis.looking_at(-Vector3(at.basis.z.x, 0.02, at.basis.z.z).normalized(), Vector3.RIGHT if absf(at.basis.z.x) < 0.7 else Vector3.BACK)), 0.42)


func speak(sound: String, louder := 0.0) -> void:
	_voice.stream = load("res://beasts/sounds/%s.ogg" % sound)
	_voice.volume_db = louder
	_voice.play()
