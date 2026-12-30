extends CanvasLayer

signal joystick_moved(direction: Vector2)

@export var joystick_radius: float = 75.0

@onready var joystick_base: Control = $JoystickBase
@onready var joystick_knob: Control = $JoystickBase/JoystickKnob

var is_dragging: bool = false
var touch_index: int = -1
var input_direction: Vector2 = Vector2.ZERO


func _ready() -> void:
	joystick_knob.position = Vector2(50, 50)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			if touch_index == -1 and joystick_base.get_global_rect().has_point(event.position):
				touch_index = event.index
				is_dragging = true
				_update_joystick(event.position)
		elif event.index == touch_index:
			_reset_joystick()

	elif event is InputEventScreenDrag:
		if is_dragging and event.index == touch_index:
			_update_joystick(event.position)

	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				if not is_dragging and joystick_base.get_global_rect().has_point(event.position):
					is_dragging = true
					_update_joystick(event.position)
			elif is_dragging and touch_index == -1:
				_reset_joystick()

	elif event is InputEventMouseMotion:
		if is_dragging and touch_index == -1:
			_update_joystick(event.position)


func _update_joystick(screen_position: Vector2) -> void:
	var center := joystick_base.global_position + joystick_base.size / 2.0
	var offset := screen_position - center

	if offset.length() > joystick_radius:
		offset = offset.normalized() * joystick_radius

	joystick_knob.position = Vector2(50, 50) + offset

	input_direction = offset / joystick_radius
	joystick_moved.emit(input_direction)


func _reset_joystick() -> void:
	is_dragging = false
	touch_index = -1
	input_direction = Vector2.ZERO
	joystick_knob.position = Vector2(50, 50)
	joystick_moved.emit(Vector2.ZERO)
