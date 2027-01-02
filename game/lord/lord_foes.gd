class_name LordFoes
extends WoodFoes
## 서쪽 영주의 땅의 적들을 부르고 거둔다: 밤의 호박밭의 허수아비, 들장미 골짜기의 돌닭, 돌 기사들의 뜰, 옛 성의 검은 기수.
## 허수아비는 밤에만 내려온다.

const BANDS_ := {
	"field": {at = Vector2(-2850, 775), again = 3, who = [["scarecrow", -2858.0, 766.0, 14, 0.4], ["scarecrow", -2838.0, 788.0, 14, 2.6], ["scarecrow", -2868.0, 786.0, 15, 1.2], ["scarecrow", -2829.0, 764.0, 15, -1.0], ["scarecrow", -2846.0, 797.0, 16, 3.0]]},
	"rose": {at = Vector2(-2815, -50), again = 8, who = [["cockatrice", -2806.0, -62.0, 23, 0.6], ["cockatrice", -2826.0, -66.0, 24, 2.4]]},
	"rose2": {at = Vector2(-2780, -95), again = 8, who = [["cockatrice", -2780.0, -95.0, 25, 0.0]]},
	"knights": {at = Vector2(-3745, 455), again = 9, who = [["stoneknight", -3748.8, 447.6, 31, 0.0], ["stoneknight", -3741.2, 462.4, 31, PI], ["stoneknight", -3756.2, 462.4, 32, PI], ["stoneknight", -3733.8, 447.6, 32, 0.0], ["stoneknight", -3748.8, 462.4, 33, PI]]},
	"rider": {at = BlackRider.CENTRE, again = 25, who = [["blackrider", -3886.0, 1420.0, 47, PI / 2]]},
}
const LIFE := {"scarecrow": 17.0, "cockatrice": 44.0, "stoneknight": 46.0, "blackrider": 225.0}
const CALLS := {"field": "장대에 매달린 것들의 눈에 불이 켜진다.", "rose": "목을 부풀린 소리가 난다. 눈을 마주치지 말자.", "rose2": "목을 부풀린 소리가 난다. 눈을 마주치지 말자.",
	"knights": "석상 하나의 눈에 푸른 불이 켜졌다.", "rider": "마당 끝에서 불타는 말이 고개를 든다."}

static var lord: LordFoes


static func _parts() -> Dictionary:
	var out := {"cockatrice": ["res://beasts/models/cockatrice.glb"]}
	for what: String in ["scarecrow", "stoneknight", "blackrider"]:
		out[what] = Array(HollowBody.needs_of(what))
	out.blackrider.append("res://lord/models/nightmare.glb")
	return out


func _ready() -> void:
	lord = self
	name = "LordFoes"
	bands = BANDS_
	files = _parts()
	cries = CALLS
	lasting = ["rider"]
	Memory.keep(self, "lord_foes")


func remember() -> Dictionary:
	return {killed = killed.duplicate()}


func _process(delta: float) -> void:
	var due := _wait - delta <= 0.0
	super(delta)
	if due and Day.night < 0.3 and _ahead.has("field") and not all_of("field").any(func(one: WoodFoe) -> bool: return one.is_hunting() or one.is_out() or one.state == "home"):
		_put_away("field")


func _is_ripe(key: String) -> bool:
	return super(key) and (Day.night > 0.5 or not key.begins_with("field"))


func is_back(band: String) -> bool:
	return range(bands[band].who.size()).all(func(i: int) -> bool: return super._is_ripe("%s %d" % [band, i]))


func _make(key: String) -> WoodFoe:
	var band := key.get_slice(" ", 0)
	var who: Array = bands[band].who[int(key.get_slice(" ", 1))]
	var one: WoodFoe
	match who[0]:
		"scarecrow": one = Scarecrow.new()
		"cockatrice": one = Cockatrice.new()
		"stoneknight": one = StoneKnight.new()
		"blackrider": one = BlackRider.new()
	one.id = key
	one.lv = who[3]
	one.hp = LIFE[who[0]] * (1.0 + 0.05 * (who[3] - bands[band].who[0][3]))
	one.home = Wilds.on(who[1], who[2])
	one.way = who[4]
	one.den = self
	_out[key] = one
	add_child(one)
	return one


func rider_fell() -> void:
	get_tree().create_timer(1.6).timeout.connect(func() -> void:
		Gear.gain({"blue": 4, "scrap": 6}, "갑옷 속은 비어 있었다. 재를 헤치니 달군 쇠가 남았다. ")
		Purse.gain(140))
