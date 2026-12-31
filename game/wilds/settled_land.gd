class_name SettledLand
extends Node3D
## 넓은 땅에 사람이 사는 티를 내는 것들: 이름 없는 일꾼과 손님, 밀밭 마을의 깃발과 공작의 병사, 허수아비의 이름표.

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
	add_child(EnvoyLand.new())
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
