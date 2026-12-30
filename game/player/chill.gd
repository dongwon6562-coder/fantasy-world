class_name Chill
extends Node3D
## 짐승과 몬스터에게 스민 냉기. 다 차면 그대로 얼어붙어 움직이지 못한다. 약한 것은 오래, 센 것은 잠깐 얼고 한동안 다시 얼지 않는다.
## 얼어붙은 것을 치면 얼음이 깨지며 더 깊이 베인다. 상대에 붙어 있고, 상대가 멈춘 동안에도 스스로 흐른다.

const WARMS := 0.16              ## 1초에 풀리는 만큼
const WEAK_TIME := 3.6
const STRONG_TIME := 1.5
const STRONG := 0.85             ## 몸이 이보다 크면 센 상대다
const REST := [4.0, 9.0]         ## 한 번 언 뒤 다시 얼 때까지: 약한 것, 센 것
const SHATTER := 1.9             ## 얼어붙은 상대를 칠 때 더해지는 세기
const LAZY := ["dead", "down", "gone", "sleep", "still", "ridden"]

var _beast: Node3D
var _cold := 0.0
var _left := 0.0                 # 얼어 있을 시간
var _rest := 0.0
var _seen := 0.0                 # 몸에 보이는 서리
var _coat := ShaderMaterial.new()
var _dressed: Array[GeometryInstance3D] = []
var _voice := AudioStreamPlayer3D.new()
var _shards := CPUParticles3D.new()


## 상대에게 냉기를 불어넣는다. 이번에 얼어붙었으면 참
static func touch(beast: Node3D, much: float) -> bool:
	if beast.has_method("is_frostborn"):      # 얼음에서 난 것은 얼지 않는다
		beast.is_frostborn()
		return false
	if str(beast.get("state")) in LAZY or beast.has_method("is_flying") and beast.is_flying():
		return false
	var mine: Chill = beast.get_node_or_null("Chill")
	if mine == null:
		mine = Chill.new()
		mine.name = "Chill"
		beast.add_child(mine)
	Arts.fill(Skill.gift("cast") * minf(much, 1.0))
	return mine._take(much * (1.0 + Skill.gift("ice")))


static func is_frozen(beast: Node) -> bool:
	var mine: Chill = beast.get_node_or_null("Chill")
	return mine != null and mine._left > 0.0


## 얼어붙은 상대를 쳤다. 얼음을 깨고, 얼마나 더 깊이 베이는지 돌려준다
static func crack(beast: Node) -> float:
	if not is_frozen(beast):
		return 1.0
	(beast.get_node("Chill") as Chill)._break()
	return SHATTER


func _ready() -> void:
	_beast = get_parent()
	process_mode = Node.PROCESS_MODE_ALWAYS
	_coat.shader = load("res://player/frost_coat.gdshader")
	for body: Node in _beast.find_children("*", "CollisionObject3D", true, false):      # 얼어 있는 동안에도 부딪혀야 한다
		body.disable_mode = CollisionObject3D.DISABLE_MODE_KEEP_ACTIVE
	_voice.unit_size = 7.0
	_voice.max_distance = 50.0
	_voice.top_level = true
	add_child(_voice)
	_shards.top_level = true
	IceSpell.shape_shards(_shards, 38, 3.4)
	add_child(_shards)


func _is_strong() -> bool:
	return _beast.girth() > STRONG


func _take(much: float) -> bool:
	if _left > 0.0:
		return false
	_cold = minf(_cold + much * (0.35 if _rest > 0.0 else 1.0), 1.0)
	if _cold < 1.0 or _rest > 0.0:
		return false
	_left = (STRONG_TIME if _is_strong() else WEAK_TIME) * lerpf(1.0, Magic.ease_of("ice"), 0.6) * (1.4 if Magic.can("ice", 3) else 1.0)
	_beast.process_mode = Node.PROCESS_MODE_DISABLED
	_say("ice_freeze")
	return true


func _break() -> void:
	_thaw()
	_say("ice_break")
	_shards.global_position = _beast.chest()
	_shards.restart()


func _thaw() -> void:
	_left = 0.0
	_cold = 0.3
	_rest = REST[int(_is_strong())]
	_beast.process_mode = Node.PROCESS_MODE_INHERIT


func _process(delta: float) -> void:
	_rest = maxf(_rest - delta, 0.0)
	if _left > 0.0:
		_left -= delta
		if _left <= 0.0 or not _beast.visible:
			_thaw()
	else:
		_cold = maxf(_cold - WARMS * delta, 0.0)
	_seen = move_toward(_seen, 1.0 if _left > 0.0 else _cold * 0.5, delta * (5.0 if _left > 0.0 else 0.8))
	_coat.set_shader_parameter("cold", _seen)
	if _seen > 0.01 and _dressed.is_empty():
		for mesh: GeometryInstance3D in _beast.find_children("*", "MeshInstance3D", true, false):
			if mesh.material_overlay == null and not is_ancestor_of(mesh):
				mesh.material_overlay = _coat
				_dressed.append(mesh)
	elif _seen <= 0.01 and _cold <= 0.0:
		for mesh in _dressed:
			if is_instance_valid(mesh):
				mesh.material_overlay = null
		_dressed.clear()


func _say(sound: String) -> void:
	_voice.global_position = _beast.chest()
	_voice.stream = load("res://player/%s.ogg" % sound)
	_voice.pitch_scale = randf_range(0.94, 1.06)
	_voice.play()
