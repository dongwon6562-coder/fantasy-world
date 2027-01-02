extends Node
## 기술과 기세. 싸우며 맞히고 쳐 내고 스치면 기세가 차고, 기세를 써서 기술을 낸다.
## 무기마다 기술 넷을 레벨 5, 15, 25, 35에서 배우고, 마법마다 하나씩을 마법 레벨 15에서 배운다.
## 무기마다 두 가지를 골라 단추에 얹는다. 기술이 어떻게 움직이는지는 player/art_hand.gd에 있다.

signal filled                    ## 기세가 한 칸 찼다

const ROOM := 3                  ## 기세를 담는 칸
const AT := [5, 15, 25, 35]
const SPELL_AT := 15
const KEEPS := 1.0               ## 싸움이 끝나도 이만큼은 남는다
const COOLS := 0.06              ## 싸우지 않을 때 1초에 식는 만큼
const CALM := 10.0

## 기술: [갈래, 드는 기세, 이름, 설명, 단추의 말]
const ALL := {
	"flow": ["blade", 1, "세 줄기 베기", "앞으로 나아가며 눈 깜짝할 사이에 세 번 벤다.", "세 줄기"],
	"pass": ["blade", 1, "꿰뚫는 걸음", "상대들 사이를 달려 나가며 길에 있는 모두를 벤다. 달리는 동안에는 맞지 않는다.", "꿰뚫기"],
	"counter": ["blade", 1, "받아치는 자세", "잠깐 칼을 낮추고 기다린다. 그때 맞으면 다치지 않고 아주 깊이 받아친다. 뒤에서 와도 된다.", "받아치기"],
	"sky": ["blade", 3, "하늘 가르기", "뛰어올라 온몸으로 내려친다. 둘레의 모두가 베이고 칼바람이 앞으로 뻗는다.", "하늘"],
	"rain": ["spear", 1, "비처럼 찌르기", "숨 한 번에 여섯 번 찌른다. 뒤에 겹쳐 선 것까지 꿴다.", "빗줄기"],
	"broom": ["spear", 1, "쓸어 물리기", "창을 크게 돌려 둘레의 모두를 밀쳐 낸다.", "쓸기"],
	"javelin": ["spear", 2, "던지는 창", "창을 던져 멀리 줄지어 선 것을 모두 꿴다. 끈을 당기면 손으로 돌아온다.", "던지기"],
	"dragon": ["spear", 3, "내리꽂는 창", "높이 뛰어올라 창과 함께 떨어진다. 한 상대에게 가장 깊이 들어간다.", "내리꽂기"],
	"shoulder": ["great", 1, "어깨로 밀고 베기", "어깨로 들이받아 비틀거리게 하고 크게 벤다. 밀고 가는 동안에는 덜 다친다.", "들이받기"],
	"whirl": ["great", 2, "세 겹 돌개바람", "대검을 세 바퀴 돌린다. 도는 동안 걸을 수 있고, 둘레의 모두가 베인다.", "돌개"],
	"bear": ["great", 2, "버티는 일격", "맞으면서 힘을 모은다. 그동안 거의 다치지 않고, 맞을수록 더 세게 내려친다.", "버티기"],
	"rift": ["great", 3, "땅 뒤엎기", "땅을 내려쳐 돌기둥이 앞으로 줄지어 솟는다. 길에 있는 모두가 튕겨 오른다.", "뒤엎기"],
	"flurry": ["knife", 1, "여덟 번의 칼", "두 손이 보이지 않게 여덟 번을 벤다.", "여덟 번"],
	"behind": ["knife", 1, "등 뒤로", "눈 깜짝할 사이에 상대의 등 뒤로 돌아가 두 칼을 함께 꽂는다.", "등 뒤"],
	"fan": ["knife", 1, "부챗살 던지기", "단검 셋을 부채처럼 던진다. 멀리 있는 것에도 닿는다.", "부챗살"],
	"storm": ["knife", 3, "그림자 폭풍", "세상이 느려진 듯 나만 빠르게 움직인다. 그동안은 숨이 차지 않는다.", "그림자"],
	"fork": ["bow", 1, "다섯 갈래 화살", "시위 하나에 다섯 대를 얹어 부채처럼 쏜다. 가까이서 쏘면 여러 대가 함께 박힌다.", "다섯 갈래"],
	"retreat": ["bow", 1, "물러서며 쏘기", "뒤로 뛰며 눈 깜짝할 사이에 세 대를 쏜다. 뛰는 동안에는 맞지 않는다.", "물러서기"],
	"star": ["bow", 2, "꿰뚫는 별", "숨을 모아 쏜 한 대가 줄지어 선 모두를 꿰뚫고 나간다.", "별"],
	"hail": ["bow", 3, "쏟아지는 화살", "하늘로 쏘아 올린 화살이 겨눈 자리에 비처럼 쏟아진다.", "쏟아붓기"],
	"ring": ["fire", 2, "불의 고리", "내 둘레의 땅에서 불길이 솟아 퍼져 나간다. 닿은 모두가 두 번 탄다.", "불고리"],
	"vortex": ["wind", 2, "빨아들이는 바람", "앞에 회오리를 세워 상대를 한데 끌어모으고, 마지막에 터뜨린다.", "회오리"],
	"spikes": ["ice", 2, "얼음 가시", "얼음 가시가 앞으로 줄지어 솟는다. 찔린 것은 얼어붙는다.", "가시"],
	"flare": ["light", 1, "터지는 빛", "빛을 터뜨려 둘레의 모두를 눈멀게 하고 비틀거리게 한다.", "섬광"],
	"mend": ["heal", 2, "싸우며 아물기", "숨 한 번에 상처의 3분의 1이 낫는다. 배가 꺼지지 않는다.", "아물기"],
}
const SPELLS := ["fire", "wind", "ice", "light", "heal"]

var spirit := 0.0                ## 찬 기세(칸)
var slots := {}                  ## 무기의 갈래 -> [첫째 단추, 둘째 단추]
var used := 0                    ## 기술을 쓴 횟수

var _quiet := 0.0
var _look := 0.0
var _danger := false


func _ready() -> void:
	Memory.keep(self, "arts")


func remember() -> Dictionary:
	return {slots = slots.duplicate(true), spirit = spirit, used = used}


func recall(kept: Dictionary) -> void:
	slots = {}
	for weapon: String in kept.get("slots", {}):
		slots[weapon] = Array(kept.slots[weapon]).filter(func(id: Variant) -> bool: return ALL.has(id))
	spirit = clampf(float(kept.get("spirit", 0.0)), 0.0, ROOM + 1)
	used = int(kept.get("used", 0))


## 그 갈래의 기술을 배운 차례대로
static func of_kind(kind: String) -> Array:
	return ALL.keys().filter(func(id: String) -> bool: return ALL[id][0] == kind)


## 몇 레벨에서 배우는가
static func level_of(id: String) -> int:
	return SPELL_AT if ALL[id][0] in SPELLS else AT[of_kind(ALL[id][0]).find(id)]


func knows(id: String) -> bool:
	var kind: String = ALL[id][0]
	return Magic.knows(kind) and Magic.level(kind) >= SPELL_AT if kind in SPELLS else Skill.level(kind) >= level_of(id)


## 그 무기를 들고 쓸 수 있는 기술. 배운 것만
func known(weapon: String) -> Array:
	if weapon == "bow":              # 활을 든 손으로는 마법의 기술을 펼치지 못한다
		return of_kind(weapon).filter(knows)
	return (of_kind(weapon) + SPELLS.map(func(kind: String) -> String: return of_kind(kind)[0])).filter(knows)


## 단추 둘에 얹은 기술. 고르지 않았으면 배운 차례로 채운다
func slotted(weapon: String) -> Array:
	var all := known(weapon)
	var made: Array = slots.get(weapon, []).filter(func(id: String) -> bool: return id in all)
	for id: String in all:
		if made.size() < 2 and id not in made:
			made.append(id)
	return made


## 그 단추에 얹는다. 다른 단추에 있던 것이면 서로 바꾼다
func put(weapon: String, slot: int, id: String) -> void:
	var now := slotted(weapon)
	if now.size() <= slot or not knows(id):
		return
	var other := now.find(id)
	if other >= 0:
		now[other] = now[slot]
	now[slot] = id
	slots[weapon] = now


func cost(id: String) -> int:
	return maxi(ALL[id][1] - (int(Skill.gift("thrift")) if ALL[id][0] in SPELLS else 0), 1)


func room() -> int:
	return ROOM + int(Skill.gift("room"))


## 기세가 찬다. 1이 한 칸
func fill(much: float) -> void:
	var before := int(spirit)
	spirit = minf(spirit + much * (1.0 + Skill.gift("spirit")), room())
	_quiet = 0.0
	if int(spirit) > before:
		filled.emit()


func spend(id: String) -> bool:
	if spirit < cost(id) - 0.001:
		return false
	spirit -= cost(id)
	used += 1
	return true


## 레벨이 올라 새로 배운 기술. 없으면 빈 글
func learnt(kind: String, level: int) -> String:
	for id: String in of_kind(kind):
		if level_of(id) == level:
			return id
	return ""


func _process(delta: float) -> void:
	_look -= delta
	if _look < 0.0:
		_look = 0.5
		_danger = get_tree().get_nodes_in_group("beasts").any(func(beast: Node) -> bool: return beast.is_hunting())
	_quiet = 0.0 if _danger else _quiet + delta
	if _quiet > CALM and spirit > KEEPS:
		spirit = maxf(spirit - COOLS * delta, KEEPS)
