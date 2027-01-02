extends Control
class_name StageLevelsUI
## اسکلت داینامیک اسلایدر ۳بعدی نمایش مراحل داخلی هر استیج در Godot 4
## بدون محدودیت تعداد مراحل یا الگوی باس ثابت — با set_levels(title, levels_list) تغذیه می‌شود.
## شکل نشان مرحله: shield | اندازه کارت: 82px

signal level_selected(level_id: Variant, level_data: Dictionary)
signal panel_closed()

@export_group("مسیر منابع")
@export var textures_dir: String = "res://assets/ui/stages/textures"
@export var data_json_path: String = "res://assets/ui/stages/stages_data.json"

@export_group("ظاهر کارت مرحله")
@export var level_card_size: float = 82.0
@export var show_stars: bool = true
@export var show_number: bool = true
@export var show_boss_badge: bool = true
@export var show_title: bool = true
@export var number_size: int = 13
@export var star_size: int = 12
@export var text_color: Color = Color("#F8FAFC")

@export_group("تنظیمات اسلایدر ۳بعدی")
@export var slider_spacing: float = 90.0
@export var side_scale: float = 0.62
@export var perspective_squeeze: float = 1.00
@export_range(1, 3) var visible_sides: int = 3
@export var anim_duration: float = 0.38

var _tex_unlocked: Texture2D
var _tex_current: Texture2D
var _tex_completed: Texture2D
var _tex_locked: Texture2D
var _tex_boss: Texture2D
var _tex_star_on: Texture2D
var _tex_star_off: Texture2D

var _levels: Array = []
var _card_nodes: Array[Control] = []
var _active_idx: int = 0
var _title_lbl: Label
var _summary_lbl: Label
var _track: Control
var _stepper_scroll: ScrollContainer
var _stepper_box: HBoxContainer
var _dragging := false
var _drag_start_x := 0.0
var _drag_offset := 0.0

func _ready() -> void:
	visible = false
	_load_textures()
	_build_shell()

func _load_textures() -> void:
	_tex_unlocked = load("%s/level_unlocked.webp" % textures_dir)
	if _tex_unlocked == null:
		_tex_unlocked = load("%s/stage_unlocked.webp" % textures_dir)
	_tex_current = load("%s/level_current.webp" % textures_dir)
	if _tex_current == null:
		_tex_current = load("%s/stage_current.webp" % textures_dir)
	_tex_completed = load("%s/level_completed.webp" % textures_dir)
	if _tex_completed == null:
		_tex_completed = load("%s/stage_completed.webp" % textures_dir)
	_tex_locked = load("%s/level_locked.webp" % textures_dir)
	if _tex_locked == null:
		_tex_locked = load("%s/stage_locked.webp" % textures_dir)
	_tex_boss = load("%s/level_boss.webp" % textures_dir)
	if _tex_boss == null:
		_tex_boss = load("%s/stage_boss.webp" % textures_dir)
	_tex_star_on = load("%s/star_filled.webp" % textures_dir)
	_tex_star_off = load("%s/star_empty.webp" % textures_dir)

func _build_shell() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.035, 0.05, 0.11, 0.88)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(780, 310)
	panel.offset_left = -390
	panel.offset_top = -155
	panel.offset_right = 390
	panel.offset_bottom = 155
	add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	panel.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	margin.add_child(vbox)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	vbox.add_child(header)

	_title_lbl = Label.new()
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_lbl.add_theme_font_size_override("font_size", 17)
	header.add_child(_title_lbl)

	_summary_lbl = Label.new()
	_summary_lbl.add_theme_font_size_override("font_size", 13)
	header.add_child(_summary_lbl)

	var close_btn := Button.new()
	close_btn.text = "بستن ✕"
	close_btn.pressed.connect(close_panel)
	header.add_child(close_btn)

	var slider_area := Control.new()
	slider_area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	slider_area.custom_minimum_size = Vector2(720, level_card_size + 96.0)
	slider_area.gui_input.connect(_on_area_gui_input)
	slider_area.resized.connect(_layout_cards.bind(false))
	vbox.add_child(slider_area)

	_track = Control.new()
	_track.set_anchors_preset(Control.PRESET_FULL_RECT)
	_track.mouse_filter = Control.MOUSE_FILTER_PASS
	slider_area.add_child(_track)

	var prev_btn := Button.new()
	prev_btn.text = "◀"
	prev_btn.custom_minimum_size = Vector2(36, 36)
	prev_btn.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	prev_btn.offset_left = 6
	prev_btn.offset_top = -18
	prev_btn.pressed.connect(func(): step_slider(-1))
	slider_area.add_child(prev_btn)

	var next_btn := Button.new()
	next_btn.text = "▶"
	next_btn.custom_minimum_size = Vector2(36, 36)
	next_btn.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	next_btn.offset_right = -6
	next_btn.offset_left = -42
	next_btn.offset_top = -18
	next_btn.pressed.connect(func(): step_slider(1))
	slider_area.add_child(next_btn)

	_stepper_scroll = ScrollContainer.new()
	_stepper_scroll.custom_minimum_size = Vector2(0, 34)
	_stepper_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(_stepper_scroll)

	_stepper_box = HBoxContainer.new()
	_stepper_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_stepper_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stepper_box.add_theme_constant_override("separation", 4)
	_stepper_scroll.add_child(_stepper_box)

## متد داینامیک: هر آرایه‌ای از مراحل با هر تعداد را به آن بدهید
## هر آیتم: { "id": ..., "number": 1, "title": "...", "state": "unlocked|current|completed|locked", "stars": 0..3, "is_boss": false }
func set_levels(stage_title: String, levels_list: Array, focus_index: int = -1) -> void:
	_levels = levels_list.duplicate(true)
	_title_lbl.text = "%s (%d مرحله)" % [stage_title, _levels.size()]

	if focus_index >= 0:
		_active_idx = clampi(focus_index, 0, maxi(0, _levels.size() - 1))
	else:
		_active_idx = 0
		for i in range(_levels.size()):
			if str(_levels[i].get("state", "")) == "current":
				_active_idx = i
				break

	var done := 0
	var stars_sum := 0
	for lvl in _levels:
		var st := int(lvl.get("stars", 0))
		if st > 0 and str(lvl.get("state", "")) != "locked":
			done += 1
			stars_sum += st
	_summary_lbl.text = "تکمیل: %d/%d · ستاره: %d/%d" % [done, _levels.size(), stars_sum, _levels.size() * 3]

	_rebuild_cards()
	visible = true

func open_from_stage_dict(stage_data: Dictionary, unlocked_level: int = 1, stars_map: Dictionary = {}) -> void:
	var raw_levels: Array = stage_data.get("levels", [])
	var prepared: Array = []
	for i in range(raw_levels.size()):
		var item: Dictionary = raw_levels[i]
		var num := int(item.get("level", i + 1))
		var stars := int(stars_map.get(num, 0))
		var st := "locked"
		if num <= unlocked_level:
			if stars > 0:
				st = "completed"
			elif num == unlocked_level:
				st = "current"
			else:
				st = "unlocked"
		prepared.append({
			"id": item.get("id", num),
			"number": num,
			"title": item.get("nameFa", "مرحله %d" % num),
			"state": st,
			"stars": stars,
			"is_boss": bool(item.get("isBoss", false)),
			"raw": item,
		})
	set_levels(str(stage_data.get("title", "استیج")), prepared)

func close_panel() -> void:
	visible = false
	panel_closed.emit()

func _rebuild_cards() -> void:
	_card_nodes.clear()
	for c in _track.get_children():
		_track.remove_child(c)
		c.queue_free()
	for c in _stepper_box.get_children():
		_stepper_box.remove_child(c)
		c.queue_free()

	for i in range(_levels.size()):
		var lvl: Dictionary = _levels[i]
		var num := int(lvl.get("number", i + 1))
		var state_str := str(lvl.get("state", "unlocked"))
		var is_locked := state_str == "locked"
		var is_current := state_str == "current"
		var is_done := state_str == "completed"
		var is_boss := bool(lvl.get("is_boss", false))
		var stars := int(lvl.get("stars", 0))

		var box := VBoxContainer.new()
		box.custom_minimum_size = Vector2(maxf(124.0, level_card_size + 36.0), level_card_size + 72.0)
		box.size = box.custom_minimum_size
		box.pivot_offset = Vector2(box.size.x * 0.5, level_card_size * 0.5)
		box.alignment = BoxContainer.ALIGNMENT_CENTER
		_track.add_child(box)
		_card_nodes.append(box)

		var btn := TextureButton.new()
		btn.custom_minimum_size = Vector2(level_card_size, level_card_size)
		btn.ignore_texture_size = true
		btn.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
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

		if show_number and not is_locked:
			var num_lbl := Label.new()
			num_lbl.text = str(num)
			num_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
			num_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			num_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			num_lbl.add_theme_font_size_override("font_size", number_size + 4)
			num_lbl.add_theme_color_override("font_color", text_color)
			num_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			btn.add_child(num_lbl)

		var idx_copy := i
		btn.pressed.connect(func(): _on_card_clicked(idx_copy, box))
		box.add_child(btn)

		if show_title:
			var name_lbl := Label.new()
			name_lbl.text = ("👑 " if (is_boss and show_boss_badge) else "") + str(lvl.get("title", "مرحله %d" % num))
			name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			name_lbl.clip_text = true
			name_lbl.add_theme_font_size_override("font_size", 11)
			name_lbl.add_theme_color_override("font_color", text_color)
			box.add_child(name_lbl)

		if show_stars and not is_locked:
			var star_row := HBoxContainer.new()
			star_row.alignment = BoxContainer.ALIGNMENT_CENTER
			for s in range(3):
				var sr := TextureRect.new()
				sr.custom_minimum_size = Vector2(float(star_size), float(star_size))
				sr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				sr.texture = _tex_star_on if s < stars else _tex_star_off
				star_row.add_child(sr)
			box.add_child(star_row)

		var step_btn := Button.new()
		step_btn.text = str(num)
		step_btn.custom_minimum_size = Vector2(28, 26)
		step_btn.pressed.connect(func(): select_index(idx_copy))
		_stepper_box.add_child(step_btn)

	_layout_cards(false)

func _layout_cards(animate: bool = true) -> void:
	var total := _card_nodes.size()
	if total == 0:
		return
	var center := _track.size * 0.5
	if center.x < 10.0:
		center = Vector2(360.0, (level_card_size + 96.0) * 0.5)

	for i in range(total):
		var card := _card_nodes[i]
		var offset := i - _active_idx
		if total > visible_sides * 2 + 1:
			var half := floori(float(total) / 2.0)
			if offset > half:
				offset -= total
			elif offset < -half:
				offset += total

		var abs_off := absi(offset)
		if abs_off > visible_sides:
			card.visible = false
			continue
		card.visible = true

		var t_x := center.x + float(offset) * slider_spacing + _drag_offset - card.size.x * 0.5
		var t_y := center.y - card.size.y * 0.5 + float(abs_off) * 5.0
		var sc_y := 1.03 if abs_off == 0 else pow(side_scale, float(abs_off))
		var sc_x := sc_y * (1.0 if abs_off == 0 else perspective_squeeze)
		var alpha := 1.0 if abs_off == 0 else maxf(0.28, 1.0 - float(abs_off) * 0.25)
		card.z_index = 40 - abs_off * 10

		if animate:
			var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			tw.tween_property(card, "position", Vector2(t_x, t_y), anim_duration)
			tw.tween_property(card, "scale", Vector2(sc_x, sc_y), anim_duration)
			tw.tween_property(card, "modulate:a", alpha, anim_duration)
		else:
			card.position = Vector2(t_x, t_y)
			card.scale = Vector2(sc_x, sc_y)
			card.modulate.a = alpha

	for i in range(_stepper_box.get_child_count()):
		var b := _stepper_box.get_child(i) as Button
		if b:
			b.disabled = (i == _active_idx)

func step_slider(delta: int) -> void:
	if _levels.is_empty():
		return
	_active_idx = (_active_idx + delta + _levels.size()) % _levels.size()
	_layout_cards(true)

func select_index(idx: int) -> void:
	if _levels.is_empty():
		return
	_active_idx = clampi(idx, 0, _levels.size() - 1)
	_layout_cards(true)

func _on_card_clicked(idx: int, card: Control) -> void:
	if idx != _active_idx:
		select_index(idx)
		return
	var lvl: Dictionary = _levels[idx]
	if str(lvl.get("state", "")) == "locked":
		var ox := card.position.x
		var tw := create_tween()
		tw.tween_property(card, "position:x", ox - 6.0, 0.05)
		tw.tween_property(card, "position:x", ox + 6.0, 0.05)
		tw.tween_property(card, "position:x", ox, 0.05)
		return
	level_selected.emit(lvl.get("id", idx + 1), lvl)

func _on_area_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_dragging = true
			_drag_start_x = event.position.x
			_drag_offset = 0.0
		elif _dragging:
			_dragging = false
			var dx: float = event.position.x - _drag_start_x
			_drag_offset = 0.0
			if absf(dx) > 36.0:
				step_slider(-1 if dx > 0.0 else 1)
			else:
				_layout_cards(true)
	elif event is InputEventMouseMotion and _dragging:
		_drag_offset = clampf(event.position.x - _drag_start_x, -slider_spacing, slider_spacing)
		_layout_cards(false)
