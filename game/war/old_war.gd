class_name OldWar
extends Node3D
## 옛 전쟁의 들의 밤. 황제가 싸움을 멈춘 날 양쪽 병사가 창을 꽂고 맹세했다. 그 창이 뽑혀 나간 뒤로 밤마다 묻힌 병사들이 일어나 싸운다.
## 끝내는 길은 셋이다. 뽑힌 창 아홉을 찾아 도로 꽂거나, 한쪽 깃발 아래 서서 이기거나, 대성채의 문지기에게서 맹세의 깃발을 되찾아 싸움 한가운데로 걸어 들어간다.
## 병사는 risen.gd, 말 탄 기사는 lancer.gd, 문지기는 gatekeeper.gd.

signal changed

const ENDS := {"spears": "뽑힌 창 아홉을 모두 도로 꽂았다", "blue": "푸른 깃발이 이겼다", "black": "검은 깃발이 이겼다", "flag": "맹세의 깃발이 들 한가운데로 돌아왔다"}
const SIDES := {"blue": "푸른 깃발", "black": "검은 깃발"}
const COME := 120.0              ## 밤에 이만큼 다가오면 흙 속에 눕혀 둔다
const LEAVE := 170.0
const WAKE := 62.0               ## 이만큼 다가오면 일어난다
const DARK := 0.62
const POSTS := ["shield", "spear", "shield", "bow", "horn", "shield", "spear", "bow"]      ## 한 줄의 여덟. 가운데에 나팔수가 선다
const GAP := 11.0                ## 가운데에서 줄까지
const FIRES := [Vector2(7.0, 1.5), Vector2(13.5, -12.0), Vector2(13.0, 13.5), Vector2(6.0, 27.0)]      ## 일어나는 밤에 저절로 붙는 불의 자리
const CALM := 13.0               ## 깃발이 이만큼 다가오면 무기를 내린다
const HEART := 5.5               ## 깃발을 들고 이만큼 다가가면 끝난다
const LONE := 14.0               ## 혼자 남은 말 탄 기사가 버티는 동안
const LANCE_AT := 38.0           ## 싸움이 이만큼 이어지면 말 탄 기사가 온다
## 뽑힌 창이 있는 곳: [자리, 기운 각도, 집었을 때의 말]
const LOST := {
	"heap": [Vector2(962.6, 3896.4), 0.3, "고철 더미에서 창 하나를 뽑았다. 자루에 손때가 두 겹이다. 꽂은 사람과 뽑은 사람."],
	"camp": [Vector2(882.4, 3559.6), 0.2, "검은 깃발 진지의 창이다. 자루에 작은 새가 새겨져 있다."],
	"ogre": [Vector2(1868.6, 3852.4), 0.9, "오우거가 이를 쑤시던 창이다. 닦으면 쓸 만하다."],
	"lost": [Vector2(1518.0, 3011.6), 0.35, "버려진 마을의 우물가에 창이 기대어 있다. 누군가 여기까지 끌고 오다 마음을 바꾼 것 같다."],
	"grave": [Vector2(1398.6, 3927.6), 0.12, "이름 없는 무덤 사이에 창이 서 있다. 비석 대신이었나 보다. 돌 하나를 대신 세워 두었다."],
	"engine": [Vector2(1462.4, 3498.6), 0.5, "투석기의 굄목으로 쓰던 창이다."],
	"beacon": [Vector2(333.8, 3961.6), 0.25, "꺼진 봉화대에서 불쏘시개로 쓰려던 창이다. 끝만 조금 그을렸다."],
	"stall_a": [Vector2(953.3, 3902.8), 0.22, ""], "stall_b": [Vector2(953.9, 3902.2), 0.26, ""],
}
const GATE := Vector2(1728.6, 3383.4)      ## 문지기가 선 자리
const GATE_WAY := 1.29
const STONE_WORDS := "맹세의 돌에 글이 있다. \"여기 꽂은 창이 서 있는 동안 우리는 싸우지 않는다. 뽑는 이가 있거든, 먼저 우리를 깨우는 것인 줄 알라.\""

static var here: OldWar

var end := ""                    ## 어떻게 끝났는가. ENDS의 열쇠
var ended := -1
var side := ""                   ## 내가 선 편
var told := false                ## 창을 도로 꽂으면 된다는 것을 안다
var seen := false                ## 밤의 싸움을 보았다
var found: Array = []            ## 집은 창
var planted := 0
var flag := false                ## 맹세의 깃발을 지녔다
var gate_down := false
var bought := false              ## 고물상의 창 두 자루를 값을 치르고 샀다
var word := false                ## 구드룬이 들의 창은 녹이지 않겠다고 했다
var stole := false
var act := ""                    ## 지금 밤의 막: "" 없음, bed 흙 속, fight 싸움, hush 멈춤, over 끝남

var _fought := -1                # 싸움이 끝난 밤
var _band: Host
var _guard: Host                 # 문지기와 그 병사들
var _coming: Array[Callable] = []
var _ahead: Ahead
var _ahead_gate: Ahead
var _wait := 0.0
var _time := 0.0
var _lanced := false
var _bowed := false
var _ending := ""
var _spears := {}                # 뽑힌 창의 모형
var _holes: Array[Node3D] = []
var _banner: Node3D
var _fires: Array[WarFire] = []


## 두 편이 섞인 무리. 저마다 가장 가까운 맞은편을 노린다
class Host extends Lairs.Band:
	var men: Array = []
	var grudge := 0
	var _frame := -1
	var _up: Array = []

	func add(one: Node3D) -> void:
		one.band = self
		men.append(one)
		add_child(one)

	func living() -> Array:
		var now := Engine.get_process_frames()
		if now != _frame:
			_frame = now
			men = men.filter(func(one: Variant) -> bool: return is_instance_valid(one) and not one.is_queued_for_deletion())
			_up = men.filter(func(one: Node3D) -> bool: return not one.is_out())
		return _up

	func of_side(which: String) -> Array:
		return living().filter(func(one: Node3D) -> bool: return one.get("side") == which)

	func foes_of(who: Node3D) -> Array:
		return living().filter(func(one: Node3D) -> bool: return one.get("side") != who.side) if who.get("side") else []

	func fallen_of(who: Risen) -> Array:
		return men.filter(func(one: Variant) -> bool: return is_instance_valid(one) and one is Risen and one.side == who.side and one.state in ["dead", "still"] and not one.last and one.global_position.distance_to(who.global_position) < Risen.CALLS)

	func may_attack(who: Brute) -> bool:
		if swinging.has(who):
			return true
		var on := 0
		for one: Variant in swinging:
			if is_instance_valid(one) and one._prey == who._prey:
				on += 1
		return on < MOST

	func alarm(_who: Brute) -> void:
		pass

	func is_broken() -> bool:
		return false

	func is_hunting() -> bool:
		return living().any(func(one: Node3D) -> bool: return one.is_hunting())

	## 말을 잃은 기사가 그 자리에서 일어난다
	func unhorsed(who: Lancer) -> void:
		var knight := Risen.new("knight", who.side)
		knight.ally = who.ally
		add(knight)
		var at := who.global_position + Vector3(1.2, 0, 0).rotated(Vector3.UP, who.rotation.y)
		at.y = Wilds.height(at.x, at.z)
		knight.place(at, who.rotation.y, 0.4, true)
		knight.raise_up(1.1)
		get_tree().create_timer(4.0).timeout.connect(func() -> void:
			if is_instance_valid(knight):
				knight.last = true)

	func betrayed(who: Risen) -> void:
		grudge += 1
		if grudge == 3:
			get_tree().call_group("notice", "tell", "우리 편 병사가 이쪽을 돌아본다. 한 번 더 치면 등을 돌릴 것 같다.")
		elif grudge > 6:
			grudge = 0
			for one: Node3D in men:
				if is_instance_valid(one) and one.get("side") == who.side:
					one.ally = false
			get_tree().call_group("old_war", "cast_out")

	## 문지기가 부르면 성을 지키던 검은 병사 셋이 흙에서 일어난다
	func guard_the_gate(who: Gatekeeper) -> void:
		var i := 0
		for post: String in ["shield", "spear", "shield"]:
			var a := who.rotation.y + [2.2, -2.2, PI][i] as float
			var at := who.global_position + Vector3(sin(a), 0, cos(a)) * 4.2
			at.y = Wilds.height(at.x, at.z)
			var man := Risen.new(post, "black")
			add(man)
			man.place(at, who.rotation.y, 0.2 + 0.25 * i, true)
			man.raise_up(0.2 + 0.4 * i)
			get_tree().create_timer(3.0).timeout.connect(func() -> void:
				if is_instance_valid(man):
					man.last = true)
			i += 1


func _ready() -> void:
	here = self
	name = "OldWar"
	add_to_group("old_war")
	Memory.keep(self, "old_war")
	_dig()
	_show()


func remember() -> Dictionary:
	return {end = end, ended = ended, side = side, told = told, seen = seen, found = found.duplicate(), planted = planted, flag = flag, gate_down = gate_down, bought = bought, stole = stole, word = word, fought = _fought}


func recall(kept: Dictionary) -> void:
	end = kept.get("end", "")
	ended = int(kept.get("ended", -1))
	side = kept.get("side", "")
	told = kept.get("told", false)
	seen = kept.get("seen", false)
	found = kept.get("found", []).duplicate()
	planted = int(kept.get("planted", 0))
	flag = kept.get("flag", false)
	gate_down = kept.get("gate_down", false)
	bought = kept.get("bought", false)
	stole = kept.get("stole", false)
	word = kept.get("word", false)
	_fought = int(kept.get("fought", -1))
	_clear()
	if _guard != null:
		_guard.queue_free()
		_guard = null
	_show()
	changed.emit()


func _player() -> Node3D:
	return get_tree().get_first_node_in_group("player")


func _tell(words: String) -> void:
	get_tree().call_group("notice", "tell", words)


func carried() -> int:
	return found.size() - planted


static func centre() -> Vector3:
	return Wilds.on(WarLand.CENTRE.x, WarLand.CENTRE.y)


# ---------------------------------------------------------------- 창과 깃발
func _spot(at: Vector3, far: float, words: Callable, use: Callable) -> void:
	var spot := Spot.new(at, far, func() -> String:
		return "" if Village.locking or _player() == null or _player().riding.is_on() or Indoors.now() != "" or act in ["hush"] else words.call())
	spot.used.connect(use)
	add_child(spot)


## 창 하나. 들에 꽂힌 것과 같은 모형이다
func _spear(at: Vector3, tip: float, way := 0.0) -> Node3D:
	var root := Node3D.new()
	WildPlaces.gather()
	for stuff: String in WildPlaces.pieces["spike_a"]:
		var node := MeshInstance3D.new()
		node.mesh = WildPlaces.pieces["spike_a"][stuff]
		node.material_override = WildPlaces.look(stuff)
		node.visibility_range_end = 160.0
		root.add_child(node)
	add_child(root)
	root.transform = Transform3D(Basis(Vector3.UP, way) * Basis(Vector3.RIGHT, tip), at)
	return root


func _hole_at(i: int) -> Vector3:
	var a := 0.35 + i * TAU / LOST.size()
	return Wilds.on(WarLand.CENTRE.x + cos(a) * 7.4, WarLand.CENTRE.y + sin(a) * 7.4)


func _dig() -> void:
	for i in LOST.size():
		var hole := Node3D.new()
		var pit := MeshInstance3D.new()
		var disc := CylinderMesh.new()
		disc.top_radius = 0.055
		disc.bottom_radius = 0.055
		disc.height = 0.01
		disc.radial_segments = 12
		pit.mesh = disc
		var black := StandardMaterial3D.new()
		black.albedo_color = Color(0.008, 0.006, 0.004)
		black.roughness = 1.0
		pit.material_override = black
		pit.position.y = 0.035
		hole.add_child(pit)
		var rim := MeshInstance3D.new()
		var ring := TorusMesh.new()
		ring.inner_radius = 0.045
		ring.outer_radius = 0.17
		ring.rings = 14
		ring.ring_segments = 7
		rim.mesh = ring
		rim.scale.y = 0.75
		var mud := StandardMaterial3D.new()
		mud.albedo_texture = load("res://alley/textures/mud.webp")
		mud.albedo_color = Color(0.55, 0.46, 0.38)
		mud.uv1_scale = Vector3(2, 1, 1)
		mud.roughness = 1.0
		rim.material_override = mud
		hole.add_child(rim)
		add_child(hole)
		hole.position = _hole_at(i)
		_holes.append(hole)
	for what: String in LOST:
		var one: Array = LOST[what]
		_spears[what] = _spear(Wilds.on(one[0].x, one[0].y, 0.12), one[1], one[0].x)
		_spot(Wilds.on(one[0].x, one[0].y, 0.9), 2.3, _words_for.bind(what), _take.bind(what))
	_spot(centre() + Vector3(0, 1.0, 0), 3.4, func() -> String: return "" if act != "" else "돌에 새긴 글 읽기", _read)
	_spot(centre() + Vector3(0, 0.6, 0) + Vector3(1.6, 0, 1.6), 7.6, func() -> String: return "창 도로 꽂기 (남은 구멍 %d)" % (LOST.size() - planted) if carried() > 0 and end == "" and act == "" else "", _plant)
	_spot(Wilds.on(270.0, 3303.4, 1.1), 2.8, _join_words.bind("blue"), _join.bind("blue"))
	_spot(Wilds.on(888.0, 3563.6, 1.1), 2.8, _join_words.bind("black"), _join.bind("black"))


func _words_for(what: String) -> String:
	if what in found or end != "":
		return ""
	if what.begins_with("stall"):
		return "창 집어 들기" if bought or not _is_kept() else "고물상의 창 훔치기" if told else ""
	return "옛 창 뽑아 들기" if told else "옛 창 살펴보기"


## 고물상이 살아서 창을 팔고 있는가
func _is_kept() -> bool:
	return Village.is_alive("hartwig")


func _take(what: String) -> void:
	if not told:
		_tell("옛 병사의 창이다. 들에 꽂힌 것과 같은 자루인데, 이것만 여기 있다.")
		return
	if what.begins_with("stall"):
		if not bought and _is_kept():
			stole = true
			Deeds.add("war_stole")
			Bonds.shift("hartwig", -2.0)
		_tell("고물상의 창 하나를 들었다. 자루 끝에 값이 분필로 적혀 있다.")
	else:
		_tell(LOST[what][2])
	take(what)


func has_stall() -> bool:
	return "stall_a" in found and "stall_b" in found


func take(what: String) -> void:
	if what in found:
		return
	found.append(what)
	_show()
	changed.emit()


func _read() -> void:
	_tell(STONE_WORDS)
	learn()


## 창을 도로 꽂으면 된다는 것을 알았다
func learn() -> void:
	if told or end != "":
		return
	told = true
	_tell("돌 둘레에 빈 구멍이 아홉 있다. 뽑혀 나간 창을 찾아 도로 꽂으면 잠들지도 모른다.")
	changed.emit()


func _plant() -> void:
	var player := _player()
	player.kneel(_hole_at(planted), 1.2, 0.5)
	planted += 1
	_show()
	changed.emit()
	if planted < LOST.size():
		_tell("구멍이 창을 기억하고 있었다. 돌리지 않아도 끝까지 들어간다. 남은 구멍 %d." % (LOST.size() - planted))
	else:
		_tell("아홉 번째 창이 들어갔다. 바람이 멎고, 들의 깃발이 한꺼번에 처졌다. 오늘 밤 다시 와 보자.")


func _show() -> void:
	for what: String in _spears:
		_spears[what].visible = what not in found and end == ""
	for i in _holes.size():
		var stick: Node3D = _holes[i].get_node_or_null("Stick")
		var want := i < planted or end != ""
		if want and stick == null:
			stick = _spear(_hole_at(i), 0.05 * sin(i * 2.3), i * 1.7)
			stick.reparent(_holes[i])
			stick.name = "Stick"
		elif not want and stick != null:
			stick.queue_free()
			stick.name = "Gone"
	var cloth: String = {"flag": "white", "spears": "", "": ""}.get(end, end)
	if _banner != null:
		_banner.queue_free()
		_banner = null
	if cloth != "":
		_banner = Node3D.new()
		for stuff: String in WildPlaces.pieces["warbanner"]:
			var node := MeshInstance3D.new()
			node.mesh = WildPlaces.pieces["warbanner"][stuff]
			node.material_override = WildPlaces.look({"blue": "azure", "black": "sable", "white": "canvas"}[cloth] if stuff.get_slice("~", 0) in ["white", "plaster", "canvas"] else stuff.get_slice("~", 0))
			node.visibility_range_end = 400.0
			_banner.add_child(node)
		add_child(_banner)
		_banner.position = Wilds.on(WarLand.CENTRE.x + 1.6, WarLand.CENTRE.y + 1.4)
		_banner.rotation.y = 0.6


## 문지기의 몸에서 깃발을 꺼냈다
func take_flag() -> void:
	gate_down = true
	flag = true
	Deeds.add("war_gate")
	changed.emit()
	_tell("갑옷 속에 접어 둔 깃발이 있다. 푸른 천과 검은 천을 한 바늘로 이어 꿰맨 것이다. 황제가 들었던 맹세의 깃발이다.")
	get_tree().create_timer(6.0).timeout.connect(func() -> void:
		if flag and end == "":
			_tell("밤의 싸움 한가운데로 이 깃발을 들고 걸어 들어가면 어떻게 될까."))


# ---------------------------------------------------------------- 편
func _join_words(which: String) -> String:
	if end != "" or not seen and not told or act not in ["", "bed"]:
		return ""
	return "%s 아래에서 물러나기" % SIDES[which] if side == which else "%s 아래에 서기" % SIDES[which]


func _join(which: String) -> void:
	if side == which:
		side = ""
		_tell("깃발에서 손을 뗐다. 오늘 밤은 누구의 편도 아니다.")
	else:
		side = which
		_tell("깃대를 쥐었다. 손바닥이 차가워졌다가 천천히 식은 재처럼 따뜻해진다. 밤이 오면 %s의 병사들은 나를 치지 않는다." % SIDES[which])
	if _band != null:
		_clear()
	changed.emit()


## 우리 편을 너무 많이 쳤다
func cast_out() -> void:
	side = ""
	_tell("병사들이 한꺼번에 돌아섰다. 이제 이 밤에 내 편은 없다.")
	changed.emit()


# ---------------------------------------------------------------- 밤
func _is_dark() -> bool:
	return Day.night > DARK


func _away(at: Vector2) -> float:
	var player := _player()
	return Vector2(player.global_position.x, player.global_position.z).distance_to(at)


func _process(delta: float) -> void:
	if _coming:
		_coming.pop_front().call()
	_time += delta
	if act in ["fight", "hush"]:
		_fight(delta)
	_wait -= delta
	if _wait > 0.0 or _player() == null:
		return
	_wait = 0.35
	_mind_gate()
	var away := _away(WarLand.CENTRE)
	if _band == null:
		if end == "" and _is_dark() and away < COME and _fought != Day.count and Indoors.now() == "" and _is_loaded():
			_lay_down()
		return
	if away > LEAVE or not _is_dark() and act in ["", "bed", "over"]:
		_clear()
	elif not _is_dark() and act == "fight":
		_dawn()
	elif act == "bed" and _coming.is_empty() and away < WAKE:
		_rise()


func _is_loaded() -> bool:
	if _ahead == null:
		var files := PackedStringArray(["res://war/models/warhorse.glb"])
		for post: String in ["shield", "spear", "bow", "horn", "knight"]:
			files.append_array(RisenBody.needs("risen_" + post))
		_ahead = Ahead.new(files)
	return _ahead.is_ready()


## 두 줄을 흙 속에 눕힌다. 한 장면에 하나씩
func _lay_down() -> void:
	act = "bed"
	_time = 0.0
	_lanced = false
	_bowed = false
	_band = Host.new()
	_band.site = "old_war"
	add_child(_band)
	var host := _band
	for i in POSTS.size():
		for which: String in ["blue", "black"]:
			_coming.append(func() -> void:
				if not is_instance_valid(host) or host != _band:
					return
				var way := -1.0 if which == "blue" else 1.0
				var back: float = {"shield": 0.0, "spear": 2.2, "horn": 5.5, "bow": 7.0}[POSTS[i]]
				var x := WarLand.CENTRE.x + way * (GAP + back)
				var z := WarLand.CENTRE.y + (i - 3.5) * 3.1
				var man := Risen.new(POSTS[i], which)
				man.ally = which == side
				host.add(man)
				man.place(Vector3(x, Wilds.height(x, z), z), -way * PI / 2, fmod(i * 0.37 + way * 0.11, 1.0), true))


func _rise() -> void:
	act = "fight"
	_time = 0.0
	Memory.save()
	WarLand.sound("wardrum", centre() + Vector3(0, 2, 0), 2.0, 26.0)
	if not seen:
		seen = true
		_tell("땅이 운다. 꽂힌 창 사이에서 흙이 사람 모양으로 일어선다.")
	elif side:
		_tell("%s의 병사들이 내 옆에서 일어선다." % SIDES[side])
	changed.emit()
	for i in FIRES.size():
		for which: String in ["blue", "black"]:
			var way := -1.0 if which == "blue" else 1.0
			var fire := WarFire.new(which == "blue", 0.2 + i * 0.35)
			add_child(fire)
			fire.global_position = Wilds.on(WarLand.CENTRE.x + way * FIRES[i].x, WarLand.CENTRE.y + FIRES[i].y)
			_fires.append(fire)
	for one: Risen in _band.men:
		one.raise_up(randf_range(0.6, 4.2))


func _fight(_delta: float) -> void:
	if _band == null:
		return
	var stone := centre()
	if act == "hush":
		if not _bowed and _time > 2.4:
			_bowed = true
			for one: Node3D in _band.living():
				one.bow()
			WarLand.sound("horn_1", stone + Vector3(0, 2, 0), 0.0, 24.0)
		if _time > 7.0:
			_settle(_ending)
		return
	if planted >= LOST.size():       # 창이 모두 제자리에 있다. 일어났다가, 창을 보고 멈춘다
		if _time > 5.6:
			_hush("spears", "싸우려고 든 칼이 하나씩 내려간다. 모두 돌 둘레의 창을 세고 있다. 하나, 둘, 아홉.")
		return
	if flag:
		var me: Vector3 = _player().global_position
		for one: Node3D in _band.living():
			if one.global_position.distance_to(me) < CALM:
				one.hush(me)
		if _away(WarLand.CENTRE) < HEART and _time > 4.0:
			_hush("flag", "깃발을 돌 곁에 세웠다. 바람이 멎었는데도 천이 펴진다. 칼 부딪는 소리가 하나씩 끊기고, 들이 조용해졌다.")
			return
	if _time > LANCE_AT and not _lanced and not flag:
		_lanced = true
		_ride_in({"black": "blue", "blue": "black"}.get(side, "blue" if _band.of_side("blue").size() < _band.of_side("black").size() else "black"))
	if _time > 8.0 and int(_time * 4.0) != int((_time - _delta) * 4.0):
		_count()


## 말 탄 기사가 들 끝에서 달려 들어온다
func _ride_in(which: String) -> void:
	var way := -1.0 if which == "blue" else 1.0
	var x := WarLand.CENTRE.x + way * 46.0
	var z := WarLand.CENTRE.y + randf_range(-18.0, 18.0)
	var rider := Lancer.new(which)
	rider.ally = which == side
	_band.add(rider)
	rider.place(Vector3(x, Wilds.height(x, z), z), -way * PI / 2)
	WarLand.sound("horn_2", rider.global_position + Vector3(0, 2, 0), 5.0, 28.0)
	_tell("어둠 속에서 말발굽 소리가 온다. 창을 눕힌 기사다.")


## 어느 편이 모두 쓰러졌는가
func _count() -> void:
	if _band.men.any(func(one: Variant) -> bool: return is_instance_valid(one) and one is Risen and one.state in ["rising", "still"]):
		return
	_drag_down()
	var blue := _band.of_side("blue").size()
	var black := _band.of_side("black").size()
	if side:
		var foe := black if side == "blue" else blue
		var ours := blue if side == "blue" else black
		if foe == 0 and _lanced:
			_ending = side
			_win()
		elif foe == 0:
			_time = maxf(_time, LANCE_AT)
		elif ours == 0:              # 우리 편이 모두 쓰러졌다. 나 혼자서도 끝낼 수 있지만 밤은 길다
			if not _band.has_meta("alone"):
				_band.set_meta("alone", true)
				_tell("내 편은 모두 쓰러졌다. 남은 것은 나 하나다.")
	elif blue + black == 0:
		_over("들이 조용해졌다. 하지만 흙은 아직 따뜻하다. 내일 밤이면 다시 일어날 것이다.")
	elif (blue == 0 or black == 0) and _time > 60.0 and not _band.is_hunting():
		_over("%s이 이겼다. 이긴 병사들도 이긴 것을 모르는 얼굴로 흙에 눕는다. 내일 밤이면 또 싸울 것이다." % SIDES["black" if blue == 0 else "blue"])


## 혼자 남은 말 탄 기사는 병사들이 고삐를 붙들어 끌어내린다. 그러지 않으면 한 편이 다 쓰러지고도 싸움이 끝나지 않는다. 플레이어가 편을 골랐으면 직접 쓰러뜨릴 시간을 더 준다
func _drag_down() -> void:
	for which: String in SIDES:
		var left := _band.of_side(which)
		if left.size() != 1 or not left[0] is Lancer:
			continue
		var rider: Lancer = left[0]
		var foes := _band.foes_of(rider)
		if foes.size() < 3:
			continue
		var since: float = rider.get_meta("alone", _time)
		rider.set_meta("alone", since)
		if _time - since > (LONE if side == "" else LONE * 3.0) and foes.any(func(one: Node3D) -> bool: return one.global_position.distance_to(rider.global_position) < 4.5):
			rider.dragged()


func _win() -> void:
	act = "hush"
	_time = 0.0
	_tell("%s만 남았다. 이긴 병사들이 나를 돌아본다." % SIDES[_ending])
	for one: Node3D in _band.living():
		one.hush(_player().global_position)


func _hush(how: String, words: String) -> void:
	_ending = how
	act = "hush"
	_time = 0.0
	_tell(words)
	for one: Node3D in _band.men:
		if is_instance_valid(one) and one is Risen and one.state == "rising":
			one.state = "chase"
	for one: Node3D in _band.living():
		one.hush(centre())


func _rest_all() -> void:
	for one: Variant in _band.men:
		if is_instance_valid(one):
			one.rest(randf_range(0.2, 2.4))


func _put_out() -> void:
	for fire in _fires:
		if is_instance_valid(fire):
			fire.die()
	_fires.clear()


func _over(words: String) -> void:
	_put_out()
	act = "over"
	_fought = Day.count
	_tell(words)
	_rest_all()


## 끝나지 않은 채 동이 텄다
func _dawn() -> void:
	_over("동쪽이 밝아 온다. 병사들이 칼을 든 채 흙으로 허물어진다.")


## 전쟁이 끝났다
func _settle(how: String) -> void:
	end = how
	ended = Day.count
	_over({"spears": "나팔수가 마지막으로 한 번, 싸우자는 것이 아닌 소리를 불었다. 모두 제 창 곁에 눕는다.", "flag": "두 편이 함께 무릎을 꿇었다. 누가 먼저였는지는 아무도 못 봤다.",
		"blue": "푸른 병사들이 가슴을 두 번 두드리고 흙으로 돌아간다. 검은 창은 모두 부러져 있다.", "black": "검은 병사들이 창을 거꾸로 들고 흙으로 돌아간다. 푸른 창은 모두 부러져 있다."}[how])
	Deeds.add("war_" + how)
	flag = false
	if not Gear.owned.has("vow"):
		var first: bool = Gear.worn.relic == ""
		Gear.owned.vow = {fine = 0, wear = 0.0}
		if first:
			Gear.worn.relic = "vow"
		Gear.changed.emit()
		_tell("유물을 얻었다: %s. %s" % [Gear.KINDS.vow.name, Gear.KINDS.vow.boon])
	_show()
	changed.emit()


# ---------------------------------------------------------------- 수첩
const LEADS := {
	"heap": "쇠쟁기 마을의 고철 더미", "camp": "검은 깃발 진지", "ogre": "오우거의 채석장", "lost": "버려진 마을의 우물가", "grave": "이름 없는 무덤", "engine": "부서진 투석기", "beacon": "꺼진 봉화대", "stall_a": "쇠쟁기 마을의 좌판", "stall_b": "쇠쟁기 마을의 좌판",
}
const PLACE_OF := {"heap": "irontown", "camp": "blackcamp", "ogre": "ogrepit", "lost": "lostvillage", "grave": "nameless", "engine": "engines", "beacon": "coldbeacon", "stall_a": "irontown", "stall_b": "irontown"}


func promises() -> Array:
	if end != "" or not seen and not told:
		return []
	if not told:
		return [{key = "old_war", title = "밤마다 일어나는 병사들", from = "옛 전쟁의 들에서", text = "창이 꽂힌 들에서 밤마다 옛 병사들이 싸운다. 이름 없는 무덤의 수도사 벤노가 이 들의 일을 안다고 한다.", goal = "who benno" if Village.is_alive("benno") else "place warfield", ready = false}]
	if flag:
		return [{key = "old_war", title = "맹세의 깃발", from = "대성채의 문지기에게서", text = "밤에 싸움이 벌어지면, 깃발을 들고 돌이 있는 한가운데로 걸어 들어가자.", goal = "place warfield", ready = _is_dark()}]
	if planted >= LOST.size():
		return [{key = "old_war", title = "아홉 자루의 창", from = "맹세의 돌", text = "창이 모두 제자리에 섰다. 밤에 다시 가 보자.", goal = "place warfield", ready = _is_dark()}]
	var left := LOST.keys().filter(func(what: String) -> bool: return what not in found)
	var places := []
	for what: String in left:
		if LEADS[what] not in places:
			places.append(LEADS[what])
	return [{key = "old_war", title = "뽑힌 창 아홉 자루", from = "맹세의 돌", text = "돌 둘레의 구멍에 창을 도로 꽂자. 꽂은 것 %d, 등에 멘 것 %d.%s" % [planted, carried(), " 남은 창은 " + ", ".join(places.slice(0, 4)) + ("에 있다고 한다." if places.size() <= 4 else " 같은 데에 있다고 한다.") if left else ""],
		goal = "place " + PLACE_OF[left[0]] if carried() == 0 and left else "place warfield", ready = carried() > 0 and left.is_empty(), terms = "%s 아래에 섰다. 밤이 오면 함께 싸운다." % SIDES[side] if side else "진지의 깃대를 쥐면 한쪽 편에 설 수 있다. 대성채의 문지기는 맹세의 깃발을 지킨다."}]


## 발자취 쪽에 적는 줄
func effects() -> Array:
	if end == "":
		return ["밤마다 옛 병사들이 일어나 싸운다. 창이 뽑힌 뒤부터라고 한다."] if seen else []
	return {
		"spears": ["아홉 자루의 창이 제자리로 돌아갔다.", "밤의 들이 조용하다. 병사들은 저마다 제 창 곁에 누웠다."],
		"flag": ["맹세의 깃발이 다시 돌 곁에 섰다.", "두 편이 함께 무릎을 꿇었다. 밤의 들이 조용하다."],
		"blue": ["푸른 깃발이 이겼다.", "카르둔의 창은 모두 부러졌다. 발부르가는 나에게 차를 주지 않는다."],
		"black": ["검은 깃발이 이겼다.", "아우렌펠트의 창은 모두 부러졌다. 쇠쟁기 마을의 어른들은 내 앞에서 말수가 준다."],
	}[end]


func _clear() -> void:
	act = ""
	_put_out()
	_coming.clear()
	if _band != null:
		_band.queue_free()
		_band = null


# ---------------------------------------------------------------- 대성채의 문지기
func _mind_gate() -> void:
	var away := _away(GATE)
	if _guard == null:
		if away < 95.0 and not gate_down and Indoors.now() == "":
			if _ahead_gate == null:
				_ahead_gate = Ahead.new(RisenBody.needs("gatekeeper") + RisenBody.needs("risen_shield") + RisenBody.needs("risen_spear"))
			if _ahead_gate.is_ready():
				_guard = Host.new()
				_guard.site = "gate"
				add_child(_guard)
				var keeper := Gatekeeper.new()
				_guard.add(keeper)
				keeper.setup("log", 0.4, Wilds.on(GATE.x, GATE.y), GATE_WAY)
				keeper.gone.connect(func(_slain: bool) -> void:
					Requests.count_deed("hunt", "gatekeeper")
					for one: Variant in _guard.men:
						if is_instance_valid(one) and one is Risen:
							one.rest(randf_range(0.5, 2.0)))
	elif away > 130.0 and not _guard.is_hunting():
		_guard.queue_free()
		_guard = null


## 싸우는 중인가. 저절로 저장하지 않는다
static func is_fighting() -> bool:
	return here != null and (here._band != null and here.act == "fight" or here._guard != null and here._guard.is_hunting())
