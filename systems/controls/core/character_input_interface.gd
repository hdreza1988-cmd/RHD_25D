
extends RefCounted
class_name CharacterInputInterface

var _character: Node = null


func bind_character(character: Node) -> void:
	_character = character


func unbind_character() -> void:
	_character = null


func set_movement_vector(direction: Vector2) -> void:
	_call_character("set_joystick_vector", [direction.limit_length(1.0)])


func press_fire() -> void:
	_call_character("press_fire")


func release_fire() -> void:
	_call_character("release_fire")


func trigger_reload() -> void:
	_call_character("trigger_reload")


func is_character_bound() -> bool:
	return is_instance_valid(_character)


func _call_character(method_name: String, args: Array = []) -> void:
	if not is_instance_valid(_character):
		return

	if _character.has_method(method_name):
		_character.callv(method_name, args)
