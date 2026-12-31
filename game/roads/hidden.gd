class_name HiddenPlaces
extends Node3D
## 길가에 숨은 곳 열둘. 모형은 art/roads/places.py, 자리는 plan.json의 laid(hidden_*)에 있고 세우는 일은 WildPlaces가 한다.
## 처음 살펴보면 찾은 것으로 적고 작은 것을 준다. 몇 곳은 다시 찾아갈 까닭이 있다: 쉬기, 동전 던지기, 밤의 버섯 고리.

const PLACES := {
	"colossus": {name = "쓰러진 황제", at = Vector3(1.6, 0.7, 5.4), far = 3.4, verb = "받침돌의 글자 읽기", coins = 18, stuff = {"blue": 1},
		text = "이름이 있던 자리만 정으로 쪼아 냈다. 그 밑의 한 줄은 남았다. \"일곱 왕이 함께 세우다.\" 손바닥에는 사람들이 올려 둔 동전이 있다.", again = "돌의 눈이 하늘을 보고 있다. 비가 오면 우는 것처럼 보이겠다."},
	"starfall": {name = "별이 떨어진 자리", at = Vector3(0, 0.7, 0), far = 3.2, verb = "푸른 돌 떼어 내기", coins = 0, stuff = {"blue": 7},
		text = "쇠보다 무겁고 얼음보다 차다. 떼어 낸 조각 안에서 빛이 천천히 돈다. 카르둔의 대장장이들은 이런 것으로 첫 칼을 만들었다고 한다.", again = "큰 돌은 꿈쩍도 하지 않는다. 귀를 대면 아주 먼 데서 울리는 종소리가 난다."},
	"barrowsword": {name = "이름 없는 기사의 무덤", at = Vector3(0, 0.9, 0.4), far = 2.8, verb = "무덤 앞에 서기", coins = 0, stuff = {},
		text = "투구 안에 들꽃이 꽂혀 있다. 마른 지 얼마 되지 않았다. 누가 아직도 찾아온다.", again = "고개를 숙였다. 바람이 칼자루를 지나며 낮은 소리를 낸다."},
	"hollowlog": {name = "속이 빈 통나무", at = Vector3(-1.2, 0.5, 0.2), far = 2.8, verb = "안을 뒤져 보기", coins = 14, stuff = {"leather": 3, "charm": 1},
		text = "마른 풀이 사람 하나 누운 모양으로 눌려 있다. 보따리에는 가죽과 고블린의 목걸이. 여기 살던 것은 사람이었을까.", again = "나무 냄새와 마른 풀 냄새. 비가 와도 여기는 젖지 않는다."},
	"coldcamp": {name = "식은 모닥불", at = Vector3(0.2, 0.4, 0.2), far = 3.0, verb = "야영지 살펴보기", coins = 22, stuff = {"scrap": 3, "leather": 2}, arrows = 6,
		text = "재는 사흘쯤 되었다. 냄비에 죽이 그대로 있고 땅에는 화살이 셋. 다투던 사람들은 이쪽이 아니라 숲으로 달아났다.", again = "숲 쪽으로 난 발자국은 넷. 돌아온 발자국은 없다."},
	"wreck": {name = "뭍에 올라온 배", at = Vector3(-1.4, 0.6, 2.0), far = 3.0, verb = "배의 짐 뒤지기", coins = 26, stuff = {"scrap": 4, "leather": 2}, bag = {"trout": 1},
		text = "뱃전에 긁힌 자국이 넷, 나란히 났다. 손가락 사이가 한 뼘씩이다. 호수에 이런 손을 가진 것이 산다는 말은 듣지 못했다.", again = "부서진 자리로 물새가 드나든다. 둥지가 있는 모양이다."},
	"hermitage": {name = "은둔자의 바위", at = Vector3(1.35, 0.8, -1.0), far = 2.6, verb = "펼쳐진 책 읽기", coins = 0, stuff = {"blue": 2}, bag = {"root": 2, "thyme": 2},
		text = "\"나는 궁의 시종이었다. 그날 밤 찻잔을 나른 사람이 나다. 의원은 병이라고 적었다. 나는 병을 여러 번 보았다. 그것은 병이 아니었다.\"", again = "벽의 금은 예순까지 그어져 있다. 마지막 금은 끝까지 긋지 못했다."},
	"hunterstand": {name = "사냥꾼의 망대", at = Vector3(0.6, 4.5, -0.4), far = 2.4, verb = "화살통 챙기기", coins = 6, stuff = {"fang": 2}, arrows = 14,
		text = "통에 깃을 새로 단 화살이 들어 있다. 난간에 칼로 새긴 말. \"숨을 반만 내쉬고 쏠 것. 나머지 반은 네 것이 아니다.\"", again = "골짜기가 한눈에 보인다. 바람이 이쪽으로 불면 사슴은 모른다."},
	"fairyring": {name = "버섯 고리", at = Vector3(0, 0.6, 0), far = 2.8, verb = "가운데 돌에 앉기", coins = 0, stuff = {}, bag = {"flyagaric": 2, "chanterelle": 2},
		text = "고리 안에서는 새소리가 들리지 않는다. 일어서니 해가 조금 움직여 있다. 주머니에 버섯이 들어 있는데 딴 기억이 없다.", again = "앉자마자 졸음이 온다. 얼른 일어섰다."},
	"drywell": {name = "마른 우물", at = Vector3(0, 1.1, 0), far = 2.8, verb = "우물 들여다보기", coins = 0, stuff = {},
		text = "물은 없다. 한참 밑에서 푸른 점 몇 개가 떠다닌다. 동전을 하나 떨어뜨렸는데 바닥에 닿는 소리가 나지 않는다.", again = ""},
	"brokenwain": {name = "부서진 마차", at = Vector3(-0.6, 0.6, 1.9), far = 3.2, verb = "쏟아진 짐 살펴보기", coins = 24, stuff = {"scrap": 5, "leather": 3},
		text = "상자마다 뜯겨 있고 비단만 없다. 바퀴는 부러진 것이 아니라 쐐기를 뽑은 것이다. 밤사이 누가 기다리고 있었다.", again = "휘장에 벨마레 상인의 문장이 남아 있다. 말은 어디로 갔을까."},
	"greatribs": {name = "거대한 뼈", at = Vector3(8.6, 1.0, 1.4), far = 3.6, verb = "머리뼈 만져 보기", coins = 0, stuff = {"scale": 4, "fang": 3},
		text = "이빨 하나가 팔뚝만 하다. 갈비 안쪽에 부러진 창날이 박혀 있다. 이것은 늙어 죽은 것이 아니다. 누가 잡았다.", again = "갈비 사이로 바람이 지나가면 뼈가 노래한다. 광부들은 이 소리가 나면 일을 쉰다고 한다."},
}
const WISHES := ["동전이 푸른 점 사이로 가라앉았다. 아무 일도 없다. 아마도.", "우물 밑에서 누가 웃었다. 바람이겠지.", "동전이 떨어지는 소리 대신 발밑의 풀이 한꺼번에 누웠다.", "푸른 점들이 모여 잠깐 별자리 모양을 했다."]

static var here: HiddenPlaces

var found := {}                  ## 찾은 곳: 찾은 날
var _used := {}                  # 하루에 한 번 하는 일: 한 날


func _init() -> void:
	here = self
	name = "Hidden"


## 밤에 푸른빛이 새어 나오는 곳: [빛의 자리, 닿는 거리, 세기]
const GLOWS := {"starfall": [Vector3(0, 1.3, 0), 8.0, 2.4], "fairyring": [Vector3(0, 0.75, 0), 5.2, 1.5], "drywell": [Vector3(0, 0.75, 0), 3.2, 1.6]}

var _glows: Array = []


## 밤이 깊을수록 밝고, 숨 쉬듯 느리게 일렁인다
func _process(_delta: float) -> void:
	var dark := smoothstep(0.35, 0.8, Day.night)
	for one: Array in _glows:
		one[0].visible = dark > 0.01
		one[0].light_energy = one[1] * dark * (0.86 + 0.14 * sin(Time.get_ticks_msec() * 0.0011 + one[2]))


func _light_up() -> void:
	for key: String in GLOWS:
		var light := OmniLight3D.new()
		light.light_color = Color(0.36, 0.74, 1.0)
		light.omni_range = GLOWS[key][1]
		light.omni_attenuation = 1.2
		light.distance_fade_enabled = true
		light.distance_fade_begin = 60.0
		light.distance_fade_length = 20.0
		add_child(light)
		light.global_position = place(key) * GLOWS[key][0]
		_glows.append([light, GLOWS[key][2], _glows.size() * 2.1])


func _ready() -> void:
	Memory.keep(self, "hidden")
	_light_up()
	for key: String in PLACES:
		var one: Dictionary = PLACES[key]
		_spot(key, one.at, one.far, func() -> String: return one.verb if not found.has(key) else "살펴보기" if one.again and not (key == "barrowsword" and _can(key)) else "", _look.bind(key))
	_spot("hollowlog", Vector3(1.1, 0.5, 0.2), 2.6, func() -> String: return "통나무 속에서 쉬기" if _can("hollowlog") else "", _rest)
	_spot("barrowsword", Vector3(0.4, 0.5, 0.4), 2.4, func() -> String: return "들꽃 한 줌 놓기" if found.has("barrowsword") and _can("barrowsword") else "", _honour)
	_spot("drywell", Vector3(0, 1.1, 0), 2.8, func() -> String: return "동전 던지기" if found.has("drywell") else "", _wish)
	_spot("fairyring", Vector3(0, 0.3, 0.8), 2.6, func() -> String: return "빛나는 고리 안에 서기" if Day.night > 0.5 and _can("fairyring") else "", _ring)
	_spot("hunterstand", Vector3(0, 1.2, 2.1), 2.4, func() -> String: return "사다리 오르기", _climb.bind(true))
	_spot("hunterstand", Vector3(0, 4.5, 1.05), 1.9, func() -> String: return "내려가기", _climb.bind(false))


func remember() -> Dictionary:
	return {found = found.duplicate(), used = _used.duplicate()}


func recall(kept: Dictionary) -> void:
	found = {}
	for key: String in kept.get("found", {}):
		if PLACES.has(key):
			found[key] = int(kept.found[key])
	_used = {}
	for key: String in kept.get("used", {}):
		_used[key] = int(kept.used[key])


static func place(key: String) -> Transform3D:
	var one: Array = WildPlaces.LAID["hidden_" + key][1][0]
	return Transform3D(Basis(Vector3.UP, one[2]), Wilds.on(one[1].x, one[1].y))


## 그 자리에서 가까운, 이미 찾은 곳의 이름
static func name_at(at: Vector3) -> String:
	if here != null:
		for key: String in here.found:
			if place(key).origin.distance_squared_to(at) < 15.0 * 15.0:
				return PLACES[key].name
	return ""


func promises() -> Array:
	if found.is_empty() or found.size() >= PLACES.size():
		return []
	return [{key = "hidden", title = "숨은 곳 찾기", from = "길 위에서", text = "큰길을 벗어나면 아무도 말해 주지 않은 곳이 있다. 지금까지 %d곳을 찾았다. 모두 %d곳이다." % [found.size(), PLACES.size()], goal = "", ready = false}]


func _player() -> Node3D:
	return get_tree().get_first_node_in_group("player")


func _tell(words: String) -> void:
	get_tree().call_group("notice", "tell", words)


func _can(key: String) -> bool:
	return int(_used.get(key, -1)) != Day.count


func _spot(key: String, at: Vector3, far: float, words: Callable, act: Callable) -> void:
	var spot := Spot.new(place(key) * at, far, func() -> String:
		var player := _player()
		return "" if player == null or Village.locking or player.riding.is_on() or get_tree().get_nodes_in_group("beasts").any(func(beast: Node) -> bool: return beast.is_hunting()) else words.call())
	spot.used.connect(act)
	add_child(spot)


func _look(key: String) -> void:
	var one: Dictionary = PLACES[key]
	if found.has(key):
		_tell(one.again)
		return
	found[key] = Day.count
	Input.vibrate_handheld(40)
	_tell("숨은 곳을 찾았다: %s (%d/%d)" % [one.name, found.size(), PLACES.size()])
	_tell(one.text)
	if one.coins > 0:
		Purse.gain(one.coins)
	Gear.gain(one.stuff)
	for item: String in one.get("bag", {}):
		Bag.put(item, one.bag[item])
	if one.has("arrows"):
		Gear.add_arrows(one.arrows)
	if found.size() >= PLACES.size():
		Deeds.add("hidden_all")
		_tell("길가에 숨은 곳을 모두 찾았다. 이 땅에서 이만큼 걸은 사람은 많지 않다.")


func _rest() -> void:
	_used.hollowlog = Day.count
	Village.black_out("마른 풀 위에 누웠다. 나무 속에서 누가 갉는 소리가 났다. 그 소리를 세다가 잠이 들었다.", func() -> void:
		Day.pass_time(60.0)
		_player().wounds.health = minf(_player().wounds.health + 0.45, 1.0))


func _honour() -> void:
	_used.barrowsword = Day.count
	_player().wounds.health = minf(_player().wounds.health + 0.25, 1.0)
	_tell("투구 안에 꽃을 꽂아 두었다. 돌아서는데 등 뒤에서 쇠가 한 번, 조용히 울렸다.")


func _wish() -> void:
	if not Purse.pay(1):
		_tell("던질 동전이 없다.")
		return
	_tell(WISHES.pick_random())
	if _can("drywell") and randf() < 0.3:
		_used.drywell = Day.count
		Gear.gain({"blue": 1}, "우물에서 튀어 오른 ")


func _ring() -> void:
	_used.fairyring = Day.count
	Village.black_out("버섯의 푸른 빛이 발목까지 차올랐다. 누가 손을 잡고 한 바퀴를 돌았다. 두 바퀴째는 기억나지 않는다.", func() -> void:
		Day.pass_time(100.0)
		_player().wounds.health = 1.0)


func _climb(up: bool) -> void:
	var at := place("hunterstand")
	var player := _player()
	var health: float = player.wounds.health
	player.release(at * (Vector3(0, 3.42, 0.35) if up else Vector3(0, 0.3, 3.1)), at * (Vector3(0, 4.4, -8) if up else Vector3(0, 1.5, 12)))
	player.wounds.health = health
