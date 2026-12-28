class_name Warmth
extends CanvasLayer
## 몸의 온기. 겨울에 밖에 오래 있으면 식고, 실내나 불가에서 돌아온다. 다 식어도 얼어 죽지는 않지만 걸음이 굼뜨고 몸이 상한다.
## 두꺼운 겉옷을 입으면 훨씬 천천히 식는다. 화면 가장자리에 끼는 서리로 알려 준다.

const FREEZE := 330.0            ## 맨몸으로 가장 추운 밤에 온기가 다 빠지는 시간(초)
const THAW := 32.0               ## 방 안에서 온기가 다 돌아오는 시간
const BY_FIRE := 14.0            ## 불가에서 돌아오는 시간
const REACH := 3.6               ## 불의 온기가 닿는 거리
const COOL := 0.55               ## 이 아래면 쌀쌀하다
const COLD := 0.28               ## 이 아래면 덜덜 떨린다
const NUMB := 0.04               ## 이 아래면 몸이 상한다
const SAFE := 0.38               ## 추위만으로는 이보다 더 다치지 않는다
const CAVE := 0.65               ## 얼음 동굴은 한여름에도 이만큼 춥다
const WORDS := [[0.80, "몸이 따뜻하다"], [COOL, "몸에 찬 기운이 돈다"], [COLD, "쌀쌀해서 손이 곱는다"], [NUMB, "추워서 온몸이 떨린다"], [-1.0, "꽁꽁 얼어붙었다"]]

var warm := 1.0

var _told := 0                   # 0 말하지 않음, 1 쌀쌀하다, 2 춥다, 3 얼었다
var _frost := ColorRect.new()
var _seen := 0.0
var _look := 0.0
var _by_fire := false


func _ready() -> void:
	layer = 6
	_frost.set_anchors_preset(Control.PRESET_FULL_RECT)
	_frost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frost.visible = false
	var material := ShaderMaterial.new()
	material.shader = load("res://player/frost.gdshader")
	_frost.material = material
	add_child(_frost)
	Memory.keep(self, "warmth")


func remember() -> Dictionary:
	return {warm = warm, told = _told}


func recall(kept: Dictionary) -> void:
	warm = clampf(kept.get("warm", 1.0), 0.0, 1.0)
	_told = int(kept.get("told", 0))


func _process(delta: float) -> void:
	var player: Node3D = get_parent()
	_look -= delta
	if _look <= 0.0:
		_look = 0.4
		_by_fire = _is_by_fire(player.global_position)
	var passed: float = delta * Day.hurry
	var cold := chill_at(player.global_position)
	if _by_fire:
		warm = move_toward(warm, 1.0, passed / BY_FIRE)
	elif cold <= 0.0:
		warm = move_toward(warm, 1.0, passed / THAW)
	else:
		warm = maxf(warm - passed / FREEZE * cold * (1.0 - Gear.worth("cloak", "warm", 0.0)) * (0.7 if player.hunger.hearty > 0.0 else 1.0), 0.0)
	if warm <= NUMB and player.wounds.health > SAFE:
		player.wounds.health = maxf(player.wounds.health - passed / 110.0, SAFE)
	_tell()
	_seen = lerpf(_seen, 1.0 - smoothstep(0.0, COOL, warm), 1.0 - exp(-1.5 * delta))
	_frost.visible = _seen > 0.01
	if _frost.visible:
		_frost.material.set_shader_parameter("much", _seen)


## 그 자리의 추위. 실내나 지하면 0
func chill_at(at: Vector3) -> float:
	if IceCave.holds(at):
		return CAVE
	if Season.cold() <= 0.0 or Place.is_indoors(at):
		return 0.0
	return minf(Season.cold() * (1.25 if Mountain.on_land(at) else 1.0), 1.2)


func _is_by_fire(at: Vector3) -> bool:
	return get_tree().get_nodes_in_group("warm_fires").any(func(fire: HearthFire) -> bool:
		return fire.is_visible_in_tree() and fire.middle().distance_squared_to(at) < REACH * REACH)


func _tell() -> void:
	if warm > 0.9:
		_told = 0
	elif _by_fire:
		return
	elif warm < NUMB and _told < 3:
		_told = 3
		_say("손끝에 감각이 없다. 더 있으면 몸이 상한다. 불가로 가자.")
	elif warm < COLD and _told < 2:
		_told = 2
		_say("이가 딱딱 부딪친다. 불을 쬐거나 안으로 들어가야겠다.")
	elif warm < COOL and _told < 1:
		_told = 1
		_say("얼음이 온기를 빨아들인다. 여기 오래 있으면 몸이 언다." if IceCave.holds(get_parent().global_position) else "바람이 뼛속까지 스민다." + ("" if Gear.worn.cloak else " 이 차림으로는 겨울을 나기 힘들겠다. 천을 파는 리네트에게 가 보자."))


## 차가운 숨을 맞으면 온기를 빼앗긴다
func bite(much: float) -> void:
	warm = maxf(warm - much * (1.0 - Gear.worth("cloak", "warm", 0.0) * 0.6), 0.0)


## 뜨거운 것을 먹고 마시면 속이 데워진다
func sip(much: float) -> void:
	warm = minf(warm + much, 1.0)


func pace() -> float:
	return lerpf(0.80, 1.0, smoothstep(0.0, COLD, warm))


func words() -> String:
	for step: Array in WORDS:
		if warm > step[0]:
			return step[1]
	return ""


func _say(text: String) -> void:
	get_tree().call_group("notice", "tell", text)
