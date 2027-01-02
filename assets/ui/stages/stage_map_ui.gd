extends Control
class_name StageMapUI
## اسکین تمام‌صفحه اسلایدر ۳بعدی انتخاب استیج‌ها در Godot 4 (منطبق ۱:۱ با استودیو)
## کارت استیج‌ها فقط شامل قاب نمایش (و تصویر اختیاری داخل قاب) + وضعیت قفل/فعال است؛ بدون عدد، ستاره و نوشته اضافه.
## مدل قاب: poster_card | اندازه تکسچر: 512px

signal stage_selected(stage_id: Variant, stage_data: Dictionary)
signal stage_focused(index: int, stage_data: Dictionary)
signal back_requested()

@export_group("مسیر منابع")
@export var textures_dir: String = "res://assets/ui/stages/textures"
@export var data_json_path: String = "res://assets/ui/stages/stages_data.json"
@export var auto_load_json_on_ready: bool = true
@export var auto_open_levels_ui: bool = true
@export var levels_ui_path: NodePath

@export_group("ظاهر قاب استیج")
@export_enum("orb_portal", "poster_card", "royal_shield", "hex_portal", "diamond_relic", "floating_medallion") var frame_style: String = "poster_card"
@export var card_size: float = 148.0
@export var border_width: int = 1
@export var corner_radius: int = 20
@export var glow_intensity: float = 1.00
@export var glass_opacity: float = 1.00
@export var art_zoom: float = 1.20
@export var show_scanlines: bool = true
@export var show_reticle: bool = true
@export var base_bg_color: Color = Color("#0E2420")
@export var current_accent_color: Color = Color("#2EE6A6")
@export var unlocked_accent_color: Color = Color("#4ADE80")
@export var completed_accent_color: Color = Color("#FBBF24")
@export var boss_accent_color: Color = Color("#F97316")
@export var locked_accent_color: Color = Color("#52635D")
@export var text_color: Color = Color("#F8FAFC")

@export_group("تنظیمات اسلایدر ۳بعدی")
@export var slider_spacing: float = 122.0
@export var side_scale: float = 0.62
@export var perspective_squeeze: float = 0.91
@export_range(1, 3) var visible_sides: int = 2
@export var anim_duration: float = 0.90

var _tex_lock: Texture2D
var _white_tex: ImageTexture
var _bg_shader: Shader
var _frame_shader: Shader

var _stages: Array = []
var _active_idx: int = 0
var _card_nodes: Array[Control] = []
var _card_mats: Array[ShaderMaterial] = []
var _dot_buttons: Array[Button] = []
var _track: Control
var _dots_box: HBoxContainer
var _dragging := false
var _drag_start_x: float = 0.0
var _drag_offset: float = 0.0

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_create_shaders()
	_load_textures()
	_build_shell()
	visibility_changed.connect(_on_visibility_changed)
	if auto_load_json_on_ready:
		load_from_json()

func _on_visibility_changed() -> void:
	if visible:
		_layout_cards.call_deferred(false)

func _create_shaders() -> void:
	var img := Image.create(2, 2, false, Image.FORMAT_RGBA8)
	img.fill(Color.WHITE)
	_white_tex = ImageTexture.create_from_image(img)

	_bg_shader = Shader.new()
	_bg_shader.code = """shader_type canvas_item;
uniform vec4 base_color : source_color = vec4(0.075, 0.102, 0.18, 1.0);
uniform vec4 accent_primary : source_color = vec4(0.0, 0.94, 1.0, 1.0);
uniform vec4 accent_secondary : source_color = vec4(1.0, 0.16, 0.52, 1.0);

void fragment() {
	vec2 uv = UV;
	vec3 deep = vec3(0.035, 0.042, 0.095);
	vec3 top_col = mix(base_color.rgb * 0.72, deep, 0.35);
	vec3 col = mix(top_col, deep, smoothstep(0.0, 0.85, uv.y));

	float orb_tr = exp(-dot(uv - vec2(0.84, 0.16), uv - vec2(0.84, 0.16)) * 6.5);
	float orb_bl = exp(-dot(uv - vec2(0.16, 0.84), uv - vec2(0.16, 0.84)) * 7.0);
	col += accent_primary.rgb * orb_tr * 0.24;
	col += accent_secondary.rgb * orb_bl * 0.18;

	float horizon_y = 0.48;
	if (uv.y > horizon_y) {
		float py = (uv.y - horizon_y) / (1.0 - horizon_y);
		float z = 1.0 / (py + 0.08);
		float gx = (uv.x - 0.5) * z * 3.8;
		float gz = z * 0.85;
		float line_x = smoothstep(0.06, 0.0, abs(fract(gx) - 0.5));
		float line_z = smoothstep(0.06, 0.0, abs(fract(gz) - 0.5));
		float grid = max(line_x, line_z) * smoothstep(0.02, 0.45, py) * (1.0 - py * 0.35);
		col += accent_primary.rgb * grid * 0.085;
	}

	float h_glow = exp(-abs(uv.y - horizon_y) * 140.0);
	vec3 h_col = mix(accent_primary.rgb, accent_secondary.rgb, uv.x);
	col += h_col * h_glow * 0.36;
	COLOR = vec4(col, 1.0);
}
"""

	_frame_shader = Shader.new()
	_frame_shader.code = """shader_type canvas_item;
uniform int shape_mode = 0;
uniform vec2 card_dims = vec2(108.0, 108.0);
uniform vec2 card_uv_span = vec2(0.77, 0.77);
uniform float border_ratio = 0.04;
uniform float corner_ratio = 0.18;
uniform float art_zoom = 1.2;
uniform float glass_opacity = 0.45;
uniform float glow_intensity = 0.7;
uniform float scanline_strength = 0.025;
uniform bool has_art = false;
uniform sampler2D art_tex : filter_linear_mipmap;
uniform vec2 art_size = vec2(512.0, 512.0);
uniform bool is_locked = false;
uniform bool is_current = false;
uniform bool is_selected = false;
uniform bool show_reticle = true;
uniform vec4 base_color : source_color = vec4(0.075, 0.102, 0.18, 1.0);
uniform vec4 accent_color : source_color = vec4(0.0, 0.94, 1.0, 1.0);
uniform vec4 secondary_color : source_color = vec4(1.0, 0.16, 0.52, 1.0);

float sd_rounded_box(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + r;
	return min(max(q.x, q.y), 0.0) + length(max(q, 0.0)) - r;
}

float sd_hex(vec2 p, float r) {
	const vec3 k = vec3(-0.8660254, 0.5, 0.57735027);
	p = abs(p);
	p -= 2.0 * min(dot(k.xy, p), 0.0) * k.xy;
	p -= vec2(clamp(p.x, -k.z * r, k.z * r), r);
	return length(p) * sign(p.y);
}

float sd_diamond(vec2 p, float r) {
	return (abs(p.x) + abs(p.y) - r) * 0.7071;
}

float sd_shield(vec2 p, float r) {
	vec2 q = vec2(abs(p.x), p.y);
	float top_d = -p.y - r * 0.94;
	float side_d = q.x - r * mix(0.88, 0.76, clamp((p.y + r) / (r * 1.4), 0.0, 1.0));
	float tip_d = (q.x * 0.8 + (p.y - r * 0.18) * 0.6) - r * 0.64;
	if (p.y < r * 0.18) {
		return max(top_d, side_d);
	}
	return max(side_d, tip_d);
}

float eval_sdf(vec2 card_uv) {
	float ref_dim = min(card_dims.x, card_dims.y);
	vec2 aspect = card_dims / max(1.0, ref_dim);
	vec2 p = (card_uv - 0.5) * 2.0 * aspect;
	if (shape_mode == 0) {
		return length(p) - 0.96;
	} else if (shape_mode == 1) {
		return sd_rounded_box(p, aspect * 0.96, corner_ratio);
	} else if (shape_mode == 2) {
		return sd_shield(p, 0.95);
	} else if (shape_mode == 3) {
		return sd_hex(p.yx, 0.84);
	} else if (shape_mode == 4) {
		return sd_diamond(p, 0.95);
	}
	return sd_rounded_box(p, aspect * 0.96, clamp(corner_ratio * 1.35, 0.22, 0.55));
}

void fragment() {
	vec2 card_uv = (UV - 0.5) / card_uv_span + 0.5;
	float d = eval_sdf(card_uv);
	float border_w = clamp(border_ratio * 2.0, 0.04, 0.16);
	float inner_d = d + border_w;

	vec3 out_col = vec3(0.0);
	float out_a = 0.0;

	if (d <= 0.015) {
		float shape_a = 1.0 - smoothstep(-0.012, 0.012, d);
		if (inner_d > 0.0) {
			float grad_t = clamp((card_uv.x + card_uv.y) * 0.5, 0.0, 1.0);
			vec3 c_top = is_locked ? mix(base_color.rgb, vec3(0.6), 0.4) : mix(vec3(1.0), accent_color.rgb, 0.32);
			vec3 c_bot = is_locked ? base_color.rgb * 0.72 : mix(accent_color.rgb, is_current ? secondary_color.rgb : accent_color.rgb, 0.55);
			out_col = mix(c_top, c_bot, grad_t);
		} else {
			if (has_art) {
				float card_ar = card_dims.x / max(1.0, card_dims.y);
				float tex_ar = art_size.x / max(1.0, art_size.y);
				vec2 cover_scale = tex_ar > card_ar ? vec2(card_ar / tex_ar, 1.0) : vec2(1.0, tex_ar / card_ar);
				vec2 z_uv = (card_uv - 0.5) * cover_scale / max(1.0, art_zoom) + 0.5;
				out_col = texture(art_tex, clamp(z_uv, vec2(0.0), vec2(1.0))).rgb;
			} else {
				float rad = length(card_uv - vec2(0.36, 0.28));
				vec3 c_center = is_locked ? vec3(0.18, 0.23, 0.31) : mix(base_color.rgb, accent_color.rgb, 0.28);
				out_col = mix(c_center, base_color.rgb * 0.75, clamp(rad * 1.4, 0.0, 1.0));
			}

			if (is_locked) {
				float lum = dot(out_col, vec3(0.299, 0.587, 0.114));
				out_col = vec3(lum) * 0.42;
			} else {
				float dome = smoothstep(0.54, 0.0, card_uv.y) * glass_opacity * 0.46;
				float sweep = fract(TIME * 0.30) * 2.4 - 1.2;
				float diag = (card_uv.x - 0.5) * 0.85 + (card_uv.y - 0.5) * 0.5 - sweep;
				float sheen = exp(-diag * diag * 28.0) * glass_opacity * 0.45;
				float scan = (sin(card_uv.y * 120.0) * 0.5 + 0.5) * scanline_strength;
				float rim_glow = smoothstep(-0.22, 0.0, inner_d) * glow_intensity * 0.30;
				out_col += vec3(dome + sheen) + accent_color.rgb * rim_glow - vec3(scan);
			}
		}
		out_a = shape_a;
	} else {
		if (!is_locked && (is_current || is_selected) && glow_intensity > 0.02) {
			float halo = exp(-d * 9.0) * glow_intensity * (is_selected ? 0.52 : 0.34);
			out_col = accent_color.rgb;
			out_a = halo;
		}
		if (shape_mode == 0 && is_current && !is_locked && glow_intensity > 0.05) {
			vec2 p_ring = (card_uv - 0.5) * 2.0;
			float r_ring = abs(length(p_ring) - 1.08);
			float band = 1.0 - smoothstep(0.015, 0.045, r_ring);
			float ang = atan(p_ring.y, p_ring.x) - TIME * 1.6;
			float sweep_ring = 0.55 + 0.45 * sin(ang * 2.0);
			vec3 ring_col = mix(accent_color.rgb, secondary_color.rgb, 0.5 + 0.5 * cos(ang));
			float ring_a = band * (0.45 + 0.5 * glow_intensity) * sweep_ring;
			out_col = mix(out_col, ring_col, clamp(ring_a * 1.5, 0.0, 1.0));
			out_a = max(out_a, ring_a);
		}
	}

	if (show_reticle && !is_locked && (is_selected || is_current) && shape_mode != 4) {
		vec2 q = abs(UV - 0.5) * 2.0;
		float in_corner_x = step(0.78, q.x) * step(q.x, 0.99);
		float in_corner_y = step(0.78, q.y) * step(q.y, 0.99);
		float tick_x = in_corner_x * (1.0 - smoothstep(0.955, 0.985, q.y)) * step(0.94, q.y);
		float tick_y = in_corner_y * (1.0 - smoothstep(0.955, 0.985, q.x)) * step(0.94, q.x);
		float brk = max(tick_x, tick_y);
		if (brk > 0.05) {
			vec3 brk_col = UV.y < 0.5 ? accent_color.rgb : secondary_color.rgb;
			out_col = mix(out_col, brk_col, brk);
			out_a = max(out_a, brk * (0.75 + 0.25 * sin(TIME * 3.5)));
		}
	}

	COLOR = vec4(out_col, clamp(out_a, 0.0, 1.0));
}
"""

func _load_textures() -> void:
	_tex_lock = load("%s/lock_icon.webp" % textures_dir)

func _make_pill_style(bg: Color, border: Color, rad: int = 999, border_w: int = 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(rad)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	return sb

func _style_button(btn: Button, accent: Color, rad: int = 999) -> void:
	btn.add_theme_color_override("font_color", text_color)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", Color.WHITE)
	btn.add_theme_stylebox_override("normal", _make_pill_style(Color(0.05, 0.08, 0.17, 0.86), Color(accent.r, accent.g, accent.b, 0.55), rad, 1))
	btn.add_theme_stylebox_override("hover", _make_pill_style(Color(0.10, 0.15, 0.28, 0.96), accent, rad, 2))
	btn.add_theme_stylebox_override("pressed", _make_pill_style(Color(accent.r, accent.g, accent.b, 0.28), accent, rad, 2))

func _build_shell() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()

	# پس‌زمینه کهکشانی با شبکه سه‌بعدی کف (هماهنگ با پیش‌نمایش استودیو)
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

	var root_vbox := VBoxContainer.new()
	root_vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_vbox.add_theme_constant_override("separation", 0)
	add_child(root_vbox)

	# ناحیه اسلایدر ۳بعدی
	var stage_area := Control.new()
	stage_area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage_area.custom_minimum_size = Vector2(360, 220)
	stage_area.gui_input.connect(_on_area_gui_input)
	stage_area.resized.connect(_layout_cards.bind(false))
	root_vbox.add_child(stage_area)

	_track = Control.new()
	_track.set_anchors_preset(Control.PRESET_FULL_RECT)
	_track.mouse_filter = Control.MOUSE_FILTER_PASS
	stage_area.add_child(_track)

	var prev_btn := Button.new()
	prev_btn.text = "◀"
	prev_btn.custom_minimum_size = Vector2(46, 46)
	prev_btn.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	prev_btn.offset_left = 18
	prev_btn.offset_top = -23
	_style_button(prev_btn, current_accent_color, 999)
	prev_btn.pressed.connect(func(): step_slider(-1))
	stage_area.add_child(prev_btn)

	var next_btn := Button.new()
	next_btn.text = "▶"
	next_btn.custom_minimum_size = Vector2(46, 46)
	next_btn.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	next_btn.offset_right = -18
	next_btn.offset_left = -64
	next_btn.offset_top = -23
	_style_button(next_btn, boss_accent_color, 999)
	next_btn.pressed.connect(func(): step_slider(1))
	stage_area.add_child(next_btn)

	# نوار پایین با نقاط صفحه‌بندی درخشان
	var footer_bar := PanelContainer.new()
	var f_sb := StyleBoxFlat.new()
	f_sb.bg_color = Color(0.03, 0.045, 0.10, 0.68)
	f_sb.border_color = Color(1.0, 1.0, 1.0, 0.10)
	f_sb.border_width_top = 1
	f_sb.content_margin_left = 20
	f_sb.content_margin_right = 20
	f_sb.content_margin_top = 12
	f_sb.content_margin_bottom = 14
	footer_bar.add_theme_stylebox_override("panel", f_sb)
	root_vbox.add_child(footer_bar)

	_dots_box = HBoxContainer.new()
	_dots_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_dots_box.add_theme_constant_override("separation", 6)
	footer_bar.add_child(_dots_box)

## متد داینامیک: هر آرایه‌ای از استیج‌ها را بدهید تا اسلایدر ساخته شود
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

func load_from_json(unlocked_count: int = 4, current_num: int = 3) -> void:
	if not FileAccess.file_exists(data_json_path):
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(data_json_path))
	if not (parsed is Dictionary and parsed.has("stages")):
		return
	var list: Array = []
	for i in range(parsed["stages"].size()):
		var item: Dictionary = parsed["stages"][i]
		var st := str(item.get("state", ""))
		if st == "":
			var num := i + 1
			if num == current_num and num <= unlocked_count:
				st = "current"
			elif num <= unlocked_count:
				st = "unlocked"
			else:
				st = "locked"
		list.append({
			"id": item.get("id", "stage_%d" % (i + 1)),
			"name": item.get("name", item.get("titleFa", "استیج %d" % (i + 1))),
			"state": st,
			"art_texture": str(item.get("artTexture", "")),
			"levels": item.get("levels", []),
		})
	set_stages(list)

func _shape_mode_index() -> int:
	match frame_style:
		"poster_card":
			return 1
		"royal_shield":
			return 2
		"hex_portal":
			return 3
		"diamond_relic":
			return 4
		"floating_medallion":
			return 5
		_:
			return 0

func _rebuild_cards() -> void:
	_card_nodes.clear()
	_card_mats.clear()
	_dot_buttons.clear()
	for c in _track.get_children():
		_track.remove_child(c)
		c.queue_free()
	for c in _dots_box.get_children():
		_dots_box.remove_child(c)
		c.queue_free()

	var w := card_size * (0.94 if frame_style == "poster_card" else 1.0)
	var h := card_size * (1.24 if frame_style == "poster_card" else 1.0)
	var pad := 16.0
	var full_w := w + pad * 2.0
	var full_h := h + pad * 2.0
	var shape_idx := _shape_mode_index()

	for i in range(_stages.size()):
		var st: Dictionary = _stages[i]
		var state_str := str(st.get("state", "unlocked"))
		var is_locked := state_str == "locked"
		var is_current := state_str == "current"
		var is_done := state_str == "completed"
		var accent := locked_accent_color if is_locked else (current_accent_color if is_current else (completed_accent_color if is_done else unlocked_accent_color))

		var card := Control.new()
		card.size = Vector2(full_w, full_h)
		card.pivot_offset = card.size * 0.5
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_track.add_child(card)
		_card_nodes.append(card)

		var art_path := str(st.get("art_texture", ""))
		var has_art := art_path != "" and ResourceLoader.exists(art_path)
		var art_res: Texture2D = load(art_path) if has_art else null
		if art_res == null:
			has_art = false

		var frame_rect := ColorRect.new()
		frame_rect.position = Vector2.ZERO
		frame_rect.size = card.size
		frame_rect.color = Color.WHITE
		frame_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE

		var mat := ShaderMaterial.new()
		mat.shader = _frame_shader
		mat.set_shader_parameter("shape_mode", shape_idx)
		mat.set_shader_parameter("card_dims", Vector2(w, h))
		mat.set_shader_parameter("card_uv_span", Vector2(w / full_w, h / full_h))
		mat.set_shader_parameter("border_ratio", clampf(float(border_width) / maxf(48.0, minf(w, h)), 0.02, 0.1))
		mat.set_shader_parameter("corner_ratio", clampf(float(corner_radius) / maxf(48.0, minf(w, h)) * 2.0, 0.08, 0.5))
		mat.set_shader_parameter("art_zoom", art_zoom)
		mat.set_shader_parameter("glass_opacity", glass_opacity)
		mat.set_shader_parameter("glow_intensity", glow_intensity)
		mat.set_shader_parameter("scanline_strength", 0.025 if show_scanlines else 0.0)
		mat.set_shader_parameter("has_art", has_art)
		if has_art:
			mat.set_shader_parameter("art_tex", art_res)
			mat.set_shader_parameter("art_size", art_res.get_size())
		else:
			mat.set_shader_parameter("art_tex", _white_tex)
			mat.set_shader_parameter("art_size", Vector2(2.0, 2.0))
		mat.set_shader_parameter("is_locked", is_locked)
		mat.set_shader_parameter("is_current", is_current)
		mat.set_shader_parameter("is_selected", i == _active_idx)
		mat.set_shader_parameter("show_reticle", show_reticle)
		mat.set_shader_parameter("base_color", base_bg_color)
		mat.set_shader_parameter("accent_color", accent)
		mat.set_shader_parameter("secondary_color", boss_accent_color)
		frame_rect.material = mat
		card.add_child(frame_rect)
		_card_mats.append(mat)

		if is_locked:
			var badge := PanelContainer.new()
			badge.custom_minimum_size = Vector2(38, 38)
			badge.size = Vector2(38, 38)
			badge.position = Vector2(full_w * 0.5 - 19.0, full_h * 0.5 - 19.0)
			badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var b_sb := StyleBoxFlat.new()
			b_sb.bg_color = Color(0.06, 0.09, 0.16, 0.82)
			b_sb.border_color = Color(1.0, 1.0, 1.0, 0.25)
			b_sb.set_border_width_all(1)
			b_sb.set_corner_radius_all(999)
			b_sb.content_margin_left = 8
			b_sb.content_margin_right = 8
			b_sb.content_margin_top = 8
			b_sb.content_margin_bottom = 8
			badge.add_theme_stylebox_override("panel", b_sb)
			card.add_child(badge)

			if _tex_lock != null:
				var lock_icon := TextureRect.new()
				lock_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				lock_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				lock_icon.custom_minimum_size = Vector2(20, 20)
				lock_icon.texture = _tex_lock
				lock_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
				badge.add_child(lock_icon)

		var hit_btn := Button.new()
		hit_btn.flat = true
		hit_btn.focus_mode = Control.FOCUS_NONE
		var empty_sb := StyleBoxEmpty.new()
		hit_btn.add_theme_stylebox_override("normal", empty_sb)
		hit_btn.add_theme_stylebox_override("hover", empty_sb)
		hit_btn.add_theme_stylebox_override("pressed", empty_sb)
		hit_btn.add_theme_stylebox_override("focus", empty_sb)
		hit_btn.position = Vector2(pad, pad)
		hit_btn.size = Vector2(w, h)
		var idx_copy := i
		hit_btn.pressed.connect(func(): _on_card_clicked(idx_copy, card))
		card.add_child(hit_btn)

		var dot_btn := Button.new()
		dot_btn.focus_mode = Control.FOCUS_NONE
		dot_btn.custom_minimum_size = Vector2(12, 7)
		dot_btn.text = ""
		dot_btn.pressed.connect(func(): select_index(idx_copy))
		_dots_box.add_child(dot_btn)
		_dot_buttons.append(dot_btn)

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

	var eff_spacing := slider_spacing * ui_scale

	for i in range(total):
		var card := _card_nodes[i]
		if i < _card_mats.size():
			_card_mats[i].set_shader_parameter("is_selected", i == _active_idx)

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

		var t_x := center.x + float(offset) * eff_spacing + _drag_offset - card.size.x * 0.5
		var t_y := center.y - card.size.y * 0.5 + float(abs_off) * 6.0 * ui_scale
		var sc_y := (1.06 if abs_off == 0 else pow(side_scale, float(abs_off))) * ui_scale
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

	if _active_idx >= 0 and _active_idx < total:
		_track.move_child(_card_nodes[_active_idx], -1)

	for i in range(_dot_buttons.size()):
		var d := _dot_buttons[i]
		var active := (i == _active_idx)
		d.custom_minimum_size = Vector2(26 if active else 8, 7)
		var sb := StyleBoxFlat.new()
		sb.set_corner_radius_all(999)
		sb.bg_color = current_accent_color if active else Color(1.0, 1.0, 1.0, 0.28)
		d.add_theme_stylebox_override("normal", sb)
		d.add_theme_stylebox_override("hover", sb)
		d.add_theme_stylebox_override("pressed", sb)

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

func _find_levels_ui() -> Control:
	if not levels_ui_path.is_empty():
		var n := get_node_or_null(levels_ui_path)
		if n is Control and n.has_method("open_from_stage_dict"):
			return n as Control
	var p := get_parent()
	if p != null:
		for c in p.get_children():
			if c != self and c is Control and c.has_method("open_from_stage_dict"):
				return c as Control
	if get_tree() != null and get_tree().current_scene != null:
		var found := get_tree().current_scene.find_child("StageLevelsUI", true, false)
		if found is Control and found.has_method("open_from_stage_dict"):
			return found as Control
	return null

func _on_auto_levels_back() -> void:
	visible = true
	_layout_cards.call_deferred(false)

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
	if auto_open_levels_ui:
		var lvl_ui := _find_levels_ui()
		if lvl_ui != null and not lvl_ui.visible:
			if lvl_ui.has_signal("back_requested") and not lvl_ui.back_requested.is_connected(_on_auto_levels_back):
				lvl_ui.back_requested.connect(_on_auto_levels_back)
			visible = false
			lvl_ui.call("open_from_stage_dict", st)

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


func _on_back_button_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/Lobby.tscn")
