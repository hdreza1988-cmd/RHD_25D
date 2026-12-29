extends Control

const Preferences = preload("res://scripts/preferences.gd")
const Session = preload("res://scripts/game_session.gd")
const BACKGROUND_PATHS: Array[String] = [
	"res://assets/art/Background.jpg",
	"res://assets/art/mesa-logistics-compound-2K.jpg",
	"res://assets/art/twin-hangar-railhead-2K.jpg",
]

static var session_background_path: String = ""

@onready var difficulty_row: HBoxContainer = $OperationsPanel/OperationsContent/DifficultyRow
@onready var action_row: HBoxContainer = $OperationsPanel/OperationsContent/ActionRow
var difficulty_group: ButtonGroup = ButtonGroup.new()


func _ready() -> void:
	set_lobby_background()
	var config: ConfigFile = Preferences.load_config()
	Preferences.apply_volume(config)
	update_player_name(config)
	Session.load_preferences()
	setup_operations()
	$MainMenu/StageButton.pressed.connect(open_section.bind("res://scenes/StageSelect.tscn"))
	$MainMenu/ProfileButton.pressed.connect(open_section.bind("res://scenes/Profile.tscn"))
	$MainMenu/SettingsButton.pressed.connect(open_section.bind("res://scenes/Settings.tscn"))


func update_player_name(config: ConfigFile) -> void:
	var player_label: Label = find_child("PlayerName", true, false) as Label
	if player_label == null:
		return
	var saved_name: String = str(config.get_value("profile", "name", "")).strip_edges()
	if not saved_name.is_empty():
		player_label.text = saved_name


func setup_operations() -> void:
	var buttons: Dictionary = {
		Session.EASY: difficulty_row.get_node("EasyButton"),
		Session.NORMAL: difficulty_row.get_node("NormalButton"),
		Session.HARD: difficulty_row.get_node("HardButton"),
	}
	for value in buttons:
		var button: Button = buttons[value]
		button.toggle_mode = true
		button.button_group = difficulty_group
		button.set_pressed_no_signal(value == Session.difficulty)
		button.pressed.connect(select_difficulty.bind(value))

	var play_button: Button = action_row.get_node("DeployButton") as Button
	play_button.pressed.connect(start_first_stage)


func select_difficulty(value: String) -> void:
	Session.set_difficulty(value)


func start_first_stage() -> void:
	if ResourceLoader.exists(Session.FIRST_STAGE):
		get_tree().change_scene_to_file(Session.FIRST_STAGE)
		return

	var notice := AcceptDialog.new()
	notice.title = "مرحله اول"
	notice.dialog_text = "مرحله اول هنوز در دست ساخت است."
	notice.get_ok_button().text = "باشه"
	add_child(notice)
	notice.confirmed.connect(notice.queue_free)
	notice.canceled.connect(notice.queue_free)
	notice.popup_centered()


func set_lobby_background() -> void:
	if session_background_path.is_empty():
		session_background_path = BACKGROUND_PATHS.pick_random()

	var background_texture: Texture2D = load(session_background_path) as Texture2D
	if background_texture != null:
		$Background.texture = background_texture
	else:
		push_warning("Could not load lobby background: " + session_background_path)


func open_section(scene_path: String) -> void:
	get_tree().change_scene_to_file(scene_path)
