extends Node
## 기기가 버거워하면 화질을 한 단계씩 낮추고, 여유가 있으면 다시 올린다.
## 느린 까닭이 그림이 아니라 계산이면 화질을 낮춰도 빨라지지 않으므로, 화면은 그대로 두고 먼 사람의 움직임부터 아낀다.
## 잠깐 덜컥인 것과 정말 버거운 것을 구분하고, 올렸다가 버거우면 다음 시도를 더 오래 미룬다.

const TARGET_FPS := 60.0
const SETTLE_TIME := 6.0         ## 장면을 막 불러왔을 때는 재지 않는다
const WINDOW := 2.5              ## 이만큼씩 모아 판단한다
const SLOW := 0.92               ## 목표의 이 비율보다 느리면 버거운 것으로 본다
const VERY_SLOW := 0.70          ## 이보다도 느리면 기다리지 않고 두 단계를 낮춘다
const HITCHES := 0.05            ## 가장 느린 장면 이만큼은 잠깐 덜컥인 것으로 보고 뺀다
const STRIKES := 2               ## 이만큼 연달아 버거워야 낮춘다
const PATIENCE := 15.0           ## 이만큼 계속 여유로우면 올려 본다
const MAX_PATIENCE := 240.0
const ROOM := 13.0               ## 한 단계 올려도 그래픽 칩이 한 장을 이 시간(ms) 안에 그릴 것 같으면 기다리지 않는다
const FRUGAL := 2                ## 계산을 아끼는 단계의 끝
const WORKLOAD := 0.72           ## 계산이 한 장의 이만큼을 넘게 차지하면 느린 까닭은 계산이다

## 뒤로 갈수록 가볍다. scale: 그리는 해상도, grass: 풀이 보이는 거리 배율, shadow와 far: 그림자 해상도와 거리,
## near: 가까운 곳의 그림자를 따로 그리는가, detail: 이 픽셀만큼 어긋나도 되면 모형을 간단히 한다
const LEVELS := [
	{scale = 0.90, grass = 1.0, shadow = 4096, far = 48.0, near = true, detail = 1.0, msaa = Viewport.MSAA_4X},
	{scale = 0.80, grass = 1.0, shadow = 4096, far = 48.0, near = true, detail = 1.5, msaa = Viewport.MSAA_2X},
	{scale = 0.72, grass = 0.8, shadow = 3072, far = 40.0, near = true, detail = 2.0, msaa = Viewport.MSAA_2X},
	{scale = 0.64, grass = 0.6, shadow = 2048, far = 32.0, near = false, detail = 3.0, msaa = Viewport.MSAA_2X},
	{scale = 0.56, grass = 0.4, shadow = 2048, far = 24.0, near = false, detail = 4.0, msaa = Viewport.MSAA_2X},
]

const KEPT := "user://quality.json"      ## 지난번에 이 기기에 맞았던 화질

signal changed(level: int)

var active := not OS.has_feature("editor")   ## 개발 화면에서는 재지 않는다
var level := 1
var gpu_ms := 0.0                ## 그래픽 칩이 한 장을 그리는 데 쓴 시간. 기기가 알려 주지 않으면 0
var work_ms := 0.0               ## 게임의 계산과 그리기 준비에 쓴 시간
var frugal := 0                  ## 계산을 아끼는 단계. 0이면 아끼지 않는다
var _work_sum := 0.0
var _work_count := 0
var _from := 0
var _drawn := 0
var _rest := SETTLE_TIME
var _frames := PackedFloat32Array()
var _span := 0.0
var _gpu_sum := 0.0
var _strikes := 0
var _calm := 0.0
var _patience := PATIENCE
var _since_raise := INF


func _ready() -> void:
	if active and FileAccess.file_exists(KEPT):
		level = clampi(int(JSON.parse_string(FileAccess.get_file_as_string(KEPT))), 0, LEVELS.size() - 1)
	var view := get_viewport()
	RenderingServer.viewport_set_measure_render_time(view.get_viewport_rid(), true)
	var device := RenderingServer.get_rendering_device()
	if device and device.has_feature(RenderingDevice.SUPPORTS_METALFX_SPATIAL):   # Apple 기기는 낮은 해상도를 또렷하게 키워 준다
		view.scaling_3d_mode = Viewport.SCALING_3D_MODE_METALFX_SPATIAL
	_apply()
	get_tree().process_frame.connect(func() -> void: _from = Time.get_ticks_usec())
	RenderingServer.frame_pre_draw.connect(func() -> void: _drawn = Time.get_ticks_usec())
	RenderingServer.frame_post_draw.connect(_count_work)


## 한 장의 계산이 시작된 때부터 그릴 준비를 하기 전까지와, 그릴 준비에 든 시간을 더한다. 화면을 기다린 시간은 들지 않는다
func _count_work() -> void:
	if _from == 0:
		return
	var view := get_viewport().get_viewport_rid()
	_work_sum += (_drawn - _from) / 1000.0 + RenderingServer.viewport_get_measured_render_time_cpu(view) + RenderingServer.get_frame_setup_time_cpu()
	_work_count += 1
	if _work_count >= 20:
		work_ms = _work_sum / _work_count
		_work_sum = 0.0
		_work_count = 0


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED:   # 다른 앱에 다녀온 직후도 재지 않는다
		_start_over(SETTLE_TIME)


func _process(delta: float) -> void:
	if not active:
		return
	if _rest > 0.0:
		_rest -= delta
		return
	_frames.append(delta)
	_span += delta
	_gpu_sum += RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
	if _span < WINDOW:
		return
	gpu_ms = _gpu_sum / _frames.size()
	var fps := _steady_fps()
	_since_raise += _span
	_frames.clear()
	_span = 0.0
	_gpu_sum = 0.0
	if fps < TARGET_FPS * SLOW:
		_calm = 0.0
		_strikes += 1
		var very := fps < TARGET_FPS * VERY_SLOW
		if frugal < FRUGAL and is_work_heavy(fps):
			if _strikes >= STRIKES or very:
				frugal += 1
				_start_over(1.5)
			return
		if (_strikes >= STRIKES or very) and level < LEVELS.size() - 1:
			if _since_raise < 30.0:   # 올리자마자 버거워졌으니 다음에는 더 오래 지켜본다
				_patience = minf(_patience * 2.0, MAX_PATIENCE)
			_since_raise = INF
			_set_level(mini(level + (2 if very else 1), LEVELS.size() - 1))
		return
	_strikes = 0
	_calm += WINDOW
	if frugal > 0 and _calm >= PATIENCE and work_ms > 0.0 and work_ms < 1000.0 / TARGET_FPS * 0.55:
		frugal -= 1
		_calm = 0.0
	if level > 0 and _calm >= (WINDOW * 2.0 if _has_room() else _patience):
		_since_raise = 0.0
		_set_level(level - 1)


## 느린 까닭이 계산인가. 그래픽 칩의 시간을 알려 주는 기기에서는 둘을 견준다
func is_work_heavy(fps: float) -> bool:
	return work_ms > 1000.0 / fps * WORKLOAD and work_ms > gpu_ms


func _steady_fps() -> float:
	_frames.sort()
	var count := maxi(_frames.size() - ceili(_frames.size() * HITCHES), 1)
	var total := 0.0
	for i in count:
		total += _frames[i]
	return count / total


func _has_room() -> bool:
	if gpu_ms <= 0.0 or _patience > PATIENCE:   # 한 번 올렸다 실패한 뒤에는 재촉하지 않는다
		return false
	return gpu_ms * pow(LEVELS[level - 1].scale / LEVELS[level].scale, 2.0) * 1.1 < ROOM


func _set_level(value: int) -> void:
	level = value
	_start_over(1.5)   # 바꾼 직후의 덜컥임은 재지 않는다
	_apply()
	changed.emit(level)
	var file := FileAccess.open(KEPT, FileAccess.WRITE)
	if file:
		file.store_string(str(level))


func _start_over(rest: float) -> void:
	_rest = rest
	_frames.clear()
	_span = 0.0
	_gpu_sum = 0.0
	_strikes = 0
	_calm = 0.0


func _apply() -> void:
	var now: Dictionary = LEVELS[level]
	var view := get_viewport()
	view.scaling_3d_scale = now.scale
	view.msaa_3d = now.msaa
	view.mesh_lod_threshold = now.detail
	RenderingServer.directional_shadow_atlas_set_size(now.shadow, true)
	get_tree().call_group("quality", "set_quality", now)
