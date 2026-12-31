class_name CrowdBody
extends Node3D
## 플레이어 곁에 온 사람을 대신하는 진짜 몸. 눈을 깜빡이고, 플레이어를 쳐다보고, 발을 땅에 딛고, 말을 건다.
## 몸은 모습마다 하나둘씩 만들어 두고, 인파(Crowd)가 가장 가까운 사람들에게 돌아가며 입힌다.

const SEEN := 3.4                ## 이만큼 가까우면 가끔 쳐다본다
## 사람마다 서 있는 버릇이 다르다. 빈 이름은 팔을 늘어뜨린다
const HABITS: Array = [["cross", "cross", ""], ["hip", "belt", ""], ["clasp", "clasp", "hip"], ["behind", "behind", ""], ["belt", "cross"], ["belt", "belt", "clasp"], ["hip", "hip", "behind"], ["clasp", "cross", ""]]
const BUILD: Array[String] = ["be_nose", "be_jaw", "be_gaunt", "be_brow"]      ## art/people/bones.py의 VARY
const MOUTH := "aeiouaeaoieauieoa"

var look := 0
var walker: Crowd.Walker         ## 지금 대신하는 사람
var person: PersonBody

var _figure: Node3D
var _cloths: Array = []          # [재질, 옷의 종류, 본디 빛깔, 본디 얼룩 빛깔]
var _hairs: Array = []           # [재질, 본디 세 빛깔]
var _skins: Array = []           # [재질, 본디 살빛]
var _extras: Array = []          # [몸에 두르거나 멘 것, 그 종류]
var _voice := AudioStreamPlayer3D.new()
var _doing := -1
var _lute: CityLute              # 류트를 타는 사람만 갖는다
var _act_in := 0.0
var _glance := 0.0
var _wall := StaticBody3D.new()  # 플레이어가 몸을 뚫고 지나가지 못하게 한다


func _init(which: int) -> void:
	look = which


func _ready() -> void:
	var who := Crowd.LOOKS[look]
	_figure = load("res://people/models/%s.glb" % who).instantiate()
	_figure.name = "Model"
	add_child(_figure)
	PersonLook.dress(_figure, who)
	var vested := _figure.find_child("cloth__vest", true, false) != null or _figure.find_child("steel__cuirass", true, false) != null
	var own := {}
	for node: MeshInstance3D in _figure.find_children("*", "MeshInstance3D", true, false):
		node.layers |= 2
		node.visibility_range_end = 16.0
		var kind := _kind(String(node.name), vested)
		if kind >= 6:
			_extras.append([node, kind])
		if not node.material_override is ShaderMaterial or kind == 0 and not (node.name.begins_with("skin") or node.name.begins_with("leather")):
			continue
		if not own.has(node.material_override):
			var mine: ShaderMaterial = node.material_override.duplicate()
			own[node.material_override] = mine
			if kind == 0 and node.name.begins_with("skin"):
				_skins.append([mine, mine.get_shader_parameter("tint") if mine.get_shader_parameter("tint") != null else Vector3(0.86, 0.85, 0.83)])
			elif kind == 1:
				_hairs.append([mine, [mine.get_shader_parameter("dark"), mine.get_shader_parameter("bright"), mine.get_shader_parameter("grey")]])
			else:
				_cloths.append([mine, kind, mine.get_shader_parameter("tint"), mine.get_shader_parameter("stain")])
		node.material_override = own[node.material_override]
	PersonLook.lighten(_figure, who)
	for extra: Array in _extras.duplicate():      # 멀리서 대신 그리는 것도 함께 감춘다
		var twin := _figure.find_child("far_" + extra[0].name, true, false)
		if twin != null:
			_extras.append([twin, extra[1]])
	var whole := _figure.find_child("whole", true, false)
	if whole:
		whole.queue_free()
	add_child(_voice)
	_voice.unit_size = 4.0
	_voice.max_distance = 18.0
	person = PersonBody.new()
	add_child(person)
	person.owner = self
	person.setup(_figure, _voice, who, true)
	person.ease = Resident.spec(who).make.get("lids", 0.15)
	person.walk.led = true
	var shape := CollisionShape3D.new()
	var tube := CapsuleShape3D.new()
	tube.radius = 0.24
	tube.height = 1.7
	shape.shape = tube
	shape.position.y = 0.9
	_wall.add_child(shape)
	_wall.collision_layer = 1
	add_child(_wall)
	rest()


## 0 물들이지 않음, 1 머리, 2 큰 옷, 3 다른 옷, 4 흰 천, 6 두건과 숄, 7 가방, 8 가방의 끈. art/light/light.gd의 PARTS와 같다
func _kind(name: String, vested: bool) -> int:
	if name.begins_with("hair"):
		return 1
	if name in ["cloth__hood", "cloth__shawl"]:
		return 6
	if name in ["cloth__satchel", "leather__satchelstrap"]:
		return 7 if name == "cloth__satchel" else 8
	if name in ["cloth__shirt", "cloth__tunic"]:
		return 3 if vested else 2
	if name in ["cloth__skirt", "cloth__gown", "cloth__vest"]:
		return 2
	if name in ["cloth__trousers", "cloth__hat"]:
		return 3
	return 4 if name.begins_with("cloth") else 0


## 아무도 대신하지 않는 동안
func rest() -> void:
	if walker:
		walker.body = null
	walker = null
	if _lute != null:
		_lute.hush()
	visible = false
	process_mode = Node.PROCESS_MODE_DISABLED
	position.y = -60.0


## 그 사람이 된다. 걷던 사람은 걷던 걸음 그대로 잇는다
func become(one: Crowd.Walker, stride: float) -> void:
	walker = one
	one.body = self
	scale = Vector3.ONE * one.size
	visible = true
	process_mode = Node.PROCESS_MODE_INHERIT
	for extra: Array in _extras:
		extra[0].visible = Crowd.wears(one.mark, extra[1])
	for skin: Array in _skins:
		skin[0].set_shader_parameter("tint", skin[1] * Crowd.dye(one.mark, 0))
		skin[0].set_shader_parameter("normal_depth", lerpf(1.7, 3.3, fmod(one.mark * 29.3, 1.0)))      # 주름과 잡티의 깊이
		skin[0].set_shader_parameter("relief", lerpf(0.7, 1.35, fmod(one.mark * 53.9, 1.0)))
	for i in BUILD.size():      # 같은 모습이라도 코와 턱과 볼이 저마다 다르다
		person.build[BUILD[i]] = lerpf(-0.6, 0.6, fmod(one.mark * [37.7, 61.3, 83.9, 97.1][i], 1.0)) if one.mark > 0.0 else 0.0
	person.habits = HABITS[int(fmod(one.mark * 41.3, 1.0) * (HABITS.size() - 0.001))].duplicate()
	if Resident.spec(Crowd.LOOKS[look]).make.sex == "woman":
		person.habits = person.habits.map(func(habit: String) -> String: return "clasp" if habit == "belt" else habit)
	for cloth: Array in _cloths:
		cloth[0].set_shader_parameter("mud", 0.75 * fmod(one.mark * 11.3, 1.0))
		if cloth[1] == 0 or cloth[1] == 8:
			continue
		cloth[0].set_shader_parameter("faded", 0.15 + 0.6 * fmod(one.mark * 19.7, 1.0))
		var dye := Crowd.dye(one.mark, cloth[1])
		cloth[0].set_shader_parameter("tint", Crowd.blend(cloth[2], dye))
		if cloth[3] != null:
			cloth[0].set_shader_parameter("stain", Crowd.blend(cloth[3], dye))
	var tone := Crowd.hair(one.mark)
	for hair: Array in _hairs:
		for i in 3:
			if hair[1][i] != null:
				var c: Variant = hair[1][i]
				hair[0].set_shader_parameter(["dark", "bright", "grey"][i], Color(c.r * sqrt(tone.x), c.g * sqrt(tone.y), c.b * sqrt(tone.z)) if c is Color else c * tone)
	person.take_stance(Crowd.stance(Crowd.LOOKS[look], one.clip))
	person.hush()
	person.looking = false
	person.feel = ""
	person.cheer = 0.0
	person.rest_hands = {}
	person.hurt = clampf(one.wounds, 0.0, 0.8)
	person.lifeless = one.fallen and one.bleed <= 0.0
	person.fallen = false
	person.walk.sitting = 0.0
	person.walk.stand_at(Vector3(one.at.x, one.high, one.at.y), one.yaw)
	if one.fallen:
		person.walk.fall_toward(one.yaw)
		person.fall(true)
	_wall.collision_layer = 0 if one.fallen else 1
	_doing = -1
	if one.clip == Crowd.WALK and one.speed > 0.3:
		person.walk.join_stride(one.time / 24.0, one.speed, stride * 0.5)
	for node: MeshInstance3D in _figure.find_children("*", "MeshInstance3D", true, false):
		node.visibility_range_end = Crowd.STAR_TO + 2.0 if one.star or one.clear else 16.0
	if one.star and _lute == null:
		_lute = CityLute.new()
		add_child(_lute)
		_lute.setup(person, null)
		_lute.rested.connect(get_parent().applaud)
	if _lute != null:
		_lute.visible = one.star
		_lute.process_mode = Node.PROCESS_MODE_INHERIT if one.star else Node.PROCESS_MODE_DISABLED
		_lute.show_lute(one.star)
	_follow(true)


func drop(from: Vector3) -> void:
	var way := from - global_position
	walker.yaw = person.walk.clear_way(atan2(way.x, way.z))
	person.hush()
	person.walk.fall_toward(walker.yaw)
	person.fall()
	_wall.collision_layer = 0


func die() -> void:
	person.hush()
	person.lifeless = true


func get_up() -> void:
	person.rise()
	person.walk.rise()
	person.hurt = 0.7
	_wall.collision_layer = 1


func _follow(at_once: bool) -> void:
	if walker.fallen or person.is_lying():
		return
	if not person.walk.is_seated():
		person.walk.lead(Vector3(walker.at.x, walker.high, walker.at.y), walker.yaw, walker.speed)
	if walker.clip == _doing:
		return
	if _doing == Crowd.SIT:
		person.walk.get_up()
		person.rest_hands = {}
	_doing = walker.clip
	_act_in = randf_range(0.2, 1.4)
	person.song_at = -1.0
	match _doing:
		Crowd.SIT:
			var face := _facing()
			var back := Vector2(sin(face), cos(face)) * 0.42
			person.walk.sit(Vector3(walker.at.x - back.x, walker.high, walker.at.y - back.y), face, 0.46, at_once)
			person.rest_hands = {"left": {at = Vector3(0.12, 0.60, -0.02), along = Vector3(-0.2, 0.05, 1), much = 1.0, fist = 0.2}, "right": {at = Vector3(-0.12, 0.60, -0.02), along = Vector3(0.2, 0.05, 1), much = 1.0, fist = 0.2}}
		Crowd.TALK:
			person.feel = ["", "joy", "care", "doubt", "proud", "laugh"].pick_random()
			_babble()
		Crowd.LISTEN:
			person.feel = ""
			person.listen(["joy", "", "surprise", "doubt", "laugh"].pick_random(), 8.0)
		_:
			person.feel = ""


## 목소리는 웅성거림에 묻히고 입만 움직인다
func _babble() -> void:
	var shape := ""
	var open := ""
	for word in randi_range(5, 12):
		for i in randi_range(5, 11):
			var sound := MOUTH[randi() % MOUTH.length()]
			for k in 3:
				shape += sound
				open += str(clampi([3, 7, 4][k] + randi_range(-2, 2), 0, 9))
		var gap := randi_range(3, 9)
		shape += "a".repeat(gap)
		open += "0".repeat(gap)
	person.sing({shape = shape, open = open})


## 막 자리를 뜨는 사람은 보는 쪽(face)이 없다(NAN). 그대로 쓰면 뼈가 모두 셀 수 없는 수가 되어 몸이 사라진다
func _facing() -> float:
	return walker.yaw if is_nan(walker.face) else walker.face


func _process(delta: float) -> void:
	if walker == null:
		return
	_follow(false)
	var player: Node3D = get_tree().get_first_node_in_group("player")
	if player == null:
		return
	var eye: Vector3 = player.eye_position()
	var away := global_position.distance_to(eye)
	var face := _facing()
	_glance -= delta
	if walker.chat > 0.0:
		person.looking = true
		person.target = eye
	elif away < SEEN and _glance < 0.0 and _doing != Crowd.TALK:
		if _glance < -randf_range(0.8, 2.2):      # 눈이 마주치면 잠깐 보다가 다시 제 할 일을 한다
			_glance = randf_range(2.5, 8.0)
			person.looking = false
			person.cheer = 0.0
		else:
			person.looking = true
			person.target = eye
			person.cheer = 0.35 if fmod(walker.mark * 9.0, 1.0) > 0.45 else 0.0
	elif _doing in [Crowd.LISTEN, Crowd.TALK] and walker.doing == "ring":
		person.looking = true
		var way := Vector3(sin(face), 0, cos(face)) * 1.2
		person.target = person.eye_position() + way + Vector3(0, -0.03, 0)
	elif _doing == Crowd.BROWSE:
		person.looking = true
		person.target = global_position + Vector3(sin(face + sin(Time.get_ticks_msec() * 0.0006 + walker.mark * 20.0) * 0.5) * 0.9, 0.85, cos(face) * 0.9)
	elif _glance > 0.0:
		person.looking = false
	_act_in -= delta
	if _act_in <= 0.0:
		_act_in = randf_range(2.2, 4.5)
		match _doing:
			Crowd.TALK:
				person.act(PersonActs.SUITS[person.feel].pick_random())
				if person.song_at < 0.0:
					_babble()
			Crowd.CLAP:
				person.act("clap")
				_act_in = 1.7
