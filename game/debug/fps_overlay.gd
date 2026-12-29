extends CanvasLayer
## 테스트 버전에서 iPhone 성능을 재기 위한 작은 표시. 출시 전에 지운다.

var _label := Button.new()       # 누르면 무엇이 무거운지 잰다
var _test: CanvasLayer = preload("res://debug/speed_test.gd").new()
var _lowest := INF
var _elapsed := 0.0


func _ready() -> void:
	layer = 19                     # 메뉴와 수첩을 펼치면 그 뒤로 간다
	_label.position = Vector2(64, 12)
	_label.flat = true
	_label.focus_mode = Control.FOCUS_NONE
	_label.pressed.connect(_test.run)
	add_child(_test)
	_label.add_theme_font_size_override("font_size", 14)
	_label.add_theme_constant_override("outline_size", 4)
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	add_child(_label)


func _process(delta: float) -> void:
	_elapsed += delta
	var fps := Engine.get_frames_per_second()
	# 처음 5초는 불러오는 중이라 최저값에서 뺀다.
	if _elapsed > 5.0:
		_lowest = minf(_lowest, fps)
	_label.text = "FPS %d  min %s  Q%d%s%s  GPU %s  CPU %.1f" % [fps, "-" if _lowest == INF else str(int(_lowest)), Quality.level, "-%d" % Quality.frugal if Quality.frugal else "", "m" if get_viewport().scaling_3d_mode == Viewport.SCALING_3D_MODE_METALFX_SPATIAL else "", "%.1f" % Quality.gpu_ms if Quality.gpu_ms > 0.0 else "-", Quality.work_ms]
