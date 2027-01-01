class_name WindLand
extends Node3D
## 바람 언덕에서 살아 움직이는 것들: 하늘의 연, 찢긴 풍차의 날개, 지붕의 바람개비, 온천의 김, 무덤 속의 푸른 불, 거인의 모닥불, 우는 돌과 종.

const TOMB := Vector3(-250, 49.9, 3350)          ## 봉분의 가운데. 바닥의 높이(wind_town.py의 TOMB)
const BLOW := Vector3(0.92, 0, 0.38)              ## 바람이 가는 쪽
const MILL := [Vector2(-235, 2690), 0.5]
const POSTS := [Vector2(-304, 2970), Vector2(-294, 2980), Vector2(-306, 2984), Vector2(-290, 2966)]
const SPRINGS := [[Vector2(-870, 3800), 8.81], [Vector2(-815, 3842), 7.87], [Vector2(-900, 3862), 7.42], [Vector2(-850, 3905), 6.46]]
const VOICES := {"stone_hum": [Vector2(-625, 2810), 2.5, 75.0, -3.0], "wind_bells": [Vector2(-452, 2288), 9.0, 60.0, -5.0], "mill_creak": [Vector2(-235, 2690), 10.0, 60.0, -4.0], "spring_boil": [Vector2(-858, 3840), 0.3, 46.0, -7.0]}
const KITES := 9

static var here: WindLand

var _kites := []                 # [연, 줄, 기둥의 끝, 바람이 가는 쪽으로 나간 거리, 높이, 저마다의 박자]
var _sails: Node3D
var _wheels: Array[Node3D] = []
var _steam: Array[CPUParticles3D] = []
var _fires: Array[Node3D] = []
var _pit: HearthFire
var _voices := {}
var _look := 0.0
var _raised := false


func _ready() -> void:
	here = self
	name = "WindLand"
	for key: String in VOICES:
		var voice := AudioStreamPlayer3D.new()
		voice.stream = load("res://wilds/sounds/%s.ogg" % key)
		voice.stream.loop = true
		voice.unit_size = VOICES[key][2] * 0.22
		voice.max_distance = VOICES[key][2]
		voice.volume_db = VOICES[key][3]
		voice.attenuation_filter_cutoff_hz = 20500.0
		voice.bus = "Outside" if AudioServer.get_bus_index("Outside") >= 0 else "Master"
		voice.position = Wilds.on(VOICES[key][0].x, VOICES[key][0].y, VOICES[key][1])
		add_child(voice)
		_voices[key] = voice
	for one: Array in SPRINGS:
		for k in 3:
			var puff := WildPlaces._puff(true)
			puff.amount = 18
			puff.lifetime = 7.5
			puff.emission_sphere_radius = 6.5
			puff.scale_amount_min = 5.0
			puff.scale_amount_max = 9.0
			puff.position = Vector3(one[0].x + 9.0 * sin(k * 2.1 + one[1]), one[1] + 1.0, one[0].y + 9.0 * cos(k * 2.1 + one[1]))
			var fade := Gradient.new()
			fade.offsets = [0.0, 0.25, 0.6, 1.0]
			fade.colors = [Color(1, 1, 1, 0), Color(1, 1, 1, 0.50), Color(1, 1, 1, 0.34), Color(1, 1, 1, 0)]
			puff.color_ramp = fade
			puff.gravity = Vector3(0.16, 0.06, 0.06)
			var mist := ShaderMaterial.new()
			mist.shader = load("res://wilds/shaders/steam.gdshader")
			puff.mesh.material = mist
			puff.emitting = false
			add_child(puff)
			_steam.append(puff)
	_pit = HearthFire.new()
	_pit.setup(Vector3.ZERO, 2.6, 22.0)
	_pit.position = Wilds.on(-590, 3560, 0.35)
	add_child(_pit)


## 가까이 왔을 때 한 번 만든다
func _raise() -> void:
	_raised = true
	WildPlaces.gather()
	var mill: Vector2 = MILL[0]
	_sails = _model("tornsails")
	_sails.transform = Transform3D(Basis(Vector3.UP, MILL[1]), Wilds.on(mill.x, mill.y)) * Transform3D(Basis(), WildPlaces.SAIL_AT)
	for one: Array in Wilds.here.plan.laid.wooltown[1]:          # 집마다 박공 위에 바람개비 하나
		if one[0].begins_with("wool"):
			var at := Transform3D(Basis(Vector3.UP, one[3]), Wilds.on(one[1], one[2]))
			var half: float = {"woolhouse": 4.4, "woolhouse_b": 3.7, "woolhigh": 4.6}[one[0]]
			var top: float = {"woolhouse": 5.75, "woolhouse_b": 5.95, "woolhigh": 8.35}[one[0]]
			var wheel := _model("pinwheel")
			wheel.transform = at * Transform3D(Basis(Vector3.UP, PI / 2.0 + 0.5), Vector3(half + 0.2, top, 0.0))
			_wheels.append(wheel)
	for i in KITES:
		var post: Vector2 = POSTS[i % POSTS.size()]
		var kite := _model(["kite_a", "kite_b", "kite_c"][i % 3])
		kite.scale = Vector3.ONE * (1.5 if i % 3 == 2 else 1.25)
		var string := MeshInstance3D.new()
		var thin := CylinderMesh.new()
		thin.top_radius = 0.008
		thin.bottom_radius = 0.008
		thin.height = 1.0
		thin.radial_segments = 3
		thin.rings = 0
		string.mesh = thin
		string.material_override = WildPlaces.look("rope")
		string.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		string.visibility_range_end = 160.0
		add_child(string)
		_kites.append([kite, string, Wilds.on(post.x, post.y, 1.6), 20.0 + 5.5 * (i % 4) + 3.0 * (i / 4), 13.0 + 4.1 * ((i * 5) % 7), i * 1.7])
	for one: Array in [[44, 2.15, -2.75], [36, 2.15, 2.75], [28, 2.15, -2.75], [21, 2.15, 2.75], [12, 1.75, -7.6], [12, 1.75, 7.6], [-4, 1.75, -7.6], [-4, 1.75, 7.6], [-20, 1.75, -7.6], [-20, 1.75, 7.6]]:
		var fire := WarFire.new(true, 0.0)
		fire.scale = Vector3.ONE * 0.5
		fire.position = TOMB + Vector3(one[0], one[1], one[2])
		add_child(fire)
		_fires.append(fire)


func _model(piece: String) -> Node3D:
	var root := Node3D.new()
	for far: bool in ([false, true] if WildPlaces.pieces.has(piece + "~far") else [false]):
		var parts: Dictionary = WildPlaces.pieces[piece + "~far"] if far else WildPlaces.pieces[piece]
		for stuff: String in parts:
			var node := MeshInstance3D.new()
			node.mesh = parts[stuff]
			node.material_override = WildPlaces.look(stuff.get_slice("~", 0))
			node.visibility_range_end = WildPlaces.FAR.get(piece, 200.0)
			if far:
				node.visibility_range_begin = 60.0
			elif WildPlaces.pieces.has(piece + "~far"):
				node.visibility_range_end = 60.0
			root.add_child(node)
	add_child(root)
	return root


func _process(delta: float) -> void:
	_look -= delta
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var eye := camera.global_position
	if _look <= 0.0:
		_look = 0.5
		_watch(eye)
	if not _raised:
		return
	var now := Time.get_ticks_msec() * 0.001
	if _sails.visible:          # 부러진 날개 하나가 무거워, 돌다가 되돌아온다
		_sails.rotation = Vector3(0, MILL[1], 0.35 * sin(now * 0.23) + 0.10 * sin(now * 0.61))
	for i in _wheels.size():
		if _wheels[i].visible:
			_wheels[i].rotate_object_local(Vector3.BACK, delta * (3.4 + 1.8 * sin(now * 0.7 + i * 1.9)))
	for one: Array in _kites:
		var kite: Node3D = one[0]
		if not kite.visible:
			continue
		var t: float = now * 0.55 + one[5]
		var side := Vector3(-BLOW.z, 0, BLOW.x)
		var to: Vector3 = one[2] + BLOW * (one[3] + 2.2 * sin(t * 0.7)) + side * (4.5 * sin(t * 0.43 + one[5]) + 1.1 * sin(t * 1.9)) + Vector3.UP * (one[4] + 2.0 * sin(t * 0.61) + 0.6 * sin(t * 2.3))
		var way: Vector3 = (to - one[2]).normalized()
		kite.global_transform = Transform3D(Basis.looking_at(-way.lerp(Vector3.UP, 0.25).normalized(), Vector3.UP).rotated(way, 0.25 * sin(t * 1.3)).scaled(kite.scale), to)
		var string: Node3D = one[1]
		string.visible = eye.distance_to(one[2]) < 150.0
		if string.visible:
			var long := to.distance_to(one[2])
			var y := way
			var x := y.cross(Vector3.FORWARD).normalized()
			string.global_transform = Transform3D(Basis(x, y * long, x.cross(y)), (to + one[2]) * 0.5)


func _watch(eye: Vector3) -> void:
	var flat := Vector2(eye.x, eye.z)
	if not _raised and flat.distance_to(Vector2(-540, 2900)) < 1500.0:
		_raise()
	for puff in _steam:
		puff.emitting = eye.distance_to(puff.position) < 260.0
		puff.visible = puff.emitting
		var light := lerpf(0.95, 0.17, Day.night)
		puff.color = Color(0.96 * light, 0.98 * light, light, 1.0)
	for key: String in _voices:
		var voice: AudioStreamPlayer3D = _voices[key]
		var heard := eye.distance_to(voice.position) < voice.max_distance
		if heard != voice.playing:
			voice.playing = heard
	var warm := eye.distance_to(_pit.position) < 130.0
	_pit.visible = warm
	_pit.process_mode = Node.PROCESS_MODE_INHERIT if warm else Node.PROCESS_MODE_DISABLED
	_pit.listen(warm)
	if not _raised:
		return
	_sails.visible = flat.distance_to(MILL[0]) < 1500.0
	for wheel in _wheels:
		wheel.visible = eye.distance_to(wheel.global_position) < 160.0
	for one: Array in _kites:
		one[0].visible = eye.distance_to(one[2]) < 900.0
		if not one[0].visible:
			one[1].visible = false
	var near := flat.distance_to(Vector2(TOMB.x, TOMB.z)) < 95.0
	for fire in _fires:
		fire.visible = near
		fire.process_mode = Node.PROCESS_MODE_INHERIT if near else Node.PROCESS_MODE_DISABLED


## 지금 선 곳의 이름
static func name_at(at: Vector3) -> String:
	if at.x > 150.0 or at.x < -1500.0 or at.z < 2230.0 or at.z > 4250.0:
		return ""
	for one: Array in WildPlaces.SPOTS:
		if Vector2(at.x, at.z).distance_to(one[1]) < one[2]:
			return one[0]
	return "바람 언덕"
