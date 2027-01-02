
extends Control

const LOBBY_SCENE := "res://scenes/Lobby.tscn"

@onready var stage_map: StageMapUI = $StageMapNode
@onready var stage_levels: StageLevelsUI = $StageLevelsNode

var selected_stage_data: Dictionary = {}
var selected_level_data: Dictionary = {}


func _ready() -> void:
	stage_map.stage_selected.connect(_on_stage_selected)
	stage_levels.level_selected.connect(_on_level_selected)
	stage_levels.panel_closed.connect(_on_levels_closed)

	stage_levels.visible = false


func _on_stage_selected(stage_id: Variant, stage_data: Dictionary) -> void:
	selected_stage_data = stage_data.duplicate(true)

	var stage_title := str(
		stage_data.get(
			"title",
			stage_data.get("shortTitleFa", "Stage")
		)
	)

	var raw_levels: Array = stage_data.get("levels", [])
	var prepared_levels: Array = []

	for i in range(raw_levels.size()):
		var raw_level: Dictionary = raw_levels[i]
		var level_number := int(raw_level.get("level", i + 1))

		prepared_levels.append({
			"id": raw_level.get("id", level_number),
			"number": level_number,
			"title": raw_level.get(
				"nameFa",
				"مرحله %d" % level_number
			),
			"state": "current" if i == 0 else "unlocked",
			"stars": 0,
			"is_boss": bool(raw_level.get("isBoss", false)),
			"raw": raw_level
		})

	stage_levels.set_levels(stage_title, prepared_levels)


func _on_level_selected(level_id: Variant, level_data: Dictionary) -> void:
	selected_level_data = level_data.duplicate(true)

	var level_title := str(
		level_data.get("title", "مرحله")
	)

	var notice := AcceptDialog.new()
	notice.title = "مرحله انتخاب شد"
	notice.dialog_text = (
		"مرحله انتخاب‌شده: %s\n\n"
		+ "شناسه: %s\n\n"
		+ "صحنه گیم‌پلی هنوز به این انتخاب متصل نشده است."
	) % [level_title, str(level_id)]

	add_child(notice)
	notice.confirmed.connect(notice.queue_free)
	notice.canceled.connect(notice.queue_free)
	notice.popup_centered()


func _on_levels_closed() -> void:
	selected_level_data.clear()


func _go_back() -> void:
	get_tree().change_scene_to_file(LOBBY_SCENE)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if stage_levels.visible:
			stage_levels.close_panel()
		else:
			_go_back()
