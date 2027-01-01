class_name Swim
extends Node3D
## 헤엄. 발이 닿지 않는 깊이에 들면 저절로 뜨고, 바닥이 닿거나 뭍을 짚으면 다시 선다. 헤엄치는 동안에는 player.perch가 이것을 가리켜 걸음과 칼이 쉰다.
## 막대를 살짝 밀면 개구리헤엄, 끝까지 밀면 힘껏 젓는다. 힘껏 저으면 숨이 차고, 강에서는 물살에 밀린다.

const IN := 1.34                 ## 이보다 깊으면 뜬다(m)
const OUT := 1.16                ## 이보다 얕으면 선다
const FLOAT := 1.47              ## 뜬 몸의 발이 물낯에서 내려간 깊이
const EYE := 1.63
const EASY := 1.35               ## 천천히 저을 때의 빠르기(m/s)
const HARD := 2.5                ## 힘껏 저을 때
const DRIFT := 0.75              ## 가장 센 물살에 밀리는 빠르기
const LAST := 55.0               ## 힘껏 저어서 숨이 다할 때까지(초)

static var total := 0.0          ## 지금까지 헤엄친 거리(m)

var swimming := false
var air := 1.0                   ## 남은 숨
var _time := 0.0
var _beat := 0.0                 # 팔을 한 번 젓는 동안 0~1
var _pull := 0.0
var _eye := Vector3.ZERO
var _rise := -1.0                # 뭍으로 오르는 동안 0~1
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _hands: Node3D
var _arms: Array[Node3D] = []
var _shown := 0.0
var _splash := AudioStreamPlayer.new()
var _stroke := AudioStreamPlayer.new()
var _gauge := ColorRect.new()
var _ring_in := 0.0
var _push := 0.0                 # 둑을 밀며 걸은 시간
@onready var _player: CharacterBody3D = get_parent()


func remember() -> Dictionary:
	return {total = total}


func recall(kept: Dictionary) -> void:
	total = kept.get("total", 0.0)


func _ready() -> void:
	total = 0.0
	Memory.keep(self, "swim")
	top_level = true
	_splash.stream = load("res://forest/sounds/splash_1.ogg")
	_splash.volume_db = -6.0
	add_child(_splash)
	_stroke.stream = load("res://forest/sounds/splash_2.ogg")
	add_child(_stroke)
	var layer := CanvasLayer.new()
	layer.layer = 9
	_gauge.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_gauge.offset_top = -40
	_gauge.offset_bottom = -35
	_gauge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gauge.visible = false
	layer.add_child(_gauge)
	add_child(layer)


## 지금 깊은 물에 들어가도 되는가
func able() -> bool:
	return swimming or not _player.riding.is_on() and _player.held_load() == null


func eye() -> Vector3:
	return _eye


func _physics_process(delta: float) -> void:
	if swimming:
		_swim(delta)
		return
	air = minf(air + delta / 14.0, 1.0)
	var at := _player.global_position
	if _player.perch != null or not able() or _player._seated or not Wilds.holds(at):
		return
	if Wilds.water_at(at) - at.y > IN:
		_start()
	else:
		_wade(delta, at)


## 발은 닿지만 둑이 허리보다 높은 얕은 물: 둑 쪽으로 계속 걸으면 짚고 올라선다
func _wade(delta: float, at: Vector3) -> void:
	var input: Vector2 = _player._stick_value + _player._keyboard()
	var still := Vector2(_player.velocity.x, _player.velocity.z).length() < 0.6
	if input.length() < 0.5 or not still or _player.wounds.fallen or not (Wilds.water_at(at) - at.y > 0.25 or RiverLand.in_basin(at)):
		_push = 0.0
		return
	_push += delta
	if _push < 0.3:
		return
	_push = 0.1
	_reach(Basis(Vector3.UP, _player._yaw) * Vector3(input.x, 0, input.y).normalized(), at.y + OUT + 0.2)
	if _rise >= 0.0:
		if _to.y > at.y + 1.35:
			_rise = -1.0
			return
		_push = 0.0
		swimming = true
		_player.blade.sheathe()
		_player.perch = self
		_eye = _player.get_global_transform_interpolated().origin + Vector3.UP * _player._height
		_build()


func _start() -> void:
	swimming = true
	_time = 0.0
	_beat = 0.0
	_rise = -1.0
	_player.blade.sheathe()
	_player.perch = self
	_eye = _player.get_global_transform_interpolated().origin + Vector3.UP * _player._height
	if _player.velocity.y < -2.5:
		_splash.pitch_scale = randf_range(0.8, 0.95)
		_splash.play()
		_player.quake(0.05)
		_ring(0.0, 1.0)
		_ring(0.5, 0.8)
	_build()
	if total == 0.0:
		get_tree().call_group("notice", "tell", "발이 닿지 않는다. 힘껏 저으면 빠르지만 숨이 찬다.")


func _stop() -> void:
	swimming = false
	_player.perch = null
	_player._height = clampf(_eye.y - _player.global_position.y, 0.5, 1.7)
	_player.velocity = Vector3(_player.velocity.x, 0.0, _player.velocity.z) * 0.6


func _swim(delta: float) -> void:
	_time += delta
	if _rise >= 0.0:
		_climb(delta)
		return
	var at := _player.global_position
	var level := Wilds.water_at(at)
	if level == -INF:                     # 물 밖으로 밀려났다
		_stop()
		return
	var deep := level - Wilds.height(at.x, at.z)
	if _time > 0.3 and deep < OUT and level - at.y < FLOAT + 0.1:
		_stop()
		return
	var input: Vector2 = _player._stick_value + _player._keyboard() if not _player.wounds.fallen else Vector2.ZERO
	var strength := clampf(input.length(), 0.0, 1.0)
	if strength < 0.12:
		strength = 0.0
	var hard := smoothstep(0.7, 1.0, strength)
	air = clampf(air + delta * (-hard / LAST if strength > 0.0 else 1.0 / 20.0), 0.0, 1.0)
	if Gear.worth("relic", "swim", 0.0) > 0.0:       # 강의 심장
		air = 1.0
	var tired := lerpf(0.55, 1.0, smoothstep(0.0, 0.25, air))
	# 팔은 앞으로 뻗고(느리게) 옆으로 당긴다(힘이 실린다)
	var was := _beat
	_beat = fposmod(_beat + delta / lerpf(2.1, 1.25, hard) * (1.0 if strength > 0.0 else 0.0), 1.0)
	if strength == 0.0 and _beat > 0.02:
		_beat = fposmod(_beat + delta * 0.5, 1.0) if _beat < 0.96 else 0.0
	_pull = pow(maxf(sin((_beat - 0.42) / 0.45 * PI), 0.0), 0.8) if _beat > 0.42 and _beat < 0.87 else 0.0
	if was < 0.45 and _beat >= 0.45 and strength > 0.0:
		_stroke.pitch_scale = randf_range(0.75, 0.95)
		_stroke.volume_db = lerpf(-20.0, -12.0, hard)
		_stroke.play()
		_ring(0.9, 0.55)
	var pace := lerpf(EASY * 0.7, HARD, smoothstep(0.12, 1.0, strength)) * tired * (0.55 + 1.1 * _pull) if strength > 0.0 else 0.0
	if input.y > 0.0:
		pace *= 0.6
	var way := Basis(Vector3.UP, _player._yaw) * Vector3(input.x, 0, input.y).normalized()
	var flow := Country.flow_at(at) * DRIFT * smoothstep(0.6, 2.0, deep) * (1.0 - Gear.worth("relic", "swim", 0.0))
	var target := way * pace + Vector3(flow.x, 0, flow.y)
	var v := _player.velocity
	v.x = lerpf(v.x, target.x, 1.0 - exp(-2.6 * delta))
	v.z = lerpf(v.z, target.z, 1.0 - exp(-2.6 * delta))
	var off := level - FLOAT - at.y
	v.y = clampf(lerpf(v.y, off * 2.6, 1.0 - exp(-3.2 * delta)), -7.0, 2.2)
	if _player.bound:
		v -= _player.bound * maxf(v.dot(_player.bound), 0.0)
	_player.velocity = v
	_player.safe_margin = maxf(0.001, maxf(absf(at.x), absf(at.z)) * 1e-6)
	_player.move_and_slide()
	total += Vector2(_player.global_position.x - at.x, _player.global_position.z - at.z).length()
	_player.warmth.bite(maxf(Season.cold(), 0.0) * delta / 70.0)
	_ring_in -= delta
	if _ring_in < 0.0:
		_ring_in = 1.1
		_ring(0.1, 0.35)
	if strength > 0.0 and _player.get_slide_collision_count() > 0 and _time > 0.4:
		_reach(way, level)


## 물가가 가파르거나 나루의 마루가 있으면 짚고 오른다
func _reach(way: Vector3, level: float) -> void:
	var at := _player.global_position
	var space := _player.get_world_3d().direct_space_state
	var over := Vector3(at.x, level + 1.5, at.z)
	var up := PhysicsRayQueryParameters3D.create(Vector3(at.x, level + 0.2, at.z), over, 1, [_player.get_rid()])
	if space.intersect_ray(up):
		return
	for far: float in [0.55, 0.9]:
		var down := PhysicsRayQueryParameters3D.create(over + way * far, over + way * far + Vector3.DOWN * 2.6, 1, [_player.get_rid()])
		var hit := space.intersect_ray(down)
		if hit and hit.normal.y > 0.6 and hit.position.y > level - OUT + 0.15:
			var to: Vector3 = hit.position + Vector3.UP * 0.03
			if _player.test_move(Transform3D(_player.global_basis, to + Vector3.UP * 0.05), Vector3.UP * 0.05):
				continue
			_from = at
			_to = to
			_rise = 0.0
			_stroke.play()
			return


func _climb(delta: float) -> void:
	_rise = minf(_rise + delta / 0.85, 1.0)
	var t := smoothstep(0.0, 1.0, _rise)
	_player.velocity = Vector3.ZERO
	_player.global_position = Vector3(lerpf(_from.x, _to.x, smoothstep(0.35, 1.0, _rise)), lerpf(_from.y, _to.y, smoothstep(0.0, 0.75, _rise)), lerpf(_from.z, _to.z, smoothstep(0.35, 1.0, _rise)))
	_player._swing = 0.05 * sin(t * PI)
	if _rise >= 1.0:
		_player._swing = 0.0
		_stop()


func _ring(ahead: float, strength: float) -> void:
	var at := _player.global_position + Basis(Vector3.UP, _player._yaw) * Vector3.FORWARD * ahead
	var level := Wilds.water_at(at)
	if level > -INF:
		get_tree().get_first_node_in_group("forest").ring(at, strength, get_tree().current_scene, level)


func _build() -> void:
	if _hands != null:
		return
	_hands = Node3D.new()
	add_child(_hands)
	for s: float in [-1.0, 1.0]:
		var hand := Node3D.new()
		var arm: Node3D = load("res://people/models/arm_hold.glb").instantiate()
		PersonLook.dress(arm)
		Gear.keep_dressed(arm, "hold")
		hand.add_child(arm)
		_hands.add_child(hand)
		_arms.append(hand)
		for mesh: GeometryInstance3D in hand.find_children("*", "MeshInstance3D", true, false):
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _process(delta: float) -> void:
	_gauge.visible = swimming and air < 0.97
	if _gauge.visible:
		_gauge.offset_left = -90.0 * air
		_gauge.offset_right = 90.0 * air
		_gauge.color = UiStyle.GOLD if air > 0.25 else Color(0.86, 0.30, 0.18)
	_shown = move_toward(_shown, 1.0 if swimming and _rise < 0.0 and not _player.wounds.fallen else 0.0, delta * 2.5)
	visible = _shown > 0.01
	if not swimming:
		return
	var body := _player.get_global_transform_interpolated().origin
	var level := Wilds.water_at(body)
	var goal := body + Vector3.UP * EYE
	if _rise < 0.0 and level > -INF:
		goal.y = maxf(goal.y, level + 0.11) + 0.018 * sin(_time * 1.7) + 0.035 * _pull
	_eye = Vector3(goal.x, lerpf(_eye.y, goal.y, 1.0 - exp(-9.0 * delta)), goal.z)
	_player._swing = lerpf(_player._swing, 0.014 * sin(_time * 1.3), 1.0 - exp(-4.0 * delta))
	if _hands == null or not visible:
		return
	# 개구리헤엄의 팔: 가슴 앞에서 모아 앞으로 뻗고, 바깥으로 벌려 당긴 뒤 다시 모은다
	var t := _beat
	var out := smoothstep(0.40, 0.72, t) - smoothstep(0.80, 1.0, t)
	var fore := smoothstep(0.02, 0.36, t) - smoothstep(0.52, 0.86, t)
	global_transform = Transform3D(Basis(Vector3.UP, _player.rotation.y) * Basis(Vector3.RIGHT, clampf(_player._nod, -0.5, 0.1) * 0.55), _eye)
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		var at := Vector3(s * (0.10 + 0.34 * out), lerpf(-0.19, -0.155, fore) - 0.05 * out - 0.5 * (1.0 - _shown), -0.34 - 0.27 * fore)
		_arms[i].transform = Transform3D(Basis.from_euler(Vector3(0.10 + 0.25 * out, s * lerpf(0.30, -0.35, out), -s * PI * lerpf(0.94, 0.66, out))) * Basis.from_scale(Vector3(s, 1, 1)), at)
