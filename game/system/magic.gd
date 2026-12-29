extends Node
## 플레이어의 마법이 자란 정도. 쓸수록 손에 익고, 유적에서 찾은 푸른 돌을 지니면 모두 세진다.

const NAMES := {"light": "빛", "fire": "불", "wind": "바람", "ice": "얼음", "heal": "치유"}
const STEPS := [12, 36, 90]      ## 이만큼 쓸 때마다 한 단계 는다
const WORDS := ["서툴다", "손에 익었다", "능숙하다", "몸의 일부 같다"]
## 한 단계 늘 때 하는 말
const GROWN := {
	"light": ["빛이 더 멀리까지 닿는다.", "빛을 틔우는 데 힘이 들지 않는다.", "눈을 감아도 빛이 느껴진다."],
	"fire": ["불이 손에 익었다. 더 빨리 모인다.", "불길이 한결 뜨거워졌다.", "불이 내 숨처럼 따라온다."],
	"wind": ["바람이 더 멀리까지 나간다.", "바람이 묵직해졌다.", "바람이 먼저 내 마음을 안다."],
	"ice": ["서리가 더 멀리까지 뻗는다.", "얼음이 두껍고 단단해졌다.", "물이 내 숨소리에 멈춘다."],
	"heal": ["손끝이 따뜻해졌다. 더 깊이 낫는다.", "아픈 데가 만지기 전에 느껴진다.", "낫게 하는 일이 숨 쉬는 일 같다."],
}
const PER_LEVEL := 0.16
const FROM_STONE := 0.25
const FROM_HEART := 0.20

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


func practise(kind: String) -> void:
	var before := level(kind)
	used[kind] += 1
	if level(kind) > before:
		get_tree().call_group("notice", "tell", GROWN[kind][before])


func level(kind: String) -> int:
	return STEPS.filter(func(step: int) -> bool: return used[kind] >= step).size()


## 처음에는 1. 자랄수록 커진다
func power(kind: String) -> float:
	return 1.0 + PER_LEVEL * level(kind) + FROM_STONE * float(stone) + FROM_HEART * float(heart) + (0.20 if Skill.on_path("mage", 1) else 0.0) + (0.30 if Skill.on_path("mage", 3) else 0.0)


## 할 줄 아는 마법인가
func knows(kind: String) -> bool:
	return {"wind": knows_wind, "ice": knows_ice, "heal": knows_heal}.get(kind, true)


## 가방에 보여 줄 말
func words() -> String:
	var known := NAMES.keys().filter(knows)
	return "\n".join(known.map(func(kind: String) -> String: return "%s 마법  %s" % [NAMES[kind], WORDS[level(kind)]]))
