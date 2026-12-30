class_name Warden
extends Sentinel
## 돌지기. 깊은 홀의 단 위에 서 있다가 누가 다가오면 가슴의 푸른 돌이 켜진다.
## 큰 칼을 내려찍으면 칼끝이 돌바닥에 박혀 잠깐 뽑지 못한다. 그때 가슴의 돌이 드러난다.
## 반쯤 무너지면 사나워져 칼을 되돌려 베고, 내려찍은 자리에서 푸른 물결이 바닥을 타고 퍼진다. 기둥 뒤에 서면 물결이 닿지 않는다.

signal raged

const STUCK := [0.10, 1.25]      ## 내려찍은 뒤 칼이 박혀 있는 동안
const WEAK := 2.1                ## 드러난 돌을 칠 때
const RAGE := 0.55               ## 이만큼 남으면 사나워진다
const ROAR := 2.3
const WAVE_HURT := 0.17
const STAB := [3.4, 6.2]         ## 이 사이의 거리에서는 찌르며 뛰어든다

var fierce := false              ## 사나워졌다

var _lamp := OmniLight3D.new()   # 가슴의 돌이 몸과 바닥을 비춘다
var _stab_wait := 2.0
var _fall_wait := 5.0             # 천장의 돌을 떨어뜨릴 때까지
var _stuck := 0.0                # 칼이 박혀 있는 남은 시간


func _init() -> void:
	super("warden")


func _ready() -> void:
	super()
	add_to_group("warden")
	_lamp.light_color = Color(0.25, 0.60, 1.0)
	_lamp.omni_range = 5.5
	_lamp.omni_attenuation = 1.2
	_lamp.light_energy = 0.0
	add_child(_lamp)


## 가슴의 돌이 드러났는가
func is_open() -> bool:
	return _stuck > 0.0 or super()


func _process(delta: float) -> void:
	_stuck = maxf(_stuck - delta, 0.0)
	super(delta)
	_lamp.light_energy = _glow * 1.5
	_lamp.visible = _glow > 0.01
	if _lamp.visible:
		_lamp.global_position = body.body.chest() + _ahead() * 0.95 if state != "dead" else global_position + Vector3(0, 1.2, 0)
	if state == "still":
		return
	var hot := 1.0 + 0.5 * float(fierce) + 1.3 * float(is_open() and state != "dead") * (0.75 + 0.25 * sin(Time.get_ticks_msec() * 0.012))
	(body as WardenBody).awake = _glow * hot
	if state == "roar":
		_walk().face(_mark())
		body.guard = 1.0
		if _time > ROAR:
			_begin("chase")
	elif state == "call":            # 칼을 쳐들고 울어 천장을 흔든다
		_walk().face(_mark())
		body.guard = 1.0
		(body as WardenBody).awake = _glow * 3.0
		_player.quake(0.014)
		if _time > 1.5:
			_begin("chase")


func is_hunting() -> bool:
	return state in ["roar", "call"] or super()


func _attack(how := "") -> void:
	if how == "" and not band.swinging.has(self):
		how = "chop" if randf() < 0.42 else "sweep"
	super(how)


func _chase(delta: float) -> void:
	_stab_wait -= delta
	_fall_wait -= delta * float(fierce)
	if _fall_wait < 0.0 and Deep.holds(_player.global_position):
		_fall_wait = randf_range(13.0, 18.0)
		_shake_ceiling()
		return
	var way := _gap()
	if _stab_wait < 0.0 and way.length() > STAB[0] and way.length() < STAB[1] and absf(_off(way)) < 0.25 and _can_see():
		_stab_wait = randf_range(4.0, 7.0) * (0.7 if fierce else 1.0)
		_attack("stab")
		return
	super(delta)


## 천장의 돌이 떨어진다. 셋은 가던 쪽을 앞질러 노리고, 나머지는 둘레에 흩어진다
func _shake_ceiling() -> void:
	_walk().stop()
	_begin("call")
	body.speak("warden_roar", 4.0)
	get_tree().call_group("notice", "tell", "천장이 운다. 어두워지는 자리에서 벗어나자!")
	for i in 8:
		var wait := 0.35 + i * 0.32
		get_tree().create_timer(wait).timeout.connect(func() -> void:
			if state == "dead" or not fierce or not is_inside_tree():
				return
			var at: Vector3 = _player.global_position + _player.velocity * Vector3(1, 0, 1) * 0.6
			if i % 3 != 0:                  # 셋만 똑바로 노린다
				at = _player.global_position + Vector3(randf_range(-4.5, 4.5), 0, randf_range(-4.5, 4.5))
			at.y = global_position.y
			var query := PhysicsRayQueryParameters3D.create(_player.global_position + Vector3(0, 1, 0), at + Vector3(0, 1, 0), 1)
			query.exclude = [_player.get_rid(), _solid.get_rid()]
			if get_world_3d().direct_space_state.intersect_ray(query).is_empty():
				StoneFall.drop(get_parent(), at, 0.18, "warden", null, _player))


func _swinging(delta: float) -> void:
	if _swing == "stab" and body.windup() > 0.80 and _gap().length() > _k.reach * 0.62:      # 찌르며 미끄러져 들어온다
		_glide(_ahead() * 11.0, delta)
	if not body.is_swinging() and _gap().length() < _k.reach + 1.0:
		if _swing == "sweep" and randf() < (0.8 if fierce else 0.3):
			_begin("chase")
			_attack("back")
			return
		if _swing == "back" and fierce and randf() < 0.5:
			_begin("chase")
			_attack("chop")
			return
	super(delta)


func _on_struck() -> void:
	super()
	if state != "swing":
		return
	_player.quake(0.030 * clampf(1.6 - _player_gap().length() / 9.0, 0.0, 1.0))
	if _swing != "chop":
		return
	_feet.stream = load("res://guild/sounds/warden_slam.ogg")
	_feet.play()
	_player.quake(0.05 * clampf(1.4 - _player_gap().length() / 12.0, 0.0, 1.0))
	get_tree().create_timer(STUCK[0]).timeout.connect(func() -> void:
		if state == "swing":
			_stuck = STUCK[1])
	if fierce:
		var wave := StoneWave.new(self, _player, WAVE_HURT)
		get_parent().add_child(wave)
		wave.global_position = global_position + _ahead() * _k.reach * 0.8 + Vector3(0, 0.05, 0)


func _begin(next: String) -> void:
	if next != "swing":
		_stuck = 0.0
	super(next)


func cut(from: Vector3, power: float, heavy: bool) -> bool:
	if state == "roar":
		(body as WardenBody).hurt = 0.4
		return false
	var soft := super(from, power * (WEAK if _stuck > 0.0 else 1.0), heavy)
	if soft and state != "dead":
		body.speak("warden_core", 2.0)
		get_tree().call_group("notebook", "learn", "deep")
	return soft


## 불은 드러난 돌에 맞아야 뜨겁다
func burn(from: Vector3, fire := true) -> void:
	if state == "roar":
		return
	if _stuck > 0.0:
		hp -= _k.burn * Foe.burn(self)
		(body as WardenBody).hurt = 1.0
	super(from, fire)


func _take(amount: float, from: Vector3, shock: float) -> void:
	super(amount, from, shock)
	if state != "dead" and not fierce and hp < _k.hp * RAGE:
		fierce = true
		_strain = 0.0
		_walk().stop()
		body.stagger(from, 0.0)
		_begin("roar")
		body.speak("warden_roar", 7.0)
		_player.quake(0.06)
		raged.emit()


## 홀을 벗어나면 단으로 돌아가고 금이 아문다
func _give_up() -> void:
	super()
	hp = _k.hp
	fierce = false


## 쓰러지면 돌의 빛이 꺼진다
func _search() -> void:
	_searched = true
	Gear.gain({"blue": 5, "scrap": 4})
	get_tree().call_group("deep", "take_heart")


## 바닥을 타고 퍼지는 푸른 물결
class StoneWave:
	extends MeshInstance3D
	const FAST := 7.5
	const FAR := 11.0

	var _from: Node3D
	var _player: Node3D
	var _hurt := 0.0
	var _far := 0.6
	var _done := false

	func _init(from: Node3D, player: Node3D, much: float) -> void:
		_from = from
		_player = player
		_hurt = much
		var quad := PlaneMesh.new()
		quad.size = Vector2.ONE * 2.0
		mesh = quad
		var made := ShaderMaterial.new()
		made.shader = load("res://guild/shaders/stone_wave.gdshader")
		material_override = made
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	func _physics_process(delta: float) -> void:
		var before := _far
		_far += FAST * delta
		scale = Vector3(_far, 1.0, _far)
		material_override.set_shader_parameter("size", _far)
		material_override.set_shader_parameter("much", 1.0 - smoothstep(FAR * 0.55, FAR, _far))
		if _far > FAR:
			queue_free()
			return
		var way := (_player.global_position - global_position) * Vector3(1, 0, 1)
		if _done or way.length() > _far or way.length() < before - 0.4 or not is_instance_valid(_from):
			return
		_done = true
		var query := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 0.35, 0), _player.global_position + Vector3(0, 0.4, 0))
		query.exclude = [_player.get_rid(), _from._solid.get_rid()]
		if get_world_3d().direct_space_state.intersect_ray(query).is_empty():
			_player.wounds.hurt(_hurt, global_position, "warden", _from)
