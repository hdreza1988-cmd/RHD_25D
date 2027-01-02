extends Control
class_name StageLevelsUI
## اسکین تمام‌صفحه اسلایدر ۳بعدی مراحل داخلی هر استیج در Godot 4 (منطبق ۱:۱ با استودیو)
## هنگام باز شدن، تمام صفحه را می‌پوشاند تا تداخلی با صفحه استیج‌ها نباشد؛ با دکمه بازگشت بسته می‌شود.
## شکل نشان مرحله: shield | اندازه کارت: 82px

signal level_selected(level_id: Variant, level_data: Dictionary)
signal back_requested()
signal panel_closed()

@export_group("مسیر منابع")
@export var textures_dir: String = "res://assets/ui/stages/textures"

@export_group("ظاهر کارت مرحله")
@export var level_card_size: float = 82.0
@export var show_stars: bool = true
@export var show_number: bool = true
@export var show_boss_badge: bool = true
@export var show_title: bool = true
@export var number_size: int = 20
@export var star_size: int = 14
@export var base_bg_color: Color = Color("#0E2420")
@export var current_accent_color: Color = Color("#2EE6A6")
@export var unlocked_accent_color: Color = Color("#4ADE80")
@export var completed_accent_color: Color = Color("#FBBF24")
@export var boss_accent_color: Color = Color("#F97316")
@export var locked_accent_color: Color = Color("#52635D")
@export var text_color: Color = Color("#F8FAFC")
@export var back_button_text: String = "بازگشت به استیج‌ها"

@export_group("تنظیمات اسلایدر ۳بعدی")
@export var slider_spacing: float = 122.0
@export var side_scale: float = 0.62
@export var perspective_squeeze: float = 0.91
@export_range(1, 3) var visible_sides: int = 2
@export var anim_duration: float = 0.90

var _tex_unlocked: Texture2D
var _tex_current: Texture2D
var _tex_completed: Texture2D
var _tex_locked: Texture2D
var _tex_boss: Texture2D
var _tex_star_on: Texture2D
var _tex_star_off: Texture2D
var _bg_shader: Shader

var _levels: Array = []
var _card_nodes: Array[Control] = []
var _card_plates: Array[StyleBoxFlat] = []
var _card_accents: Array[Color] = []
var _stepper_buttons: Array[Button] = []
var _active_idx: int = 0
var _title_lbl: Label
var _summary_lbl: Label
var _track: Control
var _stepper_scroll: ScrollContainer
var _stepper_box: HBoxContainer
var _dragging := false
var _drag_start_x: float = 0.0
var _drag_offset: float = 0.0

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	_create_bg_shader()
	_load_textures()
	_build_shell()
	visibility_changed.connect(_on_visibility_changed)

func _on_visibility_changed() -> void:
	if visible:
		_layout_cards.call_deferred(false)

func _create_bg_shader() -> void:
	_bg_shader = Shader.new()
	_bg_shader.code = """shader_type canvas_item;
uniform vec4 base_color : source_color = vec4(0.075, 0.102, 0.18, 1.0);
uniform vec4 accent_primary : source_color = vec4(0.0, 0.94, 1.0, 1.0);
uniform vec4 accent_secondary : source_color = vec4(1.0, 0.16, 0.52, 1.0);

void fragment() {
	vec2 uv = UV;
	vec3 deep = vec3(0.032, 0.04, 0.09);
	vec3 col = mix(mix(base_color.rgb * 0.72, deep, 0.35), deep, smoothstep(0.0, 0.85, uv.y));
	float orb_tr = exp(-dot(uv - vec2(0.82, 0.18), uv - vec2(0.82, 0.18)) * 6.5);
	float orb_bl = exp(-dot(uv - vec2(0.18, 0.82), uv - vec2(0.18, 0.82)) * 7.0);
	col += accent_primary.rgb * orb_tr * 0.24;
	col += accent_secondary.rgb * orb_bl * 0.18;
	COLOR = vec4(col, 1.0);
}
"""

func _load_textures() -> void:
	_tex_unlocked = load("%s/level_unlocked.webp" % textures_dir)
	_tex_current = load("%s/level_current.webp" % textures_dir)
	_tex_completed = load("%s/level_completed.webp" % textures_dir)
	_tex_locked = load("%s/level_locked.webp" % textures_dir)
	_tex_boss = load("%s/level_boss.webp" % textures_dir)
	_tex_star_on = load("%s/star_filled.webp" % textures_dir)
	_tex_star_off = load("%s/star_empty.webp" % textures_dir)

func _make_pill_style(bg: Color, border: Color, rad: int = 12, border_w: int = 1) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(rad)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	return sb

func _style_button(btn: Button, accent: Color, rad: int = 999) -> void:
	btn.add_theme_color_override("font_color", text_color)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", Color.WHITE)
	btn.add_theme_stylebox_override("normal", _make_pill_style(Color(0.05, 0.08, 0.17, 0.88), Color(accent.r, accent.g, accent.b, 0.55), rad, 1))
	btn.add_theme_stylebox_override("hover", _make_pill_style(Color(0.11, 0.16, 0.30, 0.96), accent, rad, 2))
	btn.add_theme_stylebox_override("pressed", _make_pill_style(Color(accent.r, accent.g, accent.b, 0.28), accent, rad, 2))

func _build_shell() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()

	var bg_rect := ColorRect.new()
	bg_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg_rect.color = Color.WHITE
	bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg_mat := ShaderMaterial.new()
	bg_mat.shader = _bg_shader
	bg_mat.set_shader_parameter("base_color", base_bg_color)
	bg_mat.set_shader_parameter("accent_primary", current_accent_color)
	bg_mat.set_shader_parameter("accent_secondary", boss_accent_color)
	bg_rect.material = bg_mat
	add_child(bg_rect)

	var vbox := VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	vbox.add_theme_constant_override("separation", 0)
	add_child(vbox)

	# نوار هدر بالای صفحه مراحل با دکمه بازگشت به استیج‌ها
	var header_bar := PanelContainer.new()
	var h_sb := StyleBoxFlat.new()
	h_sb.bg_color = Color(0.03, 0.045, 0.10, 0.80)
	h_sb.border_color = Color(1.0, 1.0, 1.0, 0.12)
	h_sb.border_width_bottom = 1
	h_sb.content_margin_left = 20
	h_sb.content_margin_right = 20
	h_sb.content_margin_top = 12
	h_sb.content_margin_bottom = 12
	header_bar.add_theme_stylebox_override("panel", h_sb)
	vbox.add_child(header_bar)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	header_bar.add_child(header)

	var back_btn := Button.new()
	back_btn.text = "→ " + back_button_text
	back_btn.custom_minimum_size = Vector2(150, 38)
	back_btn.add_theme_font_size_override("font_size", 13)
	_style_button(back_btn, current_accent_color, 12)
	back_btn.pressed.connect(func():
		close_panel()
		back_requested.emit()
	)
	header.add_child(back_btn)

	_title_lbl = Label.new()
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_lbl.add_theme_font_size_override("font_size", 17)
	_title_lbl.add_theme_color_override("font_color", text_color)
	header.add_child(_title_lbl)

	_summary_lbl = Label.new()
	_summary_lbl.add_theme_font_size_override("font_size", 13)
	_summary_lbl.add_theme_color_override("font_color", Color(text_color.r, text_color.g, text_color.b, 0.78))
	header.add_child(_summary_lbl)

	var slider_area := Control.new()
	slider_area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	slider_area.custom_minimum_size = Vector2(360, 220)
	slider_area.gui_input.connect(_on_area_gui_input)
	slider_area.resized.connect(_layout_cards.bind(false))
	vbox.add_child(slider_area)

	_track = Control.new()
	_track.set_anchors_preset(Control.PRESET_FULL_RECT)
	_track.mouse_filter = Control.MOUSE_FILTER_PASS
	slider_area.add_child(_track)

	var prev_btn := Button.new()
	prev_btn.text = "◀"
	prev_btn.custom_minimum_size = Vector2(46, 46)
	prev_btn.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	prev_btn.offset_left = 18
	prev_btn.offset_top = -23
	_style_button(prev_btn, current_accent_color, 999)
	prev_btn.pressed.connect(func(): step_slider(-1))
	slider_area.add_child(prev_btn)

	var next_btn := Button.new()
	next_btn.text = "▶"
	next_btn.custom_minimum_size = Vector2(46, 46)
	next_btn.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	next_btn.offset_right = -18
	next_btn.offset_left = -64
	next_btn.offset_top = -23
	_style_button(next_btn, boss_accent_color, 999)
	next_btn.pressed.connect(func(): step_slider(1))
	slider_area.add_child(next_btn)

	var footer_bar := PanelContainer.new()
	var f_sb := StyleBoxFlat.new()
	f_sb.bg_color = Color(0.03, 0.045, 0.10, 0.72)
	f_sb.border_color = Color(1.0, 1.0, 1.0, 0.10)
	f_sb.border_width_top = 1
	f_sb.content_margin_left = 20
	f_sb.content_margin_right = 20
	f_sb.content_margin_top = 10
	f_sb.content_margin_bottom = 12
	footer_bar.add_theme_stylebox_override("panel", f_sb)
	vbox.add_child(footer_bar)

	_stepper_scroll = ScrollContainer.new()
	_stepper_scroll.custom_minimum_size = Vector2(0, 34)
	_stepper_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	footer_bar.add_child(_stepper_scroll)

	_stepper_box = HBoxContainer.new()
	_stepper_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_stepper_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stepper_box.add_theme_constant_override("separation", 6)
	_stepper_scroll.add_child(_stepper_box)

## متد داینامیک: هر آرایه‌ای از مراحل با هر تعداد را به آن بدهید
func set_levels(stage_title: String, levels_list: Array, focus_index: int = -1) -> void:
	_levels = levels_list.duplicate(true)
	_title_lbl.text = stage_title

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
	_layout_cards.call_deferred(false)

func open_from_stage_dict(stage_data: Dictionary, unlocked_level: int = 1, stars_map: Dictionary = {}) -> void:
	var raw_levels: Array = stage_data.get("levels", [])
	var prepared: Array = []
	for i in range(raw_levels.size()):
		var item: Dictionary = raw_levels[i]
		var num := int(item.get("number", item.get("level", i + 1)))
		var stars := int(stars_map.get(num, item.get("stars", 0)))
		var st := str(item.get("state", ""))
		if st == "":
			st = "locked"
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
			"name": item.get("name", item.get("nameFa", "مرحله %d" % num)),
			"state": st,
			"stars": stars,
			"is_boss": bool(item.get("isBoss", item.get("is_boss", false))),
			"raw": item,
		})
	set_levels(str(stage_data.get("name", stage_data.get("titleFa", "استیج"))), prepared)

func close_panel() -> void:
	visible = false
	panel_closed.emit()

func _rebuild_cards() -> void:
	_card_nodes.clear()
	_card_plates.clear()
	_card_accents.clear()
	_stepper_buttons.clear()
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
		var accent := locked_accent_color if is_locked else (boss_accent_color if is_boss else (completed_accent_color if is_done else (current_accent_color if is_current else unlocked_accent_color)))

		var card_w := maxf(180.0, level_card_size + 84.0)
		var box := VBoxContainer.new()
		box.custom_minimum_size = Vector2(card_w, level_card_size + 96.0)
		box.size = box.custom_minimum_size
		box.pivot_offset = box.size * 0.5
		box.alignment = BoxContainer.ALIGNMENT_CENTER
		box.add_theme_constant_override("separation", 8)
		_track.add_child(box)
		_card_nodes.append(box)

		var btn := TextureButton.new()
		btn.ignore_texture_size = true
		btn.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		btn.custom_minimum_size = Vector2(level_card_size, level_card_size)
		btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		btn.focus_mode = Control.FOCUS_NONE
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

		var plate := PanelContainer.new()
		plate.custom_minimum_size = Vector2(card_w - 8.0, 0)
		var plate_sb := StyleBoxFlat.new()
		plate_sb.bg_color = Color(base_bg_color.r, base_bg_color.g, base_bg_color.b, 0.92)
		plate_sb.border_color = Color(1.0, 1.0, 1.0, 0.14)
		plate_sb.set_border_width_all(1)
		plate_sb.set_corner_radius_all(12)
		plate_sb.content_margin_left = 10
		plate_sb.content_margin_right = 10
		plate_sb.content_margin_top = 7
		plate_sb.content_margin_bottom = 7
		plate.add_theme_stylebox_override("panel", plate_sb)
		box.add_child(plate)
		_card_plates.append(plate_sb)
		_card_accents.append(accent)

		var plate_vbox := VBoxContainer.new()
		plate_vbox.add_theme_constant_override("separation", 5)
		plate.add_child(plate_vbox)

		if show_title:
			var name_lbl := Label.new()
			var title_txt := str(lvl.get("name", lvl.get("title", "مرحله %d" % num)))
			name_lbl.text = ("👑 " if (is_boss and show_boss_badge) else "") + title_txt
			name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			name_lbl.clip_text = true
			name_lbl.add_theme_font_size_override("font_size", 12)
			name_lbl.add_theme_color_override("font_color", text_color)
			plate_vbox.add_child(name_lbl)

		if show_stars and not is_locked:
			var star_row := HBoxContainer.new()
			star_row.alignment = BoxContainer.ALIGNMENT_CENTER
			star_row.add_theme_constant_override("separation", 5)
			for s in range(3):
				var sr := TextureRect.new()
				sr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				sr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				sr.custom_minimum_size = Vector2(float(star_size), float(star_size))
				sr.texture = _tex_star_on if s < stars else _tex_star_off
				star_row.add_child(sr)
			plate_vbox.add_child(star_row)

		var step_btn := Button.new()
		step_btn.focus_mode = Control.FOCUS_NONE
		step_btn.text = str(num)
		step_btn.custom_minimum_size = Vector2(30, 28)
		_style_button(step_btn, accent, 8)
		step_btn.pressed.connect(func(): select_index(idx_copy))
		_stepper_box.add_child(step_btn)
		_stepper_buttons.append(step_btn)

	_layout_cards.call_deferred(false)

func _layout_cards(animate: bool = true) -> void:
	var total := _card_nodes.size()
	if total == 0:
		return
	var center := _track.size * 0.5
	var ui_scale := 1.0
	if _track.size.y > 10.0:
		ui_scale = clampf(_track.size.y / 330.0, 0.72, 1.75)
	else:
		center = Vector2(360.0, 170.0)

	var eff_spacing := maxf(slider_spacing * 1.15, 130.0) * ui_scale

	for i in range(total):
		var card := _card_nodes[i]
		card.pivot_offset = card.size * 0.5
		var offset := i - _active_idx
		if total > visible_sides * 2 + 1:
			var half := floori(float(total) / 2.0)
			if offset > half:
				offset -= total
			elif offset < -half:
				offset += total

		var abs_off := absi(offset)
		if i < _card_plates.size():
			var ac := _card_accents[i]
			_card_plates[i].border_color = Color(ac.r, ac.g, ac.b, 0.85) if abs_off == 0 else Color(1.0, 1.0, 1.0, 0.14)

		if abs_off > visible_sides:
			card.visible = false
			continue
		card.visible = true

		var t_x := center.x + float(offset) * eff_spacing + _drag_offset - card.size.x * 0.5
		var t_y := center.y - card.size.y * 0.5 + float(abs_off) * 5.0 * ui_scale
		var sc_y := (1.05 if abs_off == 0 else pow(side_scale, float(abs_off))) * ui_scale
		var sc_x := sc_y * (1.0 if abs_off == 0 else perspective_squeeze)
		var alpha := 1.0 if abs_off == 0 else maxf(0.32, 1.0 - float(abs_off) * 0.24)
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

	for i in range(_stepper_buttons.size()):
		var b := _stepper_buttons[i]
		var active := (i == _active_idx)
		var sb := _make_pill_style(current_accent_color if active else Color(0.08, 0.12, 0.22, 0.85), Color.WHITE if active else Color(1, 1, 1, 0.18), 8, 1)
		b.add_theme_stylebox_override("normal", sb)
		b.add_theme_color_override("font_color", Color(0.04, 0.06, 0.12) if active else text_color)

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
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_dragging = true
				_drag_start_x = mb.position.x
				_drag_offset = 0.0
			elif _dragging:
				_dragging = false
				var dx: float = mb.position.x - _drag_start_x
				_drag_offset = 0.0
				if absf(dx) > 36.0:
					step_slider(-1 if dx > 0.0 else 1)
				else:
					_layout_cards(true)
	elif event is InputEventMouseMotion and _dragging:
		var mm: InputEventMouseMotion = event
		_drag_offset = clampf(mm.position.x - _drag_start_x, -slider_spacing, slider_spacing)
		_layout_cards(false)
