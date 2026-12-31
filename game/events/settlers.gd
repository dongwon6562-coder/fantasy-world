extends Node
## 넓은 땅에 사는 사람들의 일. 작은 갈림길 "밀 백 자루", 과수원 되찾기, 문지기의 편지, 허수아비의 이름을 기억한다.
## 밀 백 자루: 촌장 아델하이트가 공작에게 몰래 밀을 넘기기로 했다. 알아채고 말하면 달라지고, 모른 척하면 수레가 떠난다.

signal changed

const WAIT := 5                  ## 촌장의 말을 들은 뒤 수레가 올 때까지의 날수
const QUIET := 14                ## 마을에 처음 온 뒤 이만큼 모른 척하면 수레가 저절로 떠난다
const ENDS := {"duke": "밀은 밤에 공작의 창고로 갔다", "king": "밀은 어린 왕의 이름으로 봉해 두었다", "village": "밀은 마을에 남았고, 촌장이 바뀌었다"}
const REWARD := 40               ## 왕이 보낸 사례
const SCARES := {"한스 아저씨": Vector2(792, -120), "외다리 왕": Vector2(905, -190), "졸린 군터": Vector2(985, -330), "콩 도둑": Vector2(940, 20), "바람 부인": Vector2(1010, -170), "아무개": Vector2(720, 60)}
const SCARE_WORDS := {"한스 아저씨": "모자에 새 둥지가 있다. 품에서 새끼가 운다.", "외다리 왕": "지푸라기 왕관을 썼다. 한쪽 다리로도 꼿꼿하다.", "졸린 군터": "고개가 늘 왼쪽으로 기울어 있다.", "콩 도둑": "주머니에 콩이 가득하다. 누가 넣었는지는 뻔하다.", "바람 부인": "치마가 바람에 부푼다. 멀리서 보면 정말 춤추는 것 같다.", "아무개": "아직 이름을 못 정했다고 한다."}

var came := -1                   ## 밀밭 마을에 처음 온 날
var clues := []                  ## 알아챈 것: sacks 모자란 자루, night 밤의 수레
var stage := ""                  ## "" 아직, "open" 촌장에게 들었다, "done" 정해졌다
var on := -1                     ## 수레가 오는 날
var end := ""                    ## 정해진 것: duke, king, village
var ended := -1
var orchard := -1                ## 과수원을 되찾은 날
var letter := ""                 ## 에밀의 편지: "" 없음, "carry" 비올라에게, "reply" 에밀에게, "done"
var scares := []                 ## 이름을 확인한 허수아비
var _wait := 0.0
var _spots: Array[Node3D] = []


func _ready() -> void:
	Memory.keep(self, "settlers")


func remember() -> Dictionary:
	return {came = came, clues = clues.duplicate(), stage = stage, on = on, end = end, ended = ended, orchard = orchard, letter = letter, scares = scares.duplicate()}


func recall(kept: Dictionary) -> void:
	came = int(kept.get("came", -1))
	clues = kept.get("clues", []).duplicate()
	stage = kept.get("stage", "")
	on = int(kept.get("on", -1))
	end = kept.get("end", "")
	ended = int(kept.get("ended", -1))
	orchard = int(kept.get("orchard", -1))
	letter = kept.get("letter", "")
	scares = kept.get("scares", []).duplicate()
	changed.emit()


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 1.0
	var player: Node3D = get_tree().get_first_node_in_group("player")
	if player == null or Wilds.here == null:
		return
	if came < 0:
		if Vector2(player.global_position.x, player.global_position.z).distance_to(WildPlaces.KORNAU) < 70.0:
			came = Day.count
		return
	if stage == "done":
		return
	if Throne.stage == "done" and Throne.rule != "duke":       # 공작이 힘을 잃었으니 약속도 사라진다
		settle("king" if Throne.rule == "king" else "village")
	elif stage == "open" and Day.count >= on or stage == "" and Day.count - came >= QUIET or not Village.is_alive("adelheid"):
		settle("duke")


## 그런 때인가. 하루의 자리와 말이 이것으로 갈린다
func is_so(what: String) -> bool:
	match what:
		"": return true
		"turn_0", "turn_1", "turn_2", "turn_3": return RoadCamps.turn() == int(what.right(1))
		"orchard": return orchard >= 0
		"no_orchard": return orchard < 0
		"summer": return Season.now() != Season.WINTER
		"winter": return Season.now() == Season.WINTER
		"chief": return end != "village"
		"not_chief": return end == "village"
		"open_gate": return Throne.is_ruled_by("king") or Throne.is_ruled_by("towns")
	return end == what


# ---------------------------------------------------------------- 밀 백 자루

func notice(clue: String) -> void:
	if clue in clues or stage != "":
		return
	clues.append(clue)
	changed.emit()
	if clues.size() == 2:
		_tell("창고의 밀이 밤마다 어디론가 간다. 촌장 아델하이트에게 물어보자.")


func can_ask() -> bool:
	return stage == "" and clues.size() >= 2


func confess() -> void:
	stage = "open"
	on = Day.count + WAIT
	changed.emit()
	_tell("닷새 뒤 밤에 공작의 수레가 밀 백 자루를 실으러 온다.")


## 왕을 만나 본 사람이라야 왕의 이름을 꺼낼 수 있다
func can_call_king() -> bool:
	return Throne.stage != "" and not Throne.is_ruled_by("duke")


func settle(how: String) -> void:
	end = how
	stage = "done"
	ended = Day.count
	Deeds.add("sacks_" + how)
	if how == "king":
		Bonds.shift("adelheid", 3.0)
	elif how == "village":
		Bonds.shift("adelheid", -4.0)
		for who: String in ["lorenz", "gustav", "joachim"]:
			Bonds.shift(who, 2.0)
	changed.emit()


## 밀밭 마을에 거는 깃발의 빛깔
func flag() -> String:
	return {"duke": "red", "king": "blue", "village": "green"}.get(end, "")


func effects() -> Array:
	match end:
		"duke": return ["밀밭 마을의 창고가 비었다. 어귀에 공작의 병사가 섰다.", "길가 여관의 저녁값이 올랐다."]
		"king": return ["창고 문에 왕의 봉인이 붙었다. 겨울에 배고픈 마을로 간다고 한다."]
		"village": return ["로렌츠가 새 촌장이 되었다. 아델하이트는 사당을 돌본다.", "길가 여관의 저녁값이 내렸다."]
	return []


# ---------------------------------------------------------------- 과수원

func free_orchard() -> void:
	if orchard < 0:
		orchard = Day.count
		Deeds.add("orchard")
		changed.emit()


# ---------------------------------------------------------------- 허수아비

## 허수아비를 살펴보았다. 아니를 만난 뒤라야 이름을 안다
func look_at_scare(name: String) -> void:
	var talk := Landmarks.talk_of("anni", get_tree())
	if talk == null or not talk.has_met():
		_tell("%s 목에 조그만 이름표가 걸려 있다. 글씨가 삐뚤빼뚤하다." % SCARE_WORDS[name])
		return
	if name in scares:
		_tell("%s. %s" % [name, SCARE_WORDS[name]])
		return
	scares.append(name)
	changed.emit()
	_tell("이름표에 '%s'라고 적혀 있다. %s (%d/%d)" % [name, SCARE_WORDS[name], scares.size(), SCARES.size()])


func found_all() -> bool:
	return scares.size() >= SCARES.size()


# ---------------------------------------------------------------- 수첩

func promises() -> Array:
	var out := []
	if stage == "" and clues.size() > 0:
		out.append({key = "sacks", title = "사라진 밀 자루", from = "밀밭 마을에서", text = "촌장 아델하이트에게 물어보자." if can_ask() else "창고의 밀이 조금씩 없어진다고 한다. 마을 사람들에게 더 물어보자.", goal = "who adelheid" if can_ask() else "place kornau", ready = can_ask()})
	elif stage == "open":
		out.append({key = "sacks", title = "밀 백 자루", from = "촌장 아델하이트의 비밀", text = "%d일 뒤 밤에 공작의 수레가 온다. 왕의 이름을 빌리거나, 로렌츠에게 알려 막을 수 있다. 가만히 두면 밀은 떠난다." % maxi(on - Day.count, 0), goal = "place kornau", ready = false})
	if letter in ["carry", "reply"]:
		out.append({key = "letter", title = "문지기의 편지", from = "에밀의 부탁" if letter == "carry" else "비올라의 답장", text = "양치기 비올라에게 가져다주자." if letter == "carry" else "동쪽 관문의 에밀에게 가져다주자.", goal = "who viola" if letter == "carry" else "who emil", ready = letter == "reply"})
	if not scares.is_empty() and not found_all():
		out.append({key = "scares", title = "허수아비의 이름", from = "아니", text = "밀밭에 선 허수아비마다 이름표가 있다. (%d/%d)" % [scares.size(), SCARES.size()], goal = "place kornau", ready = false})
	return out


# ---------------------------------------------------------------- 나라의 일을 두고 하는 말

func words_for(who: String) -> Array:
	return ["sacks_" + end] if stage == "done" and Day.count > ended and SettlerErrand.land_of(who) in ["kornau", "inn"] else ["orchard"] if orchard >= 0 and Day.count > orchard and SettlerErrand.land_of(who) == "kornau" else []


func _tell(words: String) -> void:
	get_tree().call_group("notice", "tell", words)


## 시험할 때 다음 단계로 넘긴다
func call_up() -> String:
	match stage:
		"":
			clues = ["sacks", "night"]
			changed.emit()
			return "이제 아델하이트에게 물어볼 수 있어요"
		"open":
			settle("duke")
			return "수레가 떠났어요"
	var next: String = {"duke": "king", "king": "village", "village": ""}[end]
	if next:
		settle(next)
		return ENDS[next]
	clues = []
	stage = ""
	end = ""
	ended = -1
	came = Day.count
	changed.emit()
	return "처음으로 돌렸어요"
