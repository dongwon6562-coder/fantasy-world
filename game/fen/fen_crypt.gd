class_name FenCrypt
extends Node3D
## 기운 종탑 밑의 잠긴 예배당(던전). 문으로 들어가면 어둠을 지나 층계 위에 선다. 물속에는 진흙 사람 다섯이 누워 있고,
## 떨어진 큰 종을 울리면 모두 깨어나는 대신 몸이 떨려 물기가 빠진다. 그동안은 칼이 먹힌다.

const AT := Vector3(-2637, -34, 2950)               ## 예배당의 바닥 한가운데(reed_wild.py의 drownedchapel, plan.json의 laid)
const HALF := Vector3(17.6, 12.0, 9.2)
const WATER := 0.5
const TOWER := Vector3(-2637, -2.35, 2950)
const TOWER_WAY := 2.5
const BELL := Vector3(3.2, 0, 0.6)
const STEP := Vector3(-15.2, 2.0, 0)
## 물 위에 떠도는 푸른 불. 늪의 기운이 물낯에서 탄다: 자리와 크기
const FLAMES := [[-9.0, 0.5, 6.6, 0.42], [-3.0, 0.5, -6.8, 0.5], [6.0, 0.5, 6.7, 0.42], [10.2, 0.5, -6.2, 0.46], [15.0, 2.36, -1.0, 0.16], [15.0, 2.36, 1.0, 0.16]]
const REST := 24.0               ## 종이 다시 울릴 때까지

static var here: FenCrypt
static var inside := false

var _player: Node3D
var _hall: Node3D
var _fires: Array[WarFire] = []
var _toll := AudioStreamPlayer3D.new()
var _drip := AudioStreamPlayer3D.new()
var _still := 0.0
var _next := 0.0
var _ripple: MeshInstance3D


func _ready() -> void:
	here = self
	inside = false
	name = "FenCrypt"
	var out := Basis(Vector3.UP, TOWER_WAY)
	var door := Spot.new(TOWER + out * Vector3(0, 1.1, 2.5), 2.7, func() -> String: return "" if inside or VillageRoom.moving or _player == null or _player.perch != null or _player.riding.is_on() or _busy() else "층계로 내려가기")
	door.used.connect(enter)
	add_child(door)
	var back := Spot.new(AT + Vector3(-16.3, 3.6, 0), 2.4, func() -> String: return "층계로 올라가기" if inside and not VillageRoom.moving else "")
	back.used.connect(leave)
	add_child(back)
	var rope := Spot.new(AT + BELL + Vector3(0, 1.2, 0), 2.6, func() -> String: return "종 울리기" if inside and _still <= 0.0 else "")
	rope.used.connect(toll)
	add_child(rope)
	_toll.stream = load("res://city/sounds/bell.ogg")
	_toll.pitch_scale = 0.56
	_toll.volume_db = 5.0
	_toll.unit_size = 14.0
	_toll.position = AT + BELL + Vector3(0, 1.2, 0)
	add_child(_toll)
	_drip.unit_size = 5.0
	_drip.volume_db = -4.0
	add_child(_drip)


func _busy() -> bool:
	return is_instance_valid(FenFoes.fen) and FenFoes.fen.is_hunting()


static func holds(at: Vector3) -> bool:
	var p := at - AT
	return absf(p.x) < HALF.x + 1.5 and absf(p.z) < HALF.z + 1.5 and p.y > -3.0 and p.y < HALF.y


## 진흙 사람이 딛는 바닥의 높이
static func floor_at(at: Vector3) -> float:
	var p := at - AT
	if absf(p.z) < 1.7 and p.x < -12.6:
		return AT.y + 2.7 * clampf((-12.6 - p.x) / 4.1, 0.0, 1.0)
	if absf(p.z) < 4.5 and p.x > 10.6:
		return AT.y + 0.28
	return AT.y


## 벽 안인가(기둥은 부딪혀 돌아간다)
static func is_floor(at: Vector3) -> bool:
	var p := at - AT
	return absf(p.x) < 15.6 and absf(p.z) < 7.9


static func way_out() -> Vector3:
	return Wilds.on(TOWER.x, TOWER.z) + Basis(Vector3.UP, TOWER_WAY) * Vector3(0, 0, 4.6)


func enter() -> void:
	VillageRoom.here._step_through(true, func() -> void:
		inside = true
		_light_up(true)
		_steps()
		VillageRoom.here.put_player(AT + STEP, AT + Vector3(0, 2.2, 0))
		get_tree().call_group("notebook", "learn", "crypt"))


func leave() -> void:
	VillageRoom.here._step_through(true, func() -> void:
		inside = false
		_light_up(false)
		_steps()
		FenFoes.fen._put_away("crypt")
		var at := way_out()
		VillageRoom.here.put_player(at, at + Basis(Vector3.UP, TOWER_WAY) * Vector3(0, 1.4, 8.0)))


func _steps() -> void:
	_drip.global_position = _player.global_position
	_drip.stream = load("res://wilds/sounds/drip_1.ogg")
	_drip.play()


## 종을 울린다. 누워 있던 것까지 모두 깨고, 깨어 있던 것은 굳는다
func toll() -> void:
	_still = REST
	_toll.play()
	_player._punch = 1.0
	Input.vibrate_handheld(260)
	_spread()
	var heard := 0
	for one: Node in FenFoes.fen.all_of("crypt"):
		if one is MudMan and not one.is_out():
			one.ring(AT + BELL)
			heard += 1
	get_tree().call_group("notice", "tell", "종소리에 물이 떤다. 진흙에서 물기가 빠진다. 지금은 칼이 먹힌다!" if heard else "물에 잠긴 종이 길게 운다. 대답하는 것은 없다.")


## 물낯을 따라 번지는 고리
func _spread() -> void:
	if _ripple == null:
		_ripple = MeshInstance3D.new()
		var ring := TorusMesh.new()
		ring.inner_radius = 0.94
		ring.outer_radius = 1.0
		ring.rings = 48
		ring.ring_segments = 4
		_ripple.mesh = ring
		var look := StandardMaterial3D.new()
		look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		look.albedo_color = Color(0.35, 0.55, 0.60, 0.4)
		_ripple.material_override = look
		_ripple.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_ripple)
	_ripple.position = AT + Vector3(BELL.x, WATER + 0.01, BELL.z)
	_ripple.visible = true
	_ripple.scale = Vector3(1.0, 0.25, 1.0)
	var go := create_tween()
	go.set_parallel()
	go.tween_property(_ripple, "scale", Vector3(19.0, 0.25, 19.0), 2.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	go.tween_property(_ripple.material_override, "albedo_color:a", 0.0, 2.6).from(0.4)
	go.chain().tween_callback(func() -> void: _ripple.visible = false)


## 예배당은 처음 내려갈 때 세운다. 밖에 있는 동안에는 가리고, 안에 있는 동안에는 바깥이 가려진다(outside.gd)
func _light_up(on: bool) -> void:
	if on and _hall == null:
		WildPlaces.gather()
		_hall = Node3D.new()
		add_child(_hall)
		var body := StaticBody3D.new()
		_hall.add_child(body)
		_hall.add_child(WildPlaces._piece("drownedchapel", Transform3D(Basis(), AT), body))
		_hall.add_child(WildPlaces._piece("fallenbell", Transform3D(Basis(Vector3.UP, 0.7), AT + BELL), body))
		var sheet := MeshInstance3D.new()
		sheet.mesh = PlaneMesh.new()
		sheet.mesh.size = Vector2(34.0, 17.0)
		sheet.material_override = WildPlaces.look("stillwater")
		sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sheet.position = AT + Vector3(0, WATER, 0)
		_hall.add_child(sheet)
		var night := MeshInstance3D.new()          # 벽 모서리의 틈으로 바깥이 비치지 않게 검은 상자로 감싼다
		var box := BoxMesh.new()
		box.size = Vector3(36.4, 15.0, 19.4)
		box.flip_faces = true
		var black := StandardMaterial3D.new()
		black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		black.albedo_color = Color.BLACK
		black.disable_fog = true
		night.mesh = box
		night.material_override = black
		night.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		night.position = AT + Vector3(0, 5.5, 0)
		_hall.add_child(night)
	if _hall != null:
		_hall.visible = on
	if on and _fires.is_empty():
		for i in FLAMES.size():
			var fire := WarFire.new(i < 4, 0.0)          # 제단의 촛불만 따뜻하다
			fire.glow = 1.25 if i < 4 else 0.55
			fire.scale = Vector3.ONE * (FLAMES[i][3] as float)
			fire.position = AT + Vector3(FLAMES[i][0], FLAMES[i][1], FLAMES[i][2])
			add_child(fire)
			_fires.append(fire)
		for one: Array in [[Vector3(-10.5, 4.8, 0.0), 2.4], [Vector3(1.5, 5.4, 0.0), 2.8]]:          # 물낯에서 되비친 빛. 기둥과 천장의 모양이 어둠 속에서도 읽힌다
			var wash := OmniLight3D.new()
			wash.light_color = Color(0.50, 0.68, 0.72)
			wash.light_specular = 0.0
			wash.omni_range = 15.0
			wash.omni_attenuation = 0.8
			wash.light_energy = one[1]
			wash.position = AT + one[0]
			_hall.add_child(wash)
	for fire in _fires:
		fire.visible = on
		fire.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED


func _process(delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
		return
	_still -= delta
	var now := holds(_player.global_position)
	if now != inside and not VillageRoom.moving:          # 쓰러져 깨어났거나 불러오기로 밖에 나갔다
		inside = now
		_light_up(now)
		if not now:
			FenFoes.fen._put_away("crypt")
	if not inside:
		return
	_next -= delta
	if _next < 0.0:
		_next = randf_range(1.4, 5.0)
		_drip.global_position = _player.global_position + Vector3(randf_range(-7, 7), 0.5, randf_range(-5, 5))
		_drip.stream = load("res://wilds/sounds/drip_%d.ogg" % randi_range(1, 3))
		_drip.pitch_scale = randf_range(0.7, 1.1)
		_drip.play()
