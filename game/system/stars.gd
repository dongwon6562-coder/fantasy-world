class_name Stars
extends Object
## 별자리. 내 레벨이 하나 오를 때마다 별을 하나 밝힌다. 전사는 칼, 마법사는 불꽃, 사냥꾼은 활의 모양이다.
## 별은 이어진 별 가운데 하나를 먼저 밝혀야 밝힐 수 있다(need가 비면 처음부터). 큰 별 셋은 0.1.57까지의 "갈라지는 길" 세 걸음이다.
## 밝힌 별은 Skill이 기억하고, 그 힘은 Skill.gift(열쇠)로 더해 쓴다.

const WAYS := {"warrior": ["전사", "무기와 몸으로 맞선다."], "mage": ["마법사", "마법을 무기처럼 다룬다."], "hunter": ["사냥꾼", "들키지 않고, 약한 곳을 노린다."]}

## 이름표: [길, 자리(가로 0~1, 세로 0 위~1 아래), 먼저 밝힐 별, 이름, 설명, 보태는 것]. big이 있으면 큰 별이고 몇째 걸음인지를 적는다
const ALL := {
	# 전사: 칼. 자루 끝에서 칼끝으로 올라간다
	"w_arm": ["warrior", Vector2(0.50, 0.97), [], "단단한 팔", "무기로 치는 힘이 6% 세진다.", {power = 0.06}],
	"w_body": ["warrior", Vector2(0.50, 0.80), ["w_arm"], "굳은 몸", "맞아도 15% 덜 다친다.", {}, 1],
	"w_breath": ["warrior", Vector2(0.20, 0.67), ["w_body"], "깊은 숨", "싸우며 숨을 고르는 것이 20% 빨라진다.", {breath = 0.20}],
	"w_guard": ["warrior", Vector2(0.03, 0.55), ["w_breath"], "버티는 무릎", "막을 때 드는 숨이 25% 준다.", {guard = 0.25}],
	"w_heavy": ["warrior", Vector2(0.80, 0.67), ["w_body"], "무거운 손", "힘껏 치기가 20% 세진다.", {heavy = 0.20}],
	"w_answer": ["warrior", Vector2(0.97, 0.55), ["w_heavy"], "되갚는 손", "맞고 나서 4초 동안 치는 힘이 25% 세진다.", {answer = 0.25}],
	"w_press": ["warrior", Vector2(0.50, 0.58), ["w_body"], "밀어붙이기", "잇달아 맞힐수록 힘이 붙는다. 잠시 쉬면 식는다.", {}, 2],
	"w_spirit": ["warrior", Vector2(0.36, 0.42), ["w_press"], "끓는 기세", "기세가 25% 빨리 찬다.", {spirit = 0.25}],
	"w_art": ["warrior", Vector2(0.64, 0.42), ["w_press"], "벼린 기술", "무기 기술이 15% 세진다.", {art = 0.15}],
	"w_unbent": ["warrior", Vector2(0.36, 0.22), ["w_spirit"], "꺾이지 않는 사람", "쓰러질 만큼 맞아도 한 번은 버틴다. 5분이 지나야 다시 버틸 수 있다.", {unbent = 1.0}],
	"w_felled": ["warrior", Vector2(0.64, 0.22), ["w_art"], "쓰러뜨린 기세", "상대를 쓰러뜨리면 상처가 조금 낫고 숨이 가득 찬다.", {}, 3],
	"w_full": ["warrior", Vector2(0.50, 0.04), ["w_unbent", "w_felled"], "넘치는 기세", "기세를 한 칸 더 담는다.", {room = 1.0}],
	# 마법사: 불꽃. 심지에서 끝으로 올라간다
	"m_warm": ["mage", Vector2(0.50, 0.97), [], "따뜻한 손끝", "마법이 6% 세진다.", {magic = 0.06}],
	"m_calm": ["mage", Vector2(0.50, 0.78), ["m_warm"], "고른 숨", "모든 마법이 세지고 다시 부리기까지 덜 쉰다.", {}, 1],
	"m_quick": ["mage", Vector2(0.20, 0.72), ["m_calm"], "가벼운 손끝", "마법을 다시 부리기까지 12% 덜 쉰다.", {rest = 0.12}],
	"m_heat": ["mage", Vector2(0.08, 0.52), ["m_quick"], "오래 타는 불", "불에 덴 상대가 20% 더 다친다.", {fire = 0.20}],
	"m_draw": ["mage", Vector2(0.80, 0.72), ["m_calm"], "마법의 기세", "마법으로 맞혀도 기세가 찬다.", {cast = 0.25}],
	"m_cold": ["mage", Vector2(0.92, 0.52), ["m_draw"], "뼛속까지", "서리가 25% 빨리 스민다.", {ice = 0.25}],
	"m_deep": ["mage", Vector2(0.50, 0.56), ["m_calm"], "깊이 배는 마법", "무기에 실은 불과 바람과 얼음이 두 배로 오래 간다.", {}, 2],
	"m_veil": ["mage", Vector2(0.30, 0.38), ["m_deep", "m_heat"], "얇은 막", "마법을 쓰고 5초 동안은 30% 덜 다친다.", {veil = 0.30}],
	"m_wide": ["mage", Vector2(0.70, 0.38), ["m_deep", "m_cold"], "넓게 퍼지는 마법", "마법 기술이 30% 더 멀리 닿는다.", {wide = 0.30}],
	"m_well": ["mage", Vector2(0.36, 0.20), ["m_veil"], "마르지 않는 샘", "모든 마법이 한층 더 세진다.", {}, 3],
	"m_spare": ["mage", Vector2(0.64, 0.20), ["m_wide"], "아끼는 손", "마법 기술에 드는 기세가 한 칸 준다.", {thrift = 1.0}],
	"m_mend": ["mage", Vector2(0.54, 0.03), ["m_well", "m_spare"], "스스로 아무는 몸", "싸우는 동안에도 상처가 천천히 낫는다.", {mend = 1.0}],
	# 사냥꾼: 활. 줌통에서 양쪽 활끝과 화살로 퍼진다
	"h_feet": ["hunter", Vector2(0.10, 0.97), [], "가벼운 발", "비킬 때 드는 숨이 12% 준다.", {step = 0.12}],
	"h_hush": ["hunter", Vector2(0.30, 0.84), ["h_feet"], "숨죽인 걸음", "발소리가 줄고, 나를 모르는 상대를 치면 훨씬 깊다.", {}, 1],
	"h_eye": ["hunter", Vector2(0.58, 0.92), ["h_hush"], "날카로운 눈", "화살이 12% 깊이 박힌다.", {bow = 0.12}],
	"h_first": ["hunter", Vector2(0.84, 0.80), ["h_eye"], "첫 한 방", "상대마다 처음 치는 한 번이 40% 세다.", {first = 0.40}],
	"h_far": ["hunter", Vector2(0.06, 0.66), ["h_hush"], "먼 발", "비킬 때 10% 더 멀리 가고, 맞지 않는 동안이 15% 길어진다.", {dash = 0.15}],
	"h_graze": ["hunter", Vector2(0.08, 0.40), ["h_far"], "스친 틈", "맞기 바로 앞에 비키면 기세가 더 많이 찬다.", {graze = 0.35}],
	"h_weak": ["hunter", Vector2(0.44, 0.62), ["h_hush"], "약한 곳", "뒤나 옆, 비틀거리는 상대를 치면 25% 깊다. 화살도 그렇다.", {}, 2],
	"h_quick": ["hunter", Vector2(0.62, 0.46), ["h_weak"], "빠른 손", "무기를 휘두르는 손이 7% 빨라진다.", {quick = 0.07}],
	"h_night": ["hunter", Vector2(0.94, 0.56), ["h_first", "h_quick"], "밤의 사냥꾼", "어두운 밤과 땅속에서는 치는 힘이 12% 세진다.", {night = 0.12}],
	"h_chase": ["hunter", Vector2(0.30, 0.22), ["h_graze", "h_quick"], "쫓는 발", "싸울 때 걸음이 빨라지고 비킬 때 숨이 덜 든다.", {}, 3],
	"h_flow": ["hunter", Vector2(0.80, 0.26), ["h_quick", "h_night"], "이어지는 그림자", "상대를 쓰러뜨린 다음의 한 번이 훨씬 세고 빠르다.", {flow = 1.0}],
	"h_moon": ["hunter", Vector2(0.58, 0.05), ["h_chase", "h_flow"], "급소를 아는 눈", "무기로 칠 때 다섯 번에 한 번쯤 두 배로 깊이 든다.", {vital = 0.20}],
}

static var _steps := {}


## 큰 별이면 몇째 걸음인지 1~3, 아니면 0
static func big(id: String) -> int:
	return ALL[id][6] if ALL[id].size() > 6 else 0


static func of_way(way: String) -> Array:
	return ALL.keys().filter(func(id: String) -> bool: return ALL[id][0] == way)


## 그 길의 몇째 큰 별
static func step(way: String, nth: int) -> String:
	if _steps.is_empty():
		for one: String in WAYS:
			for i in range(1, 4):
				_steps[one + str(i)] = _find(one, i)
	return _steps[way + str(nth)]


static func _find(way: String, nth: int) -> String:
	return of_way(way).filter(func(id: String) -> bool: return big(id) == nth)[0]


## 그 별까지 가장 짧게 이어지는 별들. 예전에 걸은 길을 별로 바꿀 때 쓴다
static func route(id: String) -> Array:
	var made := [id]
	while ALL[made[0]][2]:
		made.push_front(ALL[made[0]][2][0])
	return made
