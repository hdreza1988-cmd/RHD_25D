extends Control
class_name StageMapUI
## اسکلت داینامیک اسلایدر ۳بعدی نمایش استیج‌ها در Godot 4
## بدون محدودیت تعداد استیج — هر لیست دلخواه را با set_stages(...) به آن بدهید.
## مدل قاب: poster_card | مدل نود: slate_card | اندازه تکسچر: 512px

signal stage_selected(stage_id: Variant, stage_data: Dictionary)
signal stage_focused(index: int, stage_data: Dictionary)

@export_group("مسیر منابع")
@export var textures_dir: String = "res://assets/ui/stages/textures"
@export var data_json_path: String = "res://assets/ui/stages/stages_data.json"
@export var shader_path: String = "res://assets/ui/stages/stage_glass_neon.gdshader"
@export var auto_load_json_on_ready: bool = true

@export_group("ظاهر قاب و کارت استیج")
@export_enum("orb_portal", "poster_card", "royal_shield", "hex_portal", "diamond_relic", "floating_medallion") var frame_style: String = "poster_card"
@export var card_size: float = 82.0
@export var border_width: int = 1
@export var corner_radius: int = 10
@export var art_zoom: float = 1.20
@export var show_stars: bool = true
@export var show_number: bool = true
@export var show_boss_badge: bool = true
@export var show_completed_badge: bool = true
@export var show_title: bool = true
@export var use_neon_shader: bool = true
@export var number_size: int = 13
@export_enum("bottom", "center", "top") var number_position: String = "bottom"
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
var _tex_current_ring: Texture2D
var _tex_completed: Texture2D
var _tex_locked: Texture2D
var _tex_boss: Texture2D
var _tex_star_on: Texture2D
var _tex_star_off: Texture2D
var _neon_mat: ShaderMaterial = null

var _stages: Array = []
var _active_idx: int = 0
var _card_nodes: Array[Control] = []
var _track: Control
var _dots_box: HBoxContainer
var _ring_node: TextureRect = null
var _time: float = 0.0
var _dragging := false
var _drag_start_x := 0.0
var _drag_offset := 0.0

func _ready() -> void:
	_load_textures()
	_build_shell()
	if auto_load_json_on_ready:
		load_from_json()

func _load_textures() -> void:
	_tex_unlocked = load("%s/stage_unlocked.webp" % textures_dir)
	_tex_current = load("%s/stage_current.webp" % textures_dir)
	_tex_current_ring = load("%s/stage_current_ring_anim.webp" % textures_dir)
	_tex_completed = load("%s/stage_completed.webp" % textures_dir)
	_tex_locked = load("%s/stage_locked.webp" % textures_dir)
	_tex_boss = load("%s/stage_boss.webp" % textures_dir)
	_tex_star_on = load("%s/star_filled.webp" % textures_dir)
	_tex_star_off = load("%s/star_empty.webp" % textures_dir)
	if use_neon_shader and ResourceLoader.exists(shader_path):
		_neon_mat = ShaderMaterial.new()
		_neon_mat.shader = load(shader_path)

func _build_shell() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()

	var root_vbox := VBoxContainer.new()
	root_vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_vbox.add_theme_constant_override("separation", 8)
	add_child(root_vbox)

	var stage_area := Control.new()
	stage_area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage_area.custom_minimum_size = Vector2(360, card_size + 78.0)
	stage_area.gui_input.connect(_on_area_gui_input)
	stage_area.resized.connect(_layout_cards.bind(false))
	root_vbox.add_child(stage_area)

	_track = Control.new()
	_track.set_anchors_preset(Control.PRESET_FULL_RECT)
	_track.mouse_filter = Control.MOUSE_FILTER_PASS
	stage_area.add_child(_track)

	var prev_btn := Button.new()
	prev_btn.text = "◀"
	prev_btn.custom_minimum_size = Vector2(38, 38)
	prev_btn.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	prev_btn.offset_left = 10
	prev_btn.offset_top = -19
	prev_btn.pressed.connect(func(): step_slider(-1))
	stage_area.add_child(prev_btn)

	var next_btn := Button.new()
	next_btn.text = "▶"
	next_btn.custom_minimum_size = Vector2(38, 38)
	next_btn.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	next_btn.offset_right = -10
	next_btn.offset_left = -48
	next_btn.offset_top = -19
	next_btn.pressed.connect(func(): step_slider(1))
	stage_area.add_child(next_btn)

	_dots_box = HBoxContainer.new()
	_dots_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_dots_box.add_theme_constant_override("separation", 6)
	root_vbox.add_child(_dots_box)

## متد اصلی داینامیک: هر آرایه‌ای از استیج‌ها را بدهید تا اسلایدر ساخته شود
## ساختار پیشنهادی هر آیتم: { "id": "s1", "number": 1, "title": "...", "state": "unlocked|current|completed|locked", "stars": 0..3, "is_boss": false, "art_texture": "res://..." }
func set_stages(stages_list: Array, focus_index: int = -1) -> void:
	_stages = stages_list.duplicate(true)
	if focus_index >= 0:
		_active_idx = clampi(focus_index, 0, maxi(0, _stages.size() - 1))
	else:
		_active_idx = 0
		for i in range(_stages.size()):
			if str(_stages[i].get("state", "")) == "current":
				_active_idx = i
				break
	_rebuild_cards()

func load_from_json(unlocked_count: int = 4, current_num: int = 3, stars_map: Dictionary = {}) -> void:
	if not FileAccess.file_exists(data_json_path):
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(data_json_path))
	if not (parsed is Dictionary and parsed.has("stages")):
		return
	var list: Array = []
	for item in parsed["stages"]:
		var num := int(item.get("stage", list.size() + 1))
		var st := "locked"
		var stars := int(stars_map.get(num, 0))
		if num == current_num and num <= unlocked_count:
			st = "current"
		elif num <= unlocked_count:
			st = "completed" if stars > 0 else "unlocked"
		list.append({
			"id": item.get("id", num),
			"number": num,
			"title": item.get("shortTitleFa", item.get("titleFa", "استیج %d" % num)),
			"state": st,
			"stars": stars,
			"is_boss": bool(item.get("isBoss", false)),
			"art_texture": str(item.get("artTexture", "")),
			"levels": item.get("levels", []),
		})
	set_stages(list)

func _rebuild_cards() -> void:
	_ring_node = null
	_card_nodes.clear()
	for c in _track.get_children():
		_track.remove_child(c)
		c.queue_free()
	for c in _dots_box.get_children():
		_dots_box.remove_child(c)
		c.queue_free()

	var w := card_size * (0.94 if frame_style == "poster_card" else 1.0)
	var h := card_size * (1.24 if frame_style == "poster_card" else 1.0)

	for i in range(_stages.size()):
		var st: Dictionary = _stages[i]
		var state_str := str(st.get("state", "unlocked"))
		var is_locked := state_str == "locked"
		var is_current := state_str == "current"
		var is_done := state_str == "completed"
		var is_boss := bool(st.get("is_boss", false))
		var stars := int(st.get("stars", 0))
		var num := int(st.get("number", i + 1))

		var card := Control.new()
		card.size = Vector2(w + 20.0, h + 56.0)
		card.pivot_offset = Vector2(card.size.x * 0.5, h * 0.5)
		_track.add_child(card)
		_card_nodes.append(card)

		if is_current and _tex_current_ring != null:
			_ring_node = TextureRect.new()
			_ring_node.texture = _tex_current_ring
			_ring_node.size = Vector2(w + 20.0, h + 20.0)
			_ring_node.position = Vector2(0.0, -10.0)
			_ring_node.pivot_offset = _ring_node.size * 0.5
			_ring_node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			_ring_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
			card.add_child(_ring_node)

		# تصویر جزیره زیر قاب (در صورت وجود فایل)
		var art_path := str(st.get("art_texture", ""))
		if art_path != "" and ResourceLoader.exists(art_path):
			var clip_panel := Panel.new()
			clip_panel.position = Vector2(10.0 + float(border_width), float(border_width))
			clip_panel.size = Vector2(w - float(border_width * 2), h - float(border_width * 2))
			clip_panel.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
			clip_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var sb := StyleBoxFlat.new()
			var rad := int(w * 0.5) if frame_style == "orb_portal" else corner_radius
			sb.set_corner_radius_all(rad)
			clip_panel.add_theme_stylebox_override("panel", sb)
			card.add_child(clip_panel)

			var art_rect := TextureRect.new()
			art_rect.texture = load(art_path)
			art_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
			art_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			art_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			art_rect.pivot_offset = clip_panel.size * 0.5
			art_rect.scale = Vector2(art_zoom, art_zoom)
			if is_locked:
				art_rect.modulate = Color(0.45, 0.48, 0.55, 0.55)
			art_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
			clip_panel.add_child(art_rect)

		var btn := TextureButton.new()
		btn.position = Vector2(10.0, 0.0)
		btn.size = Vector2(w, h)
		btn.ignore_texture_size = true
		btn.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		if _neon_mat != null and not is_locked:
			btn.material = _neon_mat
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

		var idx_copy := i
		btn.pressed.connect(func(): _on_card_clicked(idx_copy, card))
		card.add_child(btn)

		if show_number and not is_locked:
			var lbl := Label.new()
			lbl.text = str(num)
			lbl.size = Vector2(w, h)
			lbl.position = Vector2(10.0, 0.0)
			lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			if number_position == "top":
				lbl.vertical_alignment = VERTICAL_ALIGNMENT_TOP
			elif number_position == "bottom":
				lbl.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
			else:
				lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			lbl.add_theme_font_size_override("font_size", number_size)
			lbl.add_theme_color_override("font_color", text_color)
			lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			card.add_child(lbl)

		if show_stars and not is_locked:
			var star_row := HBoxContainer.new()
			star_row.alignment = BoxContainer.ALIGNMENT_CENTER
			star_row.position = Vector2(0.0, h + 4.0)
			star_row.size = Vector2(card.size.x, float(star_size + 4))
			star_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
			for s in range(3):
				var sr := TextureRect.new()
				sr.custom_minimum_size = Vector2(float(star_size), float(star_size))
				sr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				sr.texture = _tex_star_on if s < stars else _tex_star_off
				sr.mouse_filter = Control.MOUSE_FILTER_IGNORE
				star_row.add_child(sr)
			card.add_child(star_row)

		if show_title:
			var title_lbl := Label.new()
			title_lbl.text = str(st.get("title", ""))
			title_lbl.position = Vector2(-10.0, h + float(star_size) + 10.0)
			title_lbl.size = Vector2(card.size.x + 20.0, 22.0)
			title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			title_lbl.clip_text = true
			title_lbl.add_theme_font_size_override("font_size", 11)
			title_lbl.add_theme_color_override("font_color", text_color)
			title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			card.add_child(title_lbl)

		var dot_btn := Button.new()
		dot_btn.custom_minimum_size = Vector2(18, 10)
		dot_btn.text = "•"
		dot_btn.pressed.connect(func(): select_index(idx_copy))
		_dots_box.add_child(dot_btn)

	_layout_cards(false)

func _layout_cards(animate: bool = true) -> void:
	var total := _card_nodes.size()
	if total == 0:
		return
	var center := _track.size * 0.5
	if center.x < 10.0:
		center = Vector2(360.0, (card_size + 78.0) * 0.5)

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
		var t_y := center.y - card.size.y * 0.5 + float(abs_off) * 6.0
		var sc_y := 1.04 if abs_off == 0 else pow(side_scale, float(abs_off))
		var sc_x := sc_y * (1.0 if abs_off == 0 else perspective_squeeze)
		var alpha := 1.0 if abs_off == 0 else maxf(0.28, 1.0 - float(abs_off) * 0.26)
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

	for i in range(_dots_box.get_child_count()):
		var d := _dots_box.get_child(i) as Button
		if d:
			d.disabled = (i == _active_idx)

func step_slider(delta: int) -> void:
	if _stages.is_empty():
		return
	_active_idx = (_active_idx + delta + _stages.size()) % _stages.size()
	_layout_cards(true)
	stage_focused.emit(_active_idx, _stages[_active_idx])

func select_index(idx: int) -> void:
	if _stages.is_empty():
		return
	_active_idx = clampi(idx, 0, _stages.size() - 1)
	_layout_cards(true)
	stage_focused.emit(_active_idx, _stages[_active_idx])

func _on_card_clicked(idx: int, card: Control) -> void:
	if idx != _active_idx:
		select_index(idx)
		return
	var st: Dictionary = _stages[idx]
	if str(st.get("state", "")) == "locked":
		var ox := card.position.x
		var tw := create_tween()
		tw.tween_property(card, "position:x", ox - 7.0, 0.05)
		tw.tween_property(card, "position:x", ox + 7.0, 0.05)
		tw.tween_property(card, "position:x", ox, 0.05)
		return
	stage_selected.emit(st.get("id", idx + 1), st)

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

func _process(delta: float) -> void:
	_time += delta
	if is_instance_valid(_ring_node):
		_ring_node.rotation = _time * 1.15
