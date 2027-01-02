class_name SettledLand
extends Node3D
## 넓은 땅에 사람이 사는 티를 내는 것들: 이름 없는 일꾼과 손님, 밀밭 마을의 깃발과 공작의 병사, 허수아비의 이름표.

const GREEN := Color(0.020, 0.066, 0.036)      ## 서쪽 영주의 병사가 입는 빛깔
const REAPER := Color(0.30, 0.26, 0.19)
## 이름 없는 사람: [모형, 자리]
const FOLK := [
	["city12", {when = ["morning", "day"], at = [854.9, -310.9], look = [856.6, -309.7], chat = true, dye = Color(0.13, 0.15, 0.10)}],
	["city16", {when = ["morning", "day"], at = [856.6, -309.7], look = [854.9, -310.9], chat = true, dye = Color(0.21, 0.10, 0.06)}],
	["city14", {when = ["morning", "day", "dusk"], at = [890.6, -326.2], look = [893, -328], do = ["loosen", "nod", "explain"], dye = Color(0.17, 0.14, 0.09)}],
	["city13", {when = ["day", "dusk"], at = [833.0, -276.2], look = [838, -272], do = ["loosen", "nod"], dye = Color(0.12, 0.09, 0.06)}],
	["city17", {when = ["morning", "day"], at = [930.5, -293.0], look = [936, -291], do = ["loosen", "nod"], dye = REAPER, only = "summer"}],
	["city22", {when = ["day", "dusk"], at = [874.0, -262.5], look = [875.6, -263.8], chat = true, dye = Color(0.09, 0.11, 0.15)}],
	["city15", {when = ["day", "dusk"], at = [875.6, -263.8], look = [874.0, -262.5], chat = true, dye = Color(0.16, 0.13, 0.08)}],
	["city23", {inn = true, when = ["dusk", "nightfall", "night"], at = [2.75, 2.62], look = [2.75, 1.5], seat = [2.75, 2.33], sit = 0.435, table = 0.755, dye = Color(0.11, 0.13, 0.09)}],
	["city13", {inn = true, when = ["day", "dusk", "nightfall", "night"], at = [1.70, 0.48], look = [1.70, 1.6], seat = [1.70, 0.77], sit = 0.435, table = 0.755, dye = Color(0.16, 0.08, 0.05)}],
	["city22", {inn = true, when = ["dusk", "nightfall", "night"], at = [-3.3, 7.05], look = [-3.3, 6.0], seat = [-3.3, 6.83], sit = 0.435, table = 0.755, dye = Color(0.13, 0.12, 0.14)}],
	# 호숫가 마을
	["city14", {when = ["morning", "day"], at = [813.4, 633.6], look = [815.4, 632.0], do = ["loosen", "nod"], dye = Color(0.10, 0.13, 0.14)}],
	["city22", {when = ["morning", "day", "dusk"], at = [787.8, 651.4], look = [789.3, 650.2], chat = true, dye = Color(0.15, 0.11, 0.07)}],
	["city16", {when = ["morning", "day", "dusk"], at = [789.3, 650.2], look = [787.8, 651.4], chat = true, dye = Color(0.08, 0.10, 0.13)}],
	["city13", {when = ["dawn", "morning", "day"], at = [805.2, 657.6], look = [808, 662], do = ["loosen", "nod"], dye = Color(0.13, 0.12, 0.10)}],
	["city15", {when = ["day", "dusk"], at = [780.4, 620.4], look = [779, 622], do = ["loosen", "nod"], dye = Color(0.17, 0.12, 0.08)}],
	["city12", {when = ["day", "dusk"], at = [792.2, 636.2], look = [794, 634], do = ["nod"], dye = Color(0.11, 0.11, 0.12)}],
	["city23", {room = "lakehall", when = ["dusk", "nightfall", "night"], at = [2.25, 0.42], look = [2.55, 1.5], seat = [2.25, 0.74], sit = 0.435, table = 0.755, dye = Color(0.09, 0.12, 0.13)}],
	["city14", {room = "lakehall", when = ["day", "dusk", "nightfall", "night"], at = [-1.1, 4.62], look = [-1.1, 6.0], seat = [-1.1, 4.95], sit = 0.435, table = 0.755, dye = Color(0.14, 0.10, 0.06)}],
	# 포도 언덕 마을
	["city17", {when = ["morning", "day"], at = [1521.6, 713.2], look = [1523.2, 712.2], chat = true, dye = Color(0.19, 0.06, 0.07)}],
	["city13", {when = ["morning", "day"], at = [1523.2, 712.2], look = [1521.6, 713.2], chat = true, dye = Color(0.15, 0.13, 0.08)}],
	["city14", {when = ["morning", "day", "dusk"], at = [1497.2, 714.0], look = [1494, 716], do = ["loosen", "nod"], dye = Color(0.13, 0.10, 0.06)}],
	["city22", {when = ["day", "dusk"], at = [1525.6, 701.8], look = [1524, 703], do = ["nod", "loosen"], dye = Color(0.17, 0.08, 0.10)}],
	["city15", {when = ["day", "dusk"], at = [1539.0, 712.0], look = [1541, 714], do = ["loosen", "explain"], dye = Color(0.12, 0.13, 0.09)}],
	["city16", {room = "cellar", when = ["dusk", "nightfall", "night"], at = [1.12, 10.1], look = [0, 10.1], seat = [0.80, 10.1], sit = 0.44, table = 0.76, dye = Color(0.13, 0.11, 0.14)}],
	# 물레방앗간과 숯 굽는 집
	["city14", {when = ["morning", "day"], at = [1001.8, 905.8], look = [1003, 908], do = ["loosen", "nod"], dye = Color(0.20, 0.18, 0.14)}],
	["city13", {when = ["morning", "day", "dusk"], at = [560.4, 798.6], look = [563, 795], do = ["loosen", "nod"], dye = Color(0.05, 0.045, 0.04)}],
	# 광산 마을
	["city14", {when = ["morning", "day"], at = [466.4, -1166.8], look = [467.2, -1170.0], do = ["loosen", "nod"], dye = Color(0.09, 0.08, 0.07)}],
	["city22", {when = ["morning", "day", "dusk"], at = [476.4, -1175.2], look = [473.8, -1178.4], do = ["loosen", "nod"], dye = Color(0.12, 0.09, 0.06)}],
	["city13", {when = ["day", "dusk"], at = [472.2, -1141.8], look = [473.8, -1142.8], chat = true, dye = Color(0.10, 0.10, 0.11)}],
	["city16", {when = ["day", "dusk"], at = [473.8, -1142.8], look = [472.2, -1141.8], chat = true, dye = Color(0.17, 0.09, 0.06)}],
	["city12", {when = ["morning", "day", "dusk"], at = [499.6, -1168.0], look = [501, -1165], do = ["loosen", "nod"], dye = Color(0.10, 0.12, 0.09)}],
	["city15", {when = ["day", "dusk"], at = [462.0, -1121.5], look = [465, -1119], do = ["nod", "explain"], dye = Color(0.15, 0.12, 0.08)}],
	["city14", {room = "minehall", when = ["day", "dusk", "nightfall", "night"], at = [1.7, 0.35], look = [1.7, 2], seat = [1.7, 1.22], sit = 0.44, table = 0.76, dye = Color(0.10, 0.09, 0.08)}],
	["city22", {room = "minehall", when = ["dusk", "nightfall", "night"], at = [3.2, 3.62], look = [3.2, 2], seat = [3.2, 2.78], sit = 0.44, table = 0.76, dye = Color(0.12, 0.10, 0.09)}],
	["city13", {room = "minehall", when = ["dusk", "nightfall", "night"], at = [-3.2, 8.0], look = [-3.2, 6.5], seat = [-3.2, 8.13], sit = 0.44, table = 0.76, dye = Color(0.13, 0.09, 0.06)}],
	# 구름 목장
	["city17", {when = ["morning", "day", "dusk"], at = [1634.6, -1168.8], look = [1636.2, -1169.6], chat = true, dye = Color(0.10, 0.12, 0.16)}],
	["city22", {when = ["morning", "day", "dusk"], at = [1636.2, -1169.6], look = [1634.6, -1168.8], chat = true, dye = Color(0.16, 0.12, 0.07)}],
	["city14", {when = ["morning", "day"], at = [1683.5, -1149.5], look = [1687, -1152], do = ["loosen", "nod"], dye = Color(0.15, 0.13, 0.09)}],
	["city15", {when = ["day", "dusk"], at = [1655.4, -1110.0], look = [1652, -1112], do = ["loosen", "nod"], dye = Color(0.18, 0.08, 0.07)}],
	["city13", {when = ["day", "dusk"], at = [1660.5, -1175.5], look = [1664, -1178], do = ["nod", "loosen"], dye = Color(0.09, 0.12, 0.10)}],
	# 바람 언덕: 양털 마을, 온천, 연 날리는 언덕, 여름 목장
	["city12", {when = ["morning", "day", "dusk"], at = [-487.0, 2609.6], look = [-484.6, 2606.4], do = ["loosen", "nod"], dye = Color(0.20, 0.07, 0.06)}],
	["city22", {when = ["morning", "day"], at = [-480.6, 2625.6], look = [-478, 2622], do = ["loosen", "wipe"], dye = Color(0.08, 0.11, 0.17)}],
	["city14", {when = ["morning", "day", "dusk"], at = [-548.6, 2642.4], look = [-549.8, 2643.6], chat = true, dye = Color(0.17, 0.12, 0.05)}],
	["city15", {when = ["morning", "day", "dusk"], at = [-549.8, 2643.6], look = [-548.6, 2642.4], chat = true, dye = Color(0.09, 0.12, 0.08)}],
	["city13", {when = ["day", "dusk"], at = [-536.0, 2608.4], look = [-533, 2612], do = ["nod"], dye = Color(0.13, 0.10, 0.08)}],
	["city16", {when = ["dusk", "nightfall"], at = [-512.0, 2626.0], look = [-500, 2622], do = ["nod", "loosen"], dye = Color(0.16, 0.06, 0.10)}],
	["city17", {when = ["day", "dusk"], at = [-298.0, 2979.0], look = [-304, 2970], do = ["nod", "loosen"], dye = Color(0.09, 0.10, 0.16)}],
	["city22", {when = ["morning", "day"], at = [-1327.6, 2544.4], look = [-1326, 2540], do = ["loosen", "wipe"], dye = Color(0.15, 0.12, 0.08)}],
	# 큰 강: 물 위의 시장, 뗏목꾼의 나루, 등불 띄우는 강가, 노란 꽃밭, 물레방아
	["city12", {when = ["morning", "day", "dusk"], at = [-1693.8, -99.4], look = [-1692.4, -98.4], y = -2.56, chat = true, dye = Color(0.17, 0.08, 0.05)}],
	["city22", {when = ["morning", "day", "dusk"], at = [-1692.4, -98.4], look = [-1693.8, -99.4], y = -2.56, chat = true, dye = Color(0.08, 0.11, 0.14)}],
	["city15", {when = ["morning", "day", "dusk", "nightfall"], at = [-1680.2, -105.8], look = [-1678, -108], y = -2.56, do = ["nod", "explain"], dye = Color(0.15, 0.13, 0.05)}],
	["city14", {when = ["day", "dusk"], at = [-1664.2, -110.0], look = [-1672, -107], y = -2.56, do = ["loosen", "nod"], dye = Color(0.09, 0.10, 0.08)}],
	["city13", {when = ["morning", "day"], at = [-1752.6, -690.6], look = [-1754.0, -689.6], chat = true, dye = Color(0.13, 0.09, 0.05)}],
	["city22", {when = ["morning", "day"], at = [-1754.0, -689.6], look = [-1752.6, -690.6], chat = true, dye = Color(0.07, 0.10, 0.13)}],
	["city14", {when = ["day", "dusk"], at = [-1728.4, -680.6], look = [-1726, -677], do = ["wipe", "loosen"], dye = Color(0.14, 0.11, 0.07)}],
	["city16", {when = ["dusk", "nightfall", "night"], at = [-1883.0, 200.6], look = [-1896, 196], do = ["nod"], dye = Color(0.06, 0.06, 0.08)}],
	["city23", {when = ["dusk", "nightfall"], at = [-1881.6, 206.4], look = [-1896, 202], do = ["nod"], dye = Color(0.10, 0.08, 0.07)}],
	["city12", {when = ["nightfall", "night"], at = [-1880.2, 180.4], look = [-1894, 178], do = ["nod"], dye = Color(0.09, 0.05, 0.05)}],
	["city17", {when = ["morning", "day"], at = [-2287.6, -147.0], look = [-2284, -150], do = ["loosen", "wipe"], dye = Color(0.16, 0.14, 0.08)}],
	["city13", {when = ["morning", "day"], at = [-1398.0, -326.0], look = [-1404, -331], do = ["loosen", "wipe"], dye = Color(0.20, 0.18, 0.15)}],
	# 높은가지 마을(나무 위)과 벌목장
	["city12", {when = ["morning", "day", "dusk"], at = [-458.6, 1049.8], look = [-459.6, 1051.2], y = 40.0, chat = true, dye = Color(0.07, 0.1, 0.06)}],
	["city15", {when = ["morning", "day", "dusk"], at = [-459.6, 1051.2], look = [-458.6, 1049.8], y = 40.0, chat = true, dye = Color(0.15, 0.11, 0.06)}],
	["city14", {when = ["morning", "day"], at = [-494.6, 1023.4], look = [-497, 1020], y = 40.0, do = ["loosen", "nod"], dye = Color(0.1, 0.12, 0.07)}],
	["city22", {when = ["day", "dusk"], at = [-426.4, 1034.4], look = [-423, 1031], y = 39.4, do = ["loosen", "nod"], dye = Color(0.13, 0.09, 0.06)}],
	["city13", {when = ["dusk", "nightfall"], at = [-455.4, 1054.0], look = [-453, 1060], y = 40.0, do = ["nod"], dye = Color(0.09, 0.08, 0.05)}],
	["city14", {when = ["morning", "day"], at = [-67.6, 464.6], look = [-66, 462], do = ["loosen", "nod"], dye = Color(0.14, 0.06, 0.045)}],
	["city16", {when = ["morning", "day"], at = [-52.6, 470.4], look = [-50, 474], do = ["loosen", "nod"], dye = Color(0.1, 0.09, 0.07)}],
	["city22", {when = ["morning", "day", "dusk"], at = [-75.0, 484.2], look = [-76.4, 483.2], chat = true, dye = Color(0.16, 0.11, 0.05)}],
	["city13", {when = ["morning", "day", "dusk"], at = [-76.4, 483.2], look = [-75.0, 484.2], chat = true, dye = Color(0.07, 0.08, 0.1)}],
	["city17", {when = ["day", "dusk"], at = [-96.0, 464.4], look = [-98, 461], do = ["loosen", "nod"], dye = Color(0.13, 0.1, 0.06)}],
	# 서쪽 영주의 땅: 시합장의 구경꾼, 성 아래 마을, 성의 안뜰
	["city12", {when = ["morning", "day", "dusk"], at = [-3077.2, 889.9], look = [-3077.2, 894.1], y = 3.08, seat = [-3077.2, 890.15], sit = 0.455, dye = Color(0.16, 0.05, 0.05)}],
	["city22", {when = ["morning", "day", "dusk"], at = [-3075.9, 889.9], look = [-3075.9, 894.1], y = 3.08, seat = [-3075.9, 890.15], sit = 0.455, dye = Color(0.06, 0.09, 0.15)}],
	["city14", {when = ["morning", "day", "dusk"], at = [-3064.8, 889.9], look = [-3064.8, 894.1], y = 3.08, seat = [-3064.8, 890.15], sit = 0.455, dye = Color(0.14, 0.11, 0.05)}],
	["city16", {when = ["morning", "day", "dusk"], at = [-3063.4, 888.5], look = [-3063.4, 892.8], y = 3.70, seat = [-3063.4, 888.80], sit = 0.455, dye = Color(0.20, 0.12, 0.04)}],
	["city13", {when = ["morning", "day", "dusk"], at = [-3074.6, 888.5], look = [-3074.6, 892.8], y = 3.70, seat = [-3074.6, 888.80], sit = 0.455, dye = Color(0.07, 0.11, 0.06)}],
	["city15", {when = ["morning", "day", "dusk"], at = [-3072.6, 919.0], look = [-3071.0, 918.4], chat = true, dye = Color(0.17, 0.12, 0.05)}],
	["city17", {when = ["morning", "day", "dusk"], at = [-3071.0, 918.4], look = [-3072.6, 919.0], chat = true, dye = Color(0.10, 0.06, 0.11)}],
	["city23", {when = ["morning", "day", "dusk"], at = [-3055.0, 918.6], look = [-3056.0, 912.0], do = ["laugh", "nod", "loosen"], dye = Color(0.08, 0.10, 0.13)}],
	["city12", {when = ["morning", "day", "dusk"], at = [-3258.6, 684.2], look = [-3257.2, 685.2], chat = true, dye = Color(0.12, 0.13, 0.07)}],
	["city16", {when = ["morning", "day", "dusk"], at = [-3257.2, 685.2], look = [-3258.6, 684.2], chat = true, dye = Color(0.17, 0.07, 0.07)}],
	["city14", {when = ["morning", "day", "dusk"], at = [-3270.0, 695.0], look = [-3270.0, 698.0], do = ["explain", "nod", "loosen"], dye = Color(0.11, 0.09, 0.06)}],
	["city22", {when = ["morning", "day"], at = [-3252.6, 692.4], look = [-3254.0, 695.0], do = ["loosen", "nod"], dye = Color(0.06, 0.10, 0.13)}],
	["city13", {when = ["dusk", "nightfall"], at = [-3263.4, 681.6], look = [-3260.0, 680.0], do = ["nod"], dye = Color(0.15, 0.12, 0.07)}],
	["city15", {when = ["morning", "day"], at = [-3434.0, 770.4], look = [-3430.0, 772.0], do = ["wipe", "loosen"], dye = Color(0.13, 0.10, 0.06)}],
	["city17", {when = ["morning", "day"], at = [-3418.0, 733.2], look = [-3416.0, 731.0], do = ["loosen", "nod"], dye = Color(0.12, 0.06, 0.05)}],
	["city13", {when = ["morning", "day"], at = [-2858.4, 738.6], look = [-2861.0, 741.0], do = ["loosen", "nod"], dye = Color(0.16, 0.10, 0.04)}],
	["city22", {when = ["morning", "day", "dusk"], at = [-3367.6, 52.6], look = [-3367.0, 55.0], do = ["loosen", "nod"], dye = Color(0.09, 0.10, 0.05)}],
]
## 깃발을 거는 자리: [막대의 가운데(땅에서 잰 높이), 보는 쪽]
const CLOTHS := [[Vector3(872.4, 4.4, -309.4), 0.0], [Vector3(885.6, 4.1, -311.8), -0.18]]
const POSTS := [["city25", Vector2(796, -304), Vector2(770, -302)], ["city27", Vector2(797, -296), Vector2(770, -298)]]      ## 공작의 병사가 서는 마을 어귀

var _cloths: Array[Node3D] = []
var _side := ""


func _ready() -> void:
	for one: Array in FOLK:
		add_child(WildFolk.new(one[0], one[1]))
	for name: String in Settlers.SCARES:
		var at: Vector2 = Settlers.SCARES[name]
		var spot := Spot.new(Wilds.on(at.x, at.y, 1.3), 2.8, func() -> String: return "허수아비 살펴보기")
		spot.used.connect(Settlers.look_at_scare.bind(name))
		add_child(spot)
	for side: float in [-1.0, 1.0]:      # 영주의 성문을 지키는 둘
		var guard := Sentry.new("city25" if side < 0.0 else "city27", Wilds.on(-3386.6, 744.0 + side * 2.7), Wilds.on(-3370.0, 744.0 + side * 3.5))
		guard.coat = GREEN
		add_child(guard)
	add_child(EnvoyLand.new())
	add_child(NorthLand.new())
	Settlers.changed.connect(_dress)
	_dress()


## 밀의 주인이 정해지면 마을의 모습이 달라진다
func _dress() -> void:
	var side := Settlers.flag()
	if side == _side:
		return
	_side = side
	for one in _cloths:
		one.queue_free()
	_cloths.clear()
	if side == "":
		return
	for one: Array in CLOTHS:
		var cloth := Banners.hang(side, 0.95, 2.6)
		add_child(cloth)
		cloth.position = Wilds.on(one[0].x, one[0].z, one[0].y)
		cloth.rotation.y = one[1]
		_cloths.append(cloth)
	if side == "red":
		for one: Array in POSTS:
			var guard := Sentry.new(one[0], Wilds.on(one[1].x, one[1].y), Wilds.on(one[2].x, one[2].y))
			add_child(guard)
			_cloths.append(guard)
