class_name Duel
extends Node3D
## 떠돌이 검객 발레스카와 겨루기. 먼저 셋을 맞히는 쪽이 이긴다. 죽지 않고, 내 상처는 어느 선에서 멈춘다.
## 겨루는 동안에는 발레스카의 곁에 붙어 몬스터처럼 칼에 응한다(blade.gd의 "beasts"). 이길 때마다 한 단계 세진다.

signal over(won: bool)

const TOUCHES := 3
const FAR := 17.0                ## 이만큼 멀어지면 그만둔 것으로 친다
## 단계마다: reach 닿는 거리, pause 휘두르고 쉬는 사이, guard 막아 낼 가능성, step 다가오는 빠르기, sting 맞았을 때 깎이는 만큼, chain 이어서 한 번 더 휘두를 가능성
const STAGES := [
	{level = 14, reach = 1.75, pause = [1.3, 2.1], guard = 0.25, step = 2.5, sting = 0.10, chain = 0.10},
	{level = 24, reach = 1.85, pause = [0.9, 1.6], guard = 0.42, step = 3.0, sting = 0.12, chain = 0.35},
	{level = 36, reach = 1.95, pause = [0.6, 1.2], guard = 0.55, step = 3.4, sting = 0.14, chain = 0.60},
]
const MOVES := ["chop", "sweep", "thrust"]

static var now: Duel

var who := ""
var stage := 0
var mine := 0                    ## 내가 맞힌 수
var theirs := 0
var last_by := ""
var state := "ready"             ## ready 마주 섬, fight 겨룸, done 끝남

var _k: Dictionary
var _talk: PersonTalk
var _me: Node3D
var _body: PersonBody
var _fighter: Fighter
var _player: Node3D
var _wait := 1.6
var _open := 0.0                 # 비틀거려 막지 못하는 시간
var _safe := 0.0                 # 한 번 맞은 다음 다시 셀 때까지
var _think := 0.0
var _side := 1.0
var _time := 0.0
var _was := 1.0


static func start(talk: PersonTalk, fighter: Fighter, step: int) -> Duel:
	var made := Duel.new()
	made._talk = talk
	made._me = talk.owner
	made._fighter = fighter
	made.stage = clampi(step, 0, STAGES.size() - 1)
	made.who = talk.owner.who
	talk.owner.add_child(made)
	return made


## 이 사람과 겨루는 중인가. 칼이 닿아도 다친 것으로 치지 않는다
static func is_with(someone: String) -> bool:
	return is_instance_valid(now) and now.who == someone


func _ready() -> void:
	now = self
	add_to_group("beasts")
	_k = STAGES[stage]
	_body = _talk.body()
	_player = get_tree().get_first_node_in_group("player")
	_me.get_node("Errand").set_process(false)
	_body.walk.get_up()
	_body.rest_hands = {}
	_fighter.idle_hands = false
	_fighter.drawn = true
	_fighter.struck.connect(_on_struck)
	_body.always_seen = true


func _exit_tree() -> void:
	if now == self:
		now = null


# ---------------------------------------------------------------- 몬스터처럼 응하는 것
func chest() -> Vector3:
	return global_position + Vector3(0, 1.2, 0)


func girth() -> float:
	return 0.34


func might() -> float:
	return 1.2 + 0.5 * stage


func is_hunting() -> bool:
	return state != "done"


func is_out() -> bool:
	return state == "done"


func is_open() -> bool:
	return _open > 0.0


func wind_at() -> Vector3:
	return chest()


func _ahead() -> Vector3:
	return _me.global_basis.z


func cut(from: Vector3, power: float, heavy: bool) -> bool:
	if state != "fight" or _safe > 0.0:
		return false
	var busy := _fighter.is_swinging()
	if _open <= 0.0 and randf() < _k.guard * (0.35 if busy else 1.0) * (0.6 if heavy else 1.0):
		_fighter.block()
		_fighter.play("res://guild/sounds/block_%d.ogg" % randi_range(1, 3), 2.0)
		_fighter.stagger(from, 0.2)
		_slide_from(from, 1.3)
		_wait = minf(_wait, 0.45)
		return false
	mine += 1
	_safe = 0.9
	_open = 0.0
	_fighter.stagger(from, 1.0)
	_slide_from(from, 2.6)
	_wait = maxf(_wait, 0.9)
	Skill.practise(Handling.of(Gear.worn.sword).art, 2.0 + stage, self)
	_count()
	return power > 0.0


func parried() -> void:
	_fighter.stagger(_player.global_position, 1.0)
	_open = 1.5
	_wait = 1.7


func shoved(from: Vector3, power: float) -> void:
	_slide_from(from, 2.4 * power)
	_fighter.stagger(from, 0.7)
	_open = maxf(_open, 0.8)


func blow(from: Vector3, power: float) -> void:
	_slide_from(from, 2.8 * power)
	_open = maxf(_open, 0.6)


func burn(from: Vector3, _fire := true) -> void:
	cut(from, 1.0, true)


func _slide_from(from: Vector3, fast: float) -> void:
	_body.walk.slide = ((_me.global_position - from) * Vector3(1, 0, 1)).normalized() * fast


# ---------------------------------------------------------------- 겨루기
func _process(delta: float) -> void:
	if _player == null or state == "done":
		return
	_time += delta
	_safe -= delta
	_open -= delta
	_wait -= delta
	_think -= delta
	var walk := _body.walk
	var gap: Vector3 = (_player.global_position - _me.global_position) * Vector3(1, 0, 1)
	var away := gap.length()
	if _talk.harm.is_out() or _player.wounds.fallen or away > FAR or Village.locking or _player.riding.is_on():
		_finish(false, true)
		return
	if state == "ready":
		walk.face(_player.global_position)
		if away < 2.6:                   # 한 걸음 물러서서 자리를 잡는다
			walk.slide = walk.slide.lerp(-gap.normalized() * 1.5, 1.0 - exp(-6.0 * delta))
		if _time > 1.6 and _fighter.is_ready():
			state = "fight"
			_was = _player.wounds.health
			_tell("먼저 셋을 맞히면 이긴다.")
		return
	_body.looking = true
	_body.target = _player.eye_position()
	if _open > 0.0:
		walk.stop()
		return
	if away > _k.reach:
		if _fighter.is_swinging():
			walk.face(_player.global_position)
			walk.slide = walk.slide.lerp(gap.normalized() * 1.7, 1.0 - exp(-8.0 * delta))
		elif _think <= 0.0:
			_think = 0.2
			walk.speed = clampf(away * 1.2, 1.4, _k.step)
			walk.go([_player.global_position - gap.normalized() * (_k.reach - 0.25)] as Array[Vector3])
		return
	walk.stop()
	walk.face(_player.global_position)
	if _wait <= 0.0 and _fighter.is_ready() and not _fighter.is_swinging() and absf(angle_difference(walk.heading(), atan2(gap.x, gap.z))) < 0.5:
		_wait = randf_range(_k.pause[0], _k.pause[1]) + 0.9
		_side = 1.0 if randf() < 0.5 else -1.0
		_swing()
	elif not _fighter.is_swinging():
		var out := gap.normalized()
		walk.slide = walk.slide.lerp(out.cross(Vector3.UP) * _side * 0.55 + out * clampf(away - _k.reach * 0.85, -0.7, 0.6), 1.0 - exp(-7.0 * delta))


func _swing() -> void:
	_fighter.swing(MOVES.pick_random())
	_fighter.play("res://guild/sounds/swing_%d.ogg" % randi_range(1, 3), -4.0)


func _on_struck() -> void:
	if state != "fight" or _player.wounds.fallen:
		return
	var gap: Vector3 = (_player.global_position - _me.global_position) * Vector3(1, 0, 1)
	if gap.length() > _k.reach + 0.25 or absf(angle_difference(_body.walk.heading(), atan2(gap.x, gap.z))) > 0.7:
		return
	var before: float = _player.wounds.health
	_player.wounds.hurt(_k.sting, chest(), "duel", self)
	if _player.wounds.health < before - 0.02:
		theirs += 1
		_count()
	elif _open <= 0.0 and randf() < _k.chain:
		_wait = 0.25


func _count() -> void:
	Input.vibrate_handheld(40)
	_tell("맞힌 수  나 %d, 발레스카 %d" % [mine, theirs])
	if mine >= TOUCHES or theirs >= TOUCHES:
		_finish(mine >= TOUCHES)


func _finish(won: bool, broken := false) -> void:
	state = "done"
	remove_from_group("beasts")
	_fighter.drawn = false
	_body.walk.stop()
	_body.looking = false
	_body.always_seen = false
	_me.get_node("Errand").set_process(true)
	if not broken:
		_player.wounds.health = maxf(_player.wounds.health, minf(_was, 0.6))      # 겨룬 상처는 얕다
		get_tree().call_group("blade", "sheathe")
		over.emit(won)
	queue_free()


func _tell(words: String) -> void:
	get_tree().call_group("notice", "tell", words)
