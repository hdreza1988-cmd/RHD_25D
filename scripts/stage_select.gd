extends "res://scripts/section_page.gd"

const Session = preload("res://scripts/game_session.gd")


func _ready() -> void:
	super._ready()
	$Stage01Button.disabled = not ResourceLoader.exists(Session.FIRST_STAGE)
	$StageStatus.visible = $Stage01Button.disabled
	$Stage01Button.pressed.connect(open_first_stage)


func open_first_stage() -> void:
	if ResourceLoader.exists(Session.FIRST_STAGE):
		get_tree().change_scene_to_file(Session.FIRST_STAGE)
