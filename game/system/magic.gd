extends Node
## 플레이어의 마법이 자란 정도. 쓸수록 레벨이 오르고(1~100), 10레벨마다 더 크고 새로운 것을 할 수 있다. 유적에서 찾은 푸른 돌을 지니면 모두 세진다.

signal gained(kind: String)
signal risen(kind: String, level: int)

const NAMES := {"light": "빛", "fire": "불", "wind": "바람", "ice": "얼음", "heal": "치유"}
const MARKS := [0.0, 12.0, 36.0, 90.0, 180.0, 310.0, 550.0, 950.0, 1700.0, 4800.0, 14500.0]     ## 레벨 1, 10, 20 … 100까지 써야 하는 만큼
## 10레벨마다 열리는 것: [이름, 설명]
const MOVES := {
	"light": [["밝은 빛", "빛이 커지고 더 멀리 닿는다."], ["눈부심", "빛을 켜는 순간 앞의 몬스터가 눈부셔 한다."], ["따라오는 빛", "작은 빛 둘이 큰 빛의 둘레를 돈다."], ["먼 눈부심", "눈부심이 훨씬 멀리까지 닿는다."], ["작은 해", "빛이 해처럼 커져 둘레를 환히 밝힌다."]],
	"fire": [["큰 불", "던지는 불이 커진다."], ["터지는 불", "불이 터지며 곁에 있는 몬스터까지 태운다."], ["꺼지지 않는 불", "불에 맞은 몬스터가 잠시 뒤 한 번 더 탄다."], ["쉬지 않는 손", "다시 불을 모으기까지 절반만 쉰다."], ["불덩이", "커다란 불덩이가 터져 넓은 자리를 통째로 태운다."]],
	"wind": [["긴 바람", "바람이 더 멀리까지 나간다."], ["넓은 바람", "바람이 더 넓게 퍼진다."], ["밀쳐 내는 바람", "바람을 맞은 몬스터가 비틀거린다."], ["쉬지 않는 바람", "다시 바람을 모으기까지 절반만 쉰다."], ["회오리", "바람이 내 둘레의 모든 쪽으로 터져 나간다."]],
	"ice": [["긴 서리", "서리가 더 멀리까지 뻗는다."], ["넓은 서리", "서리가 더 넓게 퍼진다."], ["두꺼운 얼음", "얼어붙은 것이 더 오래 풀리지 않는다."], ["쉬지 않는 서리", "다시 서리를 모으기까지 절반만 쉰다."], ["얼어붙는 자리", "내 둘레의 모든 것이 함께 얼어붙는다."]],
	"heal": [["따뜻한 손", "한 번에 더 깊이 낫는다."], ["가벼운 치유", "치유를 써도 배가 절반만 꺼진다."], ["함께 낫기", "남을 낫게 하면 내 상처도 함께 낫는다."], ["쉬지 않는 치유", "다시 치유하기까지 절반만 쉰다."], ["깊은 치유", "내 상처를 한 번에 모두 낫게 한다."]],
}
const PER_LEVEL := 0.16          ## 레벨 10마다 빨라지는 만큼
const FROM_STONE := 0.25
const FROM_HEART := 0.20

var _cast := -99.0               # 마지막으로 마법을 쓴 때(초)
var used := {"light": 0, "fire": 0, "wind": 0, "ice": 0, "heal": 0}
var knows_wind := false
var knows_ice := false           ## 이르마에게 배웠다
var knows_heal := false
var stone := false               ## 푸른 돌을 지녔다
var heart := false               ## 돌지기의 가슴에 있던 큰 돌을 지녔다


func _ready() -> void:
	Memory.keep(self, "magic")


func remember() -> Dictionary:
	return {used = used.duplicate(), knows_wind = knows_wind, knows_ice = knows_ice, knows_heal = knows_heal, stone = stone, heart = heart}


func recall(kept: Dictionary) -> void:
	for kind: String in used:
		used[kind] = int(kept.get("used", {}).get(kind, 0))
	knows_wind = kept.get("knows_wind", false)
	knows_ice = kept.get("knows_ice", false)
	knows_heal = kept.get("knows_heal", false)
	stone = kept.get("stone", false)
	heart = kept.get("heart", false)


## 마법을 막 썼는가. 얇은 막이 이동안 몸을 감싼다
func is_fresh() -> bool:
	return Time.get_ticks_msec() * 0.001 - _cast < 5.0


func practise(kind: String) -> void:
	_cast = Time.get_ticks_msec() * 0.001
	var before := level(kind)
	used[kind] += 1
	gained.emit(kind)
	for now in range(before + 1, level(kind) + 1):
		risen.emit(kind, now)


func level(kind: String) -> int:
	return Growth.level(used[kind], MARKS)


## 다음 레벨까지 온 만큼 0~1
func toward(kind: String) -> float:
	return Growth.toward(used[kind], MARKS)


## 10레벨마다 하나씩 느는 마디 0~10
func tier(kind: String) -> int:
	return level(kind) / Growth.STRIDE


## 레벨 10(1)부터 50(5)까지 열리는 것을 할 줄 아는가
func can(kind: String, tier_: int) -> bool:
	return tier(kind) >= tier_


## 눈에 보이는 크기. 레벨이 오를수록 커지고, 50에서는 훌쩍 커진다
func size(kind: String) -> float:
	return 1.0 + 0.7 * minf((level(kind) - 1) / 49.0, 1.0) + (0.5 if can(kind, 5) else 0.0)


## 돌과 갈림길이 보태는 힘
func _gifts() -> float:
	return FROM_STONE * float(stone) + FROM_HEART * float(heart) + (0.20 if Skill.on_path("mage", 1) else 0.0) + (0.30 if Skill.on_path("mage", 3) else 0.0) + Skill.gift("magic")


## 세기. 처음에는 1, 레벨 70에서는 10. 돌과 갈림길의 힘이 곱해진다
func power(kind: String) -> float:
	return Growth.might(level(kind)) * (1.0 + _gifts())


## 빠르기와 닿는 거리. 처음에는 1. 자랄수록 조금씩 커진다
func ease_of(kind: String) -> float:
	return 1.0 + PER_LEVEL * Growth.deftness(level(kind)) + _gifts()


## 할 줄 아는 마법인가
func knows(kind: String) -> bool:
	return {"wind": knows_wind, "ice": knows_ice, "heal": knows_heal}.get(kind, true)


## 가방에 보여 줄 말
func words() -> String:
	var known := NAMES.keys().filter(knows)
	return "\n".join(known.map(func(kind: String) -> String: return "%s 마법  Lv.%d" % [NAMES[kind], level(kind)]))
