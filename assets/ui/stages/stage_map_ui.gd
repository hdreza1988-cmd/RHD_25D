
extends Control
class_name StageMapUI

signal stage_selected(stage_number: int)

const DATA_PATH := "res://assets/ui/stages/stages_data.json"
const TEXTURES_DIR := "res://assets/ui/stages/textures"

@export var unlocked_stage: int = 4
@export var current_stage: int = 4
@export var stage_stars: Dictionary = {
	1: 3,
	2: 2,
	3: 3
}

var stages: Array = []
var stage_buttons: Array[TextureButton] = []
var selected_stage: int = 0

var tex_unlocked: Texture2D
var tex_current: Texture2D
var tex_locked: Texture2D
var tex_completed: Texture2D
var tex_boss: Texture2D

func _ready() -> void:
	_load_status_textures()
	_load_stage_data()
	_build_stage_map()

func _load_status_textures() -> void:
	tex_unlocked = load(TEXTURES_DIR + "/stage_unlocked.webp")
	tex_current = load(TEXTURES_DIR + "/stage_current.webp")
	tex_locked = load(TEXTURES_DIR + "/stage_locked.webp")
	tex_completed = load(TEXTURES_DIR + "/stage_completed.webp")
	tex_boss = load(TEXTURES_DIR + "/stage_boss.webp")

func _load_stage_data() -> void:
	if not FileAccess.file_exists(DATA_PATH):
		push_error("Stage data file not found: " + DATA_PATH)
		return

	var file := FileAccess.open(DATA_PATH, FileAccess.READ)
	if file == null:
		push_error("Could not open stages_data.json")
		return

	var json := JSON.new()
	var error := json.parse(file.get_as_text())
	file.close()

	if error != OK:
		push_error("Stage JSON error: " + json.get_error_message())
		return

	var data: Dictionary = json.data
	stages = data.get("stages", [])

func _build_stage_map() -> void:
	for child in get_children():
		child.queue_free()

	stage_buttons.clear()

	if stages.is_empty():
		return

	var positions: Array[Vector2] = []

	for stage_data in stages:
		var point: Dictionary = stage_data.get("pathPoint", {})
		var x := float(point.get("x", 180))
		var y := float(point.get("y", 100))

		positions.append(Vector2(x * 2.5 + 100.0, y))

	_draw_path(positions)

	for i in range(stages.size()):
		_create_stage(i, positions[i])

func _draw_path(positions: Array[Vector2]) -> void:
	var line := Line2D.new()
	line.width = 7.0
	line.default_color = Color(0.1, 0.75, 1.0, 0.55)
	line.antialiased = false

	for point in positions:
		line.add_point(point)

	add_child(line)
	move_child(line, 0)

func _create_stage(index: int, position_point: Vector2) -> void:
	var data: Dictionary = stages[index]
	var stage_number := int(data.get("stage", index + 1))

	var art_path := str(data.get("artTexture", ""))
	var art: Texture2D = load(art_path) as Texture2D

	if art == null:
		push_warning("Missing stage art: " + art_path)
		return

	var button := TextureButton.new()
	button.texture_normal = art
	button.ignore_texture_size = true
	button.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	button.custom_minimum_size = Vector2(190, 170)
	button.size = Vector2(190, 170)
	button.position = position_point - Vector2(95, 85)
	button.tooltip_text = str(data.get("titleFa", "Stage"))

	var locked := stage_number > unlocked_stage
	var completed := stage_stars.has(stage_number) and int(stage_stars[stage_number]) > 0
	var is_boss := bool(data.get("isBoss", false))

	var status := TextureRect.new()
	status.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	status.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	status.size = Vector2(76, 76)
	status.position = Vector2(57, 47)
	status.mouse_filter = Control.MOUSE_FILTER_IGNORE

	if locked:
		status.texture = tex_locked
	elif stage_number == current_stage:
		status.texture = tex_current
	elif is_boss and tex_boss != null:
		status.texture = tex_boss
	elif completed:
		status.texture = tex_completed
	else:
		status.texture = tex_unlocked

	button.add_child(status)

	var number_label := Label.new()
	number_label.text = str(stage_number)
	number_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	number_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	number_label.position = Vector2(70, 105)
	number_label.size = Vector2(50, 35)
	number_label.add_theme_font_size_override("font_size", 22)
	number_label.add_theme_color_override("font_color", Color.WHITE)
	number_label.add_theme_color_override("font_shadow_color", Color.BLACK)
	number_label.add_theme_constant_override("shadow_offset_x", 2)
	number_label.add_theme_constant_override("shadow_offset_y", 2)
	number_label.mouse_filter = Control.MOUSE_FILTER_IGNORE

	button.add_child(number_label)

	button.pressed.connect(_on_stage_pressed.bind(stage_number))

	add_child(button)
	stage_buttons.append(button)

func _on_stage_pressed(stage_number: int) -> void:
	if stage_number > unlocked_stage:
		return

	selected_stage = stage_number
	stage_selected.emit(stage_number)

func set_progress(new_unlocked: int, new_current: int, new_stars: Dictionary) -> void:
	unlocked_stage = new_unlocked
	current_stage = new_current
	stage_stars = new_stars
	_build_stage_map()
