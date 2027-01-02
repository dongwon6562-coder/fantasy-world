class_name DrownedBody
extends RisenBody
## 물에 빠져 죽은 이들의 몸. 묻힌 병사의 몸(재질 하나, 한 번에 그림)을 빌려 쓰되 무기가 없고, 두 손으로 할퀴고 움켜쥔다.
## 모형은 art/river/drowned.py가 만든다.

const PALE := [Color(0.205, 0.225, 0.155), Color(0.225, 0.245, 0.180), Color(0.250, 0.235, 0.165)]
const DYES := [Color(0.030, 0.045, 0.040), Color(0.060, 0.030, 0.022), Color(0.035, 0.032, 0.050)]
## 왼손: [늘어뜨린 데, 앞으로 뻗은 데, 움켜쥐는 데]
const LEFT := [[Vector3(0.28, 0.80, 0.14), Vector3(0.05, -0.55, 0.83)], [Vector3(0.20, 1.22, 0.46), Vector3(-0.10, 0.10, 0.99)], [Vector3(0.10, 1.20, 0.60), Vector3(-0.30, 0.02, 0.95)]]

static var _ways := {}

var kind := "man"                  ## man, hag
var _tilt := 0.0                   # 꺾인 고개


func _book() -> Dictionary:
	if _ways.is_empty():
		var way: Dictionary = (BANDITS["bandit"] as Dictionary).duplicate(true)
		way.merge({relaxed = [Vector3(-0.29, 0.80, 0.12), Vector3(-0.04, -0.60, 0.80)], ready = [Vector3(-0.20, 1.26, 0.44), Vector3(0.08, 0.16, 0.98)], quick = 0.72, low = 0.075, unit = 5.0, far = 50.0}, true)
		for swing: String in way.swings:       # 무겁고 느리게 들었다가 덮치듯 내린다
			way.swings[swing][0] = [0.0, way.ready[0], way.ready[1]]
			way.swings[swing][-1] = [way.swings[swing][-1][0] + 0.25, way.ready[0], way.ready[1]]
		_ways["bandit"] = way
	return _ways


func _shape_of(look: float) -> String:
	shape = "drowned_" + kind
	_tilt = lerpf(-20.0, 20.0, fmod(look * 13.0, 1.0))
	return shape


func _poses(_shape: String) -> String:
	return "bandit1" if kind == "man" else "bandit3"


func _dress(model: Node3D, of: String) -> void:
	super(model, of)
	var i := int(_dye * 91.0)
	var skin: Color = PALE[i % 3]
	var dye: Color = DYES[(i / 3) % 3]
	_skin.set_shader_parameter("hide", Vector3(skin.r, skin.g, skin.b))
	_skin.set_shader_parameter("dye", Vector3(dye.r, dye.g, dye.b))
	_skin.set_shader_parameter("pelt", Vector3(0.28, 0.30, 0.26))
	_skin.set_shader_parameter("fire", Vector3(0.11, 0.15, 0.12))
	_skin.set_shader_parameter("wet", 1.0)


func _make_held() -> Node3D:
	return Node3D.new()


func _make_shield() -> Node3D:
	return Node3D.new()


func _reach() -> Array:
	return LEFT


func _hold_shield() -> void:
	var reach := guard
	var left := _reach()
	var at: Vector3 = (left[0][0] as Vector3).lerp(left[1][0], reach)
	var way: Vector3 = (left[0][1] as Vector3).normalized().slerp((left[1][1] as Vector3).normalized(), reach)
	if _swing:
		var beat: float = _kind.hits[_swing]
		var grab := smoothstep(beat * 0.55, beat, _time) * (1.0 - smoothstep(beat + 0.25, beat + 0.7, _time))
		at = at.lerp(left[2][0], grab) + Vector3(0, 0.16, -0.16) * smoothstep(0.1, beat * 0.5, _time) * (1.0 - grab) * (1.0 - smoothstep(beat, beat + 0.5, _time))
		way = way.slerp((left[2][1] as Vector3).normalized(), grab)
	at.y += 0.02 * sin(Time.get_ticks_msec() * 0.0013 + _tilt)
	body.grasp.left = _kept({at = at, along = way, much = 1.0 - 0.6 * shaken, fist = _claw()})


func lean() -> void:
	super()
	body._rest_pose.neck += Vector3(10.0 - 14.0 * guard, 0, _tilt)


## 손가락: 갈퀴처럼 벌리고 있다가 움켜쥐는 순간 오므린다
func _claw() -> float:
	if _swing == "":
		return 0.22
	var beat: float = _kind.hits[_swing]
	return lerpf(0.10, 0.75, smoothstep(beat * 0.85, beat * 1.1, _time))


func _process(delta: float) -> void:
	super(delta)
	if body.grasp.has("right"):
		body.grasp.right.fist = _claw()
