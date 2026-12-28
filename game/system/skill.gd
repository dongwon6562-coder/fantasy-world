extends Node
## 플레이어의 싸움 솜씨가 자란 정도: 칼, 방패, 몸놀림, 활. 싸움과 사냥에서 쓸수록 늘고, 한 단계 오르면 기술 둘 가운데 하나를 고른다.
## 같은 상대에게 되풀이하면 배우는 것이 줄고, 센 상대에게서는 더 배운다. 허공을 베는 것으로는 늘지 않는다.

signal grown(art: String)

const NAMES := {"blade": "칼", "shield": "방패", "step": "몸놀림", "bow": "활"}
const STEPS := [12.0, 40.0, 95.0]     ## 이만큼 쌓일 때마다 한 단계 는다. 마지막 단계에는 고를 기술이 없고 더 세진다
const WORDS := ["서툴다", "손에 익었다", "능숙하다", "몸의 일부 같다"]
const GROWN := {
	"blade": ["칼이 손에 익었다.", "칼끝이 생각보다 먼저 움직인다.", "칼이 팔처럼 느껴진다."],
	"shield": ["방패의 무게가 익숙해졌다.", "어디로 올지 보인다.", "방패 뒤에서는 무섭지 않다."],
	"step": ["발이 가벼워졌다.", "상대의 어깨만 보아도 언제 비킬지 안다.", "몸이 바람처럼 움직인다."],
	"bow": ["시위를 놓는 손끝이 부드러워졌다.", "바람과 거리가 눈에 들어온다.", "화살이 눈길을 따라간다."],
}
## 단계마다 고르는 기술 둘: [열쇠, 이름, 설명]
const CHOICES := {
	"blade": [
		[["round", "크게 돌려 베기", "이어 베기의 세 번째가 앞쪽의 모두를 휩쓴다. 여럿에게 둘러싸였을 때 좋다."], ["lunge", "파고들어 베기", "힘껏 베기가 멀리까지 뛰어들며 닿는다. 물러서는 상대를 놓치지 않는다."]],
		[["second_wind", "숨을 잇는 칼", "벨 때마다 숨이 조금 돌아온다. 오래 이어 벨 수 있다."], ["finish", "빈틈 가르기", "비틀거리는 상대를 훨씬 깊이 벤다."]]],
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
const PER_LEVEL := {"blade": 0.12, "shield": 0.15, "step": 0.10, "bow": 0.10}
const STALE := 0.45              ## 같은 상대에게 한 번 쓸 때마다 배우는 것이 이만큼씩 준다

var skill := {"blade": 0.0, "shield": 0.0, "step": 0.0, "bow": 0.0}
var chosen := {}                 ## 고른 기술: "blade0" -> "round"

var _met := {}                   # 이번에 싸운 상대마다 무엇을 몇 번 썼는가


func _ready() -> void:
	Memory.keep(self, "skill")


func remember() -> Dictionary:
	return {skill = skill.duplicate(), chosen = chosen.duplicate()}


func recall(kept: Dictionary) -> void:
	for art: String in skill:
		skill[art] = float(kept.get("skill", {}).get(art, 0.0))
	chosen = {}
	for slot: String in kept.get("chosen", {}):
		chosen[slot] = String(kept.chosen[slot])
	_met = {}


## 싸움에서 한 번 해냈다. worth는 한 일의 어려움, foe는 상대
func practise(art: String, worth: float, foe: Node) -> void:
	var key := "%s %d" % [art, foe.get_instance_id() if foe != null else 0]
	var times: int = _met.get(key, 0)
	_met[key] = times + 1
	var before := level(art)
	var strong: float = foe.call("might") if foe != null and foe.has_method("might") else 1.0
	skill[art] += worth * strong / (1.0 + STALE * times)
	if level(art) > before:
		get_tree().call_group("notice", "tell", GROWN[art][before])
		grown.emit(art)


func level(art: String) -> int:
	return STEPS.filter(func(step: float) -> bool: return skill[art] >= step).size()


## 다음 단계까지 온 만큼 0~1
func toward(art: String) -> float:
	var now := level(art)
	if now >= STEPS.size():
		return 1.0
	var from: float = STEPS[now - 1] if now > 0 else 0.0
	return clampf((skill[art] - from) / (STEPS[now] - from), 0.0, 1.0)


## 처음에는 1. 자랄수록 커진다
func power(art: String) -> float:
	return 1.0 + PER_LEVEL[art] * level(art)


func has(technique: String) -> bool:
	return chosen.values().has(technique)


## 아직 고르지 않은 기술: [솜씨, 단계]. 없으면 빈 목록
func waiting() -> Array:
	for art: String in CHOICES:
		for step in CHOICES[art].size():
			if level(art) > step and not chosen.has(art + str(step)):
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
