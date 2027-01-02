extends Node
## 주민 저마다와 쌓은 정. 날마다 말을 걸고, 물건을 사고, 선물을 주고, 도우면 쌓이고 해치면 무너진다.
## 정이 들면 인사가 달라지고 속이야기를 들려준다.

const FRIEND := 6.0              ## 이만큼 쌓이면 친구로 대한다
const MOST := 20.0
## 일마다 쌓이는 정. 하루에 한 번씩만 센다
const WORTH := {"talk": 1.0, "trade": 0.5, "work": 1.0, "gift": 1.5, "fond": 3.0, "story": 1.0}
const HARMED := -8.0             ## 다치게 했다
const SAVED := 6.0               ## 목숨을 구했다
## 저마다 특히 반기는 것
const FOND := {
	"baker": ["apple", "berry"], "neighbor": ["berry", "thyme"], "innkeeper": ["venison", "trout", "bolete"], "helga": ["berry", "trout"], "linet": ["berry", "chanterelle"],
	"gunter": ["trout", "root"], "finn": ["apple", "berry"], "berta": ["chanterelle", "flyagaric"], "lothar": ["venison", "trout", "apple"], "gerda": ["venison", "trout", "bread"],
	"hagen": ["venison", "trout", "bolete"], "ida": ["berry", "thyme"], "niko": ["apple", "berry"], "mina": ["berry", "apple"], "valter": ["venison", "trout", "apple"], "elsa": ["bolete", "thyme"], "kaspar": ["berry", "chanterelle"], "till": ["apple", "berry"],
	"fritz": ["trout", "berry"], "hilda": ["thyme", "berry"], "jan": ["trout", "chanterelle"], "klara": ["berry", "thyme"], "lotti": ["berry", "apple"], "greta": ["chanterelle", "berry"], "bea": ["berry", "bolete"],
	"sophie": ["berry", "thyme"], "luka": ["venison", "trout", "bread"], "samir": ["thyme", "berry"], "isolde": ["berry", "chanterelle"], "konrad": ["venison", "trout", "bread"], "irma": ["thyme", "bread"],
	"rosa": ["venison", "trout", "bolete"], "ambros": ["flyagaric", "root"], "mila": ["berry", "apple"], "egon": ["bread", "trout"], "oskar": ["apple", "bread"],
	"adelheid": ["thyme", "bread"], "lorenz": ["bread", "berry"], "anni": ["berry", "apple"], "gustav": ["bolete", "trout"], "luise": ["thyme", "berry"], "joachim": ["trout", "venison"], "viola": ["bread", "berry"],
	"dorothea": ["chanterelle", "thyme"], "vinzenz": ["apple", "carrot"], "marco": ["trout", "chanterelle"], "clemens": ["root", "bread"], "heinrich": ["bread", "onion"], "katharina": ["venison", "apple"], "emil": ["berry", "bread"],
	"mathilde": ["trout", "thyme"], "ruben": ["bread", "onion"], "richard": ["berry", "venison"], "frida": ["apple", "berry"],
	"johanna": ["venison", "onion"], "wolfram": ["bread", "apple"], "odilia": ["thyme", "berry"], "florian": ["bread", "berry"], "brunhild": ["bread", "root"], "alban": ["thyme", "apple"], "tamina": ["apple", "venison"], "oswald": ["onion", "egg"], "hartwig": ["venison", "onion"], "benno": ["bread", "apple"], "gudrun": ["egg", "root"], "walburga": ["thyme", "bread"], "roswitha": ["berry", "bread"], "eckhart": ["venison", "onion"], "alrune": ["thyme", "root"], "ignaz": ["bread", "apple"], "velten": ["bread", "berry"], "bartolo": ["egg", "apple"], "hedwig": ["thyme", "onion"], "runhild": ["bread", "thyme"], "leopold": ["bread", "onion"], "erika": ["berry", "apple"], "nadira": ["thyme", "onion"], "agnes": ["berry", "thyme"], "roderik": ["apple", "bread"], "petra": ["venison", "apple"], "barbara": ["onion", "egg"], "hauke": ["bread", "onion"], "jork": ["apple", "bread"], "wiebke": ["berry", "bread"], "gesa": ["thyme", "egg"], "bruno": ["venison", "bread"], "griselda": ["apple", "egg"], "valeska": ["venison", "bread"], "anselm": ["berry", "root"],
}

var points := {}                 ## 이름: 쌓인 정
var liked := {}                  ## 이름: 무척 반긴 선물. 수첩에 적힌다
var _done := {}                  # "이름 일": 마지막으로 센 날


func _ready() -> void:
	Memory.keep(self, "bonds")


func remember() -> Dictionary:
	return {points = points.duplicate(), done = _done.duplicate(), liked = liked.duplicate(true)}


func recall(kept: Dictionary) -> void:
	points = kept.get("points", {}).duplicate()
	liked = kept.get("liked", {}).duplicate(true)
	_done = {}
	for key: String in kept.get("done", {}):
		_done[key] = int(kept.done[key])


func of(who: String) -> float:
	return points.get(who, 0.0)


func is_friend(who: String) -> bool:
	return of(who) >= FRIEND


## 오늘 이미 센 일인가
func has_done(who: String, deed: String) -> bool:
	return _done.get(who + " " + deed, -1) == Day.count


## 한 번이라도 한 일인가
func has_ever(who: String, deed: String) -> bool:
	return _done.has(who + " " + deed)


func add(who: String, deed: String) -> void:
	if has_done(who, deed):
		return
	_done[who + " " + deed] = Day.count
	_change(who, WORTH[deed])
	if deed in ["gift", "work", "story"]:     # 가족과 친구의 귀에 들어간다
		Village.add_news("kind", who, [who])


func give(who: String, item: String) -> void:
	add(who, "gift")
	if item in FOND.get(who, []):
		add(who, "fond")
		if item not in liked.get(who, []):
			liked[who] = liked.get(who, []) + [item]


## 놀라게 했다
func annoy(who: String) -> void:
	_change(who, -0.5)


func hurt(who: String) -> void:
	_change(who, HARMED)


func save(who: String) -> void:
	_change(who, SAVED)


## 들은 이야기로 마음이 움직였다
func shift(who: String, amount: float) -> void:
	_change(who, amount)


func _change(who: String, amount: float) -> void:
	points[who] = clampf(of(who) + amount, -MOST, MOST)
