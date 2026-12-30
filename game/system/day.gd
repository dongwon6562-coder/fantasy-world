extends Node
## 하루의 흐름. 노을이 지고, 밤이 오고, 동이 터서 아침과 낮을 지나 다시 노을에 이른다.
## 해는 골목을 등진 쪽에서 떠서 오른쪽 하늘을 지나 골목 끝으로 진다. 달은 해가 지던 자리에 뜬다.

signal changed

## 한 바퀴: [이름, 머무는 시간(초), 끝날 때의 밤]
const PARTS := [["dusk", 300.0, 0.0], ["nightfall", 150.0, 1.0], ["night", 420.0, 1.0], ["dawn", 150.0, 0.0], ["morning", 240.0, 0.0], ["day", 600.0, 0.0]]
const START := 4                 ## 처음 온 날은 아침에 시작한다. 가게가 모두 열려 있고 밤까지 넉넉하다
const SUNRISE := 0.55            ## 새벽의 이만큼이 지나면 해가 뜬다
const EVENING := 0.62            ## 낮의 이만큼이 지나면 빛이 노을로 기운다
const DUSK_SUN := Vector2(24.0, 12.5)     ## 노을의 해. 골목 방향에서 오른쪽으로 잰 각도와 높이. 빛을 구운 값(art/alley/assemble.py)과 같다

var night := 0.0                 ## 0 노을, 1 깊은 밤
var light := 0.0                 ## 0 노을이나 밤, 1 환한 낮
var part := START
var count := 0                   ## 지나간 밤의 수
var hurry := 1.0                 ## 시간을 보낼 때 빨리 흐르는 배수
var _passed := 0.0
var _sent := 0.0
var _wait := 0.0


func _ready() -> void:
	light = _daylight()
	Memory.keep(self, "day")


## 지금 때가 얼마나 지났는지 0부터 1까지
func through() -> float:
	return clampf(_passed / PARTS[part][1], 0.0, 1.0)


func remember() -> Dictionary:
	return {part = part, passed = _passed, count = count}


func recall(kept: Dictionary) -> void:
	part = clampi(int(kept.get("part", START)), 0, PARTS.size() - 1)
	_passed = clampf(kept.get("passed", 0.0), 0.0, PARTS[part][1])
	count = int(kept.get("count", 0))
	hurry = 1.0
	light = _daylight()


func _process(delta: float) -> void:
	_passed += delta * hurry
	var length: float = PARTS[part][1]
	if _passed >= length:
		_passed -= length
		part = (part + 1) % PARTS.size()
		if part == 4:
			count += 1
		length = PARTS[part][1]
	var from: float = PARTS[part - 1][2]
	night = lerpf(from, PARTS[part][2], smoothstep(0.0, 1.0, minf(_passed / length, 1.0)))
	light = _daylight()
	if part > 2:       # 해가 움직이는 동안
		_wait -= delta * hurry
		if _wait <= 0.0:
			_wait = 0.06
			_sent = night
			changed.emit()
	elif absf(night - _sent) > 0.002 or _wait <= 0.0 or (night != _sent and (night == 0.0 or night == 1.0)):
		_wait = 1.0
		_sent = night
		changed.emit()


func _daylight() -> float:
	var t := _passed / float(PARTS[part][1])
	match part:
		3: return 0.62 * smoothstep(0.35, 1.0, t)
		4: return lerpf(0.62, 1.0, smoothstep(0.0, 0.7, t))
		5: return 1.0 - smoothstep(EVENING, 1.0, t)
	return 0.0


## 해가 있는 쪽(각도, 높이). 새벽부터 노을까지 하늘을 가로지르고, 노을 뒤에는 달이 그 자리에 있다
func sun() -> Vector2:
	if part < 3:
		return DUSK_SUN
	var first: float = PARTS[3][1] * (1.0 - SUNRISE)
	var gone: float = _passed + [-PARTS[3][1] * SUNRISE, first, first + PARTS[4][1]][part - 3]
	var t: float = gone / (first + PARTS[4][1] + PARTS[5][1])
	return Vector2(204.0 - 180.0 * t, lerpf(-0.5, DUSK_SUN.y, clampf(t, 0.0, 1.0)) + 46.0 * sin(PI * clampf(t, 0.0, 1.0)))


func is_morning() -> bool:
	return part == 4 or (part == 3 and light > 0.3)


func is_late() -> bool:
	return night > 0.5


## 그만큼의 초가 한꺼번에 지난다. 먼 길을 갈 때 쓴다
func pass_time(seconds: float) -> void:
	_passed += seconds
	while _passed >= PARTS[part][1]:
		_passed -= PARTS[part][1]
		part = (part + 1) % PARTS.size()
		if part == 4:
			count += 1
	_wait = 0.0


## 하루의 어느 때로 건너뛴다. 뒤로 가면 다음 날이 된다
func skip_to(name: String, passed := 0.0) -> void:
	while PARTS[part][0] != name:
		part = (part + 1) % PARTS.size()
		if part == 4:
			count += 1
	_passed = passed
	_wait = 0.0


## 밤의 깊이로 건너뛴다. 0이면 노을, 1이면 한밤중
func jump(value: float) -> void:
	part = 2 if value >= 1.0 else 1 if value > 0.0 else 0
	_passed = 0.0
	if part == 1:
		# 부드러운 곡선을 거꾸로 풀어 그만큼 지난 것으로 한다
		var low := 0.0
		var high := 1.0
		for i in 20:
			var mid := (low + high) / 2.0
			if smoothstep(0.0, 1.0, mid) < value:
				low = mid
			else:
				high = mid
		_passed = low * PARTS[1][1]
