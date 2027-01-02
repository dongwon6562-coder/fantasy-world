class_name Foe
extends Object
## 몬스터의 이름과 레벨. 레벨은 플레이어의 솜씨와 같은 자로 잰다(growth.gd). 플레이어를 따라 세지지 않는다.
## 나보다 훨씬 높은 상대는 내 칼이 얕게 들어가고 더 아프게 때린다. 10레벨 위까지는 솜씨로 이길 만하고, 30레벨 위면 달아나야 한다.

const NAMES := {
	"dragonfly": "큰잠자리", "wisp": "도깨비불", "mudman": "진흙 사람", "hydra": "머리 셋 달린 물뱀",
	"scarecrow": "허수아비", "cockatrice": "돌닭", "stoneknight": "돌 기사", "blackrider": "검은 기수",
	"drowned": "물에 빠져 죽은 이", "croc": "강악어", "rockcrab": "바위집게", "riverserpent": "강의 큰 뱀",
	"bladebird": "칼깃새", "griffin": "그리핀", "hillgiant": "언덕 거인", "barrowgiant": "무덤의 거인",
	"woodspider": "숲거미", "woodbear": "검은 멧곰", "stump": "걷는 그루터기", "spidermother": "거미 어미",
	"risen_shield": "묻힌 방패병", "risen_spear": "묻힌 창병", "risen_bow": "묻힌 활잡이", "risen_horn": "묻힌 나팔수", "ogre": "오우거", "lancer": "말 탄 빈 기사", "gatekeeper": "성문의 문지기",
	"goblin": "고블린", "troll": "돌트롤", "husk": "빈 갑옷", "warden": "돌지기", "bandit": "산적", "pike": "산적 창잡이", "archer": "산적 활잡이", "chief": "산적 두목",
	"wolf": "늑대", "rock": "바위등", "gaunt": "서리귀", "creeper": "서리지네", "wyvern": "비룡", "tusker": "이끼엄니", "toad": "갈대등", "boar": "멧돼지", "wildwolf": "산늑대", "alpha": "늑대 우두머리",
}
const LEVELS := {
	"dragonfly": 14, "wisp": 20, "mudman": 29, "hydra": 46,
	"scarecrow": 15, "cockatrice": 24, "stoneknight": 32, "blackrider": 47,
	"drowned": 16, "croc": 22, "rockcrab": 28, "riverserpent": 48,
	"bladebird": 14, "griffin": 28, "hillgiant": 36, "barrowgiant": 46,
	"woodspider": 12, "woodbear": 18, "stump": 24, "spidermother": 34,
	"risen_bow": 24, "risen_spear": 25, "risen_shield": 26, "risen_horn": 30, "ogre": 34, "lancer": 38, "gatekeeper": 48,
	"goblin": 6, "wolf": 8, "boar": 12, "archer": 14, "pike": 15, "bandit": 16, "husk": 18, "troll": 20, "wildwolf": 21, "rock": 22, "gaunt": 24, "alpha": 29, "chief": 30, "warden": 34, "wyvern": 38, "toad": 40, "creeper": 42, "tusker": 46,
}
const HARD := 10.0               ## 여느 것보다 두 배 단단한 놈은 이만큼 레벨이 높다
const FAIR := 4                  ## 이만큼 높은 상대까지는 차이가 싸움에 드러나지 않는다
const STEEP := 1.03              ## 그 위로 한 레벨 높을 때마다 덜 베이고 더 아픈 만큼
const ASLEEP := ["still", "deep", "float", "stone", "sleep", "lurk", "hang", "warn", "gone", "away", "dead"]      ## 숨어 있거나 잠든 것은 알려 주지 않는다

const BIG := 20                  ## 이 레벨부터 큰 적이다
const SHARE := 0.13


static func kind_of(beast: Object) -> String:
	if beast is Brute:
		return beast.title()
	if beast is WoodFoe:
		return beast.title()
	if beast is WildWolf:
		return "alpha" if beast.alpha else "wildwolf"
	return "wolf" if beast is Wolf else "rock" if beast is Rockback else "gaunt" if beast is Gaunt else "creeper" if beast is Creeper else "wyvern" if beast is Wyvern else "tusker" if beast is Tusker else "toad" if beast is Toad else "boar" if beast is Boar else ""


## 레벨. 몬스터가 아니면 0
static func level(beast: Object) -> int:
	if beast is WoodFoe:
		return beast.lv
	var base: int = LEVELS.get(kind_of(beast), 0)
	return base + roundi(log(beast.hard) / log(2.0) * HARD) if beast is Brute else base


## 싸울 때의 내 레벨: 내 레벨과 지금 쓰는 솜씨의 레벨 가운데 높은 쪽
static func mine(skill := 0) -> int:
	return maxi(Skill.rank(), skill)


static func _gap(foe: int, me: int) -> float:
	return pow(STEEP, maxi(foe - me - FAIR, 0)) if foe > 0 else 1.0


## 내가 주는 아픔에 곱한다. 나보다 높을수록 1보다 작다
static func dealt(beast: Object, skill := 0) -> float:
	return 1.0 / _gap(level(beast), mine(skill))


## 내가 받는 아픔에 곱한다. by는 때린 것의 이름이고, beast를 모르면 그것으로 잰다
static func taken(beast: Object, by := "") -> float:
	var foe := level(beast) if beast != null else 0
	return _gap(foe if foe > 0 else LEVELS.get(by, 0), mine(maxi(Skill.level(_arm()), Skill.level("shield"))))


## 큰 적이 한 번에 잃는 몫. 비슷한 레벨끼리는 기술이 아무리 깊이 들어도 여덟 번은 넘게 주고받는다. 내가 훨씬 높으면 한두 번에도 쓰러진다
static func bear(beast: Object, amount: float, whole: float) -> float:
	var foe := level(beast)
	if foe < BIG:
		return amount
	return minf(amount, whole * SHARE * pow(1.06, maxi(mine(Skill.level(_arm())) - foe, 0)))


static func _arm() -> String:
	return Handling.of(Gear.worn.sword).art


## 불이 태우는 세기
static func burn(beast: Object) -> float:
	Arts.fill(Skill.gift("cast"))
	return Magic.power("fire") * (1.0 + Skill.gift("fire")) * dealt(beast, Magic.level("fire"))


## 머리 위에 이름을 적을 만한가
static func shows(beast: Node3D) -> bool:
	return beast.visible and level(beast) > 0 and not str(beast.get("state")) in ASLEEP and not (beast.has_method("is_out") and beast.is_out())
