class_name Growth
extends Object
## 레벨의 셈. 솜씨와 마법과 생활이 모두 이것을 쓴다. 쓴 만큼 쌓인 것을 레벨 1~100으로 바꾸고, 10레벨마다 한 마디(tier)로 센다.
## 0.1.50까지의 저장에는 세 단계의 문턱(12, 40, 95 / 12, 36, 90)으로 쌓여 있다. 그 문턱을 레벨 10, 20, 30에 그대로 두어 이어지게 한다.
## 세계의 자: 10 제 몫을 하는 모험가, 30 이름난 전사, 50 아우렌펠트에서 가장 센 사람, 70~80 세계에서 가장 센 사람, 100 사실상 아무도 닿지 못한 경지. 80부터 쌓아야 하는 만큼이 훌쩍 는다.

const MOST := 100
const STRIDE := 10               ## 이만큼 오를 때마다 새 동작이나 기술이 열린다
const AT := [1, 10, 20, 30, 40, 50, 60, 70, 80, 90, 100]
const FILLED := 50               ## 여기까지는 10레벨마다 새것이 열린다. 그 위는 새 왕국과 함께 채운다


## 쌓인 것으로 본 레벨을 소수까지. marks는 AT의 레벨마다 쌓여야 하는 만큼
static func exact(much: float, marks: Array) -> float:
	for i in AT.size() - 1:
		if much < marks[i + 1]:
			return remap(much, marks[i], marks[i + 1], AT[i], AT[i + 1])
	return MOST


static func level(much: float, marks: Array) -> int:
	return int(exact(much, marks) + 0.0001)


## 세지는 만큼. 레벨 1에서 1, 30에서 2, 50에서 3, 70에서 10, 80에서 18, 100에서 57
static func might(level_: int) -> float:
	return pow(10.0, (mini(level_, FILLED) - 1) / 99.0 + maxi(level_ - FILLED, 0) / 39.6)


## 손이 빨라지고 멀리 닿는 만큼. 힘처럼 몇십 배가 되면 눈으로 좇을 수 없어서 10레벨에 1씩 늘고 50을 넘으면 절반만 는다
static func deftness(level_: int) -> float:
	return (mini(level_, FILLED) - 1) * 0.1 + maxi(level_ - FILLED, 0) * 0.05


## 다음 레벨까지 온 만큼 0~1. 끝까지 올랐으면 1
static func toward(much: float, marks: Array) -> float:
	var now := exact(much, marks)
	return 1.0 if now >= MOST else clampf(now - int(now + 0.0001), 0.0, 1.0)
