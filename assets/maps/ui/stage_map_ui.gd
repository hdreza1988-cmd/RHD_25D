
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

const GLASS_SHADER_PATH := "res://assets/maps/ui/stage_glass_neon.gdshader"

var _cards: Array[Control] = []
var _art_textures: Array[Texture2D] = []

var _stage_current_texture: Texture2D
var _stage_locked_texture: Texture2D
var _stage_unlocked_texture: Texture2D
var _stage_completed_texture: Texture2D
var _stage_boss_texture: Texture2D
var _ring_texture: Texture2D
var _star_on_texture: Texture2D
var _star_off_texture: Texture2D
var _lock_texture: Texture2D

var _glass_material: ShaderMaterial

var _current_index: int = 0
var _dragging: bool = false
var _drag_start_x: float = 0.0
var _drag_last_x: float = 0.0
var _drag_distance: float = 0.0
var _drag_consumed: bool = false

var _tween: Tween
var _time: float = 0.0
var _current_ring: TextureRect
var _current_card: Control

var _left_button: Button
var _right_button: Button
var _counter_label: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP

	total_stages = maxi(1, total_stages)
	unlocked_stage = clampi(unlocked_stage, 1, total_stages)
	current_stage = clampi(current_stage, 1, total_stages)
	_current_index = current_stage - 1

	_load_resources()
	_build_carousel()
	_create_navigation()

	resized.connect(_update_card_positions)
	call_deferred("_update_card_positions")


func _load_resources() -> void:
	_load_art()

	_stage_current_texture = load(
		textures_dir.path_join("stage_current.webp")
	) as Texture2D

	_stage_locked_texture = load(
		textures_dir.path_join("stage_locked.webp")
	) as Texture2D

	_stage_unlocked_texture = load(
		textures_dir.path_join("stage_unlocked.webp")
	) as Texture2D

	_stage_completed_texture = load(
		textures_dir.path_join("stage_completed.webp")
	) as Texture2D

	_stage_boss_texture = load(
		textures_dir.path_join("stage_boss.webp")
	) as Texture2D

	_ring_texture = load(
		textures_dir.path_join("stage_current_ring_anim.webp")
	) as Texture2D

	_star_on_texture = load(
		textures_dir.path_join("star_filled.webp")
	) as Texture2D

	_star_off_texture = load(
		textures_dir.path_join("star_empty.webp")
	) as Texture2D

	_lock_texture = load(
		textures_dir.path_join("lock_icon.webp")
	) as Texture2D

	var glass_shader := load(GLASS_SHADER_PATH) as Shader

	if glass_shader != null:
		_glass_material = ShaderMaterial.new()
		_glass_material.shader = glass_shader


func _load_art() -> void:
	_art_textures.clear()

	for file_name in ART_FILES:
		var path := art_dir.path_join(file_name)
		var texture := load(path) as Texture2D
		_art_textures.append(texture)


func _build_carousel() -> void:
	for child in get_children():
		if child != _left_button and child != _right_button and child != _counter_label:
			remove_child(child)
			child.queue_free()

	_cards.clear()
	_current_ring = null
	_current_card = null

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

	# Card background
	var panel := Panel.new()
	panel.position = Vector2.ZERO
	panel.size = Vector2(card_width, card_height)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.025, 0.055, 0.085, 0.96)

	style.set_border_width_all(2)

	if is_current:
		style.border_color = Color(0.18, 0.95, 0.72, 0.95)
	elif is_locked:
		style.border_color = Color(0.25, 0.32, 0.37, 0.8)
	else:
		style.border_color = Color(0.15, 0.55, 0.52, 0.85)

	style.set_corner_radius_all(18)
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
	style.shadow_size = 14

	panel.add_theme_stylebox_override("panel", style)
	card.add_child(panel)

	# Island artwork
	var art := TextureRect.new()
	art.position = Vector2(15, 15)
	art.size = Vector2(card_width - 30, 190)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE

	if not _art_textures.is_empty():
		var art_index := (stage_number - 1) % _art_textures.size()
		art.texture = _art_textures[art_index]

		if _glass_material != null:
			art.material = _glass_material

	if is_locked:
		art.modulate = Color(0.42, 0.48, 0.52, 1.0)

	card.add_child(art)

	# Stage status icon
	var status_texture: Texture2D

	if is_locked:
		status_texture = _stage_locked_texture
	elif is_current:
		status_texture = _stage_current_texture
	elif is_completed:
		status_texture = _stage_completed_texture
	elif is_boss:
		status_texture = _stage_boss_texture
	else:
		status_texture = _stage_unlocked_texture

	if status_texture != null:
		var status_icon := TextureRect.new()
		status_icon.texture = status_texture
		status_icon.position = Vector2(card_width - 52, 18)
		status_icon.size = Vector2(34, 34)
		status_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		status_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		status_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(status_icon)

	# Stage number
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

	# Status text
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

	# Star icons
	var star_count := clampi(int(stage_stars.get(stage_number, 0)), 0, 3)

	for s in range(3):
		var star := TextureRect.new()
		star.position = Vector2(card_width / 2.0 - 36 + s * 25, 290)
		star.size = Vector2(22, 22)
		star.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		star.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		star.mouse_filter = Control.MOUSE_FILTER_IGNORE

		if s < star_count and _star_on_texture != null:
			star.texture = _star_on_texture
		elif _star_off_texture != null:
			star.texture = _star_off_texture

		card.add_child(star)

	# Lock icon
	if is_locked and _lock_texture != null:
		var lock_icon := TextureRect.new()
		lock_icon.texture = _lock_texture
		lock_icon.position = Vector2(card_width / 2.0 - 20, 140)
		lock_icon.size = Vector2(40, 40)
		lock_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		lock_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		lock_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(lock_icon)

	# Boss badge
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

	# Current stage animated neon ring
	if is_current and _ring_texture != null:
		var ring := TextureRect.new()
		ring.texture = _ring_texture
		ring.position = Vector2(-20, -20)
		ring.size = Vector2(card_width + 40, card_height + 40)
		ring.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ring.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ring.pivot_offset = ring.size / 2.0
		ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ring.z_index = 5

		card.add_child(ring)
		_current_ring = ring
		_current_card = card

	# Click area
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
	if not is_instance_valid(_left_button):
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
		card.position = Vector2(target_x, target_y)
		card.scale = Vector2(target_scale, target_scale)
		card.modulate.a = target_alpha
		card.z_index = 100 - abs(offset)

	_update_navigation()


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
				_drag_consumed = false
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
			_drag_consumed = false
		elif not event.pressed and _dragging:
			_finish_drag()

	elif event is InputEventScreenDrag and _dragging:
		_handle_drag(event.position.x)


func _handle_drag(pointer_x: float) -> void:
	_drag_last_x = pointer_x
	_drag_distance = pointer_x - _drag_start_x

	if abs(_drag_distance) >= 45.0:
		_drag_consumed = true
		if _drag_distance < 0.0:
			next_stage()
		else:
			previous_stage()


func _finish_drag() -> void:
	_dragging = false
	_drag_distance = 0.0
	_drag_consumed = false


func _process(delta: float) -> void:
	_time += delta

	if is_instance_valid(_current_ring):
		_current_ring.rotation = _time * 1.1

	if is_instance_valid(_current_card):
		var pulse := 1.0 + sin(_time * 2.2) * 0.012
		_current_card.scale = Vector2.ONE * pulse


func set_progress(new_unlocked: int, new_current: int, new_stars: Dictionary) -> void:
	unlocked_stage = clampi(new_unlocked, 1, total_stages)
	current_stage = clampi(new_current, 1, total_stages)
	stage_stars = new_stars
	_current_index = current_stage - 1

	_build_carousel()
	_update_card_positions()
