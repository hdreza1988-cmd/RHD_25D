extends Control
class_name StageMapUI
## اسکریپت آماده نمایش و انتخاب استیج‌ها در Godot 4
## مدل انتخابی: cyber_glass_orb | چیدمان: slider_3d | اندازه تکسچر: 512px

signal stage_selected(stage_number: int)

@export var textures_dir: String = "res://assets/maps/ui/textures/"
@export var total_stages: int = 15
@export var unlocked_stage: int = 4
@export var current_stage: int = 1
@export var stage_stars: Dictionary = { 1: 3, 2: 2, 3: 3 }
@export var boss_stages: Array[int] = [5, 10, 15]
@export var stage_layout_mode: String = "slider_3d" # slider_3d | winding_path | grid_cards | horizontal_carousel

var _tex_unlocked: Texture2D
var _tex_current: Texture2D
var _tex_current_ring: Texture2D
var _tex_completed: Texture2D
var _tex_locked: Texture2D
var _tex_boss: Texture2D
var _tex_star_on: Texture2D
var _tex_star_off: Texture2D
var _tex_dot_on: Texture2D
var _tex_dot_off: Texture2D

var _current_ring_node: TextureRect
var _current_btn_node: Control
var _time: float = 0.0

func _ready() -> void:
	_load_textures()
	_build_stage_map()

func _load_textures() -> void:
	_tex_unlocked = load("%s/stage_unlocked.webp" % textures_dir)
	_tex_current = load("%s/stage_current.webp" % textures_dir)
	_tex_current_ring = load("%s/stage_current_ring_anim.webp" % textures_dir)
	_tex_completed = load("%s/stage_completed.webp" % textures_dir)
	_tex_locked = load("%s/stage_locked.webp" % textures_dir)
	_tex_boss = load("%s/stage_boss.webp" % textures_dir)
	_tex_star_on = load("%s/star_filled.webp" % textures_dir)
	_tex_star_off = load("%s/star_empty.webp" % textures_dir)
	_tex_dot_on = load("%s/path_dot_active.webp" % textures_dir)
	_tex_dot_off = load("%s/path_dot_locked.webp" % textures_dir)

func _build_stage_map() -> void:
	for child in get_children():
		child.queue_free()

	var positions: Array[Vector2] = _compute_positions()
	# ترسیم مسیر ارتباطی بین استیج‌ها
	if stage_layout_mode == "winding_path":
		for i in range(positions.size() - 1):
			var active := (i + 1) < unlocked_stage
			var dot_tex := _tex_dot_on if active else _tex_dot_off
			for step in range(1, 5):
				var t := float(step) / 5.0
				var pos := positions[i].lerp(positions[i + 1], t)
				var dot := TextureRect.new()
				dot.texture = dot_tex
				dot.custom_minimum_size = Vector2(20, 20)
				dot.size = Vector2(20, 20)
				dot.position = pos - Vector2(10, 10)
				dot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
				add_child(dot)

	# ساخت دکمه‌های استیج
	for i in range(total_stages):
		var stage_num := i + 1
		var is_boss := stage_num in boss_stages
		var is_locked := stage_num > unlocked_stage
		var is_current := stage_num == current_stage
		var is_done := stage_stars.has(stage_num) and int(stage_stars[stage_num]) > 0

		var container := Control.new()
		container.size = Vector2(108, 108)
		container.position = positions[i] - Vector2(54, 54)
		container.pivot_offset = Vector2(54, 54)
		add_child(container)

		if is_current and _tex_current_ring != null:
			_current_ring_node = TextureRect.new()
			_current_ring_node.texture = _tex_current_ring
			_current_ring_node.size = Vector2(124, 124)
			_current_ring_node.position = Vector2(-8, -8)
			_current_ring_node.pivot_offset = Vector2(62, 62)
			_current_ring_node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			_current_ring_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
			container.add_child(_current_ring_node)
			_current_btn_node = container

		var btn := TextureButton.new()
		btn.size = Vector2(108, 108)
		btn.ignore_texture_size = true
		btn.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		if is_locked:
			btn.texture_normal = _tex_locked
		elif is_boss and _tex_boss != null:
			btn.texture_normal = _tex_boss
		elif is_current:
			btn.texture_normal = _tex_current
		elif is_done:
			btn.texture_normal = _tex_completed
		else:
			btn.texture_normal = _tex_unlocked

		btn.pressed.connect(func(): _on_stage_pressed(stage_num, is_locked, container))
		container.add_child(btn)

		if not is_locked:
			var lbl := Label.new()
			lbl.text = str(stage_num)
			lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			lbl.size = Vector2(108, 92)
			lbl.add_theme_font_size_override("font_size", 28)
			lbl.add_theme_color_override("font_color", Color.WHITE)
			lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			container.add_child(lbl)

			var star_count := int(stage_stars.get(stage_num, 0))
			for s in range(3):
				var star_rect := TextureRect.new()
				star_rect.texture = _tex_star_on if s < star_count else _tex_star_off
				star_rect.size = Vector2(22, 22)
				star_rect.position = Vector2(20 + s * 23, 80 if s != 1 else 76)
				star_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				star_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
				container.add_child(star_rect)

func _compute_positions() -> Array[Vector2]:
	var pts: Array[Vector2] = []
	if stage_layout_mode == "grid_cards":
		var cols := 5
		for i in range(total_stages):
			var col := i % cols
			var row := floori(float(i) / cols)
			pts.append(Vector2(110 + col * 140, 110 + row * 150))
	elif stage_layout_mode == "horizontal_carousel":
		for i in range(total_stages):
			pts.append(Vector2(100 + i * 135, 160))
	else:
		for i in range(total_stages):
			var x := 180.0 + sin(float(i) * 0.95) * 140.0
			var y := 100.0 + float(i) * 118.0
			pts.append(Vector2(x, y))
	return pts

func _process(delta: float) -> void:
	_time += delta
	if _current_ring_node != null:
		_current_ring_node.rotation = _time * 1.15
	if _current_btn_node != null:
		var s := 1.0 + sin(_time * 2.6) * 0.04
		_current_btn_node.scale = Vector2(s, s)

func _on_stage_pressed(stage_num: int, is_locked: bool, node: Control) -> void:
	var tw := create_tween()
	if is_locked:
		var ox := node.position.x
		tw.tween_property(node, "position:x", ox - 6, 0.05)
		tw.tween_property(node, "position:x", ox + 6, 0.05)
		tw.tween_property(node, "position:x", ox, 0.05)
		return
	tw.tween_property(node, "scale", Vector2(0.92, 0.92), 0.06)
	tw.tween_property(node, "scale", Vector2.ONE, 0.1)
	stage_selected.emit(stage_num)

func set_progress(new_unlocked: int, new_current: int, new_stars: Dictionary) -> void:
	unlocked_stage = new_unlocked
	current_stage = new_current
	stage_stars = new_stars
	_build_stage_map()
