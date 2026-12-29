extends RefCounted

const Preferences = preload("res://scripts/preferences.gd")
const FIRST_STAGE = "res://scenes/Stage01.tscn"
const EASY = "easy"
const NORMAL = "normal"
const HARD = "hard"

static var difficulty: String = NORMAL


static func load_preferences() -> void:
	var config: ConfigFile = Preferences.load_config()
	var saved: String = str(config.get_value("game", "difficulty", NORMAL))
	if saved in [EASY, NORMAL, HARD]:
		difficulty = saved
	else:
		difficulty = NORMAL


static func set_difficulty(value: String) -> void:
	if value not in [EASY, NORMAL, HARD]:
		return
	difficulty = value
	var config: ConfigFile = Preferences.load_config()
	config.set_value("game", "difficulty", difficulty)
	Preferences.save_config(config)
