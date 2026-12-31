class_name Crowd
extends Node3D
## 큰 도시의 사람들. 저마다 갈 곳을 정해 걷고, 가판을 구경하고, 둘러서서 이야기하고, 벤치에 앉고, 집을 드나든다.
## 가볍게 그리는 모형(art/city/crowd_maker.gd)이라 수백 명이 한꺼번에 다닌다. 바로 곁의 몇 명은 CrowdBody가 진짜 사람으로 바꿔 세운다.

const FOLDER := "res://city/people/"
const LOOKS: Array[String] = ["city11", "city12", "city13", "city14", "city15", "city16", "city17", "city19", "city20", "city22", "city23", "city26", "city24", "city28", "city29", "city25", "city27"]
const GUARD := ["city25", "city27"]
const LEVEL_TO := [8.0, 19.0, 95.0]      ## 모형을 바꾸는 거리
const CLIPS: Array[String] = ["walk", "stand", "talk", "listen", "browse", "sit", "clap", "run"]
enum {WALK, STAND, TALK, LISTEN, BROWSE, SIT, CLAP, RUN}
const BLEND := 0.45              ## 몸짓이 바뀌는 데 걸리는 시간(초)
const REAL_TO := 7.6             ## 이 안의 사람은 진짜 몸으로 그린다
const BLEED := 90.0              ## 쓰러진 사람의 숨이 붙어 있는 시간
const STAR_TO := 26.0
const MOST := 40                 ## 한 모습을 한 거리에서 이만큼까지 그린다
const ELBOW := 0.78              ## 플레이어가 이보다 가까이 오면 비켜 선다
const MOUTH := Vector2(-11.0, 199.0)      ## 거리가 시장과 만나는 곳
const CLOSE := 26.0              ## 이보다 먼 사람은 세 장에 한 번만 움직인다
## 옷을 물들이는 빛깔. 본디 빛깔의 밝기에 곱한다
const DYES: Array[Vector3] = [Vector3(1.02, 0.96, 0.84), Vector3(1.52, 0.72, 0.54), Vector3(0.74, 0.90, 1.14), Vector3(0.84, 0.98, 0.66), Vector3(1.42, 1.10, 0.56), Vector3(0.60, 0.56, 0.54),
	Vector3(1.55, 1.42, 1.22), Vector3(1.05, 0.76, 0.80), Vector3(0.88, 0.98, 1.00), Vector3(1.14, 0.92, 0.70), Vector3(0.78, 0.64, 0.50), Vector3(1.18, 0.84, 0.68)]
## 살빛. 뒤의 둘은 머리도 검다
const SKINS: Array[Vector3] = [Vector3(1, 1, 1), Vector3(1.03, 0.98, 0.95), Vector3(0.95, 0.91, 0.87), Vector3(0.90, 0.84, 0.78), Vector3(0.98, 0.94, 0.88), Vector3(0.84, 0.75, 0.67), Vector3(0.70, 0.58, 0.48), Vector3(0.52, 0.40, 0.32)]
const HAIRS: Array[Vector3] = [Vector3(1, 1, 1), Vector3(0.45, 0.42, 0.42), Vector3(1.45, 1.22, 0.95), Vector3(0.70, 0.62, 0.58), Vector3(1.15, 0.88, 0.72), Vector3(1.0, 0.95, 0.90)]
## 때마다 거리에 나와 있는 사람의 비율
const BUSY := {"dusk": 0.85, "nightfall": 0.50, "night": 0.13, "dawn": 0.18, "morning": 0.72, "day": 1.0}


signal caught                    ## 경비병이 플레이어를 붙잡았다


class Walker:
	var look := 0
	var mark := 0.0                  # 옷과 머리의 빛깔을 정하는 수
	var size := 1.0
	var at := Vector2.ZERO
	var high := 0.0
	var yaw := 0.0
	var pace := 1.1                  # 걷는 빠르기
	var speed := 0.0                 # 지금의 빠르기
	var clip := 1
	var time := 0.0                  # 지금 몸짓의 몇 번째 장면인가
	var last := 0.0                  # 앞 몸짓에서 멈춘 줄
	var mix := 1.0
	var path := PackedVector2Array()
	var step := 0
	var doing := ""                  # walk, stall, ring, bench, door, gone, keep, watch, guard, flee
	var next := ""                   # 다 걸어간 다음에 할 일
	var stall := -1                  # 제 가판의 번호
	var place := -1                  # 할 일이 있는 자리의 번호
	var slot := -1
	var wait := 0.0
	var face := NAN
	var lane := 0.3
	var stuck := 0.0
	var fixed := false               # 늘 제자리를 지키는 사람
	var hidden := false
	var body: CrowdBody              # 진짜 사람으로 서 있으면 그 몸
	var chat := 0.0                  # 플레이어와 이야기하는 남은 시간
	var fallen := false
	var wounds := 0.0                # 1이 되면 쓰러진다
	var bleed := 0.0                 # 쓰러진 뒤 숨이 붙어 있는 시간. 0 이하면 숨이 멎었다
	var star := false                # 멀리서도 진짜 몸으로 그리는 사람
	var clear := false               # 류트가 없어도 멀리서부터 진짜 몸으로 그리는 사람
	var clap := 0.0                  # 손뼉을 칠 남은 시간
	var spoken := 0                  # 플레이어와 말을 나눈 횟수
	var post := Vector2.INF          # 늘 지키는 자리와 그때 보는 쪽
	var post_face := 0.0
	var owed := 0.0


var ways := _find_ways()
var walkers: Array[Walker] = []
var hunting := false             ## 경비병이 플레이어를 쫓고 있는가
var real := 9                    ## 진짜 몸으로 그릴 사람의 수
var share := 1.0                 ## 기기가 느리면 줄이는 비율

var _books: Array[Resource] = []       # 모습마다의 몸짓 기록
var _firsts := []                      # 모습마다 몸짓이 시작하는 줄과 장면 수와 빠르기
var _strides := PackedFloat32Array()
var _groups := []                      # [모습][거리] -> MultiMesh
var _shadows := []                     # [모습][거리] -> 그림자만 드리우는 MultiMesh. 한 단계 간단한 모형이다
var _nodes: Array[MultiMeshInstance3D] = []
var _buffers := []
var _lists := []                       # 이번에 그릴 사람들
var _stall_used := {}
var _bench_used := {}
var _seat_used := {}
var _rings: Array[Dictionary] = []     # {at, members: [Walker], talker, turn}
var _heads := PackedInt32Array()       # 1m 칸마다 처음 있는 사람
var _nexts := PackedInt32Array()
var _turn := 0
var _asks := 0                         # 이번 장면에 길을 찾은 횟수
var _player: Node3D
var _dice := RandomNumberGenerator.new()
var _goal := 0                         # 지금 거리에 있어야 할 사람 수
var _bodies: Array[CrowdBody] = []
var _making := 0                       # 진짜 몸을 만들 차례인 모습
var _asked := false
var _kept := []                        # 불러 둔 그림과 모형
var _fear := 0.0                       # 무서운 일이 있은 뒤 남은 시간


## 그 사람의 옷 빛깔. kind는 옷의 종류(2 큰 옷, 3 다른 옷, 4 흰 천)
static func dye(mark: float, kind: int) -> Vector3:
	match kind:
		0: return SKINS[skin(mark)]
		2: return DYES[int(fmod(mark * 7.31, 1.0) * 11.999)]
		6: return DYES[int(fmod(mark * 3.91 + 0.57, 1.0) * 11.999)]
		3: return DYES[int(fmod(mark * 13.77 + 0.31, 1.0) * 11.999)]
	return Vector3.ONE * -(0.72 + 0.4 * fmod(mark * 5.13, 1.0))


static func hair(mark: float) -> Vector3:
	return HAIRS[1 if skin(mark) > 5 else int(mark * 5.999)]      # 살빛이 짙으면 머리도 검다


## 살빛이 본디 짙은 얼굴을 더 어둡게 물들이거나, 흰 얼굴을 검게 물들이지 않는 수를 고른다. 모습마다 어울리는 살빛은 SKINS의 앞에서부터 센다
func _mark_for(look: int) -> float:
	var most := 3 if String(Resident.spec(LOOKS[look]).make.skin.kind).contains("dark") else 5
	var mark := _dice.randf_range(0.001, 0.999)
	while skin(mark) > most:
		mark = _dice.randf_range(0.001, 0.999)
	return mark


static func skin(mark: float) -> int:
	return int(fmod(mark * 23.17, 1.0) * 7.999)


## 멀리 있을 때의 서 있는 자세. 모습마다 다르고, 인파의 모형을 만들 때(art/city/crowd_maker.gd)와 진짜 몸으로 바뀔 때 함께 쓴다
static func stance(who: String, clip: int) -> String:
	var ways: Array = {STAND: ["", "hip", "cross", "", "belt", "behind"], LISTEN: ["clasp", "cross", "behind", "belt", "hip", "cross"], BROWSE: ["hip", "clasp", "behind", "", "belt", "clasp"]}.get(clip, [""])
	var found: String = ways[LOOKS.find(who) % ways.size()]
	return "clasp" if found == "belt" and Resident.spec(who).make.sex == "woman" else found


## 그 사람이 두르거나 멘 것인가. 두건과 숄(6), 가방(7, 8). 겨울에는 모두 어깨를 덮는다
static func wears(mark: float, kind: int) -> bool:
	return Season.is_winter() or fmod(mark * 17.3 + 0.2, 1.0) <= 0.62 if kind == 6 else fmod(mark * 29.1, 1.0) <= 0.5 if kind >= 7 else true


## 본디 빛깔에 물을 들인다. crowd.gdshader의 셈과 같다
static func blend(base: Variant, how: Vector3) -> Vector3:
	var c := Vector3(base.r, base.g, base.b) if base is Color else base as Vector3
	if how.x < 0.0:              # 흰 천은 밝기만 다르다
		return c * -how.x
	var grey := c.dot(Vector3(0.3, 0.59, 0.11))
	return c.lerp(Vector3.ONE * grey, 0.58) * how


func _find_ways() -> CityWays:
	return CityWays.new()


func _ready() -> void:
	_dice.randomize()
	add_to_group("quality")
	add_to_group("crowd")
	set_quality(Quality.LEVELS[Quality.level])
	for i in LOOKS.size() * 3:
		_lists.append([])
	_load_looks()
	for ring: Array in ways.plan.rings:
		if Vector2(ring[0], ring[1]).distance_to(MOUTH) < 4.0:        # 거리가 시장과 만나는 좁은 목은 비워 둔다
			continue
		_rings.append({at = Vector2(ring[0], -ring[1]), wide = ring[2], members = [], talker = 0, turn = 0.0})
	_heads.resize(64 * 128)


## 기기가 힘들어하면 진짜 몸과 거리의 사람을 줄인다
func set_quality(_now: Dictionary) -> void:
	real = [11, 10, 8, 6, 5][clampi(Quality.level, 0, 4)]
	share = [1.0, 1.0, 0.9, 0.75, 0.6][clampi(Quality.level, 0, 4)]
	if _goal > 0:
		set_busy(Day.PARTS[Day.part][0], Weather.rain)


func _load_looks() -> void:
	for name in LOOKS:
		_books.append(null)
		_firsts.append([])
		_strides.append(1.24)
		_groups.append([])
		_shadows.append([])
		_buffers.append([])
	for look in LOOKS.size():
		_open_look(look)


## 한 모습의 모형을 읽는다
func _open_look(look: int) -> void:
	var dyes := PackedVector3Array(DYES)
	var hairs := PackedVector3Array(HAIRS)
	var name := LOOKS[look]
	if _books[look] == null and ResourceLoader.exists(FOLDER + name + ".res"):
		var book: Resource = load(FOLDER + name + ".res")
		_books[look] = book
		var clips: Dictionary = book.get_meta("clips")
		var firsts := []
		for clip in CLIPS:
			firsts.append([float(clips[clip][0]), float(clips[clip][1]), clips[clip][1] / clips[clip][2]])
		_firsts[look] = firsts
		_strides[look] = book.get_meta("stride")
		var levels := []
		var shadows := []
		var buffers := []
		for level in 3:
			var many := _many(book, level, _paint(book, dyes, hairs, 4 if level == 0 else 2), false)
			if level < 2:
				shadows.append(_many(book, level + 1, _paint(book, dyes, hairs, 2), true))
			levels.append(many)
			var numbers := PackedFloat32Array()
			numbers.resize(MOST * 16)
			buffers.append(numbers)
		_groups[look] = levels
		_shadows[look] = shadows
		_buffers[look] = buffers


func _many(book: Resource, level: int, paint: ShaderMaterial, only_shadow: bool) -> MultiMesh:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = book.get_meta("meshes")[level]
	many.instance_count = MOST
	many.visible_instance_count = 0
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = paint
	node.custom_aabb = AABB(Vector3(-40, -8, -258), Vector3(56, 14, 130))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if only_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.layers = 3
	add_child(node)
	_nodes.append(node)
	return many


func _paint(book: Resource, dyes: PackedVector3Array, hairs: PackedVector3Array, bones: int) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = load("res://city/shaders/crowd.gdshader")
	material.set_shader_parameter("poses", book.get_meta("poses"))
	material.set_shader_parameter("dyes", dyes)
	material.set_shader_parameter("hairs", hairs)
	material.set_shader_parameter("skins", PackedVector3Array(SKINS))
	material.set_shader_parameter("bones_used", bones)
	return material


## 거리에 사람을 채운다. 이미 저마다 무엇을 하는 중이다
## now가 아니면 한 장에 서른 명씩 세운다
func fill(count: int, now := true) -> void:
	_goal = count
	set_busy(Day.PARTS[Day.part][0], Weather.rain)
	_want = count
	var townsfolk: Array[int] = []
	for i in LOOKS.size():
		if _books[i] != null and LOOKS[i] not in GUARD:
			townsfolk.append(i)
	for i in ways.plan.stalls.size():          # 가판의 주인
		var one := _new(townsfolk[(i * 5 + 3) % townsfolk.size()])
		var spot: Array = ways.plan.stalls[i].keeper
		one.fixed = true
		one.at = Vector2(spot[0], -spot[1])
		one.face = CityWays.yaw(spot[2])
		one.doing = "keep"
		one.stall = i
		_keep_post(one)
		_settle(one)
	var guards: Array = GUARD.map(LOOKS.find).filter(func(look: int) -> bool: return _books[look] != null)
	if guards:
		for i in GUARDS.size():
			var post: Array = GUARDS[i]
			var one := _new(guards[i % guards.size()])
			one.mark = 0.0
			one.fixed = true
			one.at = Vector2(post[0], post[1])
			one.face = post[2]
			one.doing = "guard"
			_keep_post(one)
			_settle(one)
	if _books[LOOKS.find(BUSKER)] != null:     # 류트를 타는 사람
		var one := _new(LOOKS.find(BUSKER))
		one.fixed = true
		one.star = true
		one.at = STAGE
		one.face = -PI / 2
		one.doing = "guard"
		_keep_post(one)
		_settle(one)
	while walkers.size() < count:
		if not now and walkers.size() % 30 == 0:
			await get_tree().process_frame
		var one := _new(townsfolk[_dice.randi() % townsfolk.size()])
		one.lane = _dice.randf_range(0.05, 0.95)
		one.at = _somewhere()
		_choose(one)
		if one.hidden:
			continue
		if one.path.size() > 0 and one.next != "" and _dice.randf() < 0.68:   # 거의는 벌써 그 자리에 와 있다
			one.at = one.path[-1]
			one.path.clear()
			_begin(one)
			one.wait *= _dice.randf()
		elif one.path.size() > 1:
			var from := _dice.randi() % (one.path.size() - 1)
			one.at = one.path[from].lerp(one.path[from + 1], _dice.randf())
			one.step = from + 1
			one.speed = one.pace
			_play(one, WALK)
		_settle(one)
		if walkers.size() > _want:       # 밤이나 비에는 집에 있다
			_leave(one)
			one.path.clear()
			one.doing = "door"
			one.hidden = true
			one.wait = _dice.randf_range(2.0, 60.0)


const BUSKER := "city20"
const STAGE := Vector2(1.7, -221.0)
const SEATS := 13                ## 둘러서서 듣는 자리


func _seat(i: int) -> Vector2:
	var angle := -PI / 2 + lerpf(-1.25, 1.25, fmod(i * 0.618, 1.0))
	return STAGE + Vector2(sin(angle), cos(angle)) * (2.3 + 0.75 * (i % 3) + 0.2 * sin(i * 5.0))


## 한 곡이 끝나면 둘러선 사람들이 손뼉을 친다
func applaud() -> void:
	for one in walkers:
		if one.doing == "hear" and one.chat <= 0.0:
			_play(one, CLAP)
			one.wait = maxf(one.wait, 7.0)
			one.clap = _dice.randf_range(2.5, 5.0)


## 경비병이 서는 자리: x, z, 보는 쪽
const GUARDS := [[-13.2, -159.4, PI], [-8.4, -159.4, PI], [-19.6, -251.2, 0.0], [-14.4, -251.2, 0.0], [-14.2, -206.8, 0.4]]


func _new(look: int) -> Walker:
	var one := Walker.new()
	one.look = look
	one.mark = _mark_for(look)
	one.size = _dice.randf_range(0.945, 1.045)
	one.pace = _dice.randf_range(0.92, 1.30)
	one.time = _dice.randf() * 10.0
	one.at = Vector2(_dice.randf_range(-13, -9), _dice.randf_range(-200, -172))
	walkers.append(one)
	return one


func _keep_post(one: Walker) -> void:
	one.post = one.at
	one.post_face = one.face


func _settle(one: Walker) -> void:
	one.high = ways.ground(one.at)
	if not is_nan(one.face):
		one.yaw = one.face
	one.mix = 1.0


func _play(one: Walker, clip: int) -> void:
	if one.clip == clip:
		return
	one.last = _firsts[one.look][one.clip][0] + one.time
	one.mix = 0.0
	one.clip = clip
	one.time = _dice.randf() * _firsts[one.look][clip][1] if clip != WALK and clip != RUN else 0.0


## 다음에 할 일을 고르고 길을 찾는다
func _choose(one: Walker) -> void:
	_leave(one)
	one.face = NAN
	var goal := Vector2.INF
	var pick := _dice.randf()
	if Weather.rain > 0.3 or _is_late() and _dice.randf() < 0.6:
		pick = 0.85 if _dice.randf() < 0.6 else 0.92
	if pick < 0.40:
		var i := _dice.randi() % int(ways.plan.stalls.size())
		var spots: Array = ways.plan.stalls[i].spots
		var slot := _dice.randi() % spots.size()
		if not _stall_used.has(i * 8 + slot):
			_stall_used[i * 8 + slot] = one
			one.place = i
			one.slot = slot
			one.next = "stall"
			goal = Vector2(spots[slot][0], -spots[slot][1])
	elif pick < 0.66:
		for tries in 6:
			var i := _dice.randi() % _rings.size()
			var ring := _rings[i]
			var most := 4 if ring.wide > 1.2 else 2
			if ring.members.size() >= most or ring.members.is_empty() and tries < 3:
				continue
			ring.members.append(one)
			one.place = i
			one.next = "ring"
			var angle: float = TAU * (ring.members.size() - 1) / most + i
			one.slot = ring.members.size() - 1
			goal = ring.at + Vector2(sin(angle), cos(angle)) * (0.62 if most == 4 else 0.50)
			break
	elif pick < 0.72:
		var i := _dice.randi() % int(ways.plan.benches.size() * 2)
		if not _bench_used.has(i):
			_bench_used[i] = one
			var bench: Array = ways.plan.benches[i / 2]
			var yaw := CityWays.yaw(bench[3] + 270.0)
			one.place = i
			one.next = "bench"
			goal = _bench_seat(i) + Vector2(sin(yaw), cos(yaw)) * 0.42
	elif pick < 0.80:
		var i := _dice.randi() % SEATS
		if not _seat_used.has(i) and Weather.rain < 0.3 and not _is_late():
			_seat_used[i] = one
			one.place = i
			one.next = "hear"
			goal = _seat(i)
	elif pick < 0.89:
		var door: Array = ways.plan.doors.pick_random()
		one.next = "door"
		goal = Vector2(door[0], -door[1])
	elif pick < 0.95:
		one.next = "gone"
		goal = Vector2(-11.6 + _dice.randf_range(-0.6, 0.6), -143.0)
	else:
		one.next = "watch"
		goal = Vector2(_dice.randf_range(-26, -8), -_dice.randf_range(246, 249))
	if goal == Vector2.INF:          # 자리가 찼으면 거리를 거닌다
		one.next = "watch"
		goal = Vector2(_dice.randf_range(-31, 7), -_dice.randf_range(207, 236)) if _dice.randf() < 0.6 else Vector2(_dice.randf_range(-13, -8), -_dice.randf_range(172, 200))
		if not ways.is_open(goal):
			goal = _rings.pick_random().at
	one.path = ways.path(one.at, goal, one.lane)
	one.step = 0
	one.doing = "walk"
	_asks += 1
	if one.path.is_empty():
		_leave(one)
		one.next = ""
		one.doing = "watch"
		one.wait = 3.0


func _is_late() -> bool:
	return Day.night > 0.5


func _bench_seat(i: int) -> Vector2:
	var bench: Array = ways.plan.benches[i / 2]
	var along := deg_to_rad(bench[3])
	return Vector2(bench[0], -bench[1]) + Vector2(cos(along), -sin(along)) * (0.36 if i % 2 else -0.36)


## 차지했던 자리를 비운다
func _leave(one: Walker) -> void:
	match one.next if one.doing == "walk" else one.doing:
		"stall": _stall_used.erase(one.place * 8 + one.slot)
		"bench": _bench_used.erase(one.place)
		"hear": _seat_used.erase(one.place)
		"ring": _rings[one.place].members.erase(one)
	one.place = -1


## 가려던 자리에 닿았다
func _begin(one: Walker) -> void:
	one.doing = one.next
	one.speed = 0.0
	match one.doing:
		"stall":
			var spot: Array = ways.plan.stalls[one.place].spots[one.slot]
			one.face = CityWays.yaw(spot[2])
			one.wait = _dice.randf_range(9.0, 34.0)
			_play(one, [BROWSE, BROWSE, TALK, STAND][_dice.randi() % 4])
		"ring":
			var to: Vector2 = _rings[one.place].at - one.at
			one.face = atan2(to.x, to.y)
			one.wait = _dice.randf_range(20.0, 75.0)
			_play(one, LISTEN)
		"bench":
			one.face = CityWays.yaw(ways.plan.benches[one.place / 2][3] + 270.0)
			one.wait = _dice.randf_range(25.0, 90.0)
			_play(one, SIT)
		"hear":
			var to := STAGE - one.at
			one.face = atan2(to.x, to.y)
			one.wait = _dice.randf_range(30.0, 100.0)
			_play(one, LISTEN if _dice.randf() < 0.5 else STAND)
		"keep", "guard":
			one.face = one.post_face
			one.wait = 1.0
			_play(one, STAND)
		"door", "gone":
			one.hidden = true
			one.wait = _dice.randf_range(5.0, 30.0)
		_:
			one.face = one.yaw if _dice.randf() < 0.5 else _dice.randf_range(-PI, PI)
			if one.at.y < -243.0:        # 성을 올려다본다
				one.face = PI + _dice.randf_range(-0.4, 0.4)
			one.wait = _dice.randf_range(3.0, 14.0)
			_play(one, STAND)


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or walkers.is_empty():
		return
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
	var eye := Vector2(camera.global_position.x, camera.global_position.z)
	_asks = 0
	_turn += 1
	_fear = maxf(_fear - delta, 0.0)
	_note_places()
	var here := Vector2(_player.global_position.x, _player.global_position.z) if _player else Vector2.INF
	if _player and _player.riding.is_on():       # 말의 가슴 앞을 본다
		here += Vector2(sin(_player.riding.heading), cos(_player.riding.heading)) * 1.0
	for i in walkers.size():
		var one := walkers[i]
		one.owed += delta
		if one.at.distance_squared_to(eye) > CLOSE * CLOSE and (i + _turn) % 3 != 0:
			continue
		var past := minf(one.owed, 0.25)
		one.owed = 0.0
		_live(one, past, here)
	_talk_in_rings(delta)
	_wake_bodies(camera, eye)
	_draw_all(camera, eye)


## 1m 칸마다 누가 있는지 적는다
func _note_places() -> void:
	_heads.fill(-1)
	_nexts.resize(walkers.size())
	for i in walkers.size():
		var one := walkers[i]
		if one.hidden:
			continue
		var cell := (int(-one.at.y) - 135) * 64 + int(one.at.x) + 40
		if cell >= 0 and cell < _heads.size():
			_nexts[i] = _heads[cell]
			_heads[cell] = i


func _live(one: Walker, delta: float, here: Vector2) -> void:
	one.mix = minf(one.mix + delta / BLEND, 1.0)
	if one.hidden:
		one.wait -= delta
		if one.wait <= 0.0 and _asks < 2 and (shown() < _wanted() or one.fixed) and _fear <= 0.0:
			_come_out(one)
		return
	if one.fallen:
		one.speed = 0.0
		one.bleed -= delta
		if one.bleed < -30.0 and one.at.distance_to(here) > 14.0 or one.at.distance_to(here) > 45.0:      # 경비병들이 거두어 간다
			_carry_off(one)
		return
	if one.chat > 0.0:
		one.chat -= delta
		one.face = atan2(here.x - one.at.x, here.y - one.at.y)
		_turn_to_face(one, delta)
		_go_on(one, delta)
		return
	match one.doing:
		"walk", "flee":
			_walk(one, delta, here)
		"chase":
			_chase(one, delta, here)
		"keep":
			one.wait -= delta
			if one.wait <= 0.0:
				one.wait = _dice.randf_range(6.0, 16.0)
				_play(one, [STAND, TALK, BROWSE, LISTEN][_dice.randi() % 4])
		"guard":
			if one.star and (_is_late() or Weather.rain > 0.3):      # 류트를 타는 사람은 밤과 비에 쉰다
				one.hidden = true
				one.doing = "door"
				one.wait = 20.0
				if one.body != null:
					one.body.rest()
		_:
			one.wait -= delta
			if one.wait <= 0.0 and _asks < 2:
				if one.doing == "bench":
					one.at += Vector2(sin(one.yaw), cos(one.yaw)) * 0.1
				_choose(one)
				if shown() > _wanted() + 4 and one.next in ["watch", "stall", "ring", "bench"]:       # 밤이 되면 하나둘 집으로 들어간다
					_leave(one)
					var door: Array = ways.plan.doors.pick_random()
					one.next = "door"
					one.path = ways.path(one.at, Vector2(door[0], -door[1]), one.lane)
	if one.doing in ["ring", "watch", "stall"]:
		_give_way(one, delta, here)
	if one.clap > 0.0:
		one.clap -= delta
		if one.clap <= 0.0 and one.clip == CLAP:
			_play(one, STAND)
	if one.doing not in ["walk", "flee", "chase"]:
		_turn_to_face(one, delta)
		if one.doing == "bench" and one.mix < 1.0:       # 앉으며 엉덩이가 벤치 위로 간다
			one.at = one.at.lerp(_bench_seat(one.place) + Vector2(sin(one.face), cos(one.face)) * 0.42, 0.1)
	_go_on(one, delta)


## 서 있는데 플레이어가 바짝 밀고 들어오면 옆으로 비켜 선다
func _give_way(one: Walker, delta: float, here: Vector2) -> void:
	var gap := one.at - here
	var elbow := ELBOW if not _player.riding.is_on() else 2.3       # 말이 다가오면 멀찍이 비켜 선다
	if gap.length_squared() > elbow * elbow or gap.is_zero_approx():
		return
	var ahead := Vector2(-sin(_player.rotation.y), -cos(_player.rotation.y))
	var side := Vector2(-ahead.y, ahead.x)
	var to := one.at + (gap.normalized() + side * (1.0 if gap.dot(side) >= 0.0 else -1.0)).normalized() * 0.9 * delta
	if ways.is_open(to):
		one.at = to
		one.high = ways.ground(to)


## 몸짓의 다음 장면으로
func _go_on(one: Walker, delta: float) -> void:
	var clip: Array = _firsts[one.look][one.clip]
	var fast: float = one.speed / (_strides[one.look] * one.size) * clip[1] if one.clip == WALK else clip[2] * (one.speed / 2.5 if one.clip == RUN else 1.0)
	one.time = fmod(one.time + fast * delta, clip[1])


func _turn_to_face(one: Walker, delta: float) -> void:
	if not is_nan(one.face):
		one.yaw = lerp_angle(one.yaw, one.face, 1.0 - exp(-3.5 * delta))


## 지금 거리에 나와 있는 사람 수
func shown() -> int:
	return _count


var _count := 0
var _want := 0


func _wanted() -> int:
	return _want


## 지금 거리에 나와 있을 사람 수를 정한다
func set_busy(part: String, rain: float) -> void:
	_want = int(_goal * float(BUSY.get(part, 0.8)) * lerpf(1.0, 0.45, rain) * share)


## 처음 거리에 있을 사람이 걸어온 곳: 어느 집 문이나 시장, 가끔은 성문 밖
func _somewhere() -> Vector2:
	var pick := _dice.randf()
	if pick < 0.07:
		return Vector2(-11.6, -143.0)
	if pick < 0.6:
		var door: Array = ways.plan.doors.pick_random()
		return Vector2(door[0], -door[1])
	return Vector2(_dice.randf_range(-26.0, 2.0), -_dice.randf_range(210.0, 232.0))


func _come_out(one: Walker) -> void:
	one.hidden = false
	if one.doing == "gone":
		one.at = Vector2(-11.6 + _dice.randf_range(-0.8, 0.8), -143.0)
	else:
		var door: Array = ways.plan.doors.pick_random()
		one.at = Vector2(door[0], -door[1])
	one.high = ways.ground(one.at)
	if one.star and (_is_late() or Weather.rain > 0.3):
		one.hidden = true
		one.wait = 20.0
		return
	if one.fixed:                    # 제자리로 돌아간다
		_send_back(one)
		return
	one.mark = _mark_for(one.look)
	one.spoken = 0
	one.wounds = 0.0
	_choose(one)


func _send_back(one: Walker) -> void:
	one.face = NAN
	one.next = "guard" if LOOKS[one.look] in GUARD else "keep"
	one.doing = "walk"
	one.path = ways.path(one.at, one.post, one.lane)
	one.step = 0
	_asks += 1


func _walk(one: Walker, delta: float, here: Vector2) -> void:
	if one.step >= one.path.size():
		if one.doing == "flee":          # 문을 닫고 숨는다
			one.doing = "door"
			one.next = ""
			one.hidden = true
			one.wait = _dice.randf_range(4.0, 40.0)
		elif one.next == "":
			_choose(one)
		else:
			_begin(one)
		return
	var goal := one.path[one.step]
	var way := goal - one.at
	var left := way.length()
	var is_last := one.step == one.path.size() - 1
	if left < (0.12 if is_last else 0.55):
		one.step += 1
		return
	way /= maxf(left, 0.001)
	var push := Vector2.ZERO
	var slow := 1.0
	var side := Vector2(-way.y, way.x)            # 오른쪽
	# 앞에 오는 사람을 오른쪽으로 비켜 간다
	var cx := int(one.at.x) + 40
	var cy := int(-one.at.y) - 135
	for row in range(maxi(cy - 1, 0), mini(cy + 2, 128)):
		for column in range(maxi(cx - 1, 0), mini(cx + 2, 64)):
			var i := _heads[row * 64 + column]
			while i >= 0:
				var other := walkers[i]
				i = _nexts[i]
				if other == one:
					continue
				var gap := other.at - one.at
				var away := gap.length_squared()
				if away > 1.0 or away < 0.0001:
					continue
				away = sqrt(away)
				var ahead := gap.dot(way) / away
				push -= gap / away * maxf(0.62 - away, 0.0) * 2.4
				if ahead > 0.25:
					push += side * (1.0 - away) * (1.0 if gap.dot(side) <= 0.12 else -1.0) * 0.9
					if away < 0.55 and ahead > 0.7:
						slow = minf(slow, 0.35)
	var to_player := here - one.at
	var close := to_player.length()
	var room := 1.7 if _player == null or not _player.riding.is_on() else 2.8      # 말에게는 더 멀찍이 비킨다
	if close < room:
		var ahead := to_player.dot(way) / maxf(close, 0.01)
		push -= to_player / maxf(close, 0.01) * maxf(room * 0.56 - close, 0.0) * 3.0
		if ahead > 0.1:
			push += side * (room - close) * (1.0 if to_player.dot(side) <= 0.1 else -1.0) * 1.1
			if close < 0.75 and ahead > 0.6:
				slow = minf(slow, 0.1)
	var fast := 3.9 if one.doing == "chase" else one.pace * (2.4 if one.doing == "flee" else 1.0)
	if is_last and one.doing not in ["flee", "chase"]:
		fast = minf(fast, 0.25 + left * 1.3)
	one.speed = move_toward(one.speed, fast * slow, delta * (6.0 if fast > 2.0 else 2.2))
	var aim := (way + push).normalized() if (way + push).length_squared() > 0.0001 else way
	var wish := atan2(aim.x, aim.y)
	one.yaw += clampf(angle_difference(one.yaw, wish) * 5.0, -3.6, 3.6) * delta
	var move := Vector2(sin(one.yaw), cos(one.yaw)) * one.speed * maxf(cos(angle_difference(one.yaw, wish)), 0.0) + push * 0.25
	var next := one.at + move * delta
	if ways.is_open(next) or not ways.is_open(one.at) or is_last and left < 1.2:
		one.at = next
	elif ways.is_open(Vector2(next.x, one.at.y)):
		one.at.x = next.x
	elif ways.is_open(Vector2(one.at.x, next.y)):
		one.at.y = next.y
	one.high = lerpf(one.high, ways.ground(one.at), 1.0 - exp(-12.0 * delta))
	# 한참 못 나아가면 다른 곳으로 간다
	one.stuck = one.stuck + delta if one.speed < 0.3 or move.dot(way) < 0.15 else maxf(one.stuck - delta, 0.0)
	if one.stuck > 3.5 and _asks < 2 and one.doing != "chase":
		one.stuck = 0.0
		if one.fixed and one.doing == "walk":
			_send_back(one)
		else:
			one.doing = "walk"
			_choose(one)
	if one.speed > 1.7:
		_play(one, RUN)
	elif one.speed > 0.12:
		_play(one, WALK)
	elif one.clip == WALK and one.speed < 0.05:
		_play(one, STAND)


## 가까이 있는 사람들의 자리
func around(here: Vector2, reach: float) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for one in walkers:
		if not one.hidden and not one.fallen and one.at.distance_squared_to(here) < reach * reach:
			out.append(one.at)
	return out


## 칼이나 불에 맞을 만한 사람. at은 칼이나 불의 자리, way는 향하는 쪽(없으면 둘레 모두)
func struck_at(at: Vector3, way: Vector3, reach: float, narrow := 0.78) -> Walker:
	var best: Walker = null
	for one in walkers:
		if one.hidden or absf(one.high + 1.1 - at.y) > 1.6:
			continue
		var gap := Vector3(one.at.x, clampf(at.y + way.y, one.high + 0.3, one.high + 1.6), one.at.y) - at
		var away := gap.length()
		if away < reach and (way == Vector3.ZERO or gap.normalized().dot(way) > narrow):
			best = one
			reach = away
	return best


## 플레이어가 이 사람을 다치게 했다. 쓰러졌으면 "down", 숨이 멎었으면 "dead"를 돌려준다
func strike(one: Walker, much: float, from: Vector3) -> String:
	if one.fallen:
		if one.bleed <= 0.0:
			return ""
		one.bleed = 0.0
		if one.body != null:
			one.body.die()
		return "dead"
	_leave(one)
	one.wounds += much
	one.chat = 0.0
	if one.wounds < 1.0:
		_flee(one, Vector2(from.x, from.z))
		return "hurt"
	one.fallen = true
	one.bleed = BLEED
	one.speed = 0.0
	one.next = ""
	one.doing = "fallen"
	_play(one, STAND)
	if one.body != null:
		one.body.drop(from)
	return "down"


## 상처를 묶어 준 사람이 일어난다
func help_up(one: Walker) -> void:
	one.fallen = false
	one.wounds = 0.7
	one.doing = "watch"
	one.wait = 5.0
	if one.body != null:
		one.body.get_up()


func _carry_off(one: Walker) -> void:
	one.fallen = false
	one.hidden = true
	one.wounds = 0.0
	one.doing = "door"
	one.wait = 400.0 if one.fixed else 60.0
	if one.body != null:
		one.body.rest()


## 무서운 일이 났다. 둘레의 사람이 달아나고 경비병이 달려온다
func panic(at: Vector3, reach: float, hunt: bool) -> void:
	var here := Vector2(at.x, at.z)
	_fear = maxf(_fear, 24.0)
	for one in walkers:
		if one.hidden or one.fallen or one.doing == "flee":
			continue
		var away := one.at.distance_to(here)
		if LOOKS[one.look] in GUARD:
			if hunt and away < 70.0 and one.doing != "chase":
				one.doing = "chase"
				one.face = NAN
				one.path.clear()
				one.wait = _dice.randf_range(0.8, 2.2)       # 알아차리는 데 잠깐 걸린다
		elif away < reach:
			_flee(one, here)


func _flee(one: Walker, from: Vector2) -> void:
	if LOOKS[one.look] in GUARD:
		return
	_leave(one)
	var best := Vector2.INF
	var most := -INF
	for tries in 5:
		var door: Array = ways.plan.doors.pick_random()
		var goal := Vector2(door[0], -door[1])
		var worth := goal.distance_to(from) - one.at.distance_to(goal) * 0.6
		if worth > most:
			most = worth
			best = goal
	one.next = ""
	one.face = NAN
	one.chat = 0.0
	one.doing = "flee"
	one.path = ways.path(one.at, best, one.lane)
	one.step = 0


## 경비병이 플레이어를 쫓는다
func _chase(one: Walker, delta: float, here: Vector2) -> void:
	var away := one.at.distance_to(here)
	if not hunting or away > 80.0:
		one.speed = 0.0
		_send_back(one)
		return
	if away < 1.25:
		one.speed = 0.0
		_play(one, STAND)
		caught.emit()
		return
	one.wait -= delta
	if one.wait <= 0.0 or one.step >= one.path.size() and one.step > 0:
		one.wait = _dice.randf_range(0.4, 0.7)
		one.path = ways.path(one.at, here, 0.0) if away > 3.0 else PackedVector2Array([here])
		one.step = 0
	if one.path.is_empty():
		one.face = atan2(here.x - one.at.x, here.y - one.at.y)
		_turn_to_face(one, delta)
		return
	one.face = NAN
	_walk(one, delta, Vector2.INF)


func calm() -> void:
	hunting = false
	_fear = 3.0


## 모습마다 진짜 몸을 하나 만들어 둔다. 한꺼번에 하면 화면이 멈추므로 하나씩 한다
func _make_bodies() -> void:
	if _making < LOOKS.size() and _turn % 12 == 0:
		if _books[_making] != null and _bodies.all(func(body: CrowdBody) -> bool: return body.look != _making):
			var file := "res://people/models/%s.glb" % LOOKS[_making]
			var files := PersonLook.needs(LOOKS[_making])
			if not _asked:
				_asked = true
				for one in files:
					ResourceLoader.load_threaded_request(one)
				return
			for one in files:
				if ResourceLoader.load_threaded_get_status(one) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
					return
			for one in files:
				_kept.append(ResourceLoader.load_threaded_get(one))
			_add_body(_making)
		_asked = false
		_making += 1


func _exit_tree() -> void:
	if _asked:
		for one in PersonLook.needs(LOOKS[_making]):
			ResourceLoader.load_threaded_get(one)


func _add_body(look: int) -> CrowdBody:
	var body := CrowdBody.new(look)
	add_child(body)
	_bodies.append(body)
	return body


## 가장 가까운 사람들에게 진짜 몸을 입힌다
func _wake_bodies(camera: Camera3D, eye: Vector2) -> void:
	_make_bodies()
	var near: Array = []
	var way := Vector2(-camera.global_basis.z.x, -camera.global_basis.z.z).normalized()
	for one in walkers:
		if one.hidden:
			if one.body != null:
				one.body.rest()
			continue
		var gap := one.at - eye
		var away := gap.length()
		if (one.star or one.clear) and away < STAR_TO:
			near.append([-1.0, one])
			continue
		if one.body != null:
			if away > REAL_TO + 1.8 or away > 3.0 and gap.dot(way) < -0.3 * away and not one.fallen:
				one.body.rest()
			else:
				near.append([away - 1.5, one])
		elif away < REAL_TO and (away < 3.0 or gap.dot(way) > 0.2 * away):
			near.append([away, one])
	near.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for i in near.size():
		var one: Walker = near[i][1]
		if i >= real:
			if one.body != null and i >= real + 2:
				one.body.rest()
			continue
		if one.body != null:
			continue
		var free: CrowdBody = null
		var same := 0
		for body in _bodies:
			if body.look == one.look:
				same += 1
				if body.walker == null:
					free = body
					break
		if free == null and same > 0 and same < 2 and _making >= LOOKS.size() and near[i][0] < 4.5 and _turn % 5 == 0:
			free = _add_body(one.look)
		if free == null:              # 같은 모습의 몸이 더 먼 사람에게 가 있으면 데려온다
			for body in _bodies:
				if body.look == one.look and body.walker != null and not body.walker.star and not body.walker.clear and body.walker.chat <= 0.0 and body.walker.at.distance_to(eye) > near[i][0] + 2.0:
					body.rest()
					free = body
					break
		if free != null:
			free.become(one, _strides[one.look] * one.size)
			return               # 한 장면에 한 사람씩만


## 둘러선 사람들이 돌아가며 말한다
func _talk_in_rings(delta: float) -> void:
	for ring in _rings:
		if ring.members.is_empty():
			continue
		ring.turn -= delta
		if ring.turn > 0.0:
			continue
		ring.turn = _dice.randf_range(3.5, 9.0)
		var present: Array = ring.members.filter(func(one: Walker) -> bool: return one.doing == "ring" and one.chat <= 0.0)
		if present.size() < 2:
			for one: Walker in present:
				_play(one, STAND)
				one.wait = minf(one.wait, 14.0)
			continue
		var talker: Walker = present.pick_random()
		for one: Walker in present:
			var to: Vector2 = (talker.at if one != talker else present.filter(func(other: Walker) -> bool: return other != talker).pick_random().at) - one.at
			one.face = atan2(to.x, to.y)
			_play(one, TALK if one == talker else LISTEN if _dice.randf() < 0.7 else STAND)


func _draw_all(camera: Camera3D, eye: Vector2) -> void:
	for list: Array in _lists:
		list.clear()
	var way3 := -camera.global_basis.z
	var way := Vector2(way3.x, way3.z)
	var flat := way.length()
	way = way / maxf(flat, 0.01)
	var narrow := cos(deg_to_rad(minf(camera.fov * 0.5 * maxf(get_viewport().get_visible_rect().size.aspect(), 1.0) * 0.95 + 12.0, 85.0))) if flat > 0.6 else -1.0
	_count = 0
	for one in walkers:
		if one.hidden:
			continue
		_count += 1
		if one.body != null:
			continue
		var gap := one.at - eye
		var away := gap.length()
		if away > LEVEL_TO[2] or away > 4.0 and gap.dot(way) < away * narrow:
			continue
		var level := 0 if away < LEVEL_TO[0] else 1 if away < LEVEL_TO[1] else 2
		var list: Array = _lists[one.look * 3 + level]
		if list.size() < MOST:
			list.append(one)
	for look in LOOKS.size():
		if _groups[look].is_empty():
			continue
		for level in 3:
			_draw(look, level, _lists[look * 3 + level])


func _draw(look: int, level: int, list: Array) -> void:
	var many: MultiMesh = _groups[look][level]
	many.visible_instance_count = list.size()
	if level < 2:
		_shadows[look][level].visible_instance_count = list.size()
	if list.is_empty():
		return
	var numbers: PackedFloat32Array = _buffers[look][level]
	var at := 0
	for one: Walker in list:
		if one.fallen:                   # 등을 대고 누웠다
			var lying := Transform3D(Basis(Vector3.UP, one.yaw) * Basis(Vector3.RIGHT, -PI / 2) * one.size, Vector3(one.at.x, one.high + 0.14, one.at.y) + Vector3(sin(one.yaw), 0, cos(one.yaw)) * 0.8)
			for row in 3:
				numbers[at + row * 4] = lying.basis.x[row]
				numbers[at + row * 4 + 1] = lying.basis.y[row]
				numbers[at + row * 4 + 2] = lying.basis.z[row]
				numbers[at + row * 4 + 3] = lying.origin[row]
			numbers[at + 12] = _firsts[look][STAND][0]
			numbers[at + 13] = 0.0
			numbers[at + 14] = 1.0
			numbers[at + 15] = one.mark
			at += 16
			continue
		numbers[at + 1] = 0.0
		numbers[at + 4] = 0.0
		numbers[at + 6] = 0.0
		numbers[at + 9] = 0.0
		var c := cos(one.yaw) * one.size
		var s := sin(one.yaw) * one.size
		numbers[at] = c
		numbers[at + 2] = s
		numbers[at + 3] = one.at.x
		numbers[at + 5] = one.size
		numbers[at + 7] = one.high
		numbers[at + 8] = -s
		numbers[at + 10] = c
		numbers[at + 11] = one.at.y
		numbers[at + 12] = _firsts[look][one.clip][0] + one.time
		numbers[at + 13] = one.last
		numbers[at + 14] = one.mix
		numbers[at + 15] = one.mark
		at += 16
	many.buffer = numbers
	if level < 2:
		_shadows[look][level].buffer = numbers


## 그 자리에서 가장 가까운 사람. 없으면 null
func nearest(at: Vector3, reach: float) -> Walker:
	var best: Walker = null
	var here := Vector2(at.x, at.z)
	for one in walkers:
		if one.hidden:
			continue
		var away := one.at.distance_to(here)
		if away < reach:
			reach = away
			best = one
	return best
