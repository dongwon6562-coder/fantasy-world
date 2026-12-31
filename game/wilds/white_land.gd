class_name WhiteLand
extends Node3D
## 하얀 절벽과 나루에서 살아 움직이는 것들: 등대의 불, 절벽에서 떨어지는 실폭포, 나룻배, 그네, 벌통, 이끼 돌문, 언덕의 용.

const FARE := 2
const BEACON := Vector3(1440.0, 0.0, 1950.0)          ## 등대의 가운데. 불은 받침에서 18m 위
const LANDING := Vector2(1313.0, 1938.0)               ## 동쪽 물가의 나루
const QUAY := Vector2(1263.0, 1938.0)                  ## 읍의 부두
const FALL := Vector3(1337.6, 32.5, 1732.0)
const SWING := Vector2(430.0, 2080.0)
const HIVES := Vector2(648.0, 1940.5)
const GATE := Vector2(246.0, 1606.0)
const DRAGON := Vector2(1700.0, 1812.0)

static var here: WhiteLand

var _fire: HearthFire
var _glow: MeshInstance3D
var _shine: OmniLight3D
var _shown := 0.0
var _lamps: Array[OmniLight3D] = []      # 읍의 길가에 매단 등불
var _look := 0.0
var _honey := -1
var _swung := -1
var _gated := -1


func _ready() -> void:
	here = self
	name = "WhiteLand"
	Memory.keep(self, "white_land")
	add_child(Waterfall.new(FALL, 8.5, Vector3(-1, 0, 0), 1.7))
	_light_up()
	_hang_lamps()
	_spot(LANDING, 1.0, 3.6, func() -> String: return "나룻배로 나루 읍에 건너가기 (동전 %s 닢)" % Purse.words(FARE), _pay_and_cross.bind(false))
	_spot(QUAY, 1.0, 3.4, func() -> String: return "나룻배로 하얀 절벽 쪽에 건너가기 (동전 %s 닢)" % Purse.words(FARE), _pay_and_cross.bind(true))
	_spot(SWING, 0.9, 2.6, func() -> String: return "그네에 앉기", _sway)
	_spot(HIVES, 0.8, 2.8, func() -> String: return "벌통에 귀 대기" if _honey == Day.count or Day.night > 0.5 else "벌통에서 꿀 조금 뜨기", _dip)
	_spot(GATE, 1.2, 2.8, func() -> String: return "이끼 돌문 지나가기", _pass)
	_spot(DRAGON, 0.5, 5.0, func() -> String: return "하얀 용 살펴보기", func() -> void:
		_tell("풀을 걷어 내고 하얀 흙을 드러내 그린 용이다. 누가 해마다 가장자리의 풀을 새로 베어 주는지, 선이 어제 그은 듯 또렷하다."))


func remember() -> Dictionary:
	return {honey = _honey, swung = _swung, gated = _gated}


func recall(kept: Dictionary) -> void:
	_honey = int(kept.get("honey", -1))
	_swung = int(kept.get("swung", -1))
	_gated = int(kept.get("gated", -1))


func _player() -> Node3D:
	return get_tree().get_first_node_in_group("player")


func _spot(at: Vector2, high: float, far: float, words: Callable, act: Callable) -> void:
	var spot := Spot.new(Wilds.on(at.x, at.y, high), far, func() -> String:
		return "" if Village.locking or _player() == null or _player().riding.is_on() or Indoors.now() != "" or get_tree().get_nodes_in_group("beasts").any(func(beast: Node) -> bool: return beast.is_hunting()) else words.call())
	spot.used.connect(act)
	add_child(spot)


func _tell(words: String) -> void:
	get_tree().call_group("notice", "tell", words)


## 꼭대기의 봉화. 해가 기울면 켜지고 골짜기 어디서나 보인다
func _light_up() -> void:
	var top := Wilds.on(BEACON.x, BEACON.z, 18.25)
	_fire = HearthFire.new()
	_fire.setup(Vector3.ZERO, 1.7, 30.0)
	_fire.position = top
	add_child(_fire)
	_shine = OmniLight3D.new()
	_shine.position = top + Vector3.UP * 0.9
	_shine.light_color = Color(1.0, 0.56, 0.22)
	_shine.omni_range = 26.0
	_shine.omni_attenuation = 1.3
	_shine.distance_fade_enabled = true
	_shine.distance_fade_begin = 160.0
	_shine.distance_fade_length = 60.0
	add_child(_shine)
	_glow = MeshInstance3D.new()
	var card := QuadMesh.new()
	card.size = Vector2(7.5, 7.5)
	var look := StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	look.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	look.disable_fog = true
	var fade := GradientTexture2D.new()
	var colors := Gradient.new()
	colors.offsets = [0.0, 0.10, 0.35, 1.0]
	colors.colors = [Color(1.0, 0.86, 0.62), Color(1.0, 0.58, 0.24, 0.8), Color(0.9, 0.36, 0.10, 0.16), Color(0.8, 0.3, 0.1, 0.0)]
	fade.gradient = colors
	fade.fill = GradientTexture2D.FILL_RADIAL
	fade.fill_from = Vector2(0.5, 0.5)
	fade.fill_to = Vector2(1.0, 0.5)
	fade.width = 128
	fade.height = 128
	look.albedo_texture = fade
	card.material = look
	_glow.mesh = card
	_glow.position = _shine.position
	_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_glow.visibility_range_end = 2600.0
	add_child(_glow)
	_burn(0.0)


## 등롱마다 길바닥에 떨어지는 빛 하나. 멀어지면 저절로 꺼진다
func _hang_lamps() -> void:
	for one: Array in Wilds.here.plan.laid.ferrytown[1]:
		if one[0] != "lamp":
			continue
		var lamp := OmniLight3D.new()
		lamp.position = Wilds.on(one[1], one[2], 2.75) + Vector3(0, 0, 0.75).rotated(Vector3.UP, one[3])
		lamp.light_color = Color(1.0, 0.62, 0.30)
		lamp.omni_range = 10.0
		lamp.omni_attenuation = 1.2
		lamp.light_specular = 0.3
		lamp.distance_fade_enabled = true
		lamp.distance_fade_begin = 45.0
		lamp.distance_fade_length = 20.0
		lamp.visible = false
		add_child(lamp)
		_lamps.append(lamp)


func _burn(much: float) -> void:
	_shown = much
	var flick := 0.88 + 0.12 * sin(Time.get_ticks_msec() * 0.011) * sin(Time.get_ticks_msec() * 0.0047)
	_shine.visible = much > 0.02
	_glow.visible = much > 0.02
	_shine.light_energy = 5.5 * much * flick
	(_glow.mesh.surface_get_material(0) as StandardMaterial3D).albedo_color = Color(1, 1, 1, much * flick)


func _process(delta: float) -> void:
	var want := smoothstep(0.12, 0.45, Day.night) if Village.is_alive("brunhild") else 0.0          # 등대지기가 없으면 불도 없다
	if want > 0.0 or _shown > 0.0:
		_burn(move_toward(_shown, want, delta * 0.5))
	_look -= delta
	if _look > 0.0:
		return
	_look = 0.5
	var dark := smoothstep(0.12, 0.5, Day.night)
	for lamp in _lamps:
		lamp.visible = dark > 0.02
		lamp.light_energy = 2.6 * dark
	var camera := get_viewport().get_camera_3d()
	var near := camera != null and camera.global_position.distance_to(_fire.global_position) < 240.0
	_fire.visible = _shown > 0.1 and near
	_fire.process_mode = Node.PROCESS_MODE_INHERIT if _fire.visible else Node.PROCESS_MODE_DISABLED
	_fire.listen(_fire.visible and camera.global_position.distance_to(_fire.global_position) < 60.0)


static func is_at_quay(at: Vector3) -> bool:
	return Vector2(at.x, at.z).distance_to(QUAY) < 16.0


## 뱃사공이 없는 때에는 상자에 동전을 넣고 제 손으로 줄을 당긴다
func _pay_and_cross(east: bool) -> void:
	if Purse.pay(FARE):
		cross(east)
	else:
		_tell("동전이 모자란다. 배를 묶은 고리가 꿈쩍도 하지 않는다.")


func cross(east: bool) -> void:
	Village.black_out("줄을 당길 때마다 물이 뱃전을 두드렸다. 강 한가운데에서 바람이 바뀌었다.", func() -> void:
		Day.pass_time(12.0)
		var player := _player()
		var health: float = player.wounds.health
		var to := LANDING + Vector2(2.0, 0.0) if east else QUAY - Vector2(2.0, 0.0)
		var look := Vector2(1372, 1950) if east else Vector2(1236, 1946)
		player.release(Wilds.on(to.x, to.y, 0.3), Wilds.on(look.x, look.y, 2.0))
		player.wounds.health = health)


func _sway() -> void:
	var words := "발끝이 꽃 위를 스치고, 한 번 높이 오르자 강이 끝까지 보였다."
	if Day.night > 0.5:
		words = "어둠 속에서 그네만 삐걱거렸다. 멀리 등대의 불이 눈높이에서 오르내린다."
	Village.black_out(words, func() -> void:
		Day.pass_time(20.0)
		if _swung != Day.count:
			_swung = Day.count
			_player().wounds.health = minf(_player().wounds.health + 0.25, 1.0))


func _dip() -> void:
	if _honey == Day.count or Day.night > 0.5:
		_tell("짚 안쪽에서 낮고 고른 소리가 난다. 백 명쯤이 입을 다물고 부르는 노래 같다.")
		return
	_honey = Day.count
	_player().wounds.health = minf(_player().wounds.health + 0.15, 1.0)
	_tell("손가락에 묻은 꿀에서 보랏빛 꽃 냄새가 난다. 벌 한 마리가 따라와 귀 옆을 두 바퀴 돌고 갔다.")


## 여관 '세 돛'의 강 쪽 방에서 하룻밤
func sleep(then: Callable) -> void:
	var player := _player()
	var hurt: bool = player.wounds.health < 0.95
	Village.black_out("'세 돛'의 이층에서 잠들었다. 창 밖에서 강이 밤새 같은 말을 했다." + (" 상처가 아물었다." if hurt else ""), func() -> void:
		Happenings.sleep_through()
		Day.skip_to("morning", Room.MORNING)
		Weather.sleep_through()
		get_tree().call_group("errands", "start_day")
		player.wounds.heal(1.0)
		player.hunger.sleep()
		player.release(Wilds.on(1177.0, 1937.6, 0.2), Wilds.on(1210.0, 1943.0, 1.4))
		then.call())


## 이끼 돌문. 밤에 지나면 하루에 한 번, 어딘가 다른 물가로 나온다
func _pass() -> void:
	if Day.night < 0.5:
		_tell("문을 지났다. 아무 일도 없다. 다만 새소리가 방금까지와 조금 다르다.")
	elif _gated == Day.count:
		_tell("돌이 이슬에 젖어 있다. 오늘 밤은 문이 한 번 숨을 쉬었다.")
	else:
		_gated = Day.count
		Village.black_out("문을 지나는데 발밑의 이끼가 물처럼 출렁였다. 돌아보니 숲이 없었다.", func() -> void:
			Day.pass_time(5.0)
			var player := _player()
			var health: float = player.wounds.health
			player.release(Wilds.on(430.0, 2086.0, 0.3), Wilds.on(560.0, 1990.0, 8.0))
			player.wounds.health = health)
