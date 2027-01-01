
extends Control
class_name StageMapUI

signal stage_selected(stage_number: int)

@export var textures_dir: String = "res://assets/maps/ui/textures"
@export var total_stages: int = 5
@export var unlocked_stage: int = 4
@export var current_stage: int = 4
@export var stage_stars: Dictionary = {1: 3, 2: 2, 3: 3}
@export var boss_stages: Array[int] = [5, 10, 15]
@export var stage_layout_mode: String = "slider_3d"

const ART_PATHS: Array[String] = [
	"res://assets/maps/ui/stage_art/forest_island.webp",
	"res://assets/maps/ui/stage_art/desert_oasis.webp",
	"res://assets/maps/ui/stage_art/sakura_shrine.webp",
	"res://assets/maps/ui/stage_art/frost_palace.webp",
	"res://assets/maps/ui/stage_art/volcano_citadel.webp",
	"res://assets/maps/ui/stage_art/cyber_nexus.webp"
]

const STAGE_NAMES: Array[String] = [
	"جنگل‌های سرسبز",
	"بیابان و واحه‌ها",
	"شهر و ویرانه‌های کهن",
	"مجمع‌الجزایر آبی",
	"دره‌ها و کوهستان",
	"قلمرو سایبری"
]

var _selected_stage: int = 1
var _cards: Array[Control] = []
var _left_button: Button
var _right_button: Button
var _title_label: Label
var _description_label: Label
var _time: float = 0.0
var _touch_start_x: float = 0.0
var _dragging: bool = false
var _last_viewport_size: Vector2 = Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_selected_stage = clampi(current_stage, 1, total_stages)
	_build_interface()
	_update_carousel()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and is_node_ready():
		if size != _last_viewport_size:
			_last_viewport_size = size
			_update_carousel()


func _build_interface() -> void:
	for child in get_children():
		child.queue_free()

	_cards.clear()

	_title_label = Label.new()
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.add_theme_font_size_override("font_size", 28)
	_title_label.add_theme_color_override("font_color", Color.WHITE)
	_title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_title_label)

	_description_label = Label.new()
	_description_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_description_label.add_theme_font_size_override("font_size", 16)
	_description_label.add_theme_color_override("font_color", Color(0.75, 0.9, 0.88))
	_description_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_description_label)

	for i in range(total_stages):
		_cards.append(_create_stage_card(i + 1))

	_left_button = _create_arrow_button("<")
	_left_button.pressed.connect(_previous_stage)
	add_child(_left_button)

	_right_button = _create_arrow_button(">")
	_right_button.pressed.connect(_next_stage)
	add_child(_right_button)


func _create_arrow_button(symbol: String) -> Button:
	var button := Button.new()
	button.text = symbol
	button.add_theme_font_size_override("font_size", 30)
	button.custom_minimum_size = Vector2(58, 68)
	button.focus_mode = Control.FOCUS_NONE
	return button


func _create_stage_card(stage_num: int) -> Control:
	var card := Control.new()
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.set_meta("stage_number", stage_num)
	add_child(card)

	var background := Panel.new()
	background.name = "Background"
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.035, 0.09, 0.12, 0.96)
	style.border_color = Color(0.2, 0.85, 0.72, 0.9)
	style.set_border_width_all(2)
	style.set_corner_radius_all(16)
	background.add_theme_stylebox_override("panel", style)
	card.add_child(background)

	var art := TextureRect.new()
	art.name = "Artwork"
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED

	var art_index := stage_num - 1
	if art_index < ART_PATHS.size():
		var loaded_art := load(ART_PATHS[art_index]) as Texture2D
		if loaded_art != null:
			art.texture = loaded_art

	card.add_child(art)

	var shade := ColorRect.new()
	shade.name = "Shade"
	shade.color = Color(0.0, 0.0, 0.0, 0.28)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(shade)

	var number_label := Label.new()
	number_label.name = "Number"
	number_label.text = "STAGE %02d" % stage_num
	number_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	number_label.add_theme_font_size_override("font_size", 23)
	number_label.add_theme_color_override("font_color", Color.WHITE)
	number_label.add_theme_color_override("font_shadow_color", Color.BLACK)
	number_label.add_theme_constant_override("shadow_offset_x", 2)
	number_label.add_theme_constant_override("shadow_offset_y", 2)
	number_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(number_label)

	var name_label := Label.new()
	name_label.name = "StageName"
	name_label.text = STAGE_NAMES[art_index] if art_index < STAGE_NAMES.size() else "Unknown"
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.add_theme_font_size_override("font_size", 17)
	name_label.add_theme_color_override("font_color", Color.WHITE)
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(name_label)

	var status_label := Label.new()
	status_label.name = "Status"
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.add_theme_font_size_override("font_size", 18)
	status_label.add_theme_color_override("font_color", Color.WHITE)
	status_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(status_label)

	var click_area := Button.new()
	click_area.name = "ClickArea"
	click_area.flat = true
	click_area.focus_mode = Control.FOCUS_NONE
	click_area.mouse_filter = Control.MOUSE_FILTER_STOP
	click_area.pressed.connect(_on_card_pressed.bind(stage_num))
	card.add_child(click_area)

	return card


func _update_carousel() -> void:
	if _cards.is_empty():
		return

	_last_viewport_size = size

	var center_x := size.x * 0.5
	var center_y := size.y * 0.56
	var card_width := clampf(size.x * 0.43, 220.0, 390.0)
	var card_height := clampf(size.y * 0.43, 190.0, 300.0)
	var side_width := card_width * 0.72
	var side_height := card_height * 0.76
	var spacing := card_width * 0.72

	_title_label.position = Vector2(20, size.y * 0.13)
	_title_label.size = Vector2(size.x - 40, 42)

	_description_label.position = Vector2(20, size.y * 0.21)
	_description_label.size = Vector2(size.x - 40, 32)

	for i in range(_cards.size()):
		var stage_num := i + 1
		var card := _cards[i]
		var offset := stage_num - _selected_stage
		var visible_card: bool = abs(offset) <= 1

		card.visible = visible_card

		if not visible_card:
			continue

		var is_center := offset == 0
		var width := card_width if is_center else side_width
		var height := card_height if is_center else side_height
		var x := center_x + float(offset) * spacing - width * 0.5
		var y := center_y - height * 0.5 + (0.0 if is_center else 24.0)

		card.position = Vector2(x, y)
		card.size = Vector2(width, height)
		card.pivot_offset = Vector2(width * 0.5, height * 0.5)
		card.rotation = 0.0 if is_center else deg_to_rad(-9.0 * signf(float(offset)))
		card.scale = Vector2.ONE if is_center else Vector2(0.94, 0.94)
		card.z_index = 10 if is_center else 5

		var background := card.get_node("Background") as Panel
		background.position = Vector2.ZERO
		background.size = card.size

		var art := card.get_node("Artwork") as TextureRect
		art.position = Vector2(5, 5)
		art.size = card.size - Vector2(10, 10)

		var shade := card.get_node("Shade") as ColorRect
		shade.position = Vector2.ZERO
		shade.size = card.size
		shade.color = Color(0, 0, 0, 0.12 if is_center else 0.48)

		var number_label := card.get_node("Number") as Label
		number_label.position = Vector2(8, 12)
		number_label.size = Vector2(width - 16, 34)

		var name_label := card.get_node("StageName") as Label
		name_label.position = Vector2(8, height - 58)
		name_label.size = Vector2(width - 16, 30)

		var status_label := card.get_node("Status") as Label
		status_label.position = Vector2(8, height - 32)
		status_label.size = Vector2(width - 16, 26)

		var click_area := card.get_node("ClickArea") as Button
		click_area.position = Vector2.ZERO
		click_area.size = card.size

		var is_locked := stage_num > unlocked_stage
		var is_done := int(stage_stars.get(stage_num, 0)) > 0

		if is_locked:
			status_label.text = "🔒 LOCKED"
		elif is_done:
			status_label.text = "★".repeat(clampi(int(stage_stars.get(stage_num, 0)), 0, 3))
		else:
			status_label.text = "UNLOCKED"

		var style := background.get_theme_stylebox("panel") as StyleBoxFlat
		if is_center:
			style.border_color = Color(0.2, 0.95, 0.72, 1.0)
			style.set_border_width_all(4)
		else:
			style.border_color = Color(0.25, 0.48, 0.5, 0.8)
			style.set_border_width_all(2)

	_title_label.text = "انتخاب جزیره"
	var selected_index := _selected_stage - 1
	if selected_index < STAGE_NAMES.size():
		_description_label.text = STAGE_NAMES[selected_index]

	_left_button.position = Vector2(20, center_y - 34)
	_right_button.position = Vector2(size.x - 78, center_y - 34)

	_left_button.disabled = _selected_stage <= 1
	_right_button.disabled = _selected_stage >= total_stages


func _on_card_pressed(stage_num: int) -> void:
	if stage_num != _selected_stage:
		_select_stage(stage_num)
		return

	if stage_num > unlocked_stage:
		return

	stage_selected.emit(stage_num)


func _select_stage(stage_num: int) -> void:
	_selected_stage = clampi(stage_num, 1, total_stages)
	_update_carousel()


func _previous_stage() -> void:
	_select_stage(_selected_stage - 1)


func _next_stage() -> void:
	_select_stage(_selected_stage + 1)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_touch_start_x = event.position.x
			_dragging = true
		elif _dragging:
			_dragging = false
			_finish_swipe(event.position.x)

	elif event is InputEventScreenDrag:
		if _dragging:
			_finish_swipe(event.position.x)

	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_touch_start_x = event.position.x
				_dragging = true
			elif _dragging:
				_dragging = false
				_finish_swipe(event.position.x)


func _finish_swipe(end_x: float) -> void:
	var distance := end_x - _touch_start_x

	if absf(distance) < 55.0:
		return

	if distance < 0:
		_next_stage()
	else:
		_previous_stage()


func _process(delta: float) -> void:
	_time += delta

	if not _cards.is_empty():
		var center_card := _cards[_selected_stage - 1]
		if is_instance_valid(center_card):
			var pulse := 1.0 + sin(_time * 2.0) * 0.008
			center_card.scale = Vector2(pulse, pulse)


func set_progress(new_unlocked: int, new_current: int, new_stars: Dictionary) -> void:
	unlocked_stage = new_unlocked
	current_stage = new_current
	stage_stars = new_stars
	_selected_stage = clampi(current_stage, 1, total_stages)
	_update_carousel()
