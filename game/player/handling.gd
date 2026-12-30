class_name Handling
extends Object
## 무기마다 다른 손놀림. blade.gd가 든 무기의 way로 찾아 쓴다.
## 자세는 [손의 자리, 끝이 가리키는 쪽, 날이 향하는 쪽]이고, 베기는 [치켜든 자세, 스치는 자세, 휘두른 끝]이다.
##
## word 단추에 적을 이름, act 치는 단추의 말, art 느는 솜씨, hand 왼손이 하는 일(shield 방패, second 짝이 되는 무기, two 같은 자루),
## grip 두 손으로 쥘 때 왼손의 자리, reach 칼보다 더 닿는 거리, narrow 바라보는 쪽에서 벗어나도 맞는 정도(1에 가까울수록 좁다),
## stop 무기로 막아 내는 힘(방패를 들면 방패의 것), pace 뽑아 든 동안의 걸음, charge 힘을 다 모으는 시간, heavy 힘껏 치기의 세기, leap 힘껏 칠 때 내딛는 빠르기,
## sound 소리의 이름, dull 단단한 것을 쳤을 때의 소리, heft 맞는 순간 손에 전해지는 무게

const AWAY := [Vector3(0.30, -0.70, -0.30), Vector3(-0.10, 0.10, -1.0), Vector3(0, -1, 0)]

## 크게 돌려 베기: 오른쪽 뒤에서 왼쪽 뒤까지 옆으로 휩쓴다
const ROUND := [[Vector3(0.42, -0.10, -0.36), Vector3(0.86, 0.18, 0.48), Vector3(-0.50, 0.10, -0.86)], [Vector3(0.05, -0.16, -0.70), Vector3(-0.05, 0.02, -1.0), Vector3(-1.0, -0.10, 0)], [Vector3(-0.34, -0.20, -0.40), Vector3(-0.92, -0.05, 0.38), Vector3(-0.35, -0.30, 0.86)]]

const FROM_RIGHT := [[Vector3(0.38, -0.05, -0.42), Vector3(0.42, 0.88, 0.12), Vector3(-0.75, 0.05, -0.65)], [Vector3(0.06, -0.12, -0.66), Vector3(-0.10, 0.12, -1.0), Vector3(-1.0, -0.35, 0)], [Vector3(-0.20, -0.27, -0.50), Vector3(-0.88, -0.32, -0.34), Vector3(-0.35, -0.80, 0.30)]]
const FROM_LEFT := [[Vector3(-0.16, -0.10, -0.46), Vector3(-0.82, 0.50, 0.05), Vector3(-0.45, -0.80, 0.10)], [Vector3(0.10, -0.14, -0.66), Vector3(0.02, 0.05, -1.0), Vector3(-0.90, -0.45, 0)], [Vector3(0.40, -0.22, -0.48), Vector3(0.90, 0.08, -0.40), Vector3(-0.40, -0.60, -0.70)]]
const FROM_ABOVE := [[Vector3(0.18, 0.07, -0.38), Vector3(0.10, 0.80, 0.58), Vector3(0, 0.55, -0.85)], [Vector3(0.08, -0.13, -0.68), Vector3(-0.03, 0.10, -1.0), Vector3(0, -1, -0.1)], [Vector3(0.05, -0.38, -0.60), Vector3(-0.08, -0.72, -0.68), Vector3(0, -0.7, 0.7)]]

const WAYS := {
	"sword": {
		word = "칼", sound = "blade", dull = "mid", heft = 1.0, act = "베기", art = "blade", hand = "shield", reach = 0.0, narrow = 0.62, stop = 1.0, pace = 1.0, charge = 0.75, heavy = [1.7, 3.1], leap = [1.6, 2.6],
		hold = [Vector3(0.25, -0.25, -0.52), Vector3(-0.30, 0.62, -0.72), Vector3(-0.35, -0.75, -0.55)],
		guard = [Vector3(0.31, -0.27, -0.44), Vector3(0.10, 0.80, -0.58), Vector3(-0.35, -0.60, -0.70)],
		gathered = [Vector3(0.26, 0.10, -0.30), Vector3(0.30, 0.62, 0.72), Vector3(0, 0.60, -0.80)],
		finish = FROM_ABOVE,
		cuts = [
			{path = FROM_RIGHT, rise = 0.17, fall = 0.085, power = 1.0, turn = Vector2(0.018, 0.0)},
			{path = FROM_LEFT, rise = 0.15, fall = 0.085, power = 1.0, turn = Vector2(-0.018, 0.0)},
			{path = FROM_ABOVE, rise = 0.27, fall = 0.085, power = 1.7, heavy = true, turn = Vector2(0.0, -0.02)},
		],
	},
	## 멀리서 찌른다. 좁지만 앞뒤로 겹쳐 선 것을 꿴다. 세 번째는 자루로 후려 둘레를 밀어낸다
	"spear": {
		word = "창", sound = "spear", dull = "light", heft = 0.95, act = "찌르기", art = "spear", hand = "two", grip = 0.47, reach = 1.10, narrow = 0.90, stop = 0.72, pace = 0.98, charge = 0.70, heavy = [1.8, 3.2], leap = [3.4, 5.6],
		hold = [Vector3(0.21, -0.30, -0.24), Vector3(-0.13, 0.15, -1.0), Vector3(0, -1, 0)],
		guard = [Vector3(0.34, -0.33, -0.44), Vector3(-0.86, 0.46, -0.20), Vector3(0, -0.4, -1)],
		gathered = [Vector3(0.25, -0.26, 0.04), Vector3(-0.12, 0.05, -1.0), Vector3(0, -1, 0)],
		finish = [[], [Vector3(0.10, -0.22, -0.40), Vector3(-0.06, 0.07, -1.0), Vector3(0, -1, 0)], [Vector3(0.09, -0.23, -0.47), Vector3(-0.04, 0.06, -1.0), Vector3(0, -1, 0)]],
		cuts = [
			{path = [[Vector3(0.25, -0.30, 0.03), Vector3(-0.13, 0.11, -1.0), Vector3(0, -1, 0)], [Vector3(0.13, -0.25, -0.35), Vector3(-0.06, 0.08, -1.0), Vector3(0, -1, 0)], [Vector3(0.12, -0.25, -0.40), Vector3(-0.055, 0.08, -1.0), Vector3(0, -1, 0)]], rise = 0.15, fall = 0.075, power = 0.95, pierce = true, turn = Vector2(0.0, 0.010)},
			{path = [[Vector3(0.23, -0.15, 0.02), Vector3(-0.12, -0.02, -1.0), Vector3(0, -1, 0)], [Vector3(0.12, -0.19, -0.37), Vector3(-0.055, 0.00, -1.0), Vector3(0, -1, 0)], [Vector3(0.11, -0.20, -0.42), Vector3(-0.05, 0.00, -1.0), Vector3(0, -1, 0)]], rise = 0.13, fall = 0.070, power = 1.05, pierce = true, turn = Vector2(0.0, -0.012)},
			{path = [[Vector3(0.27, -0.27, -0.24), Vector3(0.66, 0.20, -0.78), Vector3(-0.4, -0.2, -0.9)], [Vector3(0.18, -0.27, -0.34), Vector3(-0.08, 0.05, -1.0), Vector3(-1, -0.1, 0)], [Vector3(0.12, -0.30, -0.36), Vector3(-0.80, -0.05, -0.62), Vector3(-0.3, -0.3, 0.9)]], rise = 0.24, fall = 0.11, power = 1.15, heavy = true, wide = 0.35, shove = 0.7, turn = Vector2(0.026, 0.0)},
		],
	},
	## 느리고 무겁다. 휘두를 때마다 앞에 선 모두를 벤다
	"great": {
		word = "대검", sound = "great", dull = "great", heft = 1.75, act = "베기", art = "great", hand = "two", grip = -0.195, reach = 0.42, narrow = 0.62, stop = 0.95, pace = 0.90, charge = 1.05, heavy = [2.6, 4.8], leap = [1.4, 2.4],
		hold = [Vector3(0.15, -0.165, -0.56), Vector3(-0.16, 0.80, -0.56), Vector3(-0.25, -0.65, -0.70)],
		guard = [Vector3(0.30, -0.20, -0.48), Vector3(-0.84, 0.46, -0.16), Vector3(-0.2, -0.3, -0.95)],
		gathered = [Vector3(0.14, 0.12, -0.26), Vector3(0.14, 0.50, 0.86), Vector3(0, 0.72, -0.70)],
		finish = [[], [Vector3(0.06, -0.13, -0.66), Vector3(-0.02, 0.08, -1.0), Vector3(0, -1, -0.1)], [Vector3(0.04, -0.42, -0.56), Vector3(-0.06, -0.70, -0.72), Vector3(0, -0.7, 0.7)]],
		cuts = [
			{path = [[Vector3(0.36, -0.10, -0.34), Vector3(0.78, 0.50, 0.38), Vector3(-0.50, 0.15, -0.85)], [Vector3(0.06, -0.17, -0.62), Vector3(-0.08, 0.06, -1.0), Vector3(-1.0, -0.25, 0)], [Vector3(-0.24, -0.26, -0.42), Vector3(-0.94, -0.18, 0.18), Vector3(-0.30, -0.55, 0.75)]], rise = 0.36, fall = 0.125, power = 1.5, heavy = true, wide = 0.25, turn = Vector2(0.034, 0.0)},
			{path = [[Vector3(-0.24, -0.14, -0.40), Vector3(-0.90, 0.36, 0.24), Vector3(-0.35, -0.60, 0.70)], [Vector3(0.08, -0.16, -0.62), Vector3(0.02, 0.04, -1.0), Vector3(-0.95, -0.35, 0)], [Vector3(0.38, -0.20, -0.40), Vector3(0.95, 0.10, 0.05), Vector3(-0.25, -0.50, -0.80)]], rise = 0.32, fall = 0.125, power = 1.5, heavy = true, wide = 0.25, turn = Vector2(-0.034, 0.0)},
			{path = [[Vector3(0.14, 0.12, -0.30), Vector3(0.08, 0.66, 0.74), Vector3(0, 0.65, -0.76)], [Vector3(0.06, -0.13, -0.66), Vector3(-0.02, 0.08, -1.0), Vector3(0, -1, -0.1)], [Vector3(0.04, -0.40, -0.56), Vector3(-0.06, -0.68, -0.72), Vector3(0, -0.7, 0.7)]], rise = 0.44, fall = 0.115, power = 2.35, heavy = true, turn = Vector2(0.0, -0.034)},
		],
	},
	## 두 손에 하나씩. 짧지만 빠르고, 뒤나 옆을 찌르면 깊다
	"knife": {
		word = "단검", sound = "knife", dull = "light", heft = 0.6, act = "베기", art = "knife", hand = "second", reach = -0.35, narrow = 0.55, stop = 0.5, pace = 1.08, charge = 0.45, heavy = [1.4, 2.7], leap = [4.6, 6.4],
		hold = [Vector3(0.23, -0.21, -0.46), Vector3(-0.38, 0.50, -0.78), Vector3(-0.35, -0.75, -0.55)],
		guard = [Vector3(0.11, -0.17, -0.46), Vector3(-0.62, 0.72, -0.32), Vector3(-0.5, -0.5, -0.7)],
		gathered = [Vector3(0.30, -0.12, -0.22), Vector3(-0.10, 0.16, -1.0), Vector3(0, -1, 0)],
		finish = [[], [Vector3(0.07, -0.13, -0.66), Vector3(-0.05, 0.04, -1.0), Vector3(-0.3, -1, 0)], [Vector3(0.06, -0.15, -0.72), Vector3(-0.08, 0.00, -1.0), Vector3(-0.3, -1, 0)]],
		cuts = [
			{path = [[Vector3(0.36, -0.08, -0.38), Vector3(0.36, 0.82, -0.20), Vector3(-0.75, 0.05, -0.65)], [Vector3(0.05, -0.12, -0.60), Vector3(-0.15, 0.14, -1.0), Vector3(-1.0, -0.35, 0)], [Vector3(-0.12, -0.24, -0.50), Vector3(-0.85, -0.20, -0.50), Vector3(-0.35, -0.80, 0.30)]], rise = 0.085, fall = 0.055, power = 0.58, turn = Vector2(0.010, 0.0)},
			{path = [[Vector3(0.36, -0.08, -0.38), Vector3(0.36, 0.82, -0.20), Vector3(-0.75, 0.05, -0.65)], [Vector3(0.05, -0.12, -0.60), Vector3(-0.15, 0.14, -1.0), Vector3(-1.0, -0.35, 0)], [Vector3(-0.12, -0.24, -0.50), Vector3(-0.85, -0.20, -0.50), Vector3(-0.35, -0.80, 0.30)]], rise = 0.085, fall = 0.055, power = 0.58, left = true, turn = Vector2(-0.010, 0.0)},
			{path = [[Vector3(0.28, -0.16, -0.20), Vector3(-0.12, 0.10, -1.0), Vector3(0, -1, 0)], [Vector3(0.08, -0.13, -0.62), Vector3(-0.06, 0.05, -1.0), Vector3(0, -1, 0)], [Vector3(0.07, -0.14, -0.68), Vector3(-0.06, 0.02, -1.0), Vector3(0, -1, 0)]], rise = 0.090, fall = 0.050, power = 0.70, turn = Vector2(0.0, 0.010)},
			{path = [[Vector3(0.34, 0.00, -0.34), Vector3(0.30, 0.80, 0.22), Vector3(-0.55, 0.25, -0.8)], [Vector3(0.08, -0.12, -0.60), Vector3(-0.28, 0.10, -1.0), Vector3(-0.7, -0.7, 0)], [Vector3(-0.06, -0.28, -0.52), Vector3(-0.66, -0.52, -0.55), Vector3(-0.35, -0.70, 0.55)]], rise = 0.13, fall = 0.065, power = 1.18, both = true, heavy = true, turn = Vector2(0.0, -0.016)},
		],
	},
}


## 레벨 30에서 이어 치기의 끝에 붙는 한 번. leap은 치면서 뛰어드는 빠르기
const FINALE := {
	"blade": {path = [[Vector3(0.36, -0.42, -0.36), Vector3(0.62, -0.62, -0.30), Vector3(-0.50, 0.75, -0.40)], [Vector3(0.08, -0.12, -0.68), Vector3(0.05, 0.05, -1.0), Vector3(-0.55, 0.85, 0)], [Vector3(-0.14, 0.08, -0.48), Vector3(-0.62, 0.78, -0.10), Vector3(-0.60, 0.20, 0.75)]], rise = 0.20, fall = 0.090, power = 2.2, heavy = true, wide = 0.45, shove = 0.9, leap = 4.6, turn = Vector2(0.012, 0.030)},
	"spear": {path = [[Vector3(0.26, -0.24, 0.08), Vector3(-0.12, 0.06, -1.0), Vector3(0, -1, 0)], [Vector3(0.10, -0.21, -0.44), Vector3(-0.05, 0.05, -1.0), Vector3(0, -1, 0)], [Vector3(0.09, -0.22, -0.52), Vector3(-0.04, 0.04, -1.0), Vector3(0, -1, 0)]], rise = 0.20, fall = 0.080, power = 2.3, heavy = true, pierce = true, shove = 0.8, leap = 7.0, turn = Vector2(0.0, -0.020)},
	"great": {path = [[Vector3(0.36, -0.08, -0.32), Vector3(0.88, 0.12, 0.44), Vector3(-0.45, 0.05, -0.90)], [Vector3(0.05, -0.17, -0.62), Vector3(-0.05, 0.0, -1.0), Vector3(-1.0, -0.05, 0)], [Vector3(-0.32, -0.20, -0.38), Vector3(-0.94, -0.02, 0.34), Vector3(-0.34, -0.10, 0.92)]], rise = 0.40, fall = 0.130, power = 2.7, heavy = true, wide = -1.0, leap = 1.6, turn = Vector2(0.050, 0.0)},
	"knife": {path = [[Vector3(0.40, -0.06, -0.34), Vector3(0.90, 0.20, 0.20), Vector3(-0.30, 0.10, -0.95)], [Vector3(0.10, -0.14, -0.62), Vector3(-0.10, 0.04, -1.0), Vector3(-1.0, -0.15, 0)], [Vector3(-0.10, -0.24, -0.50), Vector3(-0.88, -0.08, -0.40), Vector3(-0.40, -0.30, 0.85)]], rise = 0.13, fall = 0.070, power = 1.7, both = true, heavy = true, wide = -1.0, leap = 3.0, turn = Vector2(0.024, 0.0)},
}


const HANDS := {"shield": "한 손으로 쓴다. 왼손에 방패를 든다.", "two": "두 손으로 쥔다. 방패는 쓰지 못하고 무기로 막는다.", "second": "두 손에 하나씩 든다. 방패는 쓰지 못한다."}


## 무기끼리 견주는 값. 손놀림까지 셈한다: power 한 번 칠 때의 세기, quick 빠르기, reach 닿는 거리, stop 막아 내는 힘
static func measure(weapon: String, what: String) -> float:
	var way := of(weapon)
	var own: float = Gear.worth_of(weapon, what, 0.0 if what == "reach" else 1.0)
	match what:
		"reach":
			return own + way.reach
		"stop":
			return way.stop
		"tire":
			return own
	var add := func(sum: float, cut: Dictionary) -> float: return sum + (cut.power if what == "power" else cut.rise + cut.fall)
	var mean: float = way.cuts.reduce(add, 0.0) / way.cuts.size()
	var plain: float = WAYS.sword.cuts.reduce(add, 0.0) / WAYS.sword.cuts.size()
	return own * (mean / plain if what == "power" else plain / mean)


static func of(weapon: String) -> Dictionary:
	return WAYS[Gear.KINDS[weapon].get("way", "sword")]


## 왼손의 자세. 오른손의 것을 거울에 비춘다
static func mirrored(pose: Array) -> Array:
	const FLIP := Vector3(-1, 1, 1)
	return [pose[0] * FLIP, pose[1] * FLIP, pose[2] * FLIP]
