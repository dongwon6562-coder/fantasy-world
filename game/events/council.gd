class_name Council
extends Node
## 성에서 벌어지는 두 장면. "wall" 밤의 망루에서 어린 왕과 단둘이 하는 이야기, "vote" 나라의 주인을 정하는 회의.

const SEATS := {
	"julian": {at = [0.0, 21.75], look = [0.0, 14.0], z = 0.54},
	"hartmann": {at = [1.9, 21.9], look = [0.0, 17.0], z = 0.54},
	"ottilie": {at = [-2.35, 19.5], look = [0.0, 17.4]},
	"siegrid": {at = [1.75, 19.45], look = [-0.2, 16.0]},
}
const MINE := [-0.1, 18.3]      ## 회의에서 내가 서는 자리

static var here: Council

var kind := ""
var step := ""                   ## open 말을 듣는 중, ask 내 차례, close 정해진 뒤
var _player: Node3D
var _door: Spot
var _paper: Node3D


static func start(what: String) -> void:
	if is_instance_valid(here):
		return
	here = Council.new()
	here.kind = what
	Castle.here.add_child(here)


## 망루의 장면을 거둔다
static func stop() -> void:
	if is_instance_valid(here):
		here.queue_free()
		here = null


func _ready() -> void:
	name = "Council"
	_player = get_tree().get_first_node_in_group("player")
	if kind == "wall":
		_stand_on_wall()
	else:
		_gather()


func _exit_tree() -> void:
	if here == self:
		here = null


static func talk_of(who: String) -> PersonTalk:
	return (Engine.get_main_loop() as SceneTree).get_first_node_in_group(who) as PersonTalk


## 이 장면에 나온 사람인가. 나오지 않은 사람은 평소대로 지낸다
func has(who: String) -> bool:
	return kind == "vote" or who == "julian"


func lets_talk(who: String) -> bool:
	return kind == "wall" and who == "julian" and step != "open"


func _errand(who: String) -> CourtErrand:
	return talk_of(who).owner.get_node("Errand") as CourtErrand


# ---------------------------------------------------------------- 망루

func _stand_on_wall() -> void:
	var errand := _errand("julian")
	errand._show(true)
	errand._model.visible = true
	errand._leave_seat()
	errand._look_at = Castle.on_roof(-0.5, -6.0)
	errand._body.walk.stop()
	errand._body.walk.stand_at(Castle.on_roof(-0.9, -1.15) + Vector3.UP * 0.1, 0.0)
	_door = Spot.new(Castle.on_roof(2.9, 1.2) + Vector3.UP * 1.1, 2.0, func() -> String: return "앞마당으로 내려가기" if step != "open" and not Castle.here.is_moving() and not talk_of("julian").is_busy() else "")
	_door.used.connect(func() -> void: Castle.here.descend())
	add_child(_door)
	_set_lantern(Castle.on_roof(-0.15, -1.25))
	step = "open"
	_begin_wall()


## 왕이 들고 올라와 바닥에 내려놓은 등. 모형은 도시의 가판에 거는 등불을 빌린다
func _set_lantern(at: Vector3) -> void:
	var middle := Vector3.INF
	for name: String in CityAir.HUNG:
		var model := City.here.find_child(name, true, false) as MeshInstance3D
		if model == null:
			continue
		var box := model.global_transform * model.mesh.get_aabb()
		if not middle.is_finite():
			middle = Vector3(box.get_center().x, box.position.y, box.get_center().z)
		var copy := MeshInstance3D.new()
		copy.mesh = model.mesh
		copy.material_override = model.get_active_material(0)
		add_child(copy)
		copy.global_transform = Transform3D(Basis(), at - middle) * model.global_transform
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.58, 0.26)
	glow.light_energy = 1.7
	glow.omni_range = 6.0
	glow.omni_attenuation = 1.1
	add_child(glow)
	glow.global_position = at + Vector3(0.25, 0.75, 0.35)


func _begin_wall() -> void:
	while Castle.here.is_moving():
		await get_tree().process_frame
	await get_tree().create_timer(1.2).timeout
	if here != self:
		return
	var talk := talk_of("julian")
	talk._in_talk = true
	talk._met = true
	talk._greeted = true
	_player.face(talk.eyes())
	talk._say("wall", func() -> void:
		step = "ask"
		Throne.hear_paper()
		talk._offer_topics())


func topics(who: String) -> Array:
	if who != "julian" or kind != "wall":
		return []
	return [["wall_tax", "마을에는 세금이 두 번 왔대요."], ["wall_table", "아래층의 긴 상은 누구 자리예요?"], ["wall_bye", "이만 내려갈게요."]]


func answer(_who: String, topic: String) -> void:
	var talk := talk_of("julian")
	match topic:
		"wall_bye":
			talk._say("wall_bye", func() -> void:
				talk._end_talk()
				Castle.here.descend())
		"vote_king", "vote_duke", "vote_towns", "vote_none":
			_speak(topic.trim_prefix("vote_"))
		_:
			talk._say(topic, talk._offer_topics)


# ---------------------------------------------------------------- 회의

func _gather() -> void:
	for who: String in SEATS:
		var errand := _errand(who)
		errand._show(true)
		errand._model.visible = true
		errand.place = "council"
		errand.put(SEATS[who])
		talk_of(who)._met = true
		talk_of(who)._greeted = true
	_paper = _make_paper()
	Castle.here.hall.add_child(_paper)
	_paper.position = Vector3(0.98, 1.36, -21.5)
	step = "open"
	_begin_vote()


## 도장을 기다리는 문서와 받침대
func _make_paper() -> Node3D:
	var root := Node3D.new()
	var stand := MeshInstance3D.new()
	var post := CylinderMesh.new()
	post.top_radius = 0.035
	post.bottom_radius = 0.07
	post.height = 0.80
	stand.mesh = post
	stand.position.y = -0.42
	stand.material_override = Banners.wood(Vector3(0.1, 0.8, 0.1), 3.0)
	root.add_child(stand)
	var top := MeshInstance3D.new()
	var board := BoxMesh.new()
	board.size = Vector3(0.46, 0.03, 0.36)
	top.mesh = board
	top.rotation.x = 0.35
	top.material_override = Banners.wood(board.size, 5.0)
	root.add_child(top)
	var sheet := MeshInstance3D.new()
	var page := PlaneMesh.new()
	page.size = Vector2(0.26, 0.31)
	sheet.mesh = page
	sheet.position = Vector3(0, 0.019, 0)
	sheet.rotation.x = 0.35
	var paint := ShaderMaterial.new()
	paint.shader = load("res://castle/shaders/paper.gdshader")
	sheet.material_override = paint
	root.add_child(sheet)
	return root


func _begin_vote() -> void:
	while Castle.here.is_moving():
		await get_tree().process_frame
	_player.work_at(Castle.spot(MINE[0], MINE[1]), Castle.spot(0.3, 21.8, 2.0), 1.62, 1.2)
	await get_tree().create_timer(1.8).timeout
	if here != self:
		return
	var talk := talk_of("julian")
	talk._in_talk = true
	talk._say("vote_open", func() -> void:
		step = "ask"
		_offer())


func _offer() -> void:
	var words := [["vote_king", "왕이 스스로 다스려야 해요." + (" (장부를 펼친다)" if Throne.ledger else " (보여 줄 것이 없다)")], ["vote_duke", "공작이 맡는 게 낫습니다."],
		["vote_towns", "마을 사람들이 저 상에 앉아야 해요." + (" (도장 셋을 놓는다)" if Throne.has_seals() else " (도장이 모자라다)")], ["vote_none", "아무 말도 하지 않는다."]]
	talk_of("julian")._offer(words)


## 내 말에 따라 정해진다
func _speak(word: String) -> void:
	step = "close"
	var king := talk_of("julian")
	var duke := talk_of("hartmann")
	var rule := Throne.outcome(word)
	king._say({"king": "vote_king", "towns": "vote_towns"}.get(rule, "vote_weak" if word in ["king", "towns"] else "vote_" + word), func() -> void:
		king._end_talk()
		_player.face(duke.eyes())
		duke._in_talk = true
		duke._say({"king": "vote_lose", "towns": "vote_towns", "duke": "vote_win"}[rule], func() -> void:
			duke._end_talk()
			_finish(word)))


func _finish(word: String) -> void:
	await get_tree().create_timer(0.6).timeout
	Village.black_out({"king": "어린 왕이 문서를 접어 서랍에 넣었다. 공작은 그날로 성을 떠났다.", "duke": "도장 찍는 소리가 크게 울렸다. 공작이 왕좌에 앉았다.", "towns": "긴 상에 도장 셋이 놓였다. 왕이 제 걸상을 들고 내려왔다."}[Throne.outcome(word)], func() -> void:
		Throne.settle(word)
		_player.leave_work()
		_paper.queue_free()
		Castle.here.put_player(Castle.spot(0, 14.0), Castle.spot(0, 24.0, 1.6))
		here = null
		for who: String in SEATS:
			var errand := _errand(who)
			errand._settle(errand.where())
		queue_free())
