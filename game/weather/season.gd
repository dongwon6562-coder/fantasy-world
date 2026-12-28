extends Node
## 계절. 한 해는 스물네 날이고, 봄, 여름, 가을, 겨울이 엿새씩 머문다. 처음 온 날은 늦여름이라 며칠 뒤 잎이 물든다.
## 지나간 밤의 수(Day.count)에서 저절로 정해지므로 따로 저장하지 않는다. 눈이 쌓이고 녹는 것은 Weather가 맡는다.

signal changed                   ## 계절이 바뀌었다

const SPRING := 0
const SUMMER := 1
const AUTUMN := 2
const WINTER := 3
const NAMES := ["봄", "여름", "가을", "겨울"]
const LONG := 6.0                ## 한 계절의 날수
const FIRST := 9.0               ## 처음 온 날은 한 해의 이만큼째다
const TURNS := ["언 땅이 풀렸다. 봄이 왔다.", "볕이 뜨거워졌다. 여름이다.", "잎이 물들기 시작했다. 가을이다.", "숨이 하얗게 얼어붙는다. 겨울이 왔다."]

var shift := 0.0                 ## 시험할 때 계절을 앞당긴 날수. 저장된다

var _now := -1


func _ready() -> void:
	Memory.keep(self, "season")
	_send()


func remember() -> Dictionary:
	return {shift = shift}


func recall(kept: Dictionary) -> void:
	shift = kept.get("shift", 0.0)
	_now = -1
	_send()


func _process(_delta: float) -> void:
	_send()


## 한 해의 몇째 날인가. 0은 봄의 첫 아침, 24면 다시 봄이다
func of_year() -> float:
	# 하루는 아침에 시작해 새벽에 끝난다
	var hours := 0.0
	var whole := 0.0
	for i: int in Day.PARTS.size():
		var length: float = Day.PARTS[(i + 4) % Day.PARTS.size()][1]
		whole += length
		if i < (Day.part + 2) % Day.PARTS.size():
			hours += length
		elif i == (Day.part + 2) % Day.PARTS.size():
			hours += length * Day.through()
	return fposmod(FIRST + shift + Day.count + hours / whole, LONG * 4.0)


func now() -> int:
	return int(of_year() / LONG) % 4


func name_of() -> String:
	return NAMES[now()]


func is_winter() -> bool:
	return now() == WINTER


## 앞으로 올 그날의 계절. day는 Day.count로 센다
func on(day: int) -> int:
	return int(fposmod(FIRST + shift + day, LONG * 4.0) / LONG) % 4


## 이 계절에 들어선 지 며칠째인가. 첫날이 0
func days_in() -> int:
	return int(fmod(of_year(), LONG))


## 비 대신 눈이 올 만큼 추운가
func is_freezing() -> bool:
	return is_winter()


## 바깥이 추운 정도. 0 춥지 않음, 1 눈 오는 겨울밤
func cold() -> float:
	var at := of_year()
	var deep := clampf(minf(at - 17.0, 24.6 - at), 0.0, 1.0) if at > 12.0 else clampf(0.6 - at, 0.0, 1.0)
	return deep * (0.55 + 0.25 * Day.night + 0.2 * Weather.snowfall)


## 시험용: 그 계절의 둘째 날로 간다
func jump(to: int) -> void:
	shift += to * LONG + 1.0 - floorf(of_year())
	Weather.settle()
	_send()


static func _ramp(x: float, from: float, to: float) -> float:
	return clampf((x - from) / (to - from), 0.0, 1.0)


func _send() -> void:
	var at := of_year()
	var look := Vector4(
		_ramp(at, 10.8, 13.2) * (1.0 - _ramp(at, 20.0, 21.0)),                        # 단풍
		maxf(_ramp(at, 15.4, 18.3), 1.0 - _ramp(at, 0.2, 1.8) if at < 6.0 else 0.0),      # 진 잎
		_ramp(at, 0.3, 1.8) * (1.0 - _ramp(at, 5.0, 7.5)),                              # 새봄
		maxf(_ramp(at, 13.0, 18.3), 1.0 - _ramp(at, 0.0, 1.8) if at < 6.0 else 0.0))      # 시든 풀
	RenderingServer.global_shader_parameter_set("season", look)
	if now() != _now:
		var first := _now < 0
		_now = now()
		if not first:
			changed.emit()
			get_tree().call_group("notice", "tell", TURNS[_now])
