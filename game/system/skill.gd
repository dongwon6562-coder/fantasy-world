extends Node
## 플레이어의 싸움 솜씨가 자란 정도: 칼, 창, 대검, 단검, 방패, 몸놀림, 활. 싸움과 사냥에서 쓸수록 레벨이 오른다(1~100).
## 레벨 10과 20에서는 기술 둘 가운데 하나를 고르고, 30, 40, 50에서는 새 동작이 저절로 열린다.
## 같은 상대에게 되풀이하면 배우는 것이 줄고, 센 상대에게서는 더 배운다. 허공을 베는 것으로는 늘지 않는다.
## 내 레벨이 하나 오를 때마다 별자리(stars.gd)의 별을 하나 밝힌다. 전사, 마법사, 사냥꾼 가운데 한 길을 깊이 가도 되고 섞어도 된다.

signal gained(art: String)
signal risen(art: String, level: int)

const NAMES := {"blade": "칼", "spear": "창", "great": "대검", "knife": "단검", "shield": "방패", "step": "몸놀림", "bow": "활"}
const MARKS := [0.0, 12.0, 40.0, 95.0, 190.0, 330.0, 580.0, 1000.0, 1800.0, 5000.0, 15000.0]     ## 레벨 1, 10, 20 … 100까지 쌓여야 하는 만큼
## 레벨 30, 40, 50에서 열리는 동작: [이름, 설명]
const MOVES := {
	"blade": [["올려 베기", "이어 베기에 네 번째가 생긴다. 아래에서 크게 올려 베며 뛰어들어 상대를 밀어낸다."], ["비킨 칼", "비킨 다음 바로 베면 멀리 뛰어들며 힘껏 벤다."], ["칼바람", "끝까지 힘을 모아 베면 칼바람이 날아가 멀리 있는 것까지 벤다."]],
	"spear": [["꿰뚫고 나가기", "이어 찌르기에 네 번째가 생긴다. 창과 함께 몸을 던져 앞의 모두를 꿴다."], ["비킨 창", "비킨 다음 바로 찌르면 멀리 뛰어들며 힘껏 찌른다."], ["창바람", "끝까지 힘을 모아 찌르면 창끝의 바람이 멀리까지 날아간다."]],
	"great": [["돌개바람", "이어 베기에 네 번째가 생긴다. 한 바퀴 돌며 둘레의 모두를 벤다."], ["비킨 대검", "비킨 다음 바로 베면 멀리 뛰어들며 힘껏 벤다."], ["땅 가르기", "끝까지 힘을 모아 내려치면 땅을 가르는 바람이 앞으로 뻗어 나간다."]],
	"knife": [["춤추는 칼날", "이어 베기에 다섯 번째가 생긴다. 두 칼을 펼치고 돌며 둘레의 모두를 벤다."], ["비킨 칼날", "비킨 다음 바로 베면 멀리 뛰어들며 힘껏 벤다."], ["칼날비", "끝까지 힘을 모아 찌르면 칼바람이 멀리까지 날아간다."]],
	"shield": [["되울림", "때맞춰 쳐 내면 그 울림에 둘레의 상대가 모두 비틀거린다."], ["숨 돌리기", "때맞춰 쳐 내면 숨이 가득 차고 상처가 조금 낫는다."], ["철벽", "옆과 뒤에서 오는 것도 막는다."]],
	"step": [["긴 걸음", "더 멀리 비키고, 맞지 않는 동안이 길어진다."], ["늘어지는 순간", "맞기 바로 앞에 비키면 순간이 두 배로 오래 느려진다."], ["바람 같은 몸", "맞기 바로 앞에 비키면 숨이 가득 찬다."]],
	"bow": [["겹화살", "끝까지 당기면 두 대가 함께 날아간다."], ["꿰뚫고 나가는 화살", "화살이 첫 상대를 뚫고 뒤에 있는 것까지 맞힌다."], ["화살비", "끝까지 당기면 세 대가 부채처럼 날아간다."]],
}
## 레벨 10과 20에서 고르는 기술 둘: [열쇠, 이름, 설명]
const CHOICES := {
	"blade": [
		[["round", "크게 돌려 베기", "이어 베기의 세 번째가 앞쪽의 모두를 휩쓴다. 여럿에게 둘러싸였을 때 좋다."], ["lunge", "파고들어 베기", "힘껏 베기가 멀리까지 뛰어들며 닿는다. 물러서는 상대를 놓치지 않는다."]],
		[["second_wind", "숨을 잇는 칼", "벨 때마다 숨이 조금 돌아온다. 오래 이어 벨 수 있다."], ["finish", "빈틈 가르기", "비틀거리는 상대를 훨씬 깊이 벤다."]]],
	"spear": [
		[["brace", "버티고 겨누기", "막고 있을 때 덤벼든 상대는 창끝에 먼저 찔린다."], ["skewer", "꿰어 밀기", "힘껏 찌르면 맞은 상대가 뒤로 밀려난다. 다시 멀리서 찌를 수 있다."]],
		[["whirl", "휘돌리기", "세 번째 후리기가 등 뒤까지 둘레의 모두를 친다."], ["drill", "잇달아 찌르기", "맞힐 때마다 다음 찌르기가 빨라진다. 빗나가면 처음으로 돌아간다."]]],
	"great": [
		[["quake", "땅 울리기", "힘껏 내려치면 땅이 울려 둘레의 상대가 비틀거린다."], ["unmoved", "밀리지 않는 몸", "칼을 휘두르는 동안에는 맞아도 절반만 다친다."]],
		[["momentum", "기세 잇기", "둘 이상을 한꺼번에 베면 숨이 크게 돌아온다."], ["press", "몰아붙이기", "같은 상대를 잇달아 벨수록 더 깊이 벤다."]]],
	"knife": [
		[["bleed", "피 흘리기", "벤 자리에서 피가 흘러 잠시 뒤까지 더 다친다."], ["shadow", "그림자 걸음", "비킨 다음 바로 베면 두 배로 깊다."]],
		[["flurry", "숨 쉴 틈 없이", "이어 벨수록 손이 빨라진다."], ["vital", "급소 찾기", "뒤나 옆을 찌르거나 비틀거리는 상대를 찌르면 훨씬 깊다."]]],
	"shield": [
		[["riposte", "막고 바로 되치기", "때맞춰 쳐 낸 다음의 한 칼이 빠르고 두 배로 세다."], ["bash", "방패로 밀치기", "막으면서 베기를 누르면 방패로 받아 비틀거리게 한다."]],
		[["steady", "굳센 팔", "막을 때 숨이 절반만 들고, 방패를 든 채로도 잘 걷는다."], ["keen", "눈썰미", "쳐 낼 수 있는 때가 훨씬 넉넉해진다."]]],
	"step": [
		[["twice", "두 번 내딛기", "비킨 다음 바로 한 번 더 비킬 수 있다."], ["graze", "스치며 비키기", "맞기 바로 앞에 비키면 다음 한 칼이 훨씬 세진다."]],
		[["light", "가벼운 몸", "비킬 때 숨이 덜 들고, 칼을 든 채로 더 빨리 뛴다."], ["behind", "뒤로 돌아들기", "상대의 옆이나 뒤를 베면 훨씬 깊이 벤다."]]],
	"bow": [
		[["hold", "숨 고르기", "시위를 당긴 채 훨씬 오래 버티고, 겨눈 곳이 거의 흔들리지 않는다."], ["swift", "빠른 시위", "화살을 먹이고 당기는 손이 훨씬 빨라진다."]],
		[["pierce", "꿰뚫는 화살", "끝까지 당긴 화살이 훨씬 깊이 박힌다."], ["quiet", "숲을 걷는 법", "숲의 짐승이 기척을 늦게 알아챈다."]]],
}
const REDRAW := 7                ## 별을 모두 거둔 다음 다시 거둘 수 있을 때까지(일)
const BEST := 5                  ## 내 레벨은 가장 잘하는 이만큼의 평균이다
const TITLES := {"warrior": ["싸우는 사람", "전사", "이름난 전사"], "mage": ["마법을 쓰는 사람", "마법사", "이름난 마법사"], "hunter": ["뒤를 밟는 사람", "사냥꾼", "이름난 사냥꾼"]}
## 레벨 10마다 빨라지는 만큼
const PER_LEVEL := {"blade": 0.12, "spear": 0.12, "great": 0.12, "knife": 0.12, "shield": 0.15, "step": 0.10, "bow": 0.10}
const STALE := 0.45              ## 같은 상대에게 한 번 쓸 때마다 배우는 것이 이만큼씩 준다
const TOUGH := 3.0               ## 내 레벨 100에서 덜 다치고 숨이 빨리 돌아오는 만큼

var skill := {"blade": 0.0, "spear": 0.0, "great": 0.0, "knife": 0.0, "shield": 0.0, "step": 0.0, "bow": 0.0}
var chosen := {}                 ## 고른 기술: "blade0" -> "round"
var stars := {}                  ## 밝힌 별: 이름표 -> true
var free := 0                    ## 레벨로 얻지 않고 거저 밝힌 별의 수
var redrawn := -99               ## 별을 마지막으로 거둔 날

var _gifts := {}                 # 별이 보태는 것을 더해 둔 것
var _met := {}                   # 이번에 싸운 상대마다 무엇을 몇 번 썼는가


func _ready() -> void:
	Memory.keep(self, "skill")


func remember() -> Dictionary:
	return {skill = skill.duplicate(), chosen = chosen.duplicate(), stars = stars.keys(), free = free, redrawn = redrawn}


func recall(kept: Dictionary) -> void:
	for art: String in skill:
		skill[art] = float(kept.get("skill", {}).get(art, 0.0))
	chosen = {}
	for slot: String in kept.get("chosen", {}):
		chosen[slot] = String(kept.chosen[slot])
	stars = {}
	free = int(kept.get("free", 0))
	redrawn = int(kept.get("redrawn", -99))
	for id: String in kept.get("stars", []):
		if Stars.ALL.has(id):
			stars[id] = true
	if not kept.has("stars"):
		_from_paths(kept.get("path", {}))
	_count()
	_met = {}


## 0.1.57까지의 갈라지는 길을 별로 바꾼다. 걸은 걸음까지 이어지는 별은 거저 밝혀 준다
func _from_paths(old: Dictionary) -> void:
	var steps := 0
	for way: String in old:
		for nth in range(1, clampi(int(old[way]), 0, 3) + 1):
			steps += 1
			for id: String in Stars.route(Stars.step(way, nth)):
				stars[id] = true
	free = stars.size() - steps


## 싸움에서 한 번 해냈다. worth는 한 일의 어려움, foe는 상대
func practise(art: String, worth: float, foe: Node) -> void:
	var key := "%s %d" % [art, foe.get_instance_id() if foe != null else 0]
	var times: int = _met.get(key, 0)
	_met[key] = times + 1
	var before := level(art)
	var strong: float = foe.call("might") if foe != null and foe.has_method("might") else 1.0
	skill[art] += worth * strong / (1.0 + STALE * times)
	gained.emit(art)
	for now in range(before + 1, level(art) + 1):
		risen.emit(art, now)


func level(art: String) -> int:
	return Growth.level(skill[art], MARKS)


## 10레벨마다 하나씩 느는 마디 0~10
func tier(art: String) -> int:
	return level(art) / Growth.STRIDE


## 레벨 30(3), 40(4), 50(5)에서 열리는 동작을 할 줄 아는가
func can(art: String, tier_: int) -> bool:
	return tier(art) >= tier_


## 다음 레벨까지 온 만큼 0~1
func toward(art: String) -> float:
	return Growth.toward(skill[art], MARKS)


## 세기. 처음에는 1, 레벨 70에서는 10
func power(art: String) -> float:
	return Growth.might(level(art))


## 빠르기와 가벼움. 처음에는 1. 자랄수록 조금씩 커진다
func ease_of(art: String) -> float:
	return 1.0 + PER_LEVEL[art] * Growth.deftness(level(art))


func has(technique: String) -> bool:
	return chosen.values().has(technique)


## 아직 고르지 않은 기술: [솜씨, 단계]. 없으면 빈 목록
func waiting() -> Array:
	for art: String in CHOICES:
		for step in CHOICES[art].size():
			if tier(art) > step and not chosen.has(art + str(step)):
				return [art, step]
	return []


func choose(art: String, step: int, technique: String) -> void:
	chosen[art + str(step)] = technique


## 고른 기술의 [열쇠, 이름, 설명]. 아직이면 빈 목록
func picked(art: String, step: int) -> Array:
	for one: Array in CHOICES[art][step]:
		if one[0] == chosen.get(art + str(step), ""):
			return one
	return []


# ---------------------------------------------------------------- 갈라지는 길

## 솜씨와 마법과 생활 가운데 가장 잘하는 BEST가지의 레벨을 모두 더한 것
func _best() -> int:
	var all: Array[int] = []
	all.assign(skill.keys().map(level) + Magic.used.keys().map(Magic.level) + Life.done.keys().map(Life.level))
	all.sort()
	return all.slice(-BEST).reduce(func(sum: int, one: int) -> int: return sum + one, 0)


## 내 레벨: 가장 잘하는 다섯 가지의 평균. 그래서 솜씨의 레벨과 같은 자로 잴 수 있다
func rank() -> int:
	return _best() / BEST


## 내 다음 레벨까지 온 만큼 0~1
func rank_toward() -> float:
	return (_best() % BEST) / float(BEST) if rank() < Growth.MOST else 1.0


## 내 레벨이 오를수록 몸이 단단해지고 숨이 길어지는 만큼. 처음에는 1
func body() -> float:
	return pow(TOUGH, (rank() - 1) / 99.0)


## 아직 밝히지 않은 별의 수. 내 레벨이 하나 오를 때마다 하나씩 는다
func spare() -> int:
	return clampi(rank() - 1 - (stars.size() - free), 0, Stars.ALL.size() - stars.size())


## 지금 밝힐 수 있는 별인가
func can_light(id: String) -> bool:
	return not stars.has(id) and spare() > 0 and is_near(id)


## 이어진 별을 밝혀 두어 손이 닿는가
func is_near(id: String) -> bool:
	var need: Array = Stars.ALL[id][2]
	return need.is_empty() or need.any(func(one: String) -> bool: return stars.has(one))


func light(id: String) -> bool:
	if not can_light(id):
		return false
	stars[id] = true
	_count()
	return true


## 별을 모두 거두어 다시 놓는다. 자주는 못 한다
func can_redraw() -> bool:
	return not stars.is_empty() and Day.count - redrawn >= REDRAW


func redraw() -> void:
	if can_redraw():
		stars = {}
		free = 0
		redrawn = Day.count
		_count()


func _count() -> void:
	_gifts = {}
	for id: String in stars:
		for what: String in Stars.ALL[id][5]:
			_gifts[what] = _gifts.get(what, 0.0) + Stars.ALL[id][5][what]


## 별이 보태는 만큼. 없으면 0
func gift(what: String) -> float:
	return _gifts.get(what, 0.0)


## 그 길의 큰 별을 step째까지 밝혔는가
func on_path(way: String, step: int) -> bool:
	return stars.has(Stars.step(way, step))


## 그 길에서 밝힌 큰 별의 수
func steps(way: String) -> int:
	return range(1, 4).filter(func(nth: int) -> bool: return on_path(way, nth)).size()


## 가장 멀리 온 길의 이름. 아직이면 빈 글
func title() -> String:
	var best := ""
	for way: String in Stars.WAYS:
		if steps(way) > 0 and (best == "" or steps(way) > steps(best)):
			best = way
	return TITLES[best][steps(best) - 1] if best else ""
