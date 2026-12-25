extends Node
## 하루의 흐름. 노을이 지고, 밤이 오고, 다시 동이 튼다.
## 해와 달이 같은 자리에 뜨고 지므로 그림자의 방향은 바뀌지 않는다.

signal changed

## 한 바퀴: [이름, 머무는 시간(초), 끝날 때의 밤]
const PARTS := [["dusk", 300.0, 0.0], ["nightfall", 150.0, 1.0], ["night", 420.0, 1.0], ["dawn", 150.0, 0.0]]

var night := 0.0                 ## 0 노을, 1 깊은 밤
var part := 0
var count := 0                   ## 지나간 밤의 수
var hurry := 1.0                 ## 시간을 보낼 때 빨리 흐르는 배수
var _passed := 0.0
var _sent := 0.0


func _ready() -> void:
	Memory.keep(self, "day")


func remember() -> Dictionary:
	return {part = part, passed = _passed, count = count}


func recall(kept: Dictionary) -> void:
	part = clampi(int(kept.get("part", 0)), 0, PARTS.size() - 1)
	_passed = clampf(kept.get("passed", 0.0), 0.0, PARTS[part][1])
	count = int(kept.get("count", 0))
	hurry = 1.0


func _process(delta: float) -> void:
	_passed += delta * hurry
	var length: float = PARTS[part][1]
	if _passed >= length:
		_passed -= length
		part = (part + 1) % PARTS.size()
		if part == 0:
			count += 1
		length = PARTS[part][1]
	var from: float = PARTS[part - 1][2]
	night = lerpf(from, PARTS[part][2], smoothstep(0.0, 1.0, minf(_passed / length, 1.0)))
	if absf(night - _sent) > 0.002 or (night != _sent and (night == 0.0 or night == 1.0)):
		_sent = night
		changed.emit()


func is_late() -> bool:
	return night > 0.5


## 어느 때로 건너뛴다. 0이면 노을, 1이면 한밤중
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
