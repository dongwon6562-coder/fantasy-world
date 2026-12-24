extends Node
## 기기가 버거워하면 화질을 한 단계씩 낮추고, 여유가 오래 이어지면 한 단계 올린다.
## 사람과 가까운 곳의 선명함을 가장 늦게 포기한다.

const TARGET_FPS := 60.0
const SETTLE_TIME := 6.0         ## 장면을 막 불러왔을 때는 재지 않는다
const WINDOW := 2.5              ## 이만큼씩 모아 평균을 낸다
const SLOW := 0.90               ## 목표의 이 비율보다 느리면 낮춘다
const PATIENCE := 45.0           ## 이만큼 계속 여유로우면 올려 본다

## 뒤로 갈수록 가볍다. scale: 그리는 해상도, grass: 풀이 보이는 거리 배율, shadow: 그림자 해상도와 거리
const LEVELS := [
	{scale = 0.90, grass = 1.0, shadow = 4096, far = 48.0, msaa = Viewport.MSAA_4X},
	{scale = 0.80, grass = 1.0, shadow = 4096, far = 48.0, msaa = Viewport.MSAA_2X},
	{scale = 0.72, grass = 0.7, shadow = 3072, far = 40.0, msaa = Viewport.MSAA_2X},
	{scale = 0.64, grass = 0.5, shadow = 2048, far = 32.0, msaa = Viewport.MSAA_2X},
	{scale = 0.55, grass = 0.35, shadow = 2048, far = 24.0, msaa = Viewport.MSAA_DISABLED},
]

signal changed(level: int)

var active := not OS.has_feature("editor")   ## 개발 화면에서는 재지 않는다
var level := 1
var _elapsed := 0.0
var _frames := 0
var _span := 0.0
var _calm := 0.0
var _raise_limit := 0            # 느려서 내려온 단계로는 바로 돌아가지 않는다


func _ready() -> void:
	_apply()


func _process(delta: float) -> void:
	_elapsed += delta
	if not active or _elapsed < SETTLE_TIME:
		return
	_frames += 1
	_span += delta
	if _span < WINDOW:
		return
	var fps := _frames / _span
	_frames = 0
	_span = 0.0
	if fps < TARGET_FPS * SLOW:
		_calm = 0.0
		if level < LEVELS.size() - 1:
			_raise_limit = level + 1
			_set_level(level + 1)
	else:
		_calm += WINDOW
		if _calm > PATIENCE and level > _raise_limit:
			_set_level(level - 1)
		elif _calm > PATIENCE * 4.0 and level > 0:   # 잠깐 느렸던 것일 수도 있으니 한참 뒤에 다시 해 본다
			_raise_limit = level - 1


func _set_level(value: int) -> void:
	level = value
	_calm = 0.0
	_elapsed = SETTLE_TIME - 1.5   # 바꾼 직후의 덜컥임은 재지 않는다
	_apply()
	changed.emit(level)


func _apply() -> void:
	var now: Dictionary = LEVELS[level]
	var view := get_viewport()
	view.scaling_3d_scale = now.scale
	view.msaa_3d = now.msaa
	RenderingServer.directional_shadow_atlas_set_size(now.shadow, true)
	get_tree().call_group("quality", "set_quality", now)
