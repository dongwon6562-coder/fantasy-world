class_name Hunger
extends Node
## 배고픔. 하루를 보내면 배가 고파지고, 굶으면 걸음이 느려지고 상처가 더디게 낫는다. 굶어 죽지는 않는다.
## 맛있는 것을 든든히 먹으면 한동안 배가 꺼지지 않고 걸음이 가볍다.

const EMPTY_TIME := 1700.0       ## 가득 찬 배가 다 꺼지는 시간(게임 속 초). 하루가 1860초다
const NIGHT := 0.30              ## 자는 동안 꺼지는 배
const START := 0.62
const HUNGRY := 0.30             ## 이 아래면 배에서 소리가 난다
const STARVED := 0.10            ## 이 아래면 힘이 빠진다
const NEVER_BELOW := 0.02
const WORDS := [[0.80, "배가 든든하다"], [0.55, "배가 고프지 않다"], [HUNGRY, "조금 출출하다"], [STARVED, "배가 고프다"], [-1.0, "굶주려서 힘이 없다"]]

var full := START
var hearty := 0.0                ## 든든함이 남은 시간

var _told := 0                   # 0 말하지 않음, 1 배고프다고 했다, 2 힘이 없다고 했다
var _growl := AudioStreamPlayer.new()
var _wait := 0.0


func _ready() -> void:
	_growl.stream = load("res://kitchen/sounds/growl.ogg")
	_growl.volume_db = -9.0
	add_child(_growl)
	Memory.keep(self, "hunger")


func remember() -> Dictionary:
	return {full = full, hearty = hearty, told = _told}


func recall(kept: Dictionary) -> void:
	full = clampf(kept.get("full", START), NEVER_BELOW, 1.0)
	hearty = maxf(kept.get("hearty", 0.0), 0.0)
	_told = int(kept.get("told", 0))


func _process(delta: float) -> void:
	var passed := delta * Day.hurry
	if hearty > 0.0:
		hearty = maxf(hearty - passed, 0.0)
	else:
		full = maxf(full - passed / EMPTY_TIME, NEVER_BELOW)
	if full > HUNGRY:
		_told = 0
	elif full > STARVED:
		if _told < 1:
			_told = 1
			_say("배에서 꼬르륵 소리가 난다. 뭐라도 먹어야겠다.")
	elif _told < 2:
		_told = 2
		_say("너무 배고파서 다리에 힘이 빠진다.")
	_wait -= delta
	if full <= HUNGRY and _wait <= 0.0:
		_wait = randf_range(70.0, 130.0)
		_growl.pitch_scale = randf_range(0.9, 1.1)
		_growl.play()


func eat(amount: float) -> void:
	full = minf(full + amount, 1.0)


## 자고 일어나면 배가 꺼져 있다. 굶주린 채로 아침을 맞지는 않게 한다
func sleep() -> void:
	hearty = 0.0
	full = maxf(full - NIGHT, minf(full, STARVED + 0.05))


## 걸음의 빠르기
func pace() -> float:
	return lerpf(0.68, 1.0, smoothstep(NEVER_BELOW, STARVED + 0.03, full)) * (1.07 if hearty > 0.0 else 1.0)


## 상처가 낫는 빠르기
func mending() -> float:
	return lerpf(0.4, 1.0, smoothstep(STARVED, HUNGRY, full))


func words() -> String:
	for step: Array in WORDS:
		if full > step[0]:
			return step[1] + (", 몸이 가볍다" if hearty > 0.0 else "")
	return ""


func _say(text: String) -> void:
	get_tree().call_group("notice", "tell", text)
