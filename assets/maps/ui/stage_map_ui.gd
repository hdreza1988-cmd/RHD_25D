
extends Control
class_name StageMapUI

signal stage_selected(stage_number: int)

@export var textures_dir: String = "res://assets/maps/ui/textures/"
@export var art_dir: String = "res://assets/maps/ui/stage_art/"
@export var total_stages: int = 15
@export var unlocked_stage: int = 1
@export var current_stage: int = 1
@export var stage_stars: Dictionary = {}
@export var boss_stages: Array[int] = [5, 10, 15]

@export var card_width: float = 250.0
@export var card_height: float = 320.0
@export var card_spacing: float = 270.0
@export var side_scale: float = 0.72
@export var animation_duration: float = 0.28

const ART_FILES: Array[String] = [
	"forest_island.webp",
	"desert_oasis.webp",
	"cyber_nexus.webp",
	"sakura_shrine.webp",
	"frost_palace.webp",
	"volcano_citadel.webp"
]

var _cards: Array[Control] = []
var _art_textures: Array[Texture2D] = []
var _current_index: int = 0
var _dragging: bool = false
var _drag_start_x: float = 0.0
var _drag_last_x: float = 0.0
var _drag_distance: float = 0.0
var _tween: Tween
var _time: float = 0.0
var _current_ring: TextureRect
var _left_button: Button
var _right_button: Button
var _counter_label: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_current_index = clampi(current_stage - 1, 0, total_stages - 1)

	_load_art()
	_build_carousel()
	_create_navigation()
	resized.connect(_update_card_positions)

	call_deferred("_update_card_positions")


func _load_art() -> void:
	for file_name in ART_FILES:
		var path := art_dir.path_join(file_name)
		var texture := load(path) as Texture2D
		_art_textures.append(texture)


func _build_carousel() -> void:
	for child in get_children():
		child.queue_free()

	_cards.clear()
	_current_ring = null

	for i in range(total_stages):
		var stage_number := i + 1
		var card := _create_card(stage_number)
		add_child(card)
		_cards.append(card)


func _create_card(stage_number: int) -> Control:
	var card := Control.new()
	card.custom_minimum_size = Vector2(card_width, card_height)
	card.size = Vector2(card_width, card_height)
	card.pivot_offset = Vector2(card_width / 2.0, card_height / 2.0)
	card.mouse_filter = Control.MOUSE_FILTER_PASS

	var is_locked := stage_number > unlocked_stage
	var is_current := stage_number == current_stage
	var is_completed := stage_stars.has(stage_number) and int(stage_stars[stage_number]) > 0
	var is_boss := stage_number in boss_stages

	var panel := Panel.new()
	panel.position = Vector2.ZERO
	panel.size = Vector2(card_width, card_height)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.035, 0.09, 0.12, 0.96)
	style.border_width_left = 2
	style.border_width_right = 2
	style.border_width_top = 2
	style.border_width_bottom = 2
	style.border_color = Color(0.15, 0.85, 0.7, 0.9) if is_current else Color(0.25, 0.42, 0.48, 0.9)
	style.corner_radius_top_left = 18
	style.corner_radius_top_right = 18
	style.corner_radius_bottom_left = 18
	style.corner_radius_bottom_right = 18
	style.shadow_color = Color(0, 0, 0, 0.45)
	style.shadow_size = 12
	panel.add_theme_stylebox_override("panel", style)
	card.add_child(panel)

	var art := TextureRect.new()
	art.position = Vector2(15, 15)
	art.size = Vector2(card_width - 30, 190)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var art_index := (stage_number - 1) % _art_textures.size()
	if not _art_textures.is_empty():
		art.texture = _art_textures[art_index]

	card.add_child(art)

	var number_label := Label.new()
	number_label.position = Vector2(15, 215)
	number_label.size = Vector2(card_width - 30, 38)
	number_label.text = "STAGE %02d" % stage_number
	number_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	number_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	number_label.add_theme_font_size_override("font_size", 25)
	number_label.add_theme_color_override("font_color", Color.WHITE)
	number_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(number_label)

	var status_label := Label.new()
	status_label.position = Vector2(15, 258)
	status_label.size = Vector2(card_width - 30, 28)
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	status_label.mouse_filter = Control.MOUSE_FILTER_IGNORE

	if is_locked:
		status_label.text = "LOCKED"
		status_label.add_theme_color_override("font_color", Color(0.65, 0.7, 0.72))
	elif is_completed:
		status_label.text = "COMPLETED"
		status_label.add_theme_color_override("font_color", Color(1.0, 0.8, 0.25))
	elif is_current:
		status_label.text = "CURRENT STAGE"
		status_label.add_theme_color_override("font_color", Color(0.2, 1.0, 0.72))
	else:
		status_label.text = "UNLOCKED"
		status_label.add_theme_color_override("font_color", Color(0.4, 0.9, 0.7))

	card.add_child(status_label)

	var stars_label := Label.new()
	stars_label.position = Vector2(15, 285)
	stars_label.size = Vector2(card_width - 30, 25)
	stars_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stars_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stars_label.add_theme_font_size_override("font_size", 17)

	var star_count := clampi(int(stage_stars.get(stage_number, 0)), 0, 3)
	stars_label.text = "★".repeat(star_count) + "☆".repeat(3 - star_count)
	stars_label.add_theme_color_override("font_color", Color(1.0, 0.82, 0.25))
	card.add_child(stars_label)

	if is_boss:
		var boss_label := Label.new()
		boss_label.position = Vector2(15, 5)
		boss_label.size = Vector2(card_width - 30, 25)
		boss_label.text = "BOSS STAGE"
		boss_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		boss_label.add_theme_font_size_override("font_size", 14)
		boss_label.add_theme_color_override("font_color", Color(1.0, 0.45, 0.2))
		boss_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(boss_label)

	var click_area := Button.new()
	click_area.position = Vector2.ZERO
	click_area.size = Vector2(card_width, card_height)
	click_area.flat = true
	click_area.focus_mode = Control.FOCUS_NONE
	click_area.mouse_filter = Control.MOUSE_FILTER_PASS
	click_area.modulate = Color(1, 1, 1, 0.01)
	click_area.pressed.connect(_on_card_pressed.bind(stage_number))
	card.add_child(click_area)

	return card


func _create_navigation() -> void:
	_left_button = Button.new()
	_left_button.text = "‹"
	_left_button.position = Vector2(25, 0)
	_left_button.size = Vector2(65, 65)
	_left_button.add_theme_font_size_override("font_size", 42)
	_left_button.pressed.connect(previous_stage)
	add_child(_left_button)

	_right_button = Button.new()
	_right_button.text = "›"
	_right_button.size = Vector2(65, 65)
	_right_button.add_theme_font_size_override("font_size", 42)
	_right_button.pressed.connect(next_stage)
	add_child(_right_button)

	_counter_label = Label.new()
	_counter_label.size = Vector2(180, 35)
	_counter_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_counter_label.add_theme_font_size_override("font_size", 20)
	add_child(_counter_label)

	_update_navigation()


func _update_navigation() -> void:
	if _left_button == null:
		return

	_left_button.disabled = _current_index <= 0
	_right_button.disabled = _current_index >= total_stages - 1

	_left_button.position = Vector2(25, size.y / 2.0 - 32)
	_right_button.position = Vector2(size.x - 90, size.y / 2.0 - 32)

	_counter_label.position = Vector2(size.x / 2.0 - 90, size.y - 65)
	_counter_label.text = "%02d / %02d" % [_current_index + 1, total_stages]


func _update_card_positions() -> void:
	if _cards.is_empty():
		return

	var center_x := size.x / 2.0
	var center_y := size.y / 2.0

	for i in range(_cards.size()):
		var offset := i - _current_index
		var card := _cards[i]

		var target_x := center_x + float(offset) * card_spacing - card_width / 2.0
		var target_y := center_y - card_height / 2.0

		var target_scale := 1.0 if offset == 0 else side_scale
		var target_alpha := 1.0 if abs(offset) <= 1 else 0.0

		card.visible = abs(offset) <= 2

		if _tween != null and _tween.is_running():
			_tween.kill()

		card.position = Vector2(target_x, target_y)
		card.scale = Vector2(target_scale, target_scale)
		card.modulate.a = target_alpha
		card.z_index = 100 - abs(offset)


func _animate_to_current() -> void:
	if _tween != null and _tween.is_running():
		_tween.kill()

	_tween = create_tween()
	_tween.set_parallel(true)

	var center_x := size.x / 2.0
	var center_y := size.y / 2.0

	for i in range(_cards.size()):
		var offset := i - _current_index
		var card := _cards[i]

		card.visible = abs(offset) <= 2

		var target_x := center_x + float(offset) * card_spacing - card_width / 2.0
		var target_y := center_y - card_height / 2.0
		var target_scale := 1.0 if offset == 0 else side_scale
		var target_alpha := 1.0 if abs(offset) <= 1 else 0.0

		card.z_index = 100 - abs(offset)

		_tween.tween_property(card, "position", Vector2(target_x, target_y), animation_duration)
		_tween.tween_property(card, "scale", Vector2(target_scale, target_scale), animation_duration)
		_tween.tween_property(card, "modulate:a", target_alpha, animation_duration)

	_update_navigation()


func previous_stage() -> void:
	if _current_index > 0:
		_current_index -= 1
		_animate_to_current()


func next_stage() -> void:
	if _current_index < total_stages - 1:
		_current_index += 1
		_animate_to_current()


func _on_card_pressed(stage_number: int) -> void:
	var target_index := stage_number - 1

	if target_index != _current_index:
		_current_index = target_index
		_animate_to_current()
		return

	if stage_number > unlocked_stage:
		return

	stage_selected.emit(stage_number)


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed and get_global_rect().has_point(event.global_position):
				_dragging = true
				_drag_start_x = event.global_position.x
				_drag_last_x = event.global_position.x
				_drag_distance = 0.0
			elif not event.pressed and _dragging:
				_finish_drag()

	elif event is InputEventMouseMotion and _dragging:
		_handle_drag(event.global_position.x)

	elif event is InputEventScreenTouch:
		if event.pressed and get_global_rect().has_point(event.position):
			_dragging = true
			_drag_start_x = event.position.x
			_drag_last_x = event.position.x
			_drag_distance = 0.0
		elif not event.pressed and _dragging:
			_finish_drag()

	elif event is InputEventScreenDrag and _dragging:
		_handle_drag(event.position.x)


func _handle_drag(pointer_x: float) -> void:
	var delta_x := pointer_x - _drag_last_x
	_drag_last_x = pointer_x
	_drag_distance += delta_x

	if abs(_drag_distance) > 12.0:
		if delta_x < 0.0:
			next_stage()
		elif delta_x > 0.0:
			previous_stage()


func _finish_drag() -> void:
	_dragging = false
	_drag_distance = 0.0


func _process(delta: float) -> void:
	_time += delta

	if _current_ring != null:
		_current_ring.rotation = _time * 1.1


func set_progress(new_unlocked: int, new_current: int, new_stars: Dictionary) -> void:
	unlocked_stage = clampi(new_unlocked, 1, total_stages)
	current_stage = clampi(new_current, 1, total_stages)
	stage_stars = new_stars
	_current_index = current_stage - 1

	for card in _cards:
		card.queue_free()

	_cards.clear()
	_build_carousel()
	_animate_to_current()
