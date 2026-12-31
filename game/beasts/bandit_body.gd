class_name BanditBody
extends GoblinBody
## 산적의 몸. 고블린의 몸놀림에 왼손을 더한다: 방패를 들고, 창과 대검을 두 손으로 쥐고, 활을 쏜다.
## 모형은 art/people의 도구로 만든 네 사람(bandit1~4)이고, 옷의 빛깔과 복면으로 서로 달라진다.

const READY_BLADE := [Vector3(-0.25, 1.04, 0.32), Vector3(-0.12, 0.80, 0.58)]
const READY_SPEAR := [Vector3(-0.27, 1.04, -0.02), Vector3(0.16, 0.10, 0.98)]
const READY_GREAT := [Vector3(-0.12, 1.08, 0.36), Vector3(-0.42, 0.74, 0.52)]
## 자리는 키 1.7m의 모형에서 잰 것. 표의 뜻은 GoblinBody.KINDS와 같다. shapes 입을 모형들, off 왼손이 쥐는 자리(무기를 따라 앞으로)
const BANDITS := {
	"bandit": {
		shapes = ["bandit1"],
		swings = {
			"chop": [[0.0, Vector3(-0.25, 1.04, 0.32), Vector3(-0.12, 0.80, 0.58)], [0.44, Vector3(-0.25, 1.58, 0.06), Vector3(-0.05, 0.62, -0.78)], [0.60, Vector3(-0.24, 1.62, 0.02), Vector3(-0.05, 0.50, -0.86)],
				[0.74, Vector3(-0.08, 1.06, 0.55), Vector3(0.08, -0.26, 0.95)], [0.92, Vector3(0.00, 0.80, 0.48), Vector3(0.20, -0.70, 0.66)], [1.36, Vector3(-0.25, 1.04, 0.32), Vector3(-0.12, 0.80, 0.58)]],
			"sweep": [[0.0, Vector3(-0.25, 1.04, 0.32), Vector3(-0.12, 0.80, 0.58)], [0.40, Vector3(-0.52, 1.24, 0.04), Vector3(-0.72, 0.30, -0.62)], [0.54, Vector3(-0.54, 1.24, -0.01), Vector3(-0.70, 0.22, -0.68)],
				[0.68, Vector3(-0.12, 1.12, 0.56), Vector3(0.05, 0.02, 1.0)], [0.82, Vector3(0.22, 1.04, 0.38), Vector3(0.86, -0.05, 0.50)], [1.26, Vector3(-0.25, 1.04, 0.32), Vector3(-0.12, 0.80, 0.58)]],
			"back": [[0.0, Vector3(0.14, 1.06, 0.42), Vector3(0.70, 0.30, 0.60)], [0.20, Vector3(0.24, 1.20, 0.26), Vector3(0.88, 0.34, -0.10)], [0.32, Vector3(0.25, 1.22, 0.24), Vector3(0.88, 0.34, -0.20)],
				[0.45, Vector3(-0.08, 1.10, 0.56), Vector3(0.02, 0.00, 1.0)], [0.58, Vector3(-0.46, 1.06, 0.34), Vector3(-0.86, -0.05, 0.50)], [1.05, Vector3(-0.25, 1.04, 0.32), Vector3(-0.12, 0.80, 0.58)]],
			"bash": [[0.0, Vector3(-0.25, 1.04, 0.32), Vector3(-0.12, 0.80, 0.58)], [0.22, Vector3(-0.30, 1.02, 0.18), Vector3(-0.20, 0.84, 0.44)], [0.34, Vector3(-0.31, 1.02, 0.16), Vector3(-0.20, 0.84, 0.44)],
				[0.46, Vector3(-0.32, 0.98, 0.10), Vector3(-0.30, 0.80, 0.50)], [0.62, Vector3(-0.32, 0.98, 0.10), Vector3(-0.30, 0.80, 0.50)], [0.98, Vector3(-0.25, 1.04, 0.32), Vector3(-0.12, 0.80, 0.58)]],
		},
		hits = {"chop": 0.73, "sweep": 0.67, "back": 0.44, "bash": 0.45}, twist = {"chop": Vector3(16, 14, 0), "sweep": Vector3(5, 32, 0), "back": Vector3(4, -30, 0), "bash": Vector3(14, -24, 0)},
		relaxed = [Vector3(-0.27, 0.86, 0.14), Vector3(-0.10, -0.30, 0.95)], ready = READY_BLADE,
		quick = 1.35, low = 0.05, mouth = 1.55, unit = 6.0, far = 60.0, stout = 1.15,
	},
	"pike": {
		shapes = ["bandit2"], off = 0.46,
		swings = {
			"stab": [[0.0, READY_SPEAR[0], READY_SPEAR[1]], [0.42, Vector3(-0.31, 1.12, -0.16), Vector3(0.12, 0.02, 0.99)], [0.58, Vector3(-0.32, 1.13, -0.20), Vector3(0.12, 0.01, 0.99)],
				[0.70, Vector3(-0.16, 1.18, 0.42), Vector3(0.05, -0.02, 1.0)], [0.84, Vector3(-0.16, 1.17, 0.40), Vector3(0.05, -0.03, 1.0)], [1.25, READY_SPEAR[0], READY_SPEAR[1]]],
			"jab": [[0.0, READY_SPEAR[0], READY_SPEAR[1]], [0.18, Vector3(-0.30, 1.10, -0.10), Vector3(0.12, 0.03, 0.99)], [0.26, Vector3(-0.30, 1.10, -0.12), Vector3(0.12, 0.03, 0.99)],
				[0.37, Vector3(-0.17, 1.16, 0.38), Vector3(0.05, 0.02, 1.0)], [0.46, Vector3(-0.17, 1.15, 0.36), Vector3(0.05, 0.01, 1.0)], [0.85, READY_SPEAR[0], READY_SPEAR[1]]],
			"sweep": [[0.0, READY_SPEAR[0], READY_SPEAR[1]], [0.46, Vector3(-0.36, 1.06, 0.10), Vector3(-0.78, 0.06, 0.62)], [0.62, Vector3(-0.37, 1.05, 0.08), Vector3(-0.84, 0.05, 0.54)],
				[0.80, Vector3(-0.16, 0.98, 0.34), Vector3(0.05, -0.12, 0.99)], [0.96, Vector3(-0.02, 0.98, 0.30), Vector3(0.80, -0.10, 0.60)], [1.50, READY_SPEAR[0], READY_SPEAR[1]]],
		},
		hits = {"stab": 0.69, "jab": 0.36, "sweep": 0.79}, twist = {"stab": Vector3(12, 26, 0), "jab": Vector3(8, 18, 0), "sweep": Vector3(6, 34, 0)},
		relaxed = [Vector3(-0.26, 1.02, 0.12), Vector3(-0.06, 0.98, 0.16)], ready = READY_SPEAR,
		quick = 1.5, low = 0.06, mouth = 1.55, unit = 6.0, far = 60.0, stout = 1.05,
	},
	"archer": {
		shapes = ["bandit3", "bandit2"],
		swings = {"shot": [[0.0, Vector3.ZERO, Vector3.UP], [2.25, Vector3.ZERO, Vector3.UP]]}, hits = {"shot": 1.75}, twist = {"shot": Vector3.ZERO},
		relaxed = [Vector3.ZERO, Vector3.UP], ready = [Vector3.ZERO, Vector3.UP],
		quick = 1.45, low = 0.03, mouth = 1.52, unit = 6.0, far = 60.0, stout = 1.0,
	},
	"chief": {
		shapes = ["bandit4"], off = -0.155, big = 1.07,
		swings = {
			"chop": [[0.0, READY_GREAT[0], READY_GREAT[1]], [0.56, Vector3(-0.16, 1.66, 0.10), Vector3(-0.12, 0.52, -0.84)], [0.80, Vector3(-0.15, 1.69, 0.06), Vector3(-0.12, 0.42, -0.90)],
				[0.97, Vector3(-0.04, 1.02, 0.56), Vector3(0.04, -0.34, 0.94)], [1.22, Vector3(-0.02, 0.76, 0.50), Vector3(0.10, -0.76, 0.62)], [1.90, READY_GREAT[0], READY_GREAT[1]]],
			"sweep": [[0.0, READY_GREAT[0], READY_GREAT[1]], [0.50, Vector3(-0.42, 1.26, 0.16), Vector3(-0.80, 0.26, -0.52)], [0.70, Vector3(-0.43, 1.26, 0.12), Vector3(-0.78, 0.20, -0.58)],
				[0.88, Vector3(-0.06, 1.08, 0.54), Vector3(0.02, -0.06, 1.0)], [1.05, Vector3(0.18, 1.00, 0.40), Vector3(0.84, -0.12, 0.50)], [1.62, READY_GREAT[0], READY_GREAT[1]]],
			"back": [[0.0, Vector3(0.12, 1.02, 0.42), Vector3(0.80, 0.02, 0.60)], [0.30, Vector3(0.20, 1.22, 0.26), Vector3(0.86, 0.30, -0.36)], [0.46, Vector3(0.21, 1.24, 0.24), Vector3(0.84, 0.30, -0.44)],
				[0.64, Vector3(-0.04, 1.08, 0.54), Vector3(0.02, -0.06, 1.0)], [0.80, Vector3(-0.32, 1.02, 0.40), Vector3(-0.84, -0.10, 0.50)], [1.40, READY_GREAT[0], READY_GREAT[1]]],
			"leap": [[0.0, READY_GREAT[0], READY_GREAT[1]], [0.60, Vector3(-0.12, 1.74, 0.06), Vector3(-0.06, 0.50, -0.86)], [1.00, Vector3(-0.11, 1.77, 0.02), Vector3(-0.06, 0.38, -0.92)],
				[1.16, Vector3(-0.04, 0.96, 0.56), Vector3(0.02, -0.44, 0.90)], [1.75, Vector3(-0.02, 0.70, 0.52), Vector3(0.04, -0.78, 0.62)], [2.45, READY_GREAT[0], READY_GREAT[1]]],
			"stab": [[0.0, READY_GREAT[0], READY_GREAT[1]], [0.44, Vector3(-0.30, 1.20, 0.10), Vector3(0.10, 0.02, 0.99)], [0.66, Vector3(-0.31, 1.20, 0.06), Vector3(0.10, 0.01, 0.99)],
				[0.80, Vector3(-0.06, 1.20, 0.58), Vector3(0.02, -0.03, 1.0)], [1.05, Vector3(-0.06, 1.18, 0.56), Vector3(0.02, -0.05, 1.0)], [1.60, READY_GREAT[0], READY_GREAT[1]]],
		},
		hits = {"chop": 0.95, "sweep": 0.86, "back": 0.62, "leap": 1.14, "stab": 0.79}, twist = {"chop": Vector3(18, 12, 0), "sweep": Vector3(6, 32, 0), "back": Vector3(5, -32, 0), "leap": Vector3(26, 6, 0), "stab": Vector3(10, 24, 0)},
		relaxed = [Vector3(-0.17, 1.00, 0.40), Vector3(-0.58, 0.66, 0.48)], ready = READY_GREAT,
		quick = 1.15, low = 0.05, mouth = 1.62, unit = 8.0, far = 80.0, stout = 1.6,
	},
}
## 방패의 자리와 향하는 쪽: 걸을 때, 겨눌 때, 막을 때, 밀칠 때
const SHIELD := [[Vector3(0.29, 0.94, 0.17), Vector3(0.80, 0.0, 0.60)], [Vector3(0.13, 1.16, 0.36), Vector3(0.20, 0.02, 0.98)], [Vector3(0.03, 1.27, 0.43), Vector3(0.0, 0.10, 1.0)], [Vector3(0.02, 1.24, 0.60), Vector3(0.0, 0.04, 1.0)]]
const HANDS_UP := Vector3(0.36, 1.60, 0.16)
const REST_ARMS := {"left_arm": Vector3(2, 0, 1), "left_elbow": Vector3.ZERO}

var block := 0.0                   ## 방금 받아 낸 정도. 스스로 잦아든다
var shape := ""                    ## 입은 모형
var beaten := false                ## 무기를 버리고 손을 들었다
var pleading := false              ## 손을 들고 있다
var bow: Fighter                   ## 활을 든 사람의 두 손
var _shield: Node3D
var _dye := 0.0                    # 옷의 빛깔을 고르는 수
var _shield_grip: Variant          # 왼손에서 본 방패의 자리
var _up := 0.0                     # 손을 든 정도


func _book() -> Dictionary:
	return BANDITS


## 덩치가 크면 손을 몸에서 더 떼어 놓는다
func _shape_of(look: float) -> String:
	if _kind.has("big"):
		_kind = _kind.duplicate(true)
		for swing: String in _kind.swings:
			for beat: Array in _kind.swings[swing]:
				beat[1] = _out_of_belly(beat[1])
		for pose: Array in [_kind.relaxed, _kind.ready]:
			pose[0] = _out_of_belly(pose[0])
	var all: Array = _kind.shapes
	shape = all[int(look * 100.0) % all.size()]
	return shape


static func _out_of_belly(at: Vector3) -> Vector3:
	return at * 1.05 + Vector3(0, 0, 0.15 * clampf(1.0 - at.z / 0.62, 0.0, 1.0) * smoothstep(1.6, 1.3, at.y))


## 옷의 빛깔을 바꾸고 복면을 벗기거나 씌운다. 가벼운 모형까지 단 다음에 몸집을 키운다
func _clad(model: Node3D) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = int(fmod(_dye * 977.0, 1.0) * 100000.0) + 7
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if mesh.name.begins_with("cloth") and who != "chief":
			mesh.material_override = mesh.material_override.duplicate()
			var tint: Vector3 = mesh.material_override.get_shader_parameter("tint")
			var dye := Color(tint.x, tint.y, tint.z)
			dye = Color.from_hsv(fposmod(dye.h + dice.randf_range(-0.03, 0.03), 1.0), clampf(dye.s * dice.randf_range(0.7, 1.15), 0.0, 1.0), dye.v * dice.randf_range(0.72, 1.35))
			mesh.material_override.set_shader_parameter("tint", Vector3(dye.r, dye.g, dye.b))
		elif mesh.name == "steel__cuirass":      # 오래 닦지 않은 쇠
			mesh.material_override = mesh.material_override.duplicate()
			mesh.material_override.set_shader_parameter("tint", Vector3(0.17, 0.165, 0.158))
			mesh.material_override.set_shader_parameter("stain_amount", 0.85)
			mesh.material_override.set_shader_parameter("dull", 0.24)
	PersonLook.lighten(model, shape)
	if _kind.has("big"):
		_grow(model, _kind.big)


func setup(kind: String, holds: String, look: float) -> void:
	_dye = look
	super(kind, holds, look)
	body._rest_pose = body._rest_pose.duplicate()
	body.always_seen = true
	if who == "archer":
		_held.visible = false
		bow = Fighter.new()
		bow.name = "Fighter"
		body.owner.add_child(bow)
		bow.setup(body, "bow")
		bow.loosed.connect(func() -> void:
			_hit = true
			struck.emit())
	elif weapon == "sword":
		_shield = _make_shield()
		_shield.name = "Shield"
		add_child(_shield)
		for mesh: GeometryInstance3D in _shield.find_children("*", "MeshInstance3D", true, false):
			mesh.layers |= 2
			mesh.visibility_range_end = 45.0


func _make_shield() -> Node3D:
	return Arms.make("shield")


func _make_held() -> Node3D:
	return Arms.make("arrow" if who == "archer" else weapon)


## 뼈를 늘리고 살과 옷을 그만큼 부풀린다
func _grow(model: Node3D, by: float) -> void:
	var skeleton: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
	var grown := {}
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if mesh.skin == null:
			continue
		if not grown.has(mesh.skin):
			var skin: Skin = mesh.skin.duplicate()
			for i in skin.get_bind_count():
				skin.set_bind_pose(i, Transform3D(Basis.from_scale(Vector3.ONE * by), Vector3.ZERO) * skin.get_bind_pose(i))
			grown[mesh.skin] = skin
		mesh.skin = grown[mesh.skin]
	for bone in skeleton.get_bone_count():
		var rest := skeleton.get_bone_rest(bone)
		rest.origin *= by
		skeleton.set_bone_rest(bone, rest)
		skeleton.set_bone_pose_position(bone, rest.origin)


func _process(delta: float) -> void:
	if not is_visible_in_tree() or body.skeleton == null:
		return
	block = move_toward(block, 0.0, delta / 0.45)
	_up = move_toward(_up, float(pleading), delta * 2.2)
	if beaten:
		_surrender()
		_calm(delta)
		return
	if bow != null:
		_calm(delta)
		bow.drawn = guard > 0.05
		if _swing:
			_time = bow._time if bow.is_swinging() else 99.0
			if _time >= 99.0:
				_swing = ""
		return
	super(delta)
	if _kind.has("big") and body.grasp.has("right"):
		body.grasp.right.wide = 1.1  # 몸통이 두꺼워 팔꿈치를 벌린다
	if body.fallen or body.is_lying():
		body.grasp.erase("left")
		_cling()
		return
	if _shield != null:
		_hold_shield()
	else:
		var off: float = _kind.off
		if who == "pike" and _swing in ["stab", "jab"]:      # 내지르는 동안 자루가 왼손 안에서 미끄러진다
			var beat: float = _kind.hits[_swing]
			off = lerpf(off, 0.16, smoothstep(beat * 0.80, beat, _time) * (1.0 - smoothstep(beat * 1.25, _kind.swings[_swing][-1][0], _time)))
		var at: Vector3 = _held.transform * Vector3(0, 0, off)
		body.grasp.left = _kept({at = at, along = _held.basis.z, much = (1.0 - 0.6 * shaken) * (1.0 if _swing or not _kind.has("big") else smoothstep(0.1, 0.6, guard)), wide = 1.1 if _kind.has("big") else 0.45})


func _hold_shield() -> void:
	var spot: Array = [(SHIELD[0][0] as Vector3).lerp(SHIELD[1][0], guard).lerp(SHIELD[2][0], block), (SHIELD[0][1] as Vector3).lerp(SHIELD[1][1], guard).lerp(SHIELD[2][1], block)]
	if _swing == "bash":
		var out := smoothstep(0.34, 0.45, _time) * (1.0 - smoothstep(0.55, 0.9, _time))
		var pull := smoothstep(0.05, 0.30, _time) * (1.0 - smoothstep(0.34, 0.42, _time))
		spot = [spot[0].lerp(SHIELD[3][0], out) + Vector3(0.03, 0, -0.10) * pull, spot[1].lerp(SHIELD[3][1], maxf(out, pull))]
	elif _swing:
		var beat: float = _kind.hits[_swing]
		if _time > beat * 0.7:       # 벨 때는 방패가 옆으로 열린다
			spot[0] += Vector3(0.12, -0.08, -0.14) * sin(PI * clampf((_time - beat * 0.7) / 0.65, 0.0, 1.0))
	body.grasp.left = _kept({at = spot[0], along = Vector3(0.10, 0.98, 0.10), much = 1.0 - 0.5 * shaken})
	var face: Vector3 = (spot[1] as Vector3).normalized()
	_shield.transform = Transform3D(Basis.looking_at(-face, Vector3.UP), (body.grasp.left.held_at as Vector3) + face * 0.036)


func _kept(hold: Dictionary) -> Dictionary:
	var last: Dictionary = body.grasp.get("left", {})
	hold.held_at = last.get("held_at", hold.at)
	hold.held_along = last.get("held_along", hold.along)
	return hold


## 쓰러져도 방패는 팔에 묶여 있다
func _cling() -> void:
	if _shield == null or _shield.get_parent() != self:
		return
	var hand := body.skeleton.global_transform * body.skeleton.get_bone_global_pose(body.skeleton.find_bone("left_hand"))
	if _shield_grip == null:
		_shield_grip = hand.affine_inverse() * _shield.global_transform
	_shield.global_transform = hand * (_shield_grip as Transform3D)


## 무기를 휘두르지 않는 몸에서도 비틀거림은 잦아든다
func _calm(delta: float) -> void:
	shaken = move_toward(shaken, 0.0, delta / 0.55)
	_flinch = move_toward(_flinch, 0.0, delta / 0.42)
	_knelt = lerpf(_knelt, kneel, 1.0 - exp(-(11.0 if kneel > _knelt else 4.0) * delta))
	body.bare = move_toward(body.bare, 0.0, delta * 3.0)


func _surrender() -> void:
	if body.fallen or body.is_lying() or _up <= 0.0:
		body.grasp.clear()
		return
	for side: String in ["left", "right"]:
		var at := HANDS_UP * Vector3(1.0 if side == "left" else -1.0, 1.0, 1.0) + Vector3(0, -0.34 * _knelt, 0)
		var last: Dictionary = body.grasp.get(side, {})
		body.grasp[side] = {at = at, along = Vector3(0, 0.96, -0.20), much = _up, held_at = last.get("held_at", at), held_along = last.get("held_along", Vector3.UP)}


func lean() -> void:
	if bow != null and not beaten:
		bow.guard = guard
		return
	super()
	if pleading:
		body.walk.low = 0.36 * _knelt
		body._rest_pose.spine_1 = Vector3(4, 0, 0)
		body._rest_pose.neck = Vector3(14, 0, 0) * _knelt


func swing(kind: String) -> void:
	super(kind)
	if bow != null:
		bow.shoot()


func stagger(from: Vector3, much := 1.0) -> void:
	super(from, much)
	if bow != null:
		bow.stagger(from, much)


## 무기와 방패를 던지고 손을 든다
func give_up() -> void:
	if beaten:
		return
	if bow != null:
		bow.lay_down(global_position + global_basis.x * 0.45 + global_basis.z * 0.3, global_rotation.y)
		bow.set_process(false)
		bow._arrow.visible = false
		body.grasp.clear()
	else:
		drop()
	if _shield != null:
		_drop_shield()
	beaten = true
	pleading = true


func drop() -> void:
	_swing = ""
	if bow == null and _held.get_parent() == self:
		super()


func _drop_shield() -> void:
	var at := _shield.global_transform
	remove_child(_shield)
	get_parent().add_child(_shield)
	_shield.top_level = true
	_shield.global_transform = at
	var tween := create_tween().set_parallel()
	tween.tween_property(_shield, "global_position", Vector3(at.origin.x, global_position.y + 0.07, at.origin.z) + global_basis.x * 0.35, 0.45).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(_shield, "quaternion", Quaternion(Basis(Vector3.RIGHT, -PI / 2.0 + 0.06)), 0.45)


func speak(sound: String, louder := 0.0) -> void:
	_voice.stream = load(sound if sound.begins_with("res://") else "res://beasts/sounds/%s.ogg" % sound)
	_voice.volume_db = louder
	_voice.play()
