class_name FowlBody
extends Node3D
## 암탉, 수탉, 병아리의 몸짓. 닭은 모형에 든 움직임을 이어 쓰고, 병아리는 뼈를 셈해 움직인다.

## size 모형의 크기, pace 걷는 움직임이 그대로 맞는 빠르기, belly 앉았을 때 낮아지는 높이
const KINDS := {
	hen = {size = 0.0335, pace = 0.115, belly = 0.085},
	cock = {size = 0.044, pace = 0.54, belly = 0.13},
	chick = {size = 1.0, pace = 0.16, belly = 0.020},
}

signal stepped(at: Vector3)

var who := "hen"
var color := ""
var size := 1.0                  ## 저마다의 덩치 배율
var speed := 0.0
var turn := 0.0
var gaze := Vector2.ZERO
var graze := 0.0                 ## 땅을 쪼는 정도
var lie := 0.0                   ## 웅크려 앉은 정도
var sit := 0.0
var wag := 0.0                   ## 날개를 파닥이는 정도(병아리)
var alert := 0.0
var chew := 0.0
var purr := 0.0
var voice := 0.0                 ## 수탉이 우는 동안 1

var _kind: Dictionary
var _model: Node3D
var _anim: AnimationPlayer
var _skeleton: Skeleton3D
var _time := randf() * 20.0
var _phase := 0.0
var _now := ""
var _left := 0.0


static func make(kind: String, tint := "") -> FowlBody:
	var made := FowlBody.new()
	made.who = kind
	made.color = tint
	return made


func _ready() -> void:
	_kind = KINDS[who]
	_model = load("res://beasts/models/%s.glb" % who).instantiate()
	_model.scale = Vector3.ONE * _kind.size * size
	add_child(_model)
	BeastLook.dress(_model, who, color)
	_anim = _model.find_child("AnimationPlayer", true, false)
	_skeleton = _model.find_children("*", "Skeleton3D", true, false)[0]
	if _anim:
		for name: String in ["walk", "idle", "look", "eat", "peck"]:
			if _anim.has_animation(name):
				_anim.get_animation(name).loop_mode = Animation.LOOP_LINEAR
		_play("stand")


func spot(_bone: String) -> Vector3:
	return to_global(Vector3(0, 0.28 * _kind.size / 0.0335 * size, 0.10) if _anim else Vector3(0, 0.08, 0.02))


func _process(delta: float) -> void:
	move(delta)


func move(delta: float) -> void:
	_time += delta
	_model.position.y = -_kind.belly * maxf(lie, sit) * size
	if _anim == null:
		_chick(delta)
		return
	_left -= delta
	if voice > 0.0 and _anim.has_animation("crow"):
		_play("crow", 0.25)
	elif speed > 0.03:
		_play("walk", 0.18)
		_anim.speed_scale = maxf(speed / (_kind.pace * size), 0.6)
		return
	elif graze > 0.5:
		_play("eat" if who == "hen" else "peck", 0.25)
	elif maxf(lie, sit) > 0.5:
		_play("stand", 0.5)
	elif _left <= 0.0:
		_left = randf_range(1.5, 5.0)
		_play(["stand", "look", "idle"].pick_random(), 0.4)
	_anim.speed_scale = 1.0


func _play(name: String, blend := 0.2) -> void:
	if name == _now:
		return
	_now = name
	_anim.play(name, blend)
	if name in ["walk", "eat", "peck", "look"]:
		_anim.seek(randf() * _anim.current_animation_length)


func _chick(delta: float) -> void:
	var going := smoothstep(0.01, 0.08, speed)
	_phase = fposmod(_phase + delta * speed / (0.087 * size), 1.0)
	var wave := TAU * _phase
	var look := Vector3(gaze.y * -0.5, gaze.x, 0.0)
	look += Vector3(0.12 * _jerk(_time * 0.9), 0.75 * _jerk(_time * 0.7 + 3.0), 0.25 * _jerk(_time * 0.5 + 7.0)) * (1.0 - graze) * (1.0 - 0.7 * going)
	var peck := graze * (0.75 + 0.35 * maxf(sin(_time * 11.0), 0.0) * float(sin(_time * 1.9) > -0.3))
	_turn("root", Basis.from_euler(Vector3(peck * 0.75 + sin(wave * 2.0) * 0.04 * going, 0, sin(wave) * 0.12 * going)))
	_turn("head", Basis.from_euler(look + Vector3(peck * 0.80 - 0.10 * going, 0, 0)))
	var flap := (0.5 + 0.5 * sin(_time * 38.0)) * wag
	_turn("wing_l", Basis(Vector3.BACK, 1.1 * flap))
	_turn("wing_r", Basis(Vector3.BACK, -1.1 * flap))
	for side: float in [-1.0, 1.0]:
		_turn("leg_l" if side > 0.0 else "leg_r", Basis(Vector3.RIGHT, side * sin(wave) * 0.75 * going - peck * 0.75))


## 새의 고개처럼 뚝뚝 끊어지는 값 -1..1
func _jerk(t: float) -> float:
	var i := floori(t)
	return lerpf(_random(i), _random(i + 1), smoothstep(0.72, 0.98, t - i))


func _random(i: int) -> float:
	return fposmod(sin(i * 12.9898) * 43758.5453, 1.0) * 2.0 - 1.0


func _turn(bone: String, basis: Basis) -> void:
	var i := _skeleton.find_bone(bone)
	var rest := _skeleton.get_bone_global_rest(i).basis.orthonormalized()
	_skeleton.set_bone_pose_rotation(i, (_skeleton.get_bone_rest(i).basis * (rest.inverse() * basis * rest)).get_rotation_quaternion())


func study(kind: String, time: float) -> void:
	graze = float(kind == "graze")
	lie = float(kind == "lie")
	voice = float(kind == "crow")
	speed = _kind.pace if kind == "walk" else 0.0
	_time = time
	_left = 99.0
	move(0.0)
	if _anim:
		_anim.seek(time, true)
		_anim.pause()
	set_process(false)
