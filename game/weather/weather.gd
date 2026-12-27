extends Node
## 날씨. 맑음, 흐림, 비, 안개가 제 차례대로 찾아왔다 물러간다. 땅은 비가 오면 젖고 그치면 천천히 마른다.
## 빗줄기와 소리는 game/weather/rain.gd가 만든다.

signal rain_began
signal rain_ended

## 날씨마다 이르게 될 [구름, 비, 안개]
const KINDS := {"clear": [0.0, 0.0, 0.0], "cloudy": [0.82, 0.0, 0.05], "drizzle": [0.95, 0.45, 0.18], "rain": [1.0, 1.0, 0.25], "mist": [0.55, 0.0, 1.0]}
const GATHER := 45.0             ## 구름이 다 끼는 데 걸리는 시간(초)
const POUR := 14.0               ## 비가 굵어지는 시간
const SOAK := 50.0               ## 땅이 다 젖는 시간
const DRY := 260.0               ## 땅이 마르는 시간. 해가 나면 더 빠르다
const FIRST_RAIN := 760.0        ## 비를 한 번도 못 본 사람에게 처음 비가 오기까지

var kind := "clear"
var overcast := 0.0
var rain := 0.0
var mist := 0.0
var wet := 0.0

var held := ""                    ## 큰 사건이 붙들어 둔 날씨. 비어 있으면 제 차례대로 흐른다

var _left := FIRST_RAIN          # 이 날씨가 이만큼 더 간다
var _seen_rain := false
var _was_raining := false


func _ready() -> void:
	Memory.keep(self, "weather")
	_send()


func remember() -> Dictionary:
	return {kind = kind, left = _left, overcast = overcast, rain = rain, mist = mist, wet = wet, seen_rain = _seen_rain}


func recall(kept: Dictionary) -> void:
	kind = kept.get("kind", "clear")
	if not KINDS.has(kind):
		kind = "clear"
	_left = kept.get("left", FIRST_RAIN)
	overcast = kept.get("overcast", 0.0)
	rain = kept.get("rain", 0.0)
	mist = kept.get("mist", 0.0)
	wet = kept.get("wet", 0.0)
	_seen_rain = kept.get("seen_rain", false)
	_was_raining = is_raining()
	_send()


## 밖에 있으면 옷이 젖을 만큼 비가 오는가
func is_raining() -> bool:
	return rain > 0.25


func _process(delta: float) -> void:
	var passed: float = delta * Day.hurry
	_left -= passed
	if held:
		_left = maxf(_left, 60.0)
	elif _left <= 0.0:
		_change()
	_flow(passed)
	if is_raining() != _was_raining:
		_was_raining = is_raining()
		if _was_raining:
			_seen_rain = true
			rain_began.emit()
		else:
			rain_ended.emit()


func _flow(passed: float) -> void:
	var goal: Array = KINDS[kind]
	overcast = move_toward(overcast, goal[0], passed / GATHER)
	# 구름이 먼저 끼고 비가 온다
	rain = move_toward(rain, goal[1] if overcast > 0.8 else 0.0, passed / POUR)
	mist = move_toward(mist, goal[2], passed / GATHER * 0.7)
	if rain > 0.0:
		wet = move_toward(wet, minf(rain * 1.6, 1.0), passed / SOAK)
	else:
		wet = move_toward(wet, 0.0, passed / DRY * (1.0 + 1.2 * Day.light * (1.0 - overcast)))
	_send()


## 다음 날씨를 고른다. 비 온 뒤에는 개고, 새벽과 아침에는 안개가 잦다
func _change() -> void:
	if not _seen_rain:
		set_kind("rain", 200.0)
		return
	var early: bool = Day.part in [3, 4]
	var odds := {"clear": 1.0, "cloudy": 0.35, "drizzle": 0.22, "rain": 0.30, "mist": 0.55 if early else 0.05}
	odds[kind] = 0.0
	if kind in ["rain", "drizzle"]:
		odds.drizzle = 0.0
		odds.rain = 0.0
	var pick := randf() * float(odds.values().reduce(func(a: float, b: float) -> float: return a + b))
	for name: String in odds:
		pick -= odds[name]
		if pick <= 0.0 and odds[name] > 0.0:
			set_kind(name, randf_range(300.0, 620.0) if name == "clear" else randf_range(150.0, 320.0))
			return
	set_kind("clear", 400.0)


func set_kind(name: String, how_long: float) -> void:
	kind = name
	_left = how_long


## 큰 사건이 벌어지는 동안 날씨를 붙들어 둔다. 빈 글이면 놓아준다
func hold(name: String) -> void:
	held = name
	if name:
		set_kind(name, 60.0)


## 자고 일어나면 날씨도 바뀌어 있다
func sleep_through() -> void:
	_change()
	var goal: Array = KINDS[kind]
	overcast = goal[0]
	rain = goal[1]
	mist = goal[2]
	wet = 1.0 if rain > 0.3 else 0.6 * wet
	_send()


func _send() -> void:
	RenderingServer.global_shader_parameter_set("overcast", overcast)
	RenderingServer.global_shader_parameter_set("rain", rain)
	RenderingServer.global_shader_parameter_set("wet", wet)
