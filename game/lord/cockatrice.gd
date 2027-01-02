class_name Cockatrice
extends BladeBird
## 돌닭. 들장미 골짜기의 석상들은 모두 이놈과 눈이 마주친 것들이다. 칼깃새처럼 내달리고 쪼지만, 이따금 멈춰 서서 노려본다.
## 눈이 타오르는 동안 마주 보면 몸이 굳는다. 고개를 돌리거나 방패로 눈을 가리면 괜찮다. 빛 마법을 비추면 제 눈이 먼다.

const GLARE := 2.9
const FAR := 15.0
const CHILL := 0.58              ## 마주 보는 1초마다 굳는 만큼

var _cold := randf_range(1.0, 5.0)


func _init() -> void:
	_body.free()
	_body = CockatriceBody.new()


func title() -> String:
	return "cockatrice"


func _ready() -> void:
	super()
	fights.append("glare")
	_body.scale = Vector3.ONE * (1.12 + 0.03 * (lv - 24))


func might() -> float:
	return 1.9


func threat() -> float:
	return 0.0 if state == "glare" else super()


func bristle() -> void:
	super()
	_tell("warn2", "목을 부풀리고 낮게 운다. 둘레의 돌사람들은 모두 이쪽을 보고 있다.")


func _process(delta: float) -> void:
	super(delta)
	_cold -= delta
	(_body as CockatriceBody).glare = move_toward((_body as CockatriceBody).glare, float(state == "glare"), delta * 2.5)
	_body.shine = (_body as CockatriceBody).glare


func _tries_other(near: float) -> bool:
	if _cold > 0.0 or near > 12.0 or den.living().any(func(one: WoodFoe) -> bool: return one.state == "glare"):
		return false
	_cold = randf_range(6.0, 11.0)
	_tell("glare", "눈이 타오른다! 마주 보면 몸이 굳는다. 고개를 돌리거나 방패로 눈을 가리자.")
	_say("creeper_hiss", 3.0, 0.8)
	_begin("glare", GLARE)
	return true


func _more(delta: float) -> void:
	if state != "glare":
		return
	_settle(delta, 18.0)
	_face(_player.global_position, 3.0 * delta)
	if _time > 0.55 and _is_met():
		if Stony.on(get_tree()).feed(CHILL * delta):
			_say("wyvern_shriek", 0.0, 1.5)
			_play(_feet, "toad_land", 0.0, 1.3)
			Input.vibrate_handheld(260)
			_wait = -1.0
			_begin("aim", 0.45)
			return
	if _time > _until:
		_wait = randf_range(0.6, 1.8)
		_begin("circle")


## 눈이 마주쳤는가
func _is_met() -> bool:
	if _player.blade.guarding or _gap().length() > FAR or absf(_off(_player.global_position)) > 0.5:
		return false
	var camera := get_viewport().get_camera_3d()
	var eyes := global_position + Vector3(0, 2.0, 0)
	var to := eyes - camera.global_position
	if -camera.global_basis.z.dot(to.normalized()) < 0.80:
		return false
	var query := PhysicsRayQueryParameters3D.create(camera.global_position, eyes)
	query.exclude = [_solid.get_rid(), _player.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _ease(delta: float) -> void:
	super(delta)
	if state == "glare":
		_body.flare = move_toward(_body.flare, 1.0, delta * 8.0)
		_body.growl = move_toward(_body.growl, 1.0, delta * 10.0)


func dazzled(from: Vector3, power: float) -> void:
	if state == "glare":
		_tell("blind", "빛이 눈을 찔렀다. 돌닭이 눈을 감고 비틀거린다.")
		_begin("reel", 2.8 * power)
		return
	super(from, power)


func _hit(from: Vector3, power: float, heavy: bool) -> void:
	if state == "glare" and heavy:
		_begin("reel", 1.2)
		_say("squawk_1", 1.0, 0.7)
		return
	super(from, power, heavy)


func _leave_feathers() -> void:
	_leave_spot(Vector3(0, 0.3, 0), 2.3, "깃과 비늘 거두기", "눈은 천으로 덮고, 쇠처럼 굳은 깃과 꼬리의 비늘을 거두었다.", {"bladefeather": 2, "leather": 2})
