class_name FenFoes
extends WoodFoes
## 안개 갈대밭의 적들을 부르고 거둔다: 못 위의 큰잠자리, 밤의 도깨비불, 꺼지는 진흙밭의 진흙 사람, 머리 셋 달린 물뱀.
## 도깨비불은 밤에만 뜬다. 사람이 켠 등불의 둘레에는 나오지 않는다.

const BANDS_ := {
	"fly": {at = Vector2(-1755, 2945), again = 4, who = [["dragonfly", -1752.0, 2936.0, 13, 0.0], ["dragonfly", -1766.0, 2950.0, 14, 1.4], ["dragonfly", -1744.0, 2957.0, 14, 2.8], ["dragonfly", -1772.0, 2932.0, 15, 4.0]]},
	"fly2": {at = Vector2(-1548, 2040), again = 4, who = [["dragonfly", -1546.0, 2036.0, 13, 0.0], ["dragonfly", -1560.0, 2050.0, 14, 2.0], ["dragonfly", -1538.0, 2056.0, 15, 4.0]]},
	"wisp": {at = Vector2(-2165, 2760), again = 2, come = 95.0, who = [["wisp", -2150.0, 2738.0, 19, 0.0], ["wisp", -2188.0, 2766.0, 20, 2.0], ["wisp", -2140.0, 2790.0, 21, 4.0]]},
	"wisp2": {at = Vector2(-2420, 2880), again = 2, come = 95.0, who = [["wisp", -2405.0, 2862.0, 19, 1.0], ["wisp", -2440.0, 2890.0, 20, 3.0], ["wisp", -2412.0, 2908.0, 20, 5.0]]},
	"wisp3": {at = Vector2(-2010, 2420), again = 2, come = 95.0, who = [["wisp", -2000.0, 2402.0, 20, 1.0], ["wisp", -2030.0, 2432.0, 21, 3.0]]},
	"mud": {at = Vector2(-2590, 2720), again = 8, who = [["mudman", -2598.0, 2712.0, 28, 0.2], ["mudman", -2577.0, 2726.0, 29, 2.4], ["mudman", -2604.0, 2734.0, 29, 1.2], ["mudman", -2580.0, 2704.0, 30, -1.0]]},
	"crypt": {at = Vector2(-2637, 2950), again = 12, who = [["mudman", -2642.4, 2946.6, 28, 1.6], ["mudman", -2638.4, 2954.0, 29, 1.6], ["mudman", -2634.0, 2947.0, 30, 1.6], ["mudman", -2629.4, 2953.2, 30, 1.6], ["mudman", -2625.6, 2948.0, 32, 1.6]]},
	"snake": {at = Vector2(-2500, 3215), again = 25, come = 130.0, who = [["hydra", -2500.0, 3215.0, 46, 0.0], ["hydra", -2500.0, 3215.0, 46, 1.0], ["hydra", -2500.0, 3215.0, 46, 2.0]]},
}
const LIFE := {"dragonfly": 15.0, "wisp": 15.0, "mudman": 34.0, "hydra": 70.0}
const PARTS := {"dragonfly": ["res://beasts/models/fly.glb"], "wisp": ["res://fen/wisp.gdshader"], "mudman": ["res://people/models/mudman.glb", "res://war/models/held.glb", "res://alley/textures/mud.webp", "res://bakery/textures/sack.webp", "res://alley/textures/rock.webp"],
	"hydra": ["res://beasts/models/hydra_crest.glb", "res://beasts/models/hydra_hood.glb", "res://beasts/models/hydra_pale.glb"]}
const CALLS := {"fly": "날갯소리가 낮게 깔린다. 제 못에 들어온 것을 본 모양이다.", "fly2": "날갯소리가 낮게 깔린다. 제 못에 들어온 것을 본 모양이다.", "mud": "진흙밭이 부글거린다. 무언가 일어선다.", "crypt": "검은 물이 부푼다. 잠긴 이들이 아니라 진흙이 일어선다.", "wisp": "", "wisp2": "", "wisp3": ""}
## 도깨비불에 홀린 사람이 정신을 차리는 데
const ASTRAY := [Vector2(-2350, 2400), Vector2(-2470, 2640), Vector2(-2210, 2260), Vector2(-2030, 2790), Vector2(-2560, 2860), Vector2(-1905, 2420), Vector2(-2260, 2660), Vector2(-2440, 3060)]

static var fen: FenFoes


func _ready() -> void:
	fen = self
	name = "FenFoes"
	bands = BANDS_
	files = PARTS
	cries = CALLS
	lasting = ["wisp", "wisp2", "wisp3", "snake"]
	Memory.keep(self, "fen_foes")


func remember() -> Dictionary:
	return {killed = killed.duplicate()}


func _process(delta: float) -> void:
	var due := _wait - delta <= 0.0
	super(delta)
	if due and Day.night < 0.3:
		for band: String in bands:
			if band.begins_with("wisp") and _ahead.has(band) and all_of(band).is_empty():
				_put_away(band)


func _is_ripe(key: String) -> bool:
	if key.begins_with("crypt") and not FenCrypt.inside:
		return false
	return super(key) and (Day.night > 0.55 or not key.begins_with("wisp"))


func is_back(band: String) -> bool:
	return range(bands[band].who.size()).all(func(i: int) -> bool: return super._is_ripe("%s %d" % [band, i]))


func _make(key: String) -> WoodFoe:
	var band := key.get_slice(" ", 0)
	var i := int(key.get_slice(" ", 1))
	var who: Array = bands[band].who[i]
	var one: WoodFoe
	match who[0]:
		"dragonfly": one = Dragonfly.new()
		"wisp": one = Wisp.new()
		"mudman":
			one = MudMan.new()
			one.buried = band == "crypt"
		"hydra":
			one = HydraHead.new()
			one.which = i
	one.id = key
	one.lv = who[3]
	one.hp = LIFE[who[0]] * (1.0 + 0.05 * (who[3] - bands[band].who[0][3])) * (1.25 if band == "snake" and i == 1 else 1.0)
	one.home = Vector3(who[1], FenCrypt.AT.y, who[2]) if band == "crypt" else Wilds.on(who[1], who[2])
	one.way = who[4]
	one.den = self
	_out[key] = one
	(FenCrypt.here if band == "crypt" else self).add_child(one)
	return one


func stir(who: WoodFoe) -> void:
	if who is Wisp:
		if not _hot.has(who.id.get_slice(" ", 0)):
			Memory.risky = true
			_hot[who.id.get_slice(" ", 0)] = true
		who.rouse()
		for one: WoodFoe in band_of(who):
			if one != who and not one.is_hunting() and one.global_position.distance_to(who.global_position) < 26.0:
				one.rouse()
		return
	super(who)
	if who is Dragonfly:
		for one: WoodFoe in band_of(who):
			if one != who and not one.is_hunting() and one.global_position.distance_to(who.global_position) < 20.0:
				one.rouse()


func lost(who: WoodFoe) -> void:
	super(who)
	if who is Dragonfly and who.state == "dead" and band_of(who).size() == 1 and randf() < 0.6:       # 마지막 하나는 달아난다
		for one: WoodFoe in band_of(who):
			one.run_away()


## 늪에서 여기서 멀고 걸어 나올 만한 자리
func somewhere(from: Vector3) -> Vector3:
	var spots: Array = ASTRAY.filter(func(at: Vector2) -> bool: return at.distance_to(Vector2(from.x, from.z)) > 110.0)
	spots.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_to(Vector2(from.x, from.z)) < b.distance_to(Vector2(from.x, from.z)))
	var at: Vector2 = spots.slice(0, 3).pick_random()
	for i in 40:                      # 물이 얕은 데로
		var near := at + Vector2(sin(i * 2.4), cos(i * 2.4)) * i * 1.2
		if Wilds.water_at(Vector3(near.x, 0, near.y)) < Wilds.height(near.x, near.y) + 0.25:
			at = near
			break
	return Wilds.on(at.x, at.y) + Vector3(0, 0.3, 0)


## 머리 셋에게서 거둔 것
func take_heads() -> void:
	Gear.gain({"serpentscale": 5, "blue": 3}, "비늘과 독니를 천에 쌌다. 배 속에서는 삼킨 쇠붙이가 나왔다. ")
	Purse.gain(135)
