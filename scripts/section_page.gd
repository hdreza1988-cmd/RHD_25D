extends Control


func _ready() -> void:
	$BackButton.pressed.connect(go_back)


func go_back() -> void:
	get_tree().change_scene_to_file("res://scenes/Lobby.tscn")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		go_back()
