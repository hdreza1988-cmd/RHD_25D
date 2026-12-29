extends "res://scripts/section_page.gd"

const Preferences = preload("res://scripts/preferences.gd")
var config: ConfigFile
@onready var name_edit: LineEdit = $NameEdit


func _ready() -> void:
	super._ready()
	config = Preferences.load_config()
	name_edit.text = str(config.get_value("profile", "name", ""))
	$SaveButton.pressed.connect(save_profile)
	name_edit.text_submitted.connect(func(_text: String) -> void: save_profile())


func save_profile() -> void:
	var player_name: String = name_edit.text.strip_edges()
	if player_name.is_empty():
		$StatusLabel.text = "نام را وارد کن."
		return
	config.set_value("profile", "name", player_name)
	Preferences.save_config(config)
	name_edit.text = player_name
	$StatusLabel.text = "نام ذخیره شد."
