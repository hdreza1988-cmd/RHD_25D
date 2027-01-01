
extends Node
class_name ControlManager

var character_interface: CharacterInputInterface


func _ready() -> void:
	character_interface = CharacterInputInterface.new()


func bind_character(character: Node) -> void:
	character_interface.bind_character(character)


func unbind_character() -> void:
	character_interface.unbind_character()


func set_movement_vector(direction: Vector2) -> void:
	character_interface.set_movement_vector(direction)


func press_fire() -> void:
	character_interface.press_fire()


func release_fire() -> void:
	character_interface.release_fire()


func trigger_reload() -> void:
	character_interface.trigger_reload()


func has_active_character() -> bool:
	return character_interface.is_character_bound()
