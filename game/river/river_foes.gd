class_name RiverFoes
extends WoodFoes
## 큰 강의 적들을 부르고 거둔다: 밤의 강가와 도시 밑의 물길에 물에 빠져 죽은 이들, 여울과 물굽이의 강악어, 바위 사이의 바위집게, 소용돌이 못의 큰 뱀.
## 물에 빠져 죽은 이들은 밤에만 나온다. 다만 도시 밑은 늘 어두워 낮에도 나온다.

const BANDS_ := {
	"croc": {at = Vector2(-1947, -880), again = 7, who = [["croc", -1965.8, -872.2, 21, 0.0], ["croc", -1925.0, -889.0, 22, 2.1]]},
	"croc2": {at = Vector2(-2140, 290), again = 7, who = [["croc", -2142.4, 292.9, 22, 0.0], ["croc", -2129.9, 285.5, 22, 2.1], ["croc", -2148.4, 291.2, 23, 4.2]]},
	"croc3": {at = Vector2(-2003, -1446), again = 7, who = [["croc", -2006.5, -1450.3, 23, 0.0], ["croc", -1996.4, -1456.5, 24, 2.1]]},
	"crab": {at = Vector2(-1792, -779), again = 9, who = [["crab", -1791.9, -779.1, 27, 0.0], ["crab", -1802.5, -798.3, 28, 2.1]]},
	"crab2": {at = Vector2(-1838, -560), again = 9, who = [["crab", -1838.1, -559.6, 28, 0.0]]},
	"crab3": {at = Vector2(-2193, 698), again = 9, who = [["crab", -2193.5, 707.6, 28, 0.0], ["crab", -2211.4, 692.0, 29, 2.1]]},
	"bank": {at = Vector2(-1920, 216), again = 4, who = [["drowned", -1920.0, 215.9, 14, 0.0], ["drowned", -1926.9, 218.9, 15, 2.1], ["drowned", -1911.1, 207.1, 15, 4.2], ["drowned", -1934.2, 222.4, 16, 0.3]]},
	"bank2": {at = Vector2(-1768, -650), again = 4, who = [["drowned", -1766.4, -641.0, 14, 0.0], ["drowned", -1768.3, -649.5, 14, 2.1], ["drowned", -1770.0, -655.6, 15, 4.2]]},
	"ship": {at = Vector2(-2226, 688), again = 5, who = [["drowned", -2225.2, 688.0, 16, 0.0], ["drowned", -2223.4, 694.0, 16, 2.1], ["drowned", -2228.9, 676.1, 17, 4.2], ["drowned", -2222.2, 700.4, 17, 0.3], ["drowned", -2231.4, 664.2, 18, 2.4]]},
	"cellar": {at = Vector2(-1545, -330), again = 8, who = [["drowned", -1549.0, -334.5, 16, 0.0], ["drowned", -1543.0, -325.0, 16, 2.1], ["drowned", -1540.5, -335.0, 17, 4.2], ["drowned", -1531.0, -322.5, 17, 0.3], ["drowned", -1529.5, -337.0, 18, 2.4]]},
	"serpent": {at = Vector2(-2440, 985), again = 25, come = 150.0, who = [["serpent", -2440.0, 985.0, 48, 0.0]]},
}
const LIFE := {"croc": 64.0, "crab": 78.0, "drowned": 19.0, "serpent": 205.0}
const PARTS := {"croc": ["res://beasts/models/croc.glb"], "crab": ["res://beasts/models/crab.glb", "res://alley/textures/rock.webp"], "drowned": ["res://people/models/drowned_man.glb", "res://people/models/drowned_hag.glb"], "serpent": ["res://beasts/models/serpent.glb"]}
const CALLS := {"croc": "물낯의 통나무가 눈을 떴다. 통나무가 아니다.", "croc2": "물낯의 통나무가 눈을 떴다. 통나무가 아니다.", "croc3": "물낯의 통나무가 눈을 떴다. 통나무가 아니다.",
	"bank": "물이 갈라지고 젖은 발소리가 올라온다. 하나가 아니다.", "bank2": "물이 갈라지고 젖은 발소리가 올라온다. 하나가 아니다.", "ship": "가라앉은 배에서 젖은 발소리가 올라온다.", "cellar": "물길의 어둠에서 손이 올라온다."}

static var river: RiverFoes

var heart_taken := false


func _ready() -> void:
	river = self
	name = "RiverFoes"
	bands = BANDS_
	files = PARTS
	cries = CALLS
	lasting = ["serpent"]
	Memory.keep(self, "river_foes")


func remember() -> Dictionary:
	return {killed = killed.duplicate(), heart = heart_taken}


func recall(kept: Dictionary) -> void:
	super(kept)
	heart_taken = kept.get("heart", false)


func _process(delta: float) -> void:
	var due := _wait - delta <= 0.0
	super(delta)
	if due and Day.night < 0.3:
		for band: String in bands:
			if _is_night_band(band) and _ahead.has(band) and not all_of(band).any(func(one: WoodFoe) -> bool: return one.is_hunting() or one.is_out()):
				_put_away(band)


func _is_night_band(band: String) -> bool:
	return band != "cellar" and bands[band].who[0][0] == "drowned"


func _is_ripe(key: String) -> bool:
	if RiverJobs.is_calm() and key.get_slice(" ", 0) == "bank":          # 등불을 띄운 밤
		return false
	return super(key) and (Day.night > 0.5 or not _is_night_band(key.get_slice(" ", 0)))


func is_back(band: String) -> bool:
	return range(bands[band].who.size()).all(func(i: int) -> bool: return super._is_ripe("%s %d" % [band, i]))


func _make(key: String) -> WoodFoe:
	var band := key.get_slice(" ", 0)
	var i := int(key.get_slice(" ", 1))
	var who: Array = bands[band].who[i]
	var one: WoodFoe
	match who[0]:
		"croc": one = RiverCroc.new()
		"crab": one = RockCrab.new()
		"drowned":
			one = Drowned.new()
			one.kind = "man" if i % 2 == 0 else "hag"
			one.dry = band == "cellar"
		"serpent": one = RiverSerpent.new()
	one.id = key
	one.lv = who[3]
	one.hp = LIFE[who[0]] * (1.0 + 0.05 * (who[3] - bands[band].who[0][3]))
	one.home = Wilds.on(who[1], who[2])
	one.way = who[4]
	one.den = self
	_out[key] = one
	add_child(one)
	return one


## 도시 밑의 물길에서 딛는 높이. 다른 데서는 아주 낮은 수를 준다
func floor_at(at: Vector3) -> float:
	var p := at - RiverLand.CISTERN
	if absf(p.x) > 25.0 or absf(p.z) > 15.0 or at.y > RiverLand.CISTERN.y + 5.0:
		return -1e6
	if p.x > 17.5 and absf(p.z) < 5.5:
		return RiverLand.CISTERN.y + 0.83
	if p.x < 19.0 and absf(p.z) < 1.5 or absf(p.x + 9.0) < 1.5 or absf(p.x - 9.0) < 1.5:
		return RiverLand.CISTERN.y + 0.48
	return RiverLand.CISTERN.y - 0.55


## 큰 뱀에게서 거둔 것
func take_heart() -> void:
	Gear.gain({"serpentscale": 6, "blue": 3}, "비늘은 방패만 하고, 배 속에서는 삼킨 닻이 나왔다. ")
	Purse.gain(130)
	heart_taken = true
	if Gear.owned.has("riverheart"):
		return
	var first: bool = Gear.worn.relic == ""
	Gear.owned["riverheart"] = {fine = 0, wear = 0.0}
	if first:
		Gear.worn.relic = "riverheart"
	Gear.changed.emit()
	get_tree().call_group("notice", "tell", "유물을 얻었다: %s. %s%s" % [Gear.KINDS.riverheart.name, Gear.KINDS.riverheart.boon, "" if first else " 가방의 장비 보기에서 바꿔 지닐 수 있다."])
	get_tree().call_group("notebook", "learn", "relic")
