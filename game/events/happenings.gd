extends Node
## 마을에 찾아오는 큰 사건의 차례. 며칠에 한 번 축제, 고블린 습격, 큰비 가운데 하나가 온다.
## 전날에 징조가 있고(주민의 말, 하늘, 발자국), 지나간 뒤에는 어떻게 끝났는지를 마을이 며칠 기억한다.
## 사건이 벌어지는 모습은 저마다의 장면(Feast, Raid, Flood)이 맡는다.

signal changed
signal slept                     ## 큰 사건 가운데 플레이어가 잠들었다

const KINDS := ["feast", "raid", "flood"]
const NAMES := {"feast": "등불 축제", "raid": "고블린의 밤", "flood": "큰비"}
const FIRST_DAY := 2             ## 처음 온 사람의 첫 사건은 셋째 날에 온다
const GAP := [3, 5]              ## 사건 사이의 날수
const HUSH := 60.0              ## 누가 소식을 꺼내면 이만큼의 초 동안 다른 사람은 같은 말을 먼저 꺼내지 않는다
const TALKED := 3                ## 지난 일의 흔적(오른 채소값)이 이만큼의 날 동안 남는다

var kind := ""                   ## 다음에 올 사건, 또는 오늘의 사건
var day := -1                    ## 그날
var stage := ""                  ## "" 아직, "on" 벌어지는 중, "over" 끝남
var notes := {}                   ## 벌어지는 사건에서 지금까지 일어난 일
var wish := ""                    ## 하늘등에 빈 소원: home, stay, gone
var past := []                   ## 지난 일: {kind, day, how 어떻게 끝났는가, ...}

var _seen_day := -1
var _hush := 0.0
var _told := {}                  # 이 사건의 이야기를 이미 한 사람: 이름 -> 말

var _peak := {}                  # 산의 비룡 이야기를 한 사람: 이름 -> 말
var _peak_day := -1


func _ready() -> void:
	Memory.keep(self, "happenings")


func remember() -> Dictionary:
	return {kind = kind, day = day, stage = stage, past = past.duplicate(true), notes = notes.duplicate(true), wish = wish, told = _told.duplicate(), peak = _peak.duplicate(), peak_day = _peak_day}


func recall(kept: Dictionary) -> void:
	kind = kept.get("kind", "")
	if kind not in KINDS:
		kind = ""
	day = int(kept.get("day", -1))
	stage = kept.get("stage", "")
	notes = kept.get("notes", {}).duplicate(true)
	wish = kept.get("wish", "")
	past = kept.get("past", []).duplicate(true)
	for one: Dictionary in past:
		one.day = int(one.day)
	_told = kept.get("told", {}).duplicate()
	_peak = kept.get("peak", {}).duplicate()
	_peak_day = int(kept.get("peak_day", -1))
	_seen_day = -1
	changed.emit()


func _process(delta: float) -> void:
	_hush = maxf(_hush - delta, 0.0)
	if kind == "flood" and stage == "" and day > Day.count and Season.on(day) == Season.WINTER:
		_plan("raid", day)
	if _seen_day == Day.count:
		return
	_seen_day = Day.count
	if kind == "":
		_plan("feast", maxi(FIRST_DAY, Day.count + 1))
	elif Day.count > day:            # 사건의 날이 지났다
		if stage != "over":
			finish({"raid": "lost", "flood": "flooded"}.get(kind, "missed") if stage == "on" else "missed")
		_plan(_next_kind(), day + randi_range(GAP[0], GAP[1]))
	changed.emit()


## 처음에는 정해진 차례로, 한 바퀴를 돈 다음부터는 바로 앞의 것만 빼고 아무것이나 온다
func _next_kind() -> String:
	if past.size() < KINDS.size():
		return KINDS[past.size()]
	return KINDS.filter(func(one: String) -> bool: return one != kind).pick_random()


func _plan(what: String, when: int) -> void:
	if what == "flood" and Season.on(when) == Season.WINTER:      # 겨울에는 비가 오지 않는다
		what = "raid" if kind == "feast" else "feast"
	kind = what
	day = maxi(when, Day.count + 1)
	stage = ""
	_told = {}


## 시험할 때 사건을 골라 부른다. 때가 늦지 않았으면 오늘, 아니면 내일 온다
func call_up(what: String) -> void:
	if stage == "on" or what == "flood" and Season.is_winter():
		return
	var late := Day.part in [1, 2, 3] or what == "flood" and Day.part == 0
	_plan(what, Day.count + 1)
	if not late:
		day = Day.count
	changed.emit()


## 오늘이 그 사건의 날인가
func is_today(what: String) -> bool:
	return kind == what and day == Day.count and stage != "over"


func is_tomorrow(what: String) -> bool:
	return kind == what and day == Day.count + 1


func is_on(what := "") -> bool:
	return stage == "on" and (what == "" or kind == what)


## 오늘 밤에는 늑대가 내려오지 않는다
func is_taken() -> bool:
	return kind in ["feast", "raid"] and day == Day.count


func start() -> void:
	stage = "on"
	notes = {}
	changed.emit()


## 사건이 끝났다. how는 어떻게 끝났는가, more는 덧붙여 기억할 것
func finish(how: String, more := {}) -> void:
	stage = "over"
	var one := {kind = kind, day = day, how = how}
	one.merge(more)
	past.append(one)
	past = past.slice(-6)
	_told = {}
	changed.emit()


## 플레이어가 잠들었다. 벌어지던 일은 자는 사이에 끝난다
func sleep_through() -> void:
	slept.emit()


## 아직 이야깃거리인 지난 일. 없으면 빈 사전
func fresh() -> Dictionary:
	if past.is_empty() or past[-1].how == "missed" or Day.count - past[-1].day > TALKED:
		return {}
	return past[-1]


## 지금 이 사건을 두고 할 말의 이름. 사람마다 한 번씩만 한다. has는 그 말을 할 줄 아는지 답한다
func word_for(who: String, has: Callable) -> String:
	var words := []
	var last := fresh()
	if stage == "" and day - Day.count == (0 if kind == "raid" else 1):      # 고블린 이야기는 그날에, 축제와 비 이야기는 전날에 한다
		words = ["ev_%s_soon" % kind]
	elif stage == "on":
		words = ["ev_%s_now" % kind]
	elif not last.is_empty() and Day.count - last.day in ([0, 1] if last.kind == "flood" else [1]):     # 말에 "어젯밤"이 들어 있다
		words = ["ev_%s_%s" % [last.kind, last.how], "ev_%s_after" % last.kind]
	for word: String in words:
		if has.call(word):
			if _told.get(who, "") == word:
				return ""
			if _hush > 0.0 and stage != "on":
				return ""
			_hush = HUSH
			_told[who] = word
			return word
	return _peak_word(who, has) if stage != "on" else ""


## 산의 비룡을 두고 하는 말. 비룡이 사는 동안 한 번, 잡힌 뒤 사흘 안에 한 번 한다
func _peak_word(who: String, has: Callable) -> String:
	if not is_instance_valid(Wyvern.here) or _hush > 0.0 or Day.count < 1:
		return ""
	var since := Day.count - Wyvern.here.slain if Wyvern.here.slain >= 0 else -1
	var word := "ev_wyvern_near" if since < 0 else "ev_wyvern_slain" if since <= TALKED else ""
	if word == "" or not has.call(word) or _peak.get(who, "") == word:
		return ""
	if since < 0 and (_peak.has(who) or _peak_day == Day.count):       # 비룡이 산다는 이야기는 하루에 한 사람만 꺼낸다
		return ""
	_peak_day = Day.count
	_peak[who] = word
	_hush = HUSH
	return word
