class_name FourBody
extends WolfBody
## 말, 사슴, 개, 고양이의 몸짓. 늑대의 다리 계산을 물려받고, 풀 뜯기와 앉기, 눕기, 꼬리 흔들기를 더한다.

## size 크기, k 걸음의 크기 배율, gaits 걷기 속보 달리기의 [빠르기, 한 바퀴의 시간], dip 먹을 때 몸을 숙이는 각도, low 엎드렸을 때 엉덩이의 높이, graze 고개를 땅에 대는 각도 [가슴, 목1, 목2, 머리]
const KINDS := {
	horse = {size = 0.92, gaits = [[1.45, 1.10], [3.4, 0.68], [10.0, 0.48]], graze = [0.20, 1.20, 0.20, -0.95], dip = 0.1, low = 0.27, tail = 0.0, hoof = true, head_up = 0.12},
	doe = {size = 0.86, gaits = [[1.1, 0.98], [2.9, 0.58], [10.5, 0.44]], graze = [0.25, 1.30, 0.35, -0.80], dip = 0.2, low = 0.27, tail = 0.0, hoof = true, head_up = 0.05},
	ibex = {size = 1.02, gaits = [[0.95, 0.92], [2.4, 0.54], [8.5, 0.42]], graze = [0.28, 1.05, 0.40, -0.75], dip = 0.2, low = 0.24, tail = 0.0, hoof = true, head_up = 0.05},
	nanny = {size = 0.84, gaits = [[0.95, 0.86], [2.4, 0.50], [8.5, 0.40]], graze = [0.28, 1.05, 0.40, -0.75], dip = 0.2, low = 0.24, tail = 0.0, hoof = true, head_up = 0.05},
	ewe = {size = 0.86, gaits = [[0.80, 0.84], [2.1, 0.50], [6.0, 0.40]], graze = [0.26, 0.95, 0.40, -0.70], dip = 0.18, low = 0.25, tail = 0.0, hoof = true, head_up = 0.05},
	ram = {size = 0.94, gaits = [[0.80, 0.88], [2.1, 0.52], [6.0, 0.42]], graze = [0.26, 0.95, 0.40, -0.70], dip = 0.18, low = 0.25, tail = 0.0, hoof = true, head_up = 0.05},
	stag = {size = 0.95, gaits = [[1.2, 1.05], [3.1, 0.62], [10.5, 0.46]], graze = [0.25, 1.30, 0.35, -0.85], dip = 0.22, low = 0.245, tail = 0.0, hoof = true, head_up = 0.05},
	dog = {size = 0.66, gaits = [[0.95, 0.80], [2.2, 0.48], [6.5, 0.38]], graze = [0.20, 1.10, 0.35, -0.75], dip = 0.22, low = 0.33, tail = 0.9, hoof = false, head_up = 0.32},
	cat = {size = 1.08, gaits = [[0.60, 0.74], [1.4, 0.44], [5.0, 0.33]], graze = [0.25, 0.95, 0.25, -0.75], dip = 0.3, low = 0.31, tail = 0.5, hoof = false, head_up = 0.10},
}

var who := "horse"
var color := ""
var graze := 0.0                 ## 고개를 땅에 대고 먹는 정도
var sit := 0.0                   ## 엉덩이를 붙이고 앉은 정도
var lie := 0.0                   ## 엎드린 정도
var wag := 0.0                   ## 꼬리를 흔드는 정도
var alert := 0.0                 ## 고개를 들고 귀를 세운 정도
var chew := 0.0                  ## 우물거리는 정도
var purr := 0.0                  ## 쓰다듬는 손에 머리를 비비는 정도
var fallen := 0.0                ## 쓰러져 늘어진 정도
var slump := 1.0                 ## 쓰러졌을 때 위로 온 쪽(+가 왼쪽)
var voice := 0.0                 ## 짖거나 우느라 입을 벌린 정도

var back := false                ## 뒷걸음친다
var leap := -1.0                 ## 뛰어넘는 중이면 0(떠오름)에서 1(내려앉음)
var tack: Tack                   ## 안장과 굴레. 없으면 null

var grown := 1.0                 ## 여느 것보다 큰 정도

var _kind: Dictionary
var _tall := 1.0                 # 늑대의 몸에 견준 다리 길이
var _leg := 1.0


static func make(kind: String, tint := "") -> FourBody:
	var made := FourBody.new()
	made.who = kind
	made.color = tint
	return made


func _ready() -> void:
	_kind = KINDS[who]
	size = _kind.size * grown
	super()
	_leg = _rest.root.y
	_tall = _leg / 0.66


func _model() -> Node3D:
	var model: Node3D = load("res://beasts/models/%s.glb" % ("ibex" if who == "nanny" else "sheep" if who in ["ewe", "ram"] else who)).instantiate()
	BeastLook.dress(model, who, color)
	return model


func _finish_model(_model_: Node3D) -> void:
	pass


func _glow() -> void:
	pass


## 안장과 굴레를 채운다
func saddle_up() -> Tack:
	if tack == null:
		tack = Tack.make(self)
		tack.follow(1.0)
	return tack


func unsaddle() -> void:
	if tack != null:
		tack.remove()
		tack = null


## 뼈들이 함께 쓰는 축
func frame() -> Basis:
	return _frame


## 그 뼈가 제자리에서 옮겨 간 만큼(모형 좌표)
func shift(bone: String) -> Vector3:
	return _at.get(bone, _rest[bone]) - _rest[bone]


## 그 뼈에 붙은 점이 지금 있는 자리(모형 좌표)
func carried(bone: String, at: Vector3) -> Vector3:
	return _at.get(bone, _rest[bone]) + _spin.get(bone, Basis()) * (at - _rest[bone])


## 엉덩이뼈부터 등, 목을 지나 머리까지 이어진 자리(세계 좌표)
func spot(bone: String) -> Vector3:
	return to_global(size * _at.get(bone, _rest.get(bone, Vector3.ZERO)))


func _gait() -> Dictionary:
	var g: Array = _kind.gaits
	var steps := [
		{speed = 0.0, time = g[0][1] * 1.25, duty = 0.72, lift = 0.05, order = [0.0, 0.25, 0.5, 0.75], bound = 0.0},
		{speed = g[0][0], time = g[0][1], duty = 0.64, lift = 0.07, order = [0.0, 0.25, 0.5, 0.75], bound = 0.0},
		{speed = g[1][0], time = g[1][1], duty = 0.46, lift = 0.11, order = [0.0, 0.5, 0.5, 1.0], bound = 0.12},
		{speed = g[2][0], time = g[2][1], duty = 0.28, lift = 0.16, order = [0.0, 0.52, 0.12, 0.64], bound = 1.0},
	]
	var i := 0
	while i < 2 and speed > steps[i + 1].speed:
		i += 1
	var a: Dictionary = steps[i]
	var b: Dictionary = steps[i + 1]
	var t := clampf((speed - a.speed) / (b.speed - a.speed), 0.0, 1.0)
	var order := []
	for k in 4:
		order.append(lerpf(a.order[k], b.order[k], t))
	return {time = lerpf(a.time, b.time, t), duty = lerpf(a.duty, b.duty, t), lift = lerpf(a.lift, b.lift, t) * _tall, order = order, bound = lerpf(a.bound, b.bound, t)}


func _foot(part: float, gait: Dictionary) -> Array:
	var reach: float = minf(speed / size * gait.duty * gait.time * 0.5, 0.50 * _leg)
	var bend := 0.8 if _kind.hoof else 1.0
	if part < gait.duty:
		var s: float = part / gait.duty
		return [lerpf(reach, -reach, s), 0.0, -smoothstep(0.62, 1.0, s) * 0.50 * bend, true]
	var s: float = (part - gait.duty) / (1.0 - gait.duty)
	var ease := s * s * (3.0 - 2.0 * s)
	return [lerpf(-reach, reach, ease), gait.lift * sin(PI * pow(s, 0.8)), (lerpf(-0.50, 0.10, smoothstep(0.45, 1.0, s)) - 0.75 * sin(PI * s) * (1.0 - s * 0.5)) * bend, false]


func _pose(gait: Dictionary) -> void:
	var wave := TAU * _phase
	var bound: float = gait.bound * _going
	_bound = bound
	var walk := _going * (1.0 - bound)
	var k := _tall
	var breath := (1.0 - fallen) * sin(_time * TAU * lerpf(0.22 if _kind.hoof else 0.40, 1.1, clampf(speed / 6.0, 0.0, 1.0)))
	var curl := sin(wave - 3.8) * bound
	# 몸통. 앉으면 엉덩이만, 엎드리면 온몸이 내려간다
	var root_at: Vector3 = _rest.root + Vector3(sin(wave) * 0.010 * walk * k, 0, 0)
	root_at.y += k * (-0.012 * walk + cos(wave * 2.0) * 0.009 * walk + sin(wave + 1.2) * 0.045 * bound - 0.04 * bound + 0.003 * breath * (1.0 - _going))
	var pitch := sin(wave - 2.5) * 0.10 * bound
	pitch += _kind.dip * graze
	root_at.y -= _kind.dip * 0.22 * _leg * graze
	if sit > 0.0:
		var back: float = _rest.chest.z - _rest.root.z
		var low: float = _rest.root.y * 0.42
		var rise: float = minf(_rest.chest.y * 1.02 - low, back * 0.86)
		root_at.y = lerpf(root_at.y, low, sit)
		root_at.z = lerpf(root_at.z, _rest.chest.z - sqrt(back * back - rise * rise) - 0.02 * k, sit)
		pitch -= asin(rise / back) * sit
	if lie > 0.0:
		root_at.y = lerpf(root_at.y, _rest.root.y * _kind.low, lie)
	_at.clear()
	_spin.clear()
	_place("root", root_at, _turned(pitch * 0.8 - curl * 0.12, sin(wave) * 0.045 * walk, cos(wave) * 0.030 * walk + 0.06 * lie))
	_bend("spine_1", curl * 0.14 + pitch * 0.12 * sit, turn * 0.05, 0.0)
	_bend("spine_2", curl * 0.14 - 0.004 * breath + pitch * 0.08 * sit, turn * 0.07 - sin(wave) * 0.03 * walk, 0.0)
	_bend("chest", curl * 0.10 - pitch * 0.35 + _kind.graze[0] * graze, turn * 0.07 - sin(wave) * 0.03 * walk, -cos(wave) * 0.04 * walk)
	# 목과 머리
	var nod := cos(wave * 2.0 + 0.7) * (0.045 if _kind.hoof else 0.025) * walk + 0.012 * breath
	var low: float = 0.05 * walk + 0.16 * bound - _kind.head_up * (1.0 - bound) * (1.0 - graze) - 0.16 * alert
	var munch := sin(_time * 7.5) * chew
	var rub := sin(_time * 2.3) * purr
	var up := -pitch * 0.62 * sit          # 앉아도 앞을 본다
	_bend("neck_1", low * 0.62 + nod - gaze.y * 0.25 - curl * 0.22 - pitch * 0.3 + up * 0.55 + _kind.graze[1] * graze, gaze.x * 0.25 + turn * 0.08, rub * 0.06)
	_bend("neck_2", low * 0.38 - gaze.y * 0.25 + up * 0.45 + _kind.graze[2] * graze + munch * 0.012, gaze.x * 0.32 + turn * 0.08, rub * 0.10)
	_bend("head", -low * 0.85 - nod * 1.2 - gaze.y * 0.5 + _kind.graze[3] * graze - 0.12 * purr, gaze.x * 0.43, rub * 0.22)
	var pant := smoothstep(1.5, 5.0, speed) * (0.16 + 0.05 * breath) if who == "dog" else 0.0
	_bend("jaw", -LIDS * float(who == "dog") + pant + maxf(munch, 0.0) * 0.07 + voice * 0.42, munch * 0.03, 0.0)
	var flat := bound * 0.6
	for side in ["l", "r"]:
		var s := 1.0 if side == "l" else -1.0
		var flick := maxf(0.0, sin(_time * 0.7 + s * 1.7 + _rest.root.y) - 0.97) * 16.0 * sin(_time * 24.0) * (1.0 - flat)
		var swing := sin(_time * 0.31 + s * 0.9) * 0.22 * (1.0 - alert) * float(_kind.hoof)
		_bend("ear_" + side, -flat * 0.7 - purr * 0.25 + flick * 0.25 + 0.10 * alert, s * (flat * 0.6 + swing - 0.10 * alert), -s * flat * 0.2)
	_tail(wave, walk, bound, curl)
	if fallen > 0.0:                 # 쓰러지면 목이 늘어지고 숨이 멎는다
		var slack := smoothstep(0.35, 1.0, fallen)
		_bend("neck_1", 0.55 * slack, 0.0, 0.10 * slack)
		_bend("neck_2", 0.20 * slack, 0.0, 0.12 * slack)
		_bend("head", -0.25 * slack, 0.0, 0.10 * slack)
		_bend("jaw", 0.05 * slack, 0.0, 0.0)
	# 다리
	var folded := maxf(sit, lie)
	for i in 4:
		var part := fposmod(_phase - gait.order[i], 1.0)
		var foot := _foot(part, gait)
		if leap >= 0.0:              # 앞다리를 접어 올리고, 넘은 다음에는 뒷다리를 접는다
			var tuck := sin(PI * clampf((leap - (0.18 if i % 2 == 0 else 0.0)) / 0.82, 0.0, 1.0))
			foot = [lerpf(-0.30, 0.34, leap) * _leg if i % 2 == 0 else lerpf(0.30, 0.42, leap) * _leg, tuck * 0.46 * _leg, -0.9 * tuck, false]
		if fallen > 0.0:             # 늘어진 다리는 저마다 조금씩 굽는다
			foot = [[0.10, -0.13, -0.05, 0.16][i] * _leg * fallen, [0.14, 0.17, 0.08, 0.10][i] * _leg * fallen, -0.55 * fallen, false]
		var side: String = LEGS[i]
		if i % 2 == 0:
			if folded > 0.0:
				_hind_down(side, folded)
			else:
				_hind(side, foot)
		else:
			if lie > 0.0:
				_fore_down(side)
			else:
				_fore(side, foot)
		if foot[3] and not _down[i] and _going > 0.5:
			stepped.emit(global_transform * (size * _at[("htoe_" if i % 2 == 0 else "ftoe_") + side]))
		_down[i] = foot[3]
	for bone: String in _bones:
		if not _spin.has(bone):
			_bend(bone, 0.0, 0.0, 0.0)
	_apply()


func move(delta: float) -> void:
	if back:                         # 걸음을 거꾸로 돌린다
		_phase = fposmod(_phase - 2.0 * delta / _gait().time, 1.0)
	super(delta)
	if tack != null:
		tack.follow(delta)


func _tail(wave: float, walk: float, bound: float, curl: float) -> void:
	var beat := sin(_time * 13.0) * wag
	for i in TAIL:
		var lift := 0.0
		var side := sin(wave - i * 0.55) * 0.06 * walk
		match who:
			"dog":           # 위로 말아 올린다
				lift = (1.45 if i == 0 else 0.42) * (0.55 + 0.45 * maxf(wag, 0.4)) * (1.0 - lie * 0.15) + (0.55 * sit if i == 0 else -0.25 * sit) - bound * 0.10
				side += beat * (0.42 if i == 0 else 0.13)
			"cat":           # 반가우면 곧추세우고, 앉으면 발을 감는다
				lift = ((0.25 if i == 0 else 0.10) + (1.10 if i == 0 else 0.10) * wag) * (1.0 - maxf(sit, lie)) + (0.62 * sit if i == 0 else 0.10 * sit)
				side += sin(_time * 1.1 - i * 0.7) * 0.10 + maxf(sit, lie) * 0.42 * (0.4 if i == 0 else 1.0)
			_:
				lift = bound * (0.8 if i == 0 else 0.1) + (0.9 * alert * float(i == 0) if who == "doe" and speed > 2.0 else 0.0)
				lift += lie * (1.05 if i == 0 else 0.06) * float(who == "horse")
				var swish := pow(maxf(sin(_time * 0.8 + _rest.root.z * 9.0), 0.0), 6.0)      # 가끔 파리를 쫓는다
				side += sin(_time * 5.0 - i * 0.6) * 0.20 * swish + sin(_time * 0.9 - i * 0.5) * 0.02
		_bend("tail_%d" % i, lift - curl * 0.08, side, 0.0)


## 앉거나 엎드려 접은 뒷다리. 발바닥 전체가 땅에 닿는다
func _hind_down(side: String, much: float) -> void:
	var s := 1.0 if side == "l" else -1.0
	var k := _tall
	var stand: Vector3 = _rest["foot_" + side]
	var hip: Vector3 = _joint("thigh_" + side)
	var foot := Vector3(stand.x + s * 0.045 * k * much, stand.y * lerpf(1.0, 0.75, much), lerpf(stand.z, hip.z + (0.20 if not _kind.hoof else 0.26) * k, much))
	var cannon: Vector3 = _rest["hock_" + side] - stand
	var hock := foot + Vector3(s * 0.02 * k * much, 0, 0) + Basis(Vector3.RIGHT, -1.36 * much) * cannon
	hock.y = maxf(hock.y, 0.035 * k)
	_reach("thigh_" + side, "shin_" + side, "hock_" + side, hock, 1.0)
	_aim("hock_" + side, "foot_" + side, foot)
	_place("foot_" + side, _joint("foot_" + side), Basis())
	_place("htoe_" + side, _joint("htoe_" + side), Basis())


## 엎드려 접은 앞다리. 개와 고양이는 앞으로 뻗고, 말과 사슴은 가슴 밑으로 접는다
func _fore_down(side: String) -> void:
	var k := _tall
	var stand: Vector3 = _rest["paw_" + side]
	_bend("scapula_" + side, -0.2 * lie, 0.0, 0.0)
	var elbow := _joint("arm_" + side)
	var cannon: Vector3 = _rest["wrist_" + side] - stand
	var paw := stand
	var wrist := stand + cannon
	if _kind.hoof:
		wrist = wrist.lerp(Vector3(stand.x * 0.95, 0.055 * k, elbow.z + 0.20 * k), lie)
		paw = wrist + Basis(Vector3.RIGHT, 1.50 * lie) * (-cannon)
	else:
		paw = stand.lerp(Vector3(stand.x * 1.05, stand.y * 0.7, elbow.z + 0.24 * k), lie)
		wrist = paw + Basis(Vector3.RIGHT, -1.38 * lie) * cannon
		wrist.y = maxf(wrist.y, 0.035 * k)
	_reach("arm_" + side, "forearm_" + side, "wrist_" + side, wrist, -1.0)
	_aim("wrist_" + side, "paw_" + side, paw)
	_place("paw_" + side, _joint("paw_" + side), Basis(Vector3.RIGHT, (1.9 if _kind.hoof else 0.0) * lie))
	_place("ftoe_" + side, _joint("ftoe_" + side), _spin["paw_" + side])


func _planted(bone: String, foot: Array) -> Vector3:
	var at: Vector3 = _rest[bone]
	var is_hind := bone.begins_with("foot")
	if who == "horse":      # 모형의 다리가 배 밑으로 모여 있어 반듯이 세운다
		at.z += -0.13 if is_hind else 0.12
	at.z += foot[0] * maxf(_going, fallen)
	at.y += foot[1] * maxf(_going, fallen)
	at.z -= 0.09 * _tall * _bound if is_hind else 0.0
	at.x *= 1.0 - 0.25 * _going
	if fallen > 0.0 and at.x * slump > 0.0:      # 위로 온 다리는 땅으로 처진다
		at.x -= slump * 0.26 * _tall * fallen
	if foot[3]:
		at.y += maxf(-foot[2], 0.0) * 0.035 * _tall * _going
	return at


## 사진을 찍어 살펴볼 때 쓴다
func study(kind: String, time: float) -> void:
	set_process(false)
	speed = {walk = _kind.gaits[0][0], trot = _kind.gaits[1][0], run = _kind.gaits[2][0]}.get(kind, 0.0)
	graze = float(kind == "graze")
	sit = float(kind == "sit")
	lie = float(kind == "lie")
	wag = float(kind == "wag")
	_time = time
	_phase = fposmod(time, 1.0)
	_going = 1.0 if speed > 0.0 else 0.0
	_pose(_gait())
	if tack != null:
		tack.follow(1.0)
