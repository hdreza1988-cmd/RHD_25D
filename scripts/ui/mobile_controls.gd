
extends Control

signal movement_changed(direction: Vector2)
signal fire_pressed
signal fire_released
signal reload_pressed

@export var joystick_radius: float = 58.0

var _joystick_touch_id: int = -1
var _joystick_base: Panel
var _joystick_knob: Panel
var _fire_button: Button
var _reload_button: Button


func _ready() -> void:
	_build_controls()


func _build_controls() -> void:
	# Left movement joystick
	_joystick_base = Panel.new()
	_joystick_base.name = "JoystickBase"
	_joystick_base.size = Vector2.ONE * joystick_radius * 2.0
	_joystick_base.anchor_left = 0.0
	_joystick_base.anchor_top = 1.0
	_joystick_base.anchor_right = 0.0
	_joystick_base.anchor_bottom = 1.0
	_joystick_base.offset_left = 28.0
	_joystick_base.offset_top = -(joystick_radius * 2.0 + 28.0)
	_joystick_base.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_joystick_base)

	_joystick_knob = Panel.new()
	_joystick_knob.name = "JoystickKnob"
	_joystick_knob.size = Vector2(52.0, 52.0)
	_joystick_knob.position = _joystick_base.size * 0.5 - _joystick_knob.size * 0.5
	_joystick_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_joystick_base.add_child(_joystick_knob)

	# Fire button
	_fire_button = Button.new()
	_fire_button.name = "FireButton"
	_fire_button.text = "FIRE"
	_fire_button.size = Vector2(96.0, 96.0)
	_fire_button.anchor_left = 1.0
	_fire_button.anchor_top = 1.0
	_fire_button.anchor_right = 1.0
	_fire_button.anchor_bottom = 1.0
	_fire_button.offset_left = -124.0
	_fire_button.offset_top = -124.0
	_fire_button.focus_mode = Control.FOCUS_NONE
	_fire_button.button_down.connect(func(): fire_pressed.emit())
	_fire_button.button_up.connect(func(): fire_released.emit())
	add_child(_fire_button)

	# Reload button
	_reload_button = Button.new()
	_reload_button.name = "ReloadButton"
	_reload_button.text = "RELOAD"
	_reload_button.size = Vector2(74.0, 74.0)
	_reload_button.anchor_left = 1.0
	_reload_button.anchor_top = 1.0
	_reload_button.anchor_right = 1.0
	_reload_button.anchor_bottom = 1.0
	_reload_button.offset_left = -212.0
	_reload_button.offset_top = -102.0
	_reload_button.focus_mode = Control.FOCUS_NONE
	_reload_button.pressed.connect(func(): reload_pressed.emit())
	add_child(_reload_button)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch

		if touch.pressed:
			if _joystick_touch_id == -1 and _joystick_base.get_global_rect().grow(18.0).has_point(touch.position):
				_joystick_touch_id = touch.index
				_update_joystick(touch.position)
		elif touch.index == _joystick_touch_id:
			_joystick_touch_id = -1
			_reset_joystick()

	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag

		if drag.index == _joystick_touch_id:
			_update_joystick(drag.position)


func _update_joystick(screen_position: Vector2) -> void:
	var center := _joystick_base.global_position + _joystick_base.size * 0.5
	var offset := (screen_position - center).limit_length(joystick_radius)

	_joystick_knob.position = (
		_joystick_base.size * 0.5
		+ offset
		- _joystick_knob.size * 0.5
	)

	var direction := offset / maxf(1.0, joystick_radius)

	if direction.length() < 0.14:
		direction = Vector2.ZERO

	movement_changed.emit(direction)


func _reset_joystick() -> void:
	_joystick_knob.position = (
		_joystick_base.size * 0.5
		- _joystick_knob.size * 0.5
	)

	movement_changed.emit(Vector2.ZERO)
