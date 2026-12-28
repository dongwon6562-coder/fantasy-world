extends Node
## 날씨. 맑음, 흐림, 비, 안개가 제 차례대로 찾아왔다 물러간다. 땅은 비가 오면 젖고 그치면 천천히 마른다.
## 겨울에는 비가 눈이 되어 내리고, 쌓였다가 봄에 녹는다. 빗줄기와 눈송이, 소리는 game/weather/rain.gd가 만든다.

signal rain_began
signal rain_ended

## 날씨마다 이르게 될 [구름, 비, 안개]
const KINDS := {"clear": [0.0, 0.0, 0.0], "cloudy": [0.82, 0.0, 0.05], "drizzle": [0.95, 0.45, 0.18], "rain": [1.0, 1.0, 0.25], "mist": [0.55, 0.0, 1.0]}
const NAMES := {"clear": "맑음", "cloudy": "흐림", "drizzle": "이슬비", "rain": "비", "mist": "안개"}
const GATHER := 45.0             ## 구름이 다 끼는 데 걸리는 시간(초)
const POUR := 14.0               ## 비가 굵어지는 시간
const SOAK := 50.0               ## 땅이 다 젖는 시간
const DRY := 260.0               ## 땅이 마르는 시간. 해가 나면 더 빠르다
const PILE := 150.0             ## 함박눈이 발목까지 쌓이는 시간
const THAW := 420.0             ## 봄에 눈이 다 녹는 시간
const THIN := 0.55              ## 겨울 볕에는 이만큼까지만 녹는다
const FIRST_RAIN := 760.0        ## 비를 한 번도 못 본 사람에게 처음 비가 오기까지

var kind := "clear"
var overcast := 0.0
var rain := 0.0
var mist := 0.0
var wet := 0.0
var snowfall := 0.0               ## 지금 내리는 눈
var snow := 0.0                   ## 쌓인 눈. 1이면 발목까지

var held := ""                    ## 큰 사건이 붙들어 둔 날씨. 비어 있으면 제 차례대로 흐른다

var _left := FIRST_RAIN          # 이 날씨가 이만큼 더 간다
var _seen_rain := false
var _seen_snow := -1             # 첫눈을 본 겨울(몇 번째 해)
var _was_raining := false


func _ready() -> void:
	Memory.keep(self, "weather")
	_send()


func remember() -> Dictionary:
	return {kind = kind, left = _left, overcast = overcast, rain = rain, mist = mist, wet = wet, seen_rain = _seen_rain, snowfall = snowfall, snow = snow, seen_snow = _seen_snow}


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
	snowfall = kept.get("snowfall", 0.0)
	snow = kept.get("snow", 0.0)
	_seen_snow = int(kept.get("seen_snow", -1))
	_was_raining = is_raining()
	_send()


## 밖에 있으면 옷이 젖을 만큼 비가 오는가
func is_raining() -> bool:
	return rain > 0.25


## 눈이 내리는가
func is_snowing() -> bool:
	return snowfall > 0.2


## 지금 하늘을 이르는 말
func sky_name() -> String:
	if Season.is_freezing() and kind in ["drizzle", "rain"]:
		return "함박눈" if kind == "rain" else "가는 눈"
	return NAMES[kind]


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
	var falling: float = goal[1] if overcast > 0.8 else 0.0
	var freezing: bool = Season.is_freezing()
	rain = move_toward(rain, 0.0 if freezing else falling, passed / POUR)
	snowfall = move_toward(snowfall, falling if freezing else 0.0, passed / POUR)
	_pile(passed, freezing)
	mist = move_toward(mist, goal[2], passed / GATHER * 0.7)
	if rain > 0.0 or snow > 0.02 and not freezing:      # 눈이 녹는 동안에는 땅이 질척하다
		wet = move_toward(wet, clampf(maxf(rain * 1.6, 0.8 if snow > 0.02 else 0.0), 0.0, 1.0), passed / SOAK)
	else:
		wet = move_toward(wet, 0.0, passed / DRY * (1.0 + 1.2 * Day.light * (1.0 - overcast)))
	_send()


func _pile(passed: float, freezing: bool) -> void:
	if snowfall > 0.0:
		snow = minf(snow + snowfall * passed / PILE, 1.0)
	elif not freezing:
		snow = move_toward(snow, 0.0, passed / THAW * (1.0 + 2.0 * rain))
	elif snow > THIN:                # 겨울 볕에 조금씩 꺼진다
		snow = move_toward(snow, THIN, passed / 1500.0 * Day.light * (1.0 - overcast))


## 다음 날씨를 고른다. 비 온 뒤에는 개고, 새벽과 아침에는 안개가 잦다
func _change() -> void:
	if Season.is_winter():
		_change_in_winter()
		return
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


## 겨울 날씨. 첫눈은 겨울이 오자마자 함박눈으로 내리고, 그 뒤로는 눈과 맑은 추위가 번갈아 온다
func _change_in_winter() -> void:
	var year := int((Season.FIRST + Season.shift + Day.count) / (Season.LONG * 4.0))
	if _seen_snow != year:
		_seen_snow = year
		set_kind("rain", 420.0)
		return
	var odds := {"clear": 1.0, "cloudy": 0.4, "drizzle": 0.45, "rain": 0.4, "mist": 0.1}
	odds[kind] = 0.0
	var pick := randf() * float(odds.values().reduce(func(a: float, b: float) -> float: return a + b))
	for name: String in odds:
		pick -= odds[name]
		if pick <= 0.0 and odds[name] > 0.0:
			set_kind(name, randf_range(280.0, 520.0) if name == "clear" else randf_range(180.0, 340.0))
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
	var freezing: bool = Season.is_freezing()
	rain = 0.0 if freezing else goal[1]
	snowfall = goal[1] if freezing else 0.0
	mist = goal[2]
	if freezing:                     # 밤사이 내린 눈
		snow = maxf(snow, randf_range(0.6, 1.0) if snowfall > 0.0 else randf_range(0.0, 0.7))
	else:
		snow = maxf(snow - 0.45, 0.0)
	wet = 1.0 if rain > 0.3 else 0.6 * wet
	_send()


## 시험용: 계절을 건너뛴 뒤 하늘과 땅을 그 계절에 맞춘다
func settle() -> void:
	snow = 0.9 if Season.is_winter() else 0.0
	wet = 0.0
	rain = 0.0
	snowfall = 0.0
	if Season.is_winter():
		_seen_snow = -1
	_left = 0.0


func _send() -> void:
	RenderingServer.global_shader_parameter_set("snowfall", snowfall)
	RenderingServer.global_shader_parameter_set("snow", snow)
	RenderingServer.global_shader_parameter_set("overcast", overcast)
	RenderingServer.global_shader_parameter_set("rain", rain)
	RenderingServer.global_shader_parameter_set("wet", wet)
