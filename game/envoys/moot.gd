class_name Moot
extends Node3D
## 밀밭 마을 우물가의 모임. 이즈릭과 베른하르트가 차례로 말하고, 촌장이 나에게 묻는다. 내 말과 내가 한 일에 따라 정해진다.

const MINE := Vector2(856.0, -301.6)      ## 말하는 사람 모두에게서 네 걸음 안이라야 이야기가 끊기지 않는다
const LEAD := ["adelheid", "lorenz"]      ## 묻는 사람. 촌장이 바뀌었으면 로렌츠

static var here: Moot

var _player: Node3D
var _busy := false


static func start() -> void:
	if is_instance_valid(here) or Village.locking:
		return
	here = Moot.new()
	Engine.get_main_loop().root.get_node("Envoys").add_child(here)


func _ready() -> void:
	name = "Moot"
	_player = get_tree().get_first_node_in_group("player")
	Village.black_out("사람들이 하나둘 우물가에 둘러선다.", _begin)


func _exit_tree() -> void:
	if here == self:
		here = null


static func talk_of(who: String) -> PersonTalk:
	return (Engine.get_main_loop() as SceneTree).get_first_node_in_group(who) as PersonTalk


static func lead() -> String:
	for who: String in ([LEAD[1], LEAD[0]] if Settlers.is_so("not_chief") else LEAD):
		if Village.is_well(who):
			return who
	return ""


static func is_gathered() -> bool:
	var talk := talk_of("izrik")
	return talk != null and talk.owner.visible and Vector2(talk.owner.global_position.x, talk.owner.global_position.z).distance_to(Envoys.WELL) < 6.0


func _begin() -> void:
	_player.work_at(Wilds.on(MINE.x, MINE.y), Wilds.on(856.0, -304.6, 1.3), 1.62, 1.2)
	for who: String in ["izrik", "pelka", "dorg", "bernhard", "adelheid", "lorenz", "gustav", "luise", "joachim"]:
		var talk := talk_of(who)
		if talk == null or talk.harm.is_out() or not Village.is_alive(who):
			continue
		talk.stop_short()
		talk._greeted = true
		_place(talk.owner.get_node("Errand"))
	while Village.locking:
		await get_tree().process_frame
	await _speak("izrik", "moot_open_less" if Envoys.night == "alone" else "moot_open")
	await _speak("bernhard", "moot_proved" if Envoys.proved else "moot_open")
	await _speak(lead(), "de_env_ask")
	var proof := " (흔적을 내보인다)" if Envoys.has_proof() else " (지난밤을 이야기한다)" if Envoys.night == "saved" else " (내보일 것이 없다)"
	var ask := Ask.put(self, "무엇이라고 말할까", ["함께 살게 해 줍시다." + proof, "돌로 금을 긋고, 장날에만 만납시다.", "떠나게 합시다.", "아무 말도 하지 않는다."])
	ask.chosen.connect(_answer)


## 아직 걸어오는 중이던 사람도 제자리에 세운다
func _place(errand: SettlerErrand) -> void:
	for i in errand.day.size():
		if errand.day[i].get("only", "") == "moot":
			errand._here = true
			errand._scared = 0.0
			errand._stand(i)
			errand._stay = 600.0


## 한 사람이 말을 마칠 때까지 기다린다
func _speak(who: String, topic: String) -> void:
	var talk := talk_of(who) if who else null
	if talk == null or not talk.owner.visible or not talk._lines.has(topic) or talk.harm.is_out():
		return
	_player.face(talk.eyes())
	var done := [false]
	talk._in_talk = true
	talk._say(topic, func() -> void: done[0] = true)
	var left := 30.0
	while not done[0] and left > 0.0 and is_inside_tree():
		left -= get_process_delta_time()
		await get_tree().process_frame
	talk._end_talk()


func _answer(index: int) -> void:
	if _busy:
		return
	_busy = true
	var word: String = ["together", "apart", "away", "none"][index]
	var how := Envoys.outcome(word)
	if word == "together" and how == "apart":
		get_tree().call_group("notice", "tell", "사람들이 서로를 본다. 믿고 싶지만, 믿을 거리가 없다. 누군가 돌로 금을 긋자고 한다.")
		await get_tree().create_timer(2.5).timeout
	await _speak("izrik", "moot_" + how)
	await _speak("bernhard", "moot_" + how)
	Village.black_out({"together": "그날 저녁, 우물가의 상에 의자가 셋 늘었다. 하나는 아주 낮은 의자였다.", "apart": "도르그가 첫 돌을 놓았다. 자로 잰 듯 곧았다.", "away": "해가 지기 전에 강가의 불이 꺼졌다. 재까지 쓸고 갔다."}[how], func() -> void:
		_player.leave_work()
		Envoys.settle(word)
		Day.pass_time(200.0)
		here = null
		queue_free())
