class_name PersonPoses
extends RefCounted
## 사람마다 다른 자세와 몸짓. 모형을 만들 때의 자세(art/people/body.py)에서 얼마나 돌리는지를 도 단위 회전 벡터로 적는다.
##   face: 모형의 고개가 이미 향하고 있는 방향(좌우, 위아래)    eyes: 두 눈 사이의 자리
##   rest: 팔을 편하게 내린 평소 자세
##   stance: 가운데에서 발까지    basket: 왼팔에 바구니를 걸었다
##   cloth: 치마나 앞치마를 미는 곳. [다리의 자리, 다리의 굵기, 천까지의 거리]
##   gestures: 몸짓마다 [시각, {뼈: 회전}]. 적지 않은 뼈는 평소 자세를 지킨다

const PEOPLE := {
	"baker": {
		face = Vector2(15.0, 5.8),
		eyes = Vector3(0.037, 1.654, 0.153),
		stance = 0.105,
		basket = false,
		cloth = [["thigh", 0.10, 0.145], ["knee", 0.09, 0.125]],
		rest = {
			"right_elbow": Vector3(27, -8, -4),
			"right_arm": Vector3(3, 0, 5),
			"right_hand": Vector3(4, 0, -6),
		},
		gestures = {
			# 놀라 뒤로 물러나며 두 손을 든다
			"startle": [
				[0.0, {}],
				[0.18, {"spine_2": Vector3(-6, 0, 0), "spine_3": Vector3(-4, 0, 0), "neck": Vector3(3, 0, 0), "right_arm": Vector3(-18, 4, -8), "right_elbow": Vector3(-52, 6, 10), "left_arm": Vector3(-18, -4, 8), "left_elbow": Vector3(-52, -6, -10)}],
				[1.1, {"spine_2": Vector3(-5, 0, 0), "spine_3": Vector3(-3, 0, 0), "neck": Vector3(2, 0, 0), "right_arm": Vector3(-15, 4, -7), "right_elbow": Vector3(-44, 6, 8), "left_arm": Vector3(-15, -4, 7), "left_elbow": Vector3(-44, -6, -8)}],
				[2.2, {}],
			],
			"greet": [
				[0.0, {}],
				[0.45, {"right_arm": Vector3(-16, 4, -10), "right_elbow": Vector3(-50, 6, 14), "right_hand": Vector3(-14, 0, 4)}],
				[0.75, {"right_arm": Vector3(-17, 4, -11), "right_elbow": Vector3(-52, 6, 2), "right_hand": Vector3(-16, 0, -10)}],
				[1.05, {"right_arm": Vector3(-17, 4, -11), "right_elbow": Vector3(-52, 6, 16), "right_hand": Vector3(-16, 0, 8)}],
				[1.35, {"right_arm": Vector3(-15, 4, -10), "right_elbow": Vector3(-48, 6, 6), "right_hand": Vector3(-14, 0, -6)}],
				[2.1, {}],
			],
			"offer": [
				[0.0, {}],
				[0.7, {"right_arm": Vector3(-20, 4, -2), "right_elbow": Vector3(6, 10, 0), "right_hand": Vector3(2, 0, 4), "spine_2": Vector3(3, 0, 0)}],
				[2.6, {"right_arm": Vector3(-19, 5, -2), "right_elbow": Vector3(5, 10, 0), "right_hand": Vector3(0, 0, 5), "spine_2": Vector3(3, 0, 0)}],
				[3.4, {}],
			],
			"explain": [
				[0.0, {}],
				[0.6, {"right_arm": Vector3(-5, 0, -3), "right_elbow": Vector3(-6, -4, 2), "right_hand": Vector3(-4, 0, 6)}],
				[1.3, {"right_arm": Vector3(-6, -4, -4), "right_elbow": Vector3(-9, -14, 4), "right_hand": Vector3(2, 0, 2)}],
				[2.2, {"right_arm": Vector3(-4, 0, -3), "right_elbow": Vector3(-3, -2, 2), "right_hand": Vector3(-4, 0, 6)}],
				[3.2, {}],
			],
			"point": [
				[0.0, {}],
				[0.6, {"left_arm": Vector3(-20, 8, 13), "left_elbow": Vector3(-26, 0, 14), "left_hand": Vector3(0, 0, 4), "spine_3": Vector3(0, 5, 0)}],
				[1.9, {"left_arm": Vector3(-22, 9, 14), "left_elbow": Vector3(-24, 0, 15), "left_hand": Vector3(0, 0, 6), "spine_3": Vector3(0, 6, 0)}],
				[2.8, {}],
			],
			"laugh": [
				[0.0, {}],
				[0.25, {"spine_2": Vector3(-3, 0, 0), "neck": Vector3(-3, 0, 0), "head": Vector3(-4, 0, 0)}],
				[0.5, {"spine_2": Vector3(-1, 0, 0), "neck": Vector3(-1, 0, 0), "head": Vector3(-1, 0, 0)}],
				[0.75, {"spine_2": Vector3(-3, 0, 0), "neck": Vector3(-2, 0, 0), "head": Vector3(-3, 0, 0)}],
				[1.5, {}],
			],
			"nod": [
				[0.0, {}],
				[0.35, {"neck": Vector3(5, 0, 0), "head": Vector3(8, 0, 0), "spine_3": Vector3(3, 0, 0)}],
				[0.9, {}],
			],
			# 앞치마에 손을 닦는다. 두 손이 번갈아 오르내린다
			"wipe": [
				[0.0, {}],
				[0.8, {"left_arm": Vector3(-16, -35, 8), "left_elbow": Vector3(-27, -29, 1), "left_hand": Vector3(-1, -11, -9), "right_arm": Vector3(-14, 42, 11), "right_elbow": Vector3(47, 33, -24), "right_hand": Vector3(8, 11, -10), "neck": Vector3(4, 0, 0), "head": Vector3(7, 0, 0)}],
				[1.25, {"left_arm": Vector3(-28, -49, 2), "left_elbow": Vector3(18, -28, -2), "left_hand": Vector3(2, -11, 1), "right_arm": Vector3(-12, 27, -6), "right_elbow": Vector3(6, 40, 5), "right_hand": Vector3(6, 16, -8), "neck": Vector3(5, 0, 0), "head": Vector3(8, 0, 0)}],
				[1.7, {"left_arm": Vector3(-16, -35, 8), "left_elbow": Vector3(-27, -29, 1), "left_hand": Vector3(-1, -11, -9), "right_arm": Vector3(-14, 42, 11), "right_elbow": Vector3(47, 33, -24), "right_hand": Vector3(8, 11, -10), "neck": Vector3(5, 0, 0), "head": Vector3(8, 0, 0)}],
				[2.15, {"left_arm": Vector3(-28, -49, 2), "left_elbow": Vector3(18, -28, -2), "left_hand": Vector3(2, -11, 1), "right_arm": Vector3(-12, 27, -6), "right_elbow": Vector3(6, 40, 5), "right_hand": Vector3(6, 16, -8), "neck": Vector3(4, 0, 0), "head": Vector3(6, 0, 0)}],
				[2.6, {"left_arm": Vector3(-16, -35, 8), "left_elbow": Vector3(-27, -29, 1), "left_hand": Vector3(-1, -11, -9), "right_arm": Vector3(-14, 42, 11), "right_elbow": Vector3(47, 33, -24), "right_hand": Vector3(8, 11, -10), "neck": Vector3(2, 0, 0), "head": Vector3(3, 0, 0)}],
				[3.5, {}],
			],
			# 오래 서 있어 뻐근한 목을 양옆으로 푼다
			"loosen": [
				[0.0, {}],
				[0.9, {"spine_2": Vector3(-4, 0, 0), "neck": Vector3(-2, 0, 7), "head": Vector3(-3, 0, 9), "left_shoulder": Vector3(0, 0, 3), "right_shoulder": Vector3(0, 0, -3)}],
				[1.5, {"spine_2": Vector3(-5, 0, 0), "neck": Vector3(-1, 0, 8), "head": Vector3(-2, 0, 10), "left_shoulder": Vector3(0, 0, 4), "right_shoulder": Vector3(0, 0, -4)}],
				[2.5, {"spine_2": Vector3(-3, 0, 0), "neck": Vector3(-1, 0, -7), "head": Vector3(-2, 0, -9)}],
				[3.1, {"spine_2": Vector3(-2, 0, 0), "neck": Vector3(0, 0, -7), "head": Vector3(-1, 0, -8)}],
				[4.1, {}],
			],
		},
	},
	"neighbor": {
		face = Vector2(0.0, 1.5),
		eyes = Vector3(0.0, 1.565, 0.118),
		stance = 0.078,
		basket = true,
		cloth = [["knee", 0.105, 0.20], ["ankle", 0.13, 0.285], ["toe", 0.09, 0.185]],
		rest = {
			"right_arm": Vector3(0, 0, -5),
			"right_elbow": Vector3(-6, 0, 0),
			"left_hand": Vector3(10, 0, -14),
		},
		gestures = {
			# 놀라 몸을 젖히며 한 손으로 가슴을 가린다
			"startle": [
				[0.0, {}],
				[0.18, {"spine_2": Vector3(-6, 0, 0), "spine_3": Vector3(-5, 0, 0), "neck": Vector3(3, 0, 0), "right_arm": Vector3(-20, 0, -6), "right_elbow": Vector3(-104, 30, 6)}],
				[1.4, {"spine_2": Vector3(-5, 0, 0), "spine_3": Vector3(-4, 0, 0), "neck": Vector3(2, 0, 0), "right_arm": Vector3(-18, 0, -6), "right_elbow": Vector3(-100, 30, 6)}],
				[2.4, {}],
			],
			"greet": [
				[0.0, {}],
				[0.5, {"right_arm": Vector3(-22, 0, -14), "right_elbow": Vector3(-96, 0, 14), "right_hand": Vector3(-8, 0, 0)}],
				[0.8, {"right_arm": Vector3(-23, 0, -15), "right_elbow": Vector3(-98, 0, 0), "right_hand": Vector3(-8, 0, -8)}],
				[1.1, {"right_arm": Vector3(-23, 0, -15), "right_elbow": Vector3(-98, 0, 14), "right_hand": Vector3(-8, 0, 6)}],
				[1.9, {}],
			],
			"explain": [
				[0.0, {}],
				[0.6, {"right_arm": Vector3(-8, 0, -8), "right_elbow": Vector3(-58, -8, 4), "right_hand": Vector3(-4, 0, 6)}],
				[1.4, {"right_arm": Vector3(-10, -4, -9), "right_elbow": Vector3(-64, -20, 6), "right_hand": Vector3(2, 0, 2)}],
				[2.3, {"right_arm": Vector3(-7, 0, -8), "right_elbow": Vector3(-54, -6, 4), "right_hand": Vector3(-4, 0, 6)}],
				[3.3, {}],
			],
			"laugh": [
				[0.0, {}],
				[0.25, {"spine_2": Vector3(-3, 0, 0), "neck": Vector3(-3, 0, 0), "head": Vector3(-4, 0, 0)}],
				[0.5, {"spine_2": Vector3(-1, 0, 0), "neck": Vector3(-1, 0, 0), "head": Vector3(-1, 0, 0)}],
				[0.75, {"spine_2": Vector3(-3, 0, 0), "neck": Vector3(-2, 0, 0), "head": Vector3(-3, 0, 0)}],
				[1.5, {}],
			],
			"nod": [
				[0.0, {}],
				[0.35, {"neck": Vector3(5, 0, 0), "head": Vector3(8, 0, 0), "spine_3": Vector3(3, 0, 0)}],
				[0.9, {}],
			],
			# 몸을 살짝 기울여 목소리를 낮춘다
			"whisper": [
				[0.0, {}],
				[0.6, {"spine_1": Vector3(4, 0, 0), "spine_3": Vector3(5, 0, 3), "right_arm": Vector3(-16, 0, -4), "right_elbow": Vector3(-112, 26, 8)}],
				[2.6, {"spine_1": Vector3(4, 0, 0), "spine_3": Vector3(5, 0, 2), "right_arm": Vector3(-15, 0, -4), "right_elbow": Vector3(-108, 24, 8)}],
				[3.4, {}],
			],
			# 바구니에 빵을 받아 넣는다
			"take": [
				[0.0, {}],
				[0.7, {"right_arm": Vector3(-38, 0, 4), "right_elbow": Vector3(-34, 0, 0), "right_hand": Vector3(0, 0, 4)}],
				[1.3, {"right_arm": Vector3(-38, 0, 4), "right_elbow": Vector3(-36, 0, 0), "right_hand": Vector3(0, 0, 4)}],
				[2.1, {"right_arm": Vector3(-14, 34, 6), "right_elbow": Vector3(-50, 40, 0), "right_hand": Vector3(6, 0, 0), "spine_3": Vector3(6, 14, 0), "neck": Vector3(8, 8, 0), "head": Vector3(10, 10, 0)}],
				[2.6, {"right_arm": Vector3(-14, 34, 6), "right_elbow": Vector3(-46, 40, 0), "right_hand": Vector3(6, 0, 0), "spine_3": Vector3(6, 14, 0), "neck": Vector3(8, 8, 0), "head": Vector3(10, 10, 0)}],
				[3.5, {}],
			],
		},
	},
	"innkeeper": {
		face = Vector2(-4.4, 7.7),
		eyes = Vector3(-0.014, 1.603, 0.182),
		stance = 0.11,
		basket = false,
		cloth = [["thigh", 0.10, 0.155], ["knee", 0.09, 0.145]],
		rest = {
			"left_arm": Vector3(2, 0, 2),
			"right_arm": Vector3(2, 0, -2),
			"left_hand": Vector3(0, 0, -4),
			"right_hand": Vector3(0, 0, 4),
		},
		gestures = {
			# 놀라 한 손을 들어 막는다
			"startle": [
				[0.0, {}],
				[0.20, {"spine_2": Vector3(-6, 0, 0), "spine_3": Vector3(-4, 0, 0), "neck": Vector3(3, 0, 0), "right_arm": Vector3(-34, 0, -8), "right_elbow": Vector3(-72, 6, 10)}],
				[1.1, {"spine_2": Vector3(-5, 0, 0), "spine_3": Vector3(-3, 0, 0), "neck": Vector3(2, 0, 0), "right_arm": Vector3(-30, 0, -8), "right_elbow": Vector3(-64, 6, 8)}],
				[2.2, {}],
			],
			# 짧게 손을 들어 보이고 고개를 끄덕인다
			"greet": [
				[0.0, {}],
				[0.45, {"right_arm": Vector3(-20, 0, -8), "right_elbow": Vector3(-78, 0, 8), "right_hand": Vector3(-6, 0, 0), "neck": Vector3(3, 0, 0), "head": Vector3(5, 0, 0)}],
				[1.0, {"right_arm": Vector3(-20, 0, -8), "right_elbow": Vector3(-76, 0, 6), "right_hand": Vector3(-6, 0, -4)}],
				[1.8, {}],
			],
			"explain": [
				[0.0, {}],
				[0.6, {"right_arm": Vector3(-14, 0, -5), "right_elbow": Vector3(-42, -10, 4), "right_hand": Vector3(-4, 0, 6)}],
				[1.4, {"right_arm": Vector3(-16, -4, -6), "right_elbow": Vector3(-50, -20, 6), "right_hand": Vector3(2, 0, 2)}],
				[2.3, {"right_arm": Vector3(-12, 0, -5), "right_elbow": Vector3(-38, -8, 4), "right_hand": Vector3(-4, 0, 6)}],
				[3.3, {}],
			],
			"point": [
				[0.0, {}],
				[0.6, {"left_arm": Vector3(-24, 8, 14), "left_elbow": Vector3(-40, 0, 14), "spine_3": Vector3(0, 6, 0)}],
				[1.9, {"left_arm": Vector3(-26, 9, 15), "left_elbow": Vector3(-38, 0, 15), "spine_3": Vector3(0, 7, 0)}],
				[2.8, {}],
			],
			"laugh": [
				[0.0, {}],
				[0.3, {"spine_2": Vector3(-3, 0, 0), "neck": Vector3(-3, 0, 0), "head": Vector3(-4, 0, 0)}],
				[0.55, {"spine_2": Vector3(-1, 0, 0), "neck": Vector3(-1, 0, 0), "head": Vector3(-1, 0, 0)}],
				[0.8, {"spine_2": Vector3(-3, 0, 0), "neck": Vector3(-2, 0, 0), "head": Vector3(-3, 0, 0)}],
				[1.6, {}],
			],
			"nod": [
				[0.0, {}],
				[0.4, {"neck": Vector3(5, 0, 0), "head": Vector3(8, 0, 0), "spine_3": Vector3(3, 0, 0)}],
				[1.0, {}],
			],
			# 동전을 건넨다
			"offer": [
				[0.0, {}],
				[0.7, {"right_arm": Vector3(-34, 4, 2), "right_elbow": Vector3(-34, 8, 0), "right_hand": Vector3(2, 0, 4), "spine_2": Vector3(3, 0, 0)}],
				[2.4, {"right_arm": Vector3(-33, 5, 2), "right_elbow": Vector3(-34, 8, 0), "right_hand": Vector3(0, 0, 5), "spine_2": Vector3(3, 0, 0)}],
				[3.2, {}],
			],
			# 팔을 치켜들었다가 내리친다
			"strike": [
				[0.0, {}],
				[0.24, {"right_arm": Vector3(-105, 0, -30), "right_elbow": Vector3(-70, 0, 0), "spine_3": Vector3(-6, -14, 0), "spine_2": Vector3(-3, -8, 0)}],
				[0.42, {"right_arm": Vector3(-52, 20, 4), "right_elbow": Vector3(-18, 0, 0), "spine_3": Vector3(10, 16, 0), "spine_2": Vector3(6, 8, 0)}],
				[1.1, {}],
			],
			# 두 손을 불에 쬔다
			"warm": [
				[0.0, {}],
				[1.1, {"right_arm": Vector3(-43, 17, -13), "right_elbow": Vector3(-7, 49, 1), "right_hand": Vector3(4, -2, -55), "left_arm": Vector3(-43, -17, 13), "left_elbow": Vector3(-7, -49, -1), "left_hand": Vector3(4, 2, 55), "spine_2": Vector3(4, 0, 0)}],
				[2.4, {"right_arm": Vector3(-45, 15, -12), "right_elbow": Vector3(-9, 49, 1), "right_hand": Vector3(8, -2, -52), "left_arm": Vector3(-45, -15, 12), "left_elbow": Vector3(-9, -49, -1), "left_hand": Vector3(8, 2, 52), "spine_2": Vector3(4, 0, 0)}],
				[4.2, {"right_arm": Vector3(-43, 17, -13), "right_elbow": Vector3(-7, 49, 1), "right_hand": Vector3(4, -2, -55), "left_arm": Vector3(-43, -17, 13), "left_elbow": Vector3(-7, -49, -1), "left_hand": Vector3(4, 2, 55), "spine_2": Vector3(4, 0, 0)}],
				[5.4, {}],
			],
			# 앞에 있는 술청을 둥글게 닦는다
			"wipe": [
				[0.0, {}],
				[0.9, {"right_arm": Vector3(-31, -16, -18), "right_elbow": Vector3(-38, 58, -15), "right_hand": Vector3(-13, 33, -39), "spine_2": Vector3(7, 0, 0), "spine_3": Vector3(6, 0, 0), "neck": Vector3(6, 0, 0), "head": Vector3(8, 0, 0)}],
				[1.32, {"right_arm": Vector3(-51, 13, -16), "right_elbow": Vector3(-16, 71, -27), "right_hand": Vector3(8, 13, -26), "spine_2": Vector3(7, 0, 0), "spine_3": Vector3(6, 0, 0), "neck": Vector3(6, 0, 0), "head": Vector3(8, 0, 0)}],
				[1.74, {"right_arm": Vector3(-58, 25, 0), "right_elbow": Vector3(-10, 82, -27), "right_hand": Vector3(20, 12, -23), "spine_2": Vector3(7, 0, 0), "spine_3": Vector3(6, 0, 0), "neck": Vector3(6, 0, 0), "head": Vector3(8, 0, 0)}],
				[2.16, {"right_arm": Vector3(-24, 0, 16), "right_elbow": Vector3(-29, 80, -72), "right_hand": Vector3(-5, 16, -25), "spine_2": Vector3(7, 0, 0), "spine_3": Vector3(6, 0, 0), "neck": Vector3(6, 0, 0), "head": Vector3(8, 0, 0)}],
				[2.58, {"right_arm": Vector3(-31, -16, -18), "right_elbow": Vector3(-38, 58, -15), "right_hand": Vector3(-13, 33, -39), "spine_2": Vector3(7, 0, 0), "spine_3": Vector3(6, 0, 0), "neck": Vector3(6, 0, 0), "head": Vector3(8, 0, 0)}],
				[3., {"right_arm": Vector3(-51, 13, -16), "right_elbow": Vector3(-16, 71, -27), "right_hand": Vector3(8, 13, -26), "spine_2": Vector3(7, 0, 0), "spine_3": Vector3(6, 0, 0), "neck": Vector3(6, 0, 0), "head": Vector3(8, 0, 0)}],
				[3.42, {"right_arm": Vector3(-58, 25, 0), "right_elbow": Vector3(-10, 82, -27), "right_hand": Vector3(20, 12, -23), "spine_2": Vector3(7, 0, 0), "spine_3": Vector3(6, 0, 0), "neck": Vector3(6, 0, 0), "head": Vector3(8, 0, 0)}],
				[4.4, {}],
			],
			# 류트를 안고 줄을 뜯는다. 되풀이해서 이어진다
			"strum": [
				[0.35, {"left_arm": Vector3(-18, 10, 14), "left_elbow": Vector3(-74, 30, 10), "left_hand": Vector3(-6, 0, 8), "right_arm": Vector3(-8, -10, -6), "right_elbow": Vector3(-70, -34, 4), "right_hand": Vector3(-8, 0, -12), "spine_3": Vector3(0, 3, 2), "neck": Vector3(6, 0, 3), "head": Vector3(6, 10, 0)}],
				[0.75, {"left_arm": Vector3(-18, 10, 14), "left_elbow": Vector3(-74, 30, 10), "left_hand": Vector3(-6, 0, 8), "right_arm": Vector3(-8, -10, -6), "right_elbow": Vector3(-70, -34, -6), "right_hand": Vector3(8, 0, -12), "spine_3": Vector3(0, 3, 2), "neck": Vector3(6, 0, 3), "head": Vector3(6, 10, 0)}],
				[1.15, {"left_arm": Vector3(-18, 10, 14), "left_elbow": Vector3(-74, 30, 10), "left_hand": Vector3(-6, 0, -4), "right_arm": Vector3(-8, -10, -6), "right_elbow": Vector3(-70, -34, 4), "right_hand": Vector3(-8, 0, -12), "spine_3": Vector3(0, -3, -2), "neck": Vector3(6, 0, -3), "head": Vector3(6, 10, 0)}],
				[1.55, {"left_arm": Vector3(-18, 10, 14), "left_elbow": Vector3(-74, 30, 10), "left_hand": Vector3(-6, 0, -4), "right_arm": Vector3(-8, -10, -6), "right_elbow": Vector3(-70, -34, -6), "right_hand": Vector3(8, 0, -12), "spine_3": Vector3(0, -3, -2), "neck": Vector3(6, 0, -3), "head": Vector3(6, 10, 0)}],
				[1.95, {"left_arm": Vector3(-18, 10, 14), "left_elbow": Vector3(-74, 30, 10), "left_hand": Vector3(-6, 0, 8), "right_arm": Vector3(-8, -10, -6), "right_elbow": Vector3(-70, -34, 4), "right_hand": Vector3(-8, 0, -12), "spine_3": Vector3(0, 3, 2), "neck": Vector3(6, 0, 3), "head": Vector3(6, 10, 0)}],
				[2.35, {"left_arm": Vector3(-18, 10, 14), "left_elbow": Vector3(-74, 30, 10), "left_hand": Vector3(-6, 0, 8), "right_arm": Vector3(-8, -10, -6), "right_elbow": Vector3(-70, -34, -6), "right_hand": Vector3(8, 0, -12), "spine_3": Vector3(0, 3, 2), "neck": Vector3(6, 0, 3), "head": Vector3(6, 10, 0)}],
				[2.75, {"left_arm": Vector3(-18, 10, 14), "left_elbow": Vector3(-74, 30, 10), "left_hand": Vector3(-6, 0, -4), "right_arm": Vector3(-8, -10, -6), "right_elbow": Vector3(-70, -34, 4), "right_hand": Vector3(-8, 0, -12), "spine_3": Vector3(0, -3, -2), "neck": Vector3(6, 0, -3), "head": Vector3(6, 10, 0)}],
				[3.15, {"left_arm": Vector3(-18, 10, 14), "left_elbow": Vector3(-74, 30, 10), "left_hand": Vector3(-6, 0, -4), "right_arm": Vector3(-8, -10, -6), "right_elbow": Vector3(-70, -34, -6), "right_hand": Vector3(8, 0, -12), "spine_3": Vector3(0, -3, -2), "neck": Vector3(6, 0, -3), "head": Vector3(6, 10, 0)}],
				[3.55, {"left_arm": Vector3(-18, 10, 14), "left_elbow": Vector3(-74, 30, 10), "left_hand": Vector3(-6, 0, 8), "right_arm": Vector3(-8, -10, -6), "right_elbow": Vector3(-70, -34, 4), "right_hand": Vector3(-8, 0, -12), "spine_3": Vector3(0, 3, 2), "neck": Vector3(6, 0, 3), "head": Vector3(6, 10, 0)}],
				[4.4, {}],
			],
			# 망치를 들어 앞에 있는 것을 세 번 내리친다
			"hammer": [
				[0.0, {}],
				[0.42, {"right_arm": Vector3(-34, -8, -6), "right_elbow": Vector3(-86, 6, 6), "right_hand": Vector3(-22, 0, 0), "spine_2": Vector3(0, -4, 0), "neck": Vector3(8, 0, 0), "head": Vector3(8, 0, 0)}],
				[0.6, {"right_arm": Vector3(-26, -10, -4), "right_elbow": Vector3(-34, 4, 2), "right_hand": Vector3(8, 0, 0), "spine_2": Vector3(6, 3, 0), "spine_3": Vector3(4, 2, 0), "neck": Vector3(8, 0, 0), "head": Vector3(10, 0, 0)}],
				[0.74, {"right_arm": Vector3(-26, -10, -4), "right_elbow": Vector3(-34, 4, 2), "right_hand": Vector3(8, 0, 0), "spine_2": Vector3(6, 3, 0), "spine_3": Vector3(4, 2, 0), "neck": Vector3(8, 0, 0), "head": Vector3(10, 0, 0)}],
				[1.22, {"right_arm": Vector3(-34, -8, -6), "right_elbow": Vector3(-86, 6, 6), "right_hand": Vector3(-22, 0, 0), "spine_2": Vector3(0, -4, 0), "neck": Vector3(8, 0, 0), "head": Vector3(8, 0, 0)}],
				[1.4, {"right_arm": Vector3(-26, -10, -4), "right_elbow": Vector3(-34, 4, 2), "right_hand": Vector3(8, 0, 0), "spine_2": Vector3(6, 3, 0), "spine_3": Vector3(4, 2, 0), "neck": Vector3(8, 0, 0), "head": Vector3(10, 0, 0)}],
				[1.54, {"right_arm": Vector3(-26, -10, -4), "right_elbow": Vector3(-34, 4, 2), "right_hand": Vector3(8, 0, 0), "spine_2": Vector3(6, 3, 0), "spine_3": Vector3(4, 2, 0), "neck": Vector3(8, 0, 0), "head": Vector3(10, 0, 0)}],
				[2.02, {"right_arm": Vector3(-34, -8, -6), "right_elbow": Vector3(-86, 6, 6), "right_hand": Vector3(-22, 0, 0), "spine_2": Vector3(0, -4, 0), "neck": Vector3(8, 0, 0), "head": Vector3(8, 0, 0)}],
				[2.2, {"right_arm": Vector3(-26, -10, -4), "right_elbow": Vector3(-34, 4, 2), "right_hand": Vector3(8, 0, 0), "spine_2": Vector3(6, 3, 0), "spine_3": Vector3(4, 2, 0), "neck": Vector3(8, 0, 0), "head": Vector3(10, 0, 0)}],
				[2.42, {"right_arm": Vector3(-26, -10, -4), "right_elbow": Vector3(-34, 4, 2), "right_hand": Vector3(8, 0, 0), "spine_2": Vector3(6, 3, 0), "spine_3": Vector3(4, 2, 0), "neck": Vector3(8, 0, 0), "head": Vector3(10, 0, 0)}],
				[3.4, {}],
			],
			# 두 손으로 괭이를 들어 흙을 찍고 당긴다
			"hoe": [
				[0.0, {}],
				[0.75, {"right_arm": Vector3(-46, -14, -6), "right_elbow": Vector3(-64, -10, 0), "right_hand": Vector3(-10, 0, 0), "left_arm": Vector3(-52, 16, 4), "left_elbow": Vector3(-50, 24, 0), "spine_2": Vector3(2, 0, 0), "neck": Vector3(8, 0, 0), "head": Vector3(8, 0, 0)}],
				[1.0, {"right_arm": Vector3(-30, -14, -4), "right_elbow": Vector3(-22, -8, 0), "right_hand": Vector3(12, 0, 0), "left_arm": Vector3(-44, 16, 4), "left_elbow": Vector3(-18, 24, 0), "spine_1": Vector3(8, 0, 0), "spine_2": Vector3(12, 0, 0), "spine_3": Vector3(8, 0, 0), "neck": Vector3(6, 0, 0), "head": Vector3(8, 0, 0)}],
				[1.5, {"right_arm": Vector3(-14, -14, -4), "right_elbow": Vector3(-40, -8, 0), "right_hand": Vector3(8, 0, 0), "left_arm": Vector3(-28, 16, 4), "left_elbow": Vector3(-38, 24, 0), "spine_1": Vector3(7, 0, 0), "spine_2": Vector3(10, 0, 0), "spine_3": Vector3(6, 0, 0), "neck": Vector3(6, 0, 0), "head": Vector3(8, 0, 0)}],
				[2.35, {"right_arm": Vector3(-46, -14, -6), "right_elbow": Vector3(-64, -10, 0), "right_hand": Vector3(-10, 0, 0), "left_arm": Vector3(-52, 16, 4), "left_elbow": Vector3(-50, 24, 0), "spine_2": Vector3(2, 0, 0), "neck": Vector3(8, 0, 0), "head": Vector3(8, 0, 0)}],
				[2.7, {"right_arm": Vector3(-30, -14, -4), "right_elbow": Vector3(-22, -8, 0), "right_hand": Vector3(12, 0, 0), "left_arm": Vector3(-44, 16, 4), "left_elbow": Vector3(-18, 24, 0), "spine_1": Vector3(8, 0, 0), "spine_2": Vector3(12, 0, 0), "spine_3": Vector3(8, 0, 0), "neck": Vector3(6, 0, 0), "head": Vector3(8, 0, 0)}],
				[3.2, {"right_arm": Vector3(-14, -14, -4), "right_elbow": Vector3(-40, -8, 0), "right_hand": Vector3(8, 0, 0), "left_arm": Vector3(-28, 16, 4), "left_elbow": Vector3(-38, 24, 0), "spine_1": Vector3(7, 0, 0), "spine_2": Vector3(10, 0, 0), "spine_3": Vector3(6, 0, 0), "neck": Vector3(6, 0, 0), "head": Vector3(8, 0, 0)}],
				[4.2, {}],
			],
			# 뻐근한 허리를 편다
			"loosen": [
				[0.0, {}],
				[1.0, {"spine_1": Vector3(-4, 0, 0), "spine_2": Vector3(-7, 0, 0), "spine_3": Vector3(-4, 0, 0), "neck": Vector3(-1, 0, 6), "left_shoulder": Vector3(0, 0, 3), "right_shoulder": Vector3(0, 0, -3)}],
				[2.0, {"spine_1": Vector3(-4, 0, 0), "spine_2": Vector3(-7, 0, 0), "spine_3": Vector3(-4, 0, 0), "neck": Vector3(-1, 0, -6)}],
				[3.2, {}],
			],
		},
	},
}


## 도구로 만든 주민은 서로 같은 몸짓을 나눠 쓴다. 눈높이와 발 너비는 만들 때 잰 값이다
static func of(who: String) -> Dictionary:
	if PEOPLE.has(who):
		return PEOPLE[who]
	var measure: Dictionary = load(Resident.FOLDER + "measure/" + who + ".json").data
	var lady: bool = Resident.spec(who).make.sex == "woman"
	return {
		face = Vector2(measure.face[0], measure.face[1]),
		eyes = Vector3(measure.eyes[0], measure.eyes[1], measure.eyes[2]),
		stance = measure.stance,
		basket = false,
		cloth = PEOPLE.neighbor.cloth if lady else [],
		rest = {"left_arm": Vector3(2, 0, 1), "right_arm": Vector3(2, 0, -1)},
		gestures = PEOPLE.innkeeper.gestures,
	}
