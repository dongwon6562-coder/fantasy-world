class_name FenShot
extends Node3D
## 늪의 적이 던지고 뱉는 것: 진흙 사람의 진흙 덩이(발이 느려진다), 물뱀의 독침(따갑고 숨이 차다). 포물선을 그리며 떨어진다.

const FAST := 15.0
const FALL := 9.0

static var _looks := {}
static var _ball: SphereMesh

var kind := "mud"                  ## mud, venom
var _way := Vector3.ZERO
var _much := 0.0
var _foe: WoodFoe
var _player: Node3D
var _time := 0.0
var _gone := false


static func throw(what: String, parent: Node, from: Vector3, to: Vector3, much: float, foe: WoodFoe, player: Node3D) -> void:
	var made := FenShot.new()
	var time := maxf(from.distance_to(to) / FAST, 0.25)
	made.kind = what
	made._way = (to - from) / time + Vector3.UP * FALL * 0.5 * time
	made._much = much
	made._foe = foe
	made._player = player
	parent.add_child(made)
	made.global_position = from


static func look(what: String) -> Material:
	if not _looks.has(what):
		var made := StandardMaterial3D.new()
		made.albedo_color = Color(0.075, 0.055, 0.036) if what == "mud" else Color(0.36, 0.52, 0.06, 0.88)
		made.roughness = 0.35 if what == "mud" else 0.08
		if what == "venom":
			made.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			made.emission_enabled = true
			made.emission = Color(0.20, 0.34, 0.02)
			made.emission_energy_multiplier = 0.5
		_looks[what] = made
	return _looks[what]


func _ready() -> void:
	if _ball == null:
		_ball = SphereMesh.new()
		_ball.radius = 0.5
		_ball.height = 1.0
		_ball.radial_segments = 12
		_ball.rings = 6
	for i in 5:
		var node := MeshInstance3D.new()
		node.mesh = _ball
		node.material_override = look(kind)
		node.scale = Vector3(1.0, 0.86, 1.12) * (0.36 if kind == "mud" else 0.26) * (1.0 - 0.17 * i)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)


func _physics_process(delta: float) -> void:
	_time += delta
	if _gone:
		if _time > 1.2:
			queue_free()
		return
	if not is_instance_valid(_foe):
		queue_free()
		return
	_way.y -= FALL * delta
	global_position += _way * delta
	for i in 5:
		(get_child(i) as Node3D).position = -_way * 0.020 * i + Vector3(sin(_time * 21.0 + i * 2.0), cos(_time * 18.0 + i), 0) * 0.05 * i
	var body: Vector3 = _player.global_position + Vector3(0, 0.95, 0)
	if global_position.distance_to(body) < 0.85:
		_player.wounds.hurt(_much, global_position - _way.normalized(), _foe.title(), _foe)
		if kind == "mud":
			_player.slow(0.45, 2.2)
			get_tree().call_group("notice", "tell", "진흙이 온몸에 들러붙어 걸음이 무겁다.")
		else:
			_player.slow(0.65, 1.6)
		_burst()
	elif global_position.y < (FenCrypt.AT.y + 0.3 if FenCrypt.inside else maxf(Wilds.height(global_position.x, global_position.z), Wilds.water_at(global_position))) or _time > 4.0:
		_burst()


func _burst() -> void:
	_gone = true
	_time = 0.0
	for child: Node3D in get_children():
		child.visible = false
	var spray := CPUParticles3D.new()
	spray.one_shot = true
	spray.amount = 18
	spray.lifetime = 0.8
	spray.explosiveness = 1.0
	spray.direction = Vector3.UP
	spray.spread = 70.0
	spray.gravity = Vector3(0, -11, 0)
	spray.initial_velocity_min = 1.2
	spray.initial_velocity_max = 3.8
	spray.scale_amount_min = 0.05
	spray.scale_amount_max = 0.14
	spray.mesh = _ball
	spray.material_override = look(kind)
	add_child(spray)
	spray.emitting = true
	if is_instance_valid(_foe):
		_foe._play(_foe._feet, "toad_pop", -4.0, 0.8 if kind == "mud" else 1.3)
