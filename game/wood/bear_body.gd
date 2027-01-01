class_name BearBody
extends TuskerBody
## 검은 멧곰의 몸짓. 이끼엄니의 무거운 걸음을 함께 쓰고, 두 발로 일어서기와 앞발 후려치기를 더한다.

const BIG := 1.52                ## 어깨 높이 약 1.25m, 일어서면 2.8m
const SHOW := {fur_near = 11.0, fur_far = 70.0, eye = 30.0, mouth = 30.0}

var upright := 0.0               ## 두 발로 일어선 정도
var swipe := 0.0                 ## 앞발을 휘두른 정도. +면 왼발, -면 오른발로 0에서 1까지 지나간다
var slam := 0.0                  ## 들었던 앞발을 내리찍는 정도


func _init() -> void:
	size = BIG


func _model() -> Node3D:
	_tilted = load("res://beasts/models/bear.glb").instantiate()
	BeastLook.dress(_tilted, "bear")
	for node: MeshInstance3D in _tilted.find_children("*", "MeshInstance3D", true, false):
		var key := String(node.name)
		if SHOW.has(key):
			node.visibility_range_end = SHOW[key]
	return _tilted


func _glow() -> void:
	pass


func _gait() -> Dictionary:
	var k := clampf(speed / 8.5, 0.0, 1.0)
	return {time = lerpf(1.35, 0.46, sqrt(k)), duty = lerpf(0.70, 0.34, k), lift = lerpf(0.06, 0.15, k),
		order = [0.0, lerpf(0.25, 0.52, k), lerpf(0.5, 0.12, k), lerpf(0.75, 0.64, k)], bound = smoothstep(0.4, 1.0, k)}


func _pose(gait: Dictionary) -> void:
	rear = upright * 1.95
	toss = clampf(swipe * 1.4, -1.0, 1.0) * sin(PI * absf(swipe)) * 0.55
	var was := gaze
	gaze.y -= 0.75 * upright         # 일어서도 앞을 본다
	super(gait)
	gaze = was


func _bend(bone: String, down: float, left: float, tilt: float) -> void:
	super(bone, down - (0.035 if bone == "jaw" else 0.0), left, tilt)      # 입술을 꼭 다문다


func study(kind: String, time: float) -> void:
	upright = float(kind in ["stand", "stand_roar"])
	swipe = {swipe = time}.get(kind, 0.0)
	super({stand_roar = "roar", run = "charge"}.get(kind, kind), time)
	if kind == "stand_roar":
		hoist = 0.3
		_pose(_gait())


func _planted(bone: String, foot: Array) -> Vector3:
	var side := bone.right(1)
	var at: Vector3 = _rest[bone]
	var is_fore := bone.begins_with("paw")
	var moving := maxf(_going, paw_at if is_fore else 0.0)
	at.z += foot[0] * moving
	at.y += foot[1] * moving + maxf(-foot[2], 0.0) * 0.03 * _going
	at.x *= 1.0 - 0.12 * _going
	if is_fore:
		var s := 1.0 if side == "l" else -1.0
		var mine := swipe * s
		if upright > 0.0 or mine > 0.0:
			_bend("scapula_" + side, 0.0, 0.0, 0.0)
		if upright > 0.0:             # 가슴 앞에 늘어뜨린다
			var chest := _joint("arm_" + side)
			at = at.lerp(chest + Vector3(s * 0.05, -0.20 - 0.10 * slam, 0.27 + 0.02 * sin(_time * 3.0 + s)), minf(upright * 1.3, 1.0))
		if mine > 0.0:                # 바깥에서 안으로 크게 후려친다
			var shoulder := _joint("arm_" + side)
			var lift := smoothstep(0.0, 0.38, mine)
			var through := smoothstep(0.40, 0.66, mine)
			var out := shoulder + Vector3(s * 0.30, 0.10, 0.20).lerp(Vector3(-s * 0.16, -0.12, 0.40), through)
			at = at.lerp(out, lift * (1.0 - smoothstep(0.74, 1.0, mine)))
	elif upright > 0.0:
		at.x *= 1.0 + 0.10 * upright
		at.z -= 0.02 * upright
	if fallen > 0.0:
		at += Vector3(-0.10, 0.10, 0.10 if is_fore else -0.06) * fallen
	return at
