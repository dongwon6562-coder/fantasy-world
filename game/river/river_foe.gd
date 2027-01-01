class_name RiverFoe
extends WoodFoe
## 큰 강의 적이 함께 쓰는 것: 물에 뜨거나 잠기는 높이, 물보라와 물결, 배 흔들기.

static var _drop: Mesh

var _draft := 0.4                ## 떴을 때 물낯에서 내려간 깊이
var _spray: CPUParticles3D


func _level(at: Vector3) -> float:
	return Wilds.water_at(at)


## 그 자리의 물의 깊이. 물이 없으면 0
func _depth(at: Vector3) -> float:
	var level := _level(at)
	return maxf(level - Wilds.height(at.x, at.z), 0.0) if level > -INF else 0.0


func _ground(at: Vector3) -> float:
	var floor_ := Wilds.height(at.x, at.z)
	var level := _level(at)
	return maxf(floor_, level - _draft) if level > -INF else floor_


func _may_stand(to: Vector3) -> bool:
	return absf(_ground(to) - global_position.y) < 0.9


func _boat() -> Rowboat:
	var boat := Rowboat.near
	return boat if is_instance_valid(boat) and (boat.aboard or boat.standing) else null


## 사람이 탄 배를 친다
func _rock_boat(push: float) -> void:
	var boat := _boat()
	if boat == null:
		return
	var way := (boat.global_position - global_position) * Vector3(1, 0, 1)
	way = way.normalized() if way.length() > 0.1 else Vector3.RIGHT
	var flat := boat.global_basis.inverse() * way
	boat.jolt(Vector2(flat.x, flat.z) * 0.11 * push)
	boat.shove(way * 1.6 * push)


func _ripple(at: Vector3, strength: float) -> void:
	var forest := get_tree().get_first_node_in_group("forest")
	if forest != null:
		forest.ring(at, strength, get_tree().current_scene, _level(at))


func _splash(at: Vector3, big := 1.0) -> void:
	if _spray == null:
		_spray = CPUParticles3D.new()
		_spray.one_shot = true
		_spray.emitting = false
		_spray.amount = 46
		_spray.lifetime = 1.1
		_spray.explosiveness = 0.92
		_spray.direction = Vector3.UP
		_spray.spread = 38.0
		_spray.gravity = Vector3(0, -11.0, 0)
		_spray.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		_spray.local_coords = false
		if _drop == null:
			var ball := SphereMesh.new()
			ball.radius = 0.05
			ball.height = 0.14
			ball.radial_segments = 6
			ball.rings = 3
			var wet := StandardMaterial3D.new()
			wet.albedo_color = Color(0.78, 0.86, 0.88, 0.62)
			wet.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			wet.roughness = 0.15
			ball.material = wet
			_drop = ball
		_spray.mesh = _drop
		_spray.top_level = true
		add_child(_spray)
	_spray.global_position = at
	_spray.emission_sphere_radius = 0.45 * big
	_spray.initial_velocity_min = 2.0 * sqrt(big)
	_spray.initial_velocity_max = 5.6 * sqrt(big)
	_spray.scale_amount_min = 0.6 * sqrt(big)
	_spray.scale_amount_max = 1.7 * sqrt(big)
	_spray.restart()
	_ripple(at, 0.5 * big)
	_play(_feet, "toad_land", -3.0 + 3.0 * minf(big - 1.0, 2.0), 1.1 / sqrt(big))


func _learn() -> void:
	get_tree().call_group("notebook", "learn", title())
