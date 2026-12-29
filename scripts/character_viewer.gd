extends SubViewportContainer

@export var rotation_sensitivity: float = 0.008

var touch_index: int = -1
var mouse_dragging: bool = false
@onready var character_pivot: Node3D = $Viewport/CharacterPivot


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and touch_index == -1:
			touch_index = event.index
		elif not event.pressed and event.index == touch_index:
			touch_index = -1
	elif event is InputEventScreenDrag:
		if event.index == touch_index:
			rotate_character(event.relative.x)
	elif event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION:
		if event.button_index == MOUSE_BUTTON_LEFT:
			mouse_dragging = event.pressed
	elif event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION:
		if mouse_dragging:
			rotate_character(event.relative.x)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		mouse_dragging = false
		touch_index = -1


func rotate_character(horizontal_delta: float) -> void:
	character_pivot.rotation.y = wrapf(
		character_pivot.rotation.y + horizontal_delta * rotation_sensitivity, -PI, PI
	)
