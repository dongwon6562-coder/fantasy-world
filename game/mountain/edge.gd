class_name MountainEdge
extends Node3D
## 산길의 가장자리. 길에서 너무 멀어지지 않게 막고, 벼랑에서 떨어지면 다치게 한 뒤 길 위로 데려온다.

const STRAY := [8.0, 18.0]       ## 길에서 이만큼까지 벗어날 수 있다: 산기슭, 산
const SAFE := 5.0                ## 떨어져도 아프지 않은 높이(m)
const DEADLY := 17.0             ## 성한 몸이 견디지 못하는 높이
const STEEP := deg_to_rad(57.0)  ## 산에서는 손을 짚고 이만큼 가파른 데도 오른다
const DEEP := 40.0               ## 이만큼 떨어지고도 땅에 닿지 않으면 끝난 것이다
const FLOOR_LEFT := 3.0          ## 마지막 디딘 자리로 칠 수 있는 길과의 거리

static var here: MountainEdge

var spot := Vector3.INF          ## 마지막으로 길 위에 서 있던 자리

var _player: Node3D
var _dive := 0.0                 # 떨어지는 빠르기
var _from := 0.0                 # 발이 떨어진 높이
var _look := 0.0
var _busy := false
var _told := false
var _screen := CanvasLayer.new()
var _dark := ColorRect.new()


func _ready() -> void:
	here = self
	_screen.layer = 8
	_dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dark.color = Color(0, 0, 0, 0)
	_dark.visible = false
	_screen.add_child(_dark)
	add_child(_screen)


## 떨어지는 중에 저장하면 떨어지기 전의 자리를 남긴다
static func keepable(at: Vector3) -> Vector3:
	return here.spot if is_instance_valid(here) and here.spot.is_finite() and (here._dive > 4.0 or here._busy) else at


func _physics_process(delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
		return
	var at := _player.global_position
	if Wilds.holds(at):               # 동쪽 벌판의 끝은 벌판이 막는다. 망루에서 떨어지면 다친다
		_player.floor_max_angle = deg_to_rad(50.0)
		spot = Vector3.INF
		if _player.is_on_floor():
			var fell: float = _dive * _dive / (2.0 * _player.GRAVITY)
			_dive = 0.0
			if fell > SAFE and not _player.wounds.fallen and not _player.riding.is_on():
				_player.quake(0.09)
				_player.wounds.tumble((fell - SAFE * 0.6) / (DEADLY - SAFE * 0.6))
		else:
			_dive = maxf(-_player.velocity.y, 0.0)
		_from = at.y
		return
	if at.x > -46.5 or not Mountain.on_land(at) or IceCave.holds(at) or _player.wounds.fallen:
		_player.bound = Vector3.ZERO
		_player.floor_max_angle = deg_to_rad(45.0)
		_dive = 0.0
		_from = at.y
		if at.x > -46.5:
			spot = Vector3.INF
		return
	_player.floor_max_angle = STEEP
	var close := Mountain.near_path(at)
	var gap := Vector3(at.x - close.x, 0, at.z - close.z)
	var far := lerpf(STRAY[1], STRAY[0], smoothstep(-76.0, -62.0, at.x))
	_player.bound = gap.normalized() if gap.length() > far else Vector3.ZERO
	if gap.length() > far and not _told:
		_told = true
		get_tree().call_group("notice", "tell", "이 너머는 발 디딜 데가 없다. 길로 돌아가자.")
	if _busy:
		return
	if _player.is_on_floor():
		var drop: float = _dive * _dive / (2.0 * _player.GRAVITY)
		_dive = 0.0
		_from = at.y
		if drop > SAFE:
			_land(drop, gap.length())
			return
		_look -= delta
		if _look <= 0.0 and gap.length() < FLOOR_LEFT and absf(at.y - close.y) < 2.5:
			_look = 0.25
			spot = at
	else:
		_dive = maxf(-_player.velocity.y, 0.0)
		if _from - at.y > DEEP:
			_land(INF, INF)


func _land(drop: float, away: float) -> void:
	_player.quake(0.09)
	if spot.is_finite():             # 쓰러지면 떨어지기 전으로 돌아간다
		_player.wounds.tumble(1.0 if drop == INF else (drop - SAFE * 0.6) / (DEADLY - SAFE * 0.6))
	if _player.wounds.fallen or not spot.is_finite() or away < 4.0 and absf(_player.global_position.y - Mountain.near_path(_player.global_position).y) < 3.0:
		return
	_busy = true
	_dark.visible = true
	var fall := create_tween()
	fall.tween_interval(0.5)
	fall.tween_property(_dark, "color:a", 1.0, 0.9)
	fall.tween_interval(0.9)
	await fall.finished
	_player.global_position = spot + Vector3(0, 0.05, 0)
	_player.velocity = Vector3.ZERO
	_dive = 0.0
	_busy = false
	get_tree().call_group("notice", "tell", "바위를 붙들고 겨우 길까지 기어올랐다.")
	var rise := create_tween()
	rise.tween_property(_dark, "color:a", 0.0, 1.4)
	await rise.finished
	_dark.visible = _busy
