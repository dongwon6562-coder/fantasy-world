class_name PersonHarm
extends Node
## 주민의 다친 몸. 다치면 절뚝이며 집으로 가고, 쓰러지면 얼마 동안 숨이 붙어 있어 살릴 수 있다. 때를 놓치면 죽는다.

const PEOPLE := {"baker": "오토", "neighbor": "마르타", "innkeeper": "브루노", "helga": "헬가", "linet": "리네트", "gunter": "군터", "finn": "핀", "berta": "베르타 할머니", "lothar": "로타르", "gerda": "게르다",
	"hagen": "하겐", "ida": "이다", "niko": "니코", "mina": "미나", "valter": "발터", "elsa": "엘자", "kaspar": "카스파", "till": "틸", "fritz": "프리츠 할아버지", "hilda": "힐다 할머니", "jan": "얀", "klara": "클라라", "lotti": "로티",
	"greta": "그레타", "bea": "베아", "sophie": "소피", "luka": "루카", "samir": "사미르", "isolde": "이졸데", "konrad": "콘라트", "irma": "이르마 할머니",
	"rosa": "로자", "ambros": "암브로스", "mila": "밀라", "egon": "에곤", "oskar": "오스카",
	"adelheid": "아델하이트", "lorenz": "로렌츠", "anni": "아니", "gustav": "구스타프", "luise": "루이제", "joachim": "요아힘", "viola": "비올라", "dorothea": "도로테아", "vinzenz": "빈첸츠", "marco": "마르코", "clemens": "클레멘스", "heinrich": "하인리히", "katharina": "카타리나", "emil": "에밀",
	"izrik": "이즈릭", "pelka": "펠카", "dorg": "도르그", "bernhard": "베른하르트",
	"mathilde": "마틸데", "ruben": "루벤", "richard": "리하르트", "frida": "프리다",
	"johanna": "요한나", "wolfram": "볼프람", "odilia": "오딜리아 할머니", "florian": "플로리안",
	"hauke": "하우케", "jork": "요르크", "wiebke": "비프케", "gesa": "게자",
	"agnes": "아그네스", "roderik": "로데리크", "petra": "페트라", "barbara": "바르바라", "brunhild": "브룬힐트", "alban": "알반", "tamina": "타미나", "oswald": "오스발트", "hartwig": "하르트비히", "benno": "벤노", "gudrun": "구드룬", "walburga": "발부르가", "roswitha": "로스비타", "eckhart": "에크하르트", "alrune": "알루네", "ignaz": "이그나츠", "velten": "벨텐", "bartolo": "바르톨로", "hedwig": "헤트비히", "runhild": "룬힐트", "leopold": "레오폴트", "erika": "에리카", "nadira": "나디라", "bruno": "브루노",
	"griselda": "그리젤다", "valeska": "발레스카", "anselm": "안젤름 할아버지"}
const BLEED := 90.0              ## 쓰러진 뒤 숨이 붙어 있는 시간
const BEG := 13.0                ## 도움을 부르는 사이
const BIND := 2.6                ## 상처를 묶는 시간
const MEND := 0.34               ## 하룻밤에 낫는 만큼
const HIDE := 110.0              ## 다친 뒤 집에 머무는 시간

var state := "well"              ## well 성함, hurt 다침, down 쓰러짐, dead 죽음
var health := 1.0
var grudge := false              ## 플레이어에게 당한 일을 용서하지 않았다
var thankful := false            ## 살려 준 플레이어에게 아직 인사하지 못했다

var _who := ""
var _by := ""                    # 마지막으로 다치게 한 것: player, wolf
var _left := BLEED
var _beg := 5.0
var _day := 0
var _kept := {}
var _ready_to_live := false
var _found := {}                 # 쓰러진 모습을 이미 본 사람
var _look_wait := 1.0
var _binding := false
var _spot: Spot
var _body: PersonBody
var _talk: PersonTalk
var _errand: PersonErrand


static func name_of(who: String) -> String:
	return PEOPLE.get(who, who)


## 아이는 다치지도 죽지도 않는다. 놀라 달아날 뿐이다
static func is_child(who: String) -> bool:
	return Resident.is_known(who) and Resident.spec(who).make.get("child", "") is float


## 받침이 있으면 앞의 조사, 없으면 뒤의 조사를 붙인다
static func with(word: String, closed: String, open: String) -> String:
	return word + (closed if (word.unicode_at(word.length() - 1) - 0xAC00) % 28 > 0 else open)


func setup(who: String, body: PersonBody, talk: PersonTalk) -> void:
	_who = who
	_body = body
	_talk = talk
	_errand = talk.owner.get_node("Errand")
	_day = Day.count
	_spot = Spot.new(Vector3.ZERO, 2.3, _label)
	_spot.top_level = true
	_spot.used.connect(_bind_wound)
	add_child(_spot)
	add_to_group("harm")
	Memory.keep(self, who + "_harm")


func remember() -> Dictionary:
	var at: Vector3 = _talk.owner.global_position
	return {state = state, health = health, grudge = grudge, thankful = thankful, by = _by, left = _left, day = _day, x = at.x, y = at.y, z = at.z, yaw = _body.walk.heading()}


## 하루 일과가 자리를 정한 다음에 덮어쓴다
func recall(kept: Dictionary) -> void:
	_kept = kept


func chest() -> Vector3:
	return _body.chest()


func eyes() -> Vector3:
	return _body.eye_position()


func who() -> String:
	return _who


func owner_node() -> Node3D:
	return _talk.owner


func is_out() -> bool:
	return state in ["down", "dead"]


func _process(delta: float) -> void:
	if not _ready_to_live:
		if _errand.is_set():
			_ready_to_live = true
			_revive()
		return
	if _day != Day.count:
		_mend()
	match state:
		"down":
			_lie_wounded(delta)
		"dead":
			_lie_dead(delta)


func _revive() -> void:
	if Village.graves.has(_who):
		state = "dead"
		_leave_world()
		return
	if _kept.is_empty():
		return
	state = _kept.state
	health = _kept.health
	grudge = _kept.grudge
	thankful = _kept.thankful
	_by = _kept.by
	_left = _kept.left
	_day = int(_kept.day)
	_feel()
	if is_out():
		_drop()
		_body.lifeless = state == "dead"
		_body.walk.stand_at(Vector3(_kept.x, _kept.y + 0.05, _kept.z), _kept.yaw)
		_body.walk.fall_toward(_kept.yaw)
		_body.fall(true)
	_kept = {}


func _feel() -> void:
	_body.hurt = clampf((0.95 - health) / 0.6, 0.0, 1.0)


## 하룻밤을 쉬면 조금씩 낫는다
func _mend() -> void:
	health = minf(health + MEND * maxi(Day.count - _day, 0), 1.0)
	_day = Day.count
	if state == "hurt" and health > 0.9:
		state = "well"
	_feel()


## 다쳤다. by는 player 또는 wolf, from은 맞은 쪽
func hit(amount: float, by: String, from: Vector3) -> void:
	if by == "player" and Duel.is_with(_who):
		return
	if state == "dead" or not _ready_to_live:
		return
	if is_child(_who):
		_spare(by)
		return
	_by = by
	var at := _body.chest()
	var seen: Array = Village.witnesses(at, _who) if by == "player" else []
	if state == "down":
		_die(seen)
		return
	health -= amount
	_feel_blow(from)
	if by == "player":
		grudge = true
		thankful = false
		Bonds.hurt(_who)
		Village.add_news("hurt", _who, seen + [_who])
		if CitizenErrand.is_citizen(_who) and City.is_built():
			City.here.law.charge(false, at)
	if health > 0.03:
		state = "hurt"
		_feel()
		_talk.shout("pain")
		_errand.flee(HIDE)
	else:
		_fall(from)
	for who: String in seen:
		var other: PersonTalk = get_tree().get_first_node_in_group(who)
		other.see_crime("witness", at)


## 아이에게 손을 댔다. 아이는 달아나고, 본 사람과 식구들은 잊지 않는다
func _spare(by: String) -> void:
	if _errand.is_fleeing():
		return
	_talk.stop_short()
	if by == "player":
		_talk.dodge_fire()
		Bonds.shift(_who, -4.0)
		for one: String in Ties.family(_who):
			Bonds.shift(one, -4.0)
		for who: String in Village.witnesses(_body.chest(), _who):
			get_tree().get_first_node_in_group(who).see_crime("witness", _body.chest())
	_errand.flee(HIDE)


func _feel_blow(_from: Vector3) -> void:
	_talk.stop_short()
	_body.gesture("startle")


func _fall(from: Vector3) -> void:
	state = "down"
	health = 0.0
	_left = BLEED
	_beg = 4.0
	_found = {}
	_feel()
	_drop()
	var way: Vector3 = from - _talk.owner.global_position
	var yaw := _body.walk.clear_way(atan2(way.x, way.z))
	_body.walk.fall_toward(yaw)
	_body.fall()
	_talk.shout("pain")
	_tell("%s 쓰러졌다. 아직 숨이 붙어 있다." % with(name_of(_who), "이", "가"))


## 일과와 대화에서 빠진다
func _drop() -> void:
	_errand.lie_down()
	_talk.fall_silent()
	_talk.owner.get_node("Solid/Shape").set_deferred("disabled", true)


func _lie_wounded(delta: float) -> void:
	_spot.global_position = _body.chest()
	_left -= delta
	_beg -= delta
	if _beg <= 0.0:
		_beg = BEG * randf_range(0.8, 1.3)
		_talk.shout("beg")
	if _left <= 0.0 and not _binding:
		_die(Village.who_knows("hurt", _who) if _by == "player" else [])
	else:
		_be_found(delta)


func _die(seen: Array) -> void:
	state = "dead"
	_left = 0.0
	_body.hush()
	_body.lifeless = true
	_found = {}
	if _by == "player":
		Village.add_news("kill", _who, seen.filter(func(who: String) -> bool: return who != _who))
		if CitizenErrand.is_citizen(_who) and City.is_built():
			City.here.law.charge(true, _body.chest())
	Village.add_news("death", _who, seen.filter(func(who: String) -> bool: return who != _who))
	for who: String in seen:
		if Village.is_well(who) and who != _who:
			(get_tree().get_first_node_in_group(who) as PersonTalk).see_crime("murder", _body.chest())
	_tell("%s 숨이 멎었다." % (name_of(_who) + "의"))


func _lie_dead(delta: float) -> void:
	if Village.graves.has(_who):
		return
	_spot.global_position = _body.chest()
	_be_found(delta)
	# 날이 밝으면 이웃들이 거둔다. 바로 눈앞에서 사라지지는 않는다
	var died: Array = Village.news.filter(func(item: Dictionary) -> bool: return item.kind == "death" and item.whom == _who)
	if (died.is_empty() or int(died[0].day) != Day.count) and _errand._is_unseen(_body.chest()):
		Village.add_news("death", _who, [])
		for item in died:
			Village.tell_all(item)
		_leave_world()
		Village.bury(_who)


func _leave_world() -> void:
	_drop()
	_talk.owner.visible = false
	_spot.global_position = Vector3(0, -50, 0)


## 지나가던 사람이 쓰러진 사람을 본다
func _be_found(delta: float) -> void:
	_look_wait -= delta
	if _look_wait > 0.0:
		return
	_look_wait = 1.0
	for who: String in Village.witnesses(_body.chest(), _who):
		var other: PersonTalk = get_tree().get_first_node_in_group(who)
		if _found.has(who) or other.eyes().distance_to(_body.chest()) > 8.0:
			continue
		_found[who] = true
		if state == "dead":
			Village.add_news("death", _who, [who])
			other.see_crime("", _body.chest())


func _label() -> String:
	if _binding:
		return ""
	return "상처 묶어 주기" if state == "down" else "살펴보기" if state == "dead" and not Village.graves.has(_who) else ""


func _bind_wound() -> void:
	if state == "dead":
		_tell("%s 숨을 쉬지 않는다." % with(name_of(_who), "은", "는"))
		return
	if _binding or state != "down":
		return
	_binding = true
	_tell("옷자락을 찢어 상처를 묶는다.")
	var player := get_tree().get_first_node_in_group("player")
	player.kneel(_body.chest(), BIND)
	await get_tree().create_timer(BIND).timeout
	_binding = false
	if state != "down" or not is_inside_tree():
		return
	if player.global_position.distance_to(_body.chest()) > 3.6:
		_tell("너무 멀어졌다. 상처를 다 묶지 못했다.")
		return
	_get_up()


## 쉬는 동안 저절로 아문다
func ease(amount: float) -> void:
	if state == "hurt" or health < 1.0 and not is_out():
		health = minf(health + amount, 1.0)
		if state == "hurt" and health > 0.9:
			state = "well"
		_feel()


## 치유 마법을 받았다. 쓰러졌으면 일어나고, 다쳤으면 낫는다. 한 번 고맙다고 하면 지난 원망도 풀린다
func mend_by_magic(power: float) -> void:
	if state == "down":
		_get_up(0.55 * power)
		return
	if state != "hurt":
		return
	health = minf(health + 0.6 * power, 1.0)
	_feel()
	if health > 0.9:
		state = "well"
	Bonds.shift(_who, 1.5)
	_talk.thank_for_magic()


func _get_up(much := 0.3) -> void:
	state = "hurt"
	health = minf(much, 1.0)
	_feel()
	_body.rise()
	_body.walk.rise()
	if not grudge:
		thankful = true
		Bonds.save(_who)
		Village.add_news("saved", _who, [_who])
	_tell("피가 멎었다. %s 눈을 떴다." % with(name_of(_who), "이", "가"))
	await get_tree().create_timer(PersonBody.RISE_TIME + 0.2).timeout
	if state != "hurt" or not is_inside_tree():
		return
	_talk.owner.get_node("Solid/Shape").set_deferred("disabled", false)
	_talk.speak_again()
	_errand.get_up()
	if thankful:
		thankful = false
		_talk.thank()
	else:
		_errand.flee(HIDE)


func _tell(words: String) -> void:
	get_tree().call_group("notice", "tell", words)
