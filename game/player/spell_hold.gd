class_name SpellHold
extends RefCounted
## 짧게 누르면 tap, 길게 누르면 hold를 부르는 단추. 길게 누른 것은 손을 떼기 전에 바로 응한다.

const LONG := 0.38

var _button: Button
var _hold: Callable
var _turn := 0                   # 몇 번째로 누른 것인가
var _used := false               # 이번에 누른 것은 이미 길게 누른 것으로 쳤다


func _init(button: Button, tap: Callable, hold: Callable) -> void:
	_button = button
	_hold = hold
	button.button_down.connect(_down)
	button.button_up.connect(func() -> void: _turn += 1)
	button.pressed.connect(func() -> void:
		if not _used:
			tap.call()
		_used = false)
	button.set_meta("hold", self)      # 단추가 있는 동안 살아 있게 한다


func _down() -> void:
	_used = false
	_turn += 1
	var mine := _turn
	await _button.get_tree().create_timer(LONG).timeout
	if mine == _turn:
		_used = true
		_hold.call()
