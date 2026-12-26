class_name CityLute
extends Lute
## 시장에서 류트를 타는 사람. 밤과 비에는 쉬지 않고 아예 나오지 않으므로, 서 있는 동안에는 늘 탄다.

signal rested                    ## 한 곡이 끝났다


func _process(delta: float) -> void:
	if _body == null or not is_visible_in_tree():
		return
	_front.visible = true
	_back.visible = false
	_sound.global_position = _body.chest()
	_sound.stream_paused = _body.is_talking()
	_hold(not _body.is_talking(), delta)
	if _body.is_talking():
		return
	if not _sound.playing:
		if _strum > -50.0:
			_strum = -100.0
			_wait = randf_range(7.0, 12.0)
			rested.emit()
		_wait -= delta
		if _wait <= 0.0:
			_sound.stream = load(TUNES[_next])
			_next = (_next + 1) % TUNES.size()
			_sound.play()
			_strum = 0.0
		return
	_strum -= delta
	if _strum <= 0.0:
		_strum = 3.2
		_body.gesture("strum")


func hush() -> void:
	_sound.stop()
	_wait = 4.0


func show_lute(on: bool) -> void:
	_front.visible = on
	_back.visible = false
	if not on:
		_body.grasp.clear()
		_much = 0.0
