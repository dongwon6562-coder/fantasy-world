class_name FenLand
extends Node3D
## 안개 갈대밭(7번 땅)의 것들: 늘 엷게 끼는 물안개. 등불 길의 등불이 켜지면 둘레의 안개가 걷힌다.

const BOX := Rect2(-2980, 1600, 1680, 1820)

static var here: FenLand
static var mist := 0.0           ## 지금 보는 사람 둘레에 낀 안개(0~1). alley.gd가 하늘의 안개에 보탠다

var _look := 0.0


func _ready() -> void:
	here = self
	name = "FenLand"


func _process(delta: float) -> void:
	_look -= delta
	if _look > 0.0:
		return
	_look = 0.25
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var eye := camera.global_position
	var want := 0.0
	if BOX.grow(60.0).has_point(Vector2(eye.x, eye.z)):
		want = murk(eye) * lerpf(lerpf(0.50, 0.28, smoothstep(4.0, 30.0, Day.sun().y)), 0.62, maxf(1.0 - Day.light, Day.night))
	mist = move_toward(mist, want, 0.02)


## 이 자리에 안개가 끼는 정도. 물가의 낮은 데에 짙고, 높이 오르면 엷다
static func murk(at: Vector3) -> float:
	if FenReeds.map == null:
		return 0.0
	var sum := 0.0
	for i in 5:
		var p := Vector2(at.x, at.z) + (Vector2.ZERO if i == 0 else Vector2.from_angle(i * PI / 2.0) * 60.0)
		if BOX.has_point(p):
			sum += FenReeds.map.get_pixel(clampi(int((p.x - BOX.position.x) / 4.0), 0, FenReeds.map.get_width() - 1), clampi(int((p.y - BOX.position.y) / 4.0), 0, FenReeds.map.get_height() - 1)).g
	return sum / 5.0 * smoothstep(34.0, 8.0, at.y - Wilds.height(at.x, at.z))
