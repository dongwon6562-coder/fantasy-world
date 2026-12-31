class_name Boars
extends Node3D
## 멧돼지 골짜기의 멧돼지 두 무리. 플레이어가 다가오면 꺼내 놓고, 잡힌 자리에는 며칠 뒤에 다시 들어온다.

const COME := 78.0
const GONE := 100.0
const RETURNS := 5
const PLACES := [[Vector2(1828, 552), false], [Vector2(1838, 562), true], [Vector2(1822, 566), true], [Vector2(1858, 590), false], [Vector2(1866, 580), true]]

var killed := {}                 ## 자리: 잡힌 날
var _out := {}
var _wait := 0.0
var _ahead: Ahead


func _ready() -> void:
	name = "Boars"
	Memory.keep(self, "boars")


func remember() -> Dictionary:
	return {killed = killed.duplicate()}


func recall(kept: Dictionary) -> void:
	killed = {}
	for key: String in kept.get("killed", {}):
		killed[key] = int(kept.killed[key])
	_put_away()


func _put_away() -> void:
	for one: Variant in _out.values():
		if is_instance_valid(one):
			one.queue_free()
	_out.clear()
	_ahead = null


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 0.4
	var player: Node3D = get_tree().get_first_node_in_group("player")
	if player == null:
		return
	var away := Vector2(player.global_position.x, player.global_position.z).distance_to(Vector2(1842, 568))
	if away > GONE or Indoors.now() != "":
		_put_away()
		return
	if away > COME:
		return
	if _ahead == null:
		_ahead = Ahead.new(PackedStringArray(["res://beasts/models/tusker.glb", "res://beasts/textures/fur.webp"]))
	if not _ahead.is_ready():
		return
	for i in PLACES.size():
		var key := str(i)
		if _out.has(key) or killed.has(key) and Day.count - killed[key] < RETURNS:
			continue
		var one := Boar.new()
		one.id = i
		one.sow = PLACES[i][1]
		one.hp = 9.0 if one.sow else 14.0
		one.home = Wilds.on(PLACES[i][0].x, PLACES[i][0].y)
		one.pack = self
		_out[key] = one
		add_child(one)
		return


## 하나가 놀라면 곁의 것도 고개를 든다
func warn(who: Boar) -> void:
	for one: Variant in _out.values():
		if is_instance_valid(one) and one != who and one.state in ["root", "walk"] and one.global_position.distance_to(who.global_position) < 16.0:
			one._begin("watch", randf_range(2.0, 3.6))


func lost(who: Boar) -> void:
	killed[str(who.id)] = Day.count
