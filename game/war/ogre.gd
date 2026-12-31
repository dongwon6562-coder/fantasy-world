class_name Ogre
extends Brute
## 오우거. 옛 싸움터를 뒤져 주운 방패를 배에 두르고 통나무를 휘두른다. 말은 못 하고 배가 고플 뿐이다.
## 배는 방패에 막혀 얕게 들어간다. 다리를 치면 무릎을 꿇고, 그때 머리가 낮아진다. 멀리 있으면 바위를 던진다.

const STATS := {hp = 78.0, sight = 24.0, near = 7.0, walk = 0.8, run = 2.5, reach = 3.45, hurt = {"chop": 0.50, "sweep": 0.42, "pound": 0.42, "ram": 0.46, "throw": 0.30}, pause = [0.7, 1.7], poise = 7.5, daze = 1.8,
	girth = 0.95, tall = 1.90, height = 3.05, push = 0.7, ring = 4.4}
const HURL := [8.0, 20.0]        ## 바위를 던지는 거리
const BELLY := 0.55              ## 배의 방패에 걸리면 이만큼만 들어간다
const HEAD := 1.5                ## 무릎을 꿇었을 때 머리를 맞으면

var _hurl_wait := randf_range(2.0, 5.0)
var _rang := false


func _init() -> void:
	super("troll")
	_k = _k.duplicate(true)
	_k.merge(STATS, true)
	hp = _k.hp
	name = "Ogre"


func _make_body() -> GoblinBody:
	return OgreBody.new()


func title() -> String:
	return "ogre"


func might() -> float:
	return 3.2


func made_of() -> String:
	return "iron" if _rang else "flesh"


func setup(weapon: String, look: float, at: Vector3, yaw: float) -> void:
	super(weapon, look, at, yaw)
	body._voice.pitch_scale = 0.80


func _press(delta: float, way: Vector3, away: float) -> void:
	_hurl_wait -= delta
	if _hurl_wait < 0.0 and away > HURL[0] and away < HURL[1] and absf(_off(way)) < 0.35 and _can_see():
		_hurl_wait = randf_range(6.0, 10.0)
		_attack("throw")
		return
	super(delta, way, away)


func _throw() -> void:
	var stone := ThrownStone.new()
	get_parent().add_child(stone)
	stone.wide = 0.62
	stone.fly(body.palm(), _mark_eye() - Vector3(0, 0.5, 0) + _lead(), _k.hurt.throw, self, _player)
	stone.scale = Vector3.ONE * OgreBody.ROCK
	_say("bark", 3.0)


## 달아나는 쪽을 조금 앞질러 던진다
func _lead() -> Vector3:
	return _player.velocity * Vector3(1, 0, 1) * (_gap().length() / ThrownStone.FAST) * 0.4 if _prey == null else Vector3.ZERO


func cut(from: Vector3, power: float, heavy: bool) -> bool:
	_rang = _part == "body" and state not in ["daze", "down", "dead"] and absf(_off(_flat(from - global_position))) < 0.9
	if _rang:
		power *= BELLY
	elif _part == "head" and body.kneel > 0.5:
		power *= HEAD
	return super(from, power, heavy)


func _search() -> void:
	_searched = true
	Gear.gain({"hide": 4, "scrap": randi_range(5, 8)})
	Purse.gain(randi_range(12, 18))
	get_tree().call_group("notice", "tell", "가죽 주머니에서 옛 동전과 꺾인 칼자루가 쏟아졌다. 싸움터에서 주워 모은 것이다.")
