extends Node
## 생활 솜씨: 빵 굽기, 요리, 낚시, 말타기, 대장간. 해 볼수록 레벨이 오르고, 10레벨마다 할 수 있는 것이 는다.

signal gained(kind: String)
signal risen(kind: String, level: int)

const NAMES := {"bake": "빵 굽기", "cook": "요리", "fish": "낚시", "ride": "말타기", "forge": "대장간"}
const MARKS := [0.0, 8.0, 26.0, 60.0, 115.0, 200.0, 340.0, 580.0, 1000.0, 2800.0, 8500.0]
## 10레벨마다 열리는 것: [이름, 설명]
const MOVES := {
	"bake": [["손에 익은 반죽", "빵이 더 빨리 노릇해진다."], ["든든한 빵", "내가 구운 빵은 배가 더 부르다."], ["소문난 빵", "오토가 품삯을 두 닢 더 준다."], ["겉은 바삭, 속은 촉촉", "내가 구운 빵을 먹으면 한동안 든든하다."], ["장인의 빵", "화덕에 오래 두어도 타지 않는다."]],
	"cook": [["불 보는 눈", "솥이 절반만큼만 눌어붙는다."], ["간 맞추기", "무엇을 끓여도 더 맛있다."], ["넉넉한 솥", "솥에서 한 그릇이 더 나온다."], ["보약 같은 수프", "수프를 먹으면 상처가 더 낫는다."], ["잊지 못할 맛", "맛있는 수프의 든든함이 두 배로 오래 간다."]],
	"fish": [["빠른 손", "찌가 가라앉은 뒤 당길 틈이 넉넉해진다."], ["물길 읽기", "물고기가 훨씬 빨리 문다."], ["질긴 줄", "줄이 덜 팽팽해져 잘 끊어지지 않는다."], ["한 번에 두 마리", "가끔 두 마리가 함께 걸린다."], ["월척", "낚을 때마다 큰 송어가 올라온다."]],
	"ride": [["긴 숨", "말이 더 오래 내달린다."], ["숨 고르기", "말의 숨이 빨리 돌아온다."], ["바람처럼", "내달리는 말이 더 빨라진다."], ["믿음", "말이 놀라 뛰쳐나가지 않는다."], ["한 몸", "말이 거의 지치지 않는다."]],
	"forge": [["식기 전에", "모루 위의 쇠가 천천히 식는다."], ["고른 망치질", "잘못 두드린 흠이 덜 남는다."], ["아끼는 손", "벼릴 때마다 고철 두 개가 남는다."], ["묵직한 망치", "한 번에 더 많이 펴진다."], ["명장", "벼려 낸 것이 언제나 빼어나다."]],
}

var done := {"bake": 0.0, "cook": 0.0, "fish": 0.0, "ride": 0.0, "forge": 0.0}


func _ready() -> void:
	Memory.keep(self, "life")


func remember() -> Dictionary:
	return {done = done.duplicate()}


func recall(kept: Dictionary) -> void:
	for kind: String in done:
		done[kind] = float(kept.get("done", {}).get(kind, 0.0))


func practise(kind: String, worth: float) -> void:
	var before := level(kind)
	done[kind] += worth
	gained.emit(kind)
	for now in range(before + 1, level(kind) + 1):
		risen.emit(kind, now)


func level(kind: String) -> int:
	return Growth.level(done[kind], MARKS)


func toward(kind: String) -> float:
	return Growth.toward(done[kind], MARKS)


## 열린 것을 가졌는가. tier는 1(레벨 10)부터 5(레벨 50)
func has(kind: String, tier: int) -> bool:
	return level(kind) >= tier * Growth.STRIDE


## 레벨이 오르는 동안 조금씩 나아지는 만큼 0~1
func ease_of(kind: String) -> float:
	return minf((level(kind) - 1) / float(Growth.FILLED - 1), 1.0)
