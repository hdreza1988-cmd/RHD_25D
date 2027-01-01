extends CharacterBody2D
# حالت 32 جهت پیشرفته (گام زاویه 11.25°) + کنترل چندحالته موبایل (کیبورد / جوی‌استیک / لمسی مستقیم / شلیک / ریلود)
# پوشه را در res://assets/characters/celestial/ قرار دهید.

@onready var sprite: Sprite2D = $Sprite2D
@onready var mobile_controls: Control = $MobileControlsLayer/MobileControls

@export var loadout_path := "res://assets/characters/celestial/loadout.json"
@export var tex_idle: Texture2D # sheets/celestial_idle_32dir_128px.webp (36x32)
@export var tex_walk: Texture2D # sheets/celestial_walk_32dir_128px.webp (40x32)
@export var tex_shoot: Texture2D # sheets/celestial_shoot_32dir_128px.webp (32x32)
@export var tex_reload: Texture2D # sheets/celestial_reload_32dir_128px.webp (48x32)
@export var tex_hit: Texture2D # sheets/celestial_hit_32dir_128px.webp (28x32)
@export var tex_death: Texture2D # sheets/celestial_death_32dir_128px.webp (40x32)

const DIR_COUNT := 32
const DIRS := ["S", "SbE", "SSE", "SEbS", "SE", "SEbE", "ESE", "EbS", "E", "EbN", "ENE", "NEbE", "NE", "NEbN", "NNE", "NbE", "N", "NbW", "NNW", "NWbN", "NW", "NWbW", "WNW", "WbN", "W", "WbS", "WSW", "SWbW", "SW", "SWbS", "SSW", "SbW"]

var anim_data := {}
var weapons: Array = []
var equipment: Array = []
var current_anim := "idle"
var facing := Vector2.DOWN
var anim_time := 0.0

enum ControlMode { KEYBOARD, TOUCH_JOYSTICK, TOUCH_DIRECT, AUTO }

signal fired(aim_dir: Vector2)
signal reload_started(duration: float)
signal ammo_changed(current: int, max_val: int)

@export var control_mode: ControlMode = ControlMode.AUTO
@export var move_speed := 240.0
@export var max_ammo := 12
@export var fire_cooldown := 0.22
@export var reload_duration := 1.1
@export var auto_build_mobile_hud := true
@export var joystick_radius := 58.0

var ammo := 12
var is_reloading := false
var fire_held := false
var _shoot_cd := 0.0
var _reload_timer := 0.0
var _shoot_anim_timer := 0.0
var _joystick_vec := Vector2.ZERO
var _touch_target := Vector2.ZERO
var _has_touch_target := false
var _joy_touch_id := -1
var _move_touch_id := -1

var _hud_layer: CanvasLayer
var _joy_base: Panel
var _joy_knob: Panel
var _fire_btn: Button
var _reload_btn: Button

func _init_mobile_controls() -> void:
	ammo = max_ammo
	if auto_build_mobile_hud:
		_build_mobile_hud()
	_sync_mobile_hud_visibility()

func set_control_mode(mode: ControlMode) -> void:
	control_mode = mode
	_joystick_vec = Vector2.ZERO
	_has_touch_target = false
	_joy_touch_id = -1
	_move_touch_id = -1
	_sync_mobile_hud_visibility()

func set_joystick_vector(vec: Vector2) -> void:
	_joystick_vec = vec.limit_length(1.0)

func press_fire() -> void:
	fire_held = true
	_try_fire()

func release_fire() -> void:
	fire_held = false

func trigger_reload() -> void:
	if is_reloading or ammo >= max_ammo:
		return
	is_reloading = true
	_reload_timer = reload_duration
	reload_started.emit(reload_duration)
	_update_reload_label()

func _uses_joystick() -> bool:
	return control_mode == ControlMode.TOUCH_JOYSTICK or (control_mode == ControlMode.AUTO and DisplayServer.is_touchscreen_available())

func _uses_touch_direct() -> bool:
	return control_mode == ControlMode.TOUCH_DIRECT

func _sync_mobile_hud_visibility() -> void:
	if _hud_layer == null:
		return
	var show_touch := _uses_joystick() or _uses_touch_direct()
	_hud_layer.visible = show_touch
	if _joy_base != null:
		_joy_base.visible = _uses_joystick()

func _make_circle_style(bg: Color, border: Color, radius: int, bw := 3) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_corner_radius_all(radius)
	sb.set_border_width_all(bw)
	return sb

func _build_mobile_hud() -> void:
	_hud_layer = CanvasLayer.new()
	_hud_layer.layer = 10
	add_child(_hud_layer)

	# جوی‌استیک حرکت سمت چپ
	_joy_base = Panel.new()
	_joy_base.size = Vector2(joystick_radius * 2.0, joystick_radius * 2.0)
	_joy_base.anchor_left = 0.0
	_joy_base.anchor_top = 1.0
	_joy_base.anchor_right = 0.0
	_joy_base.anchor_bottom = 1.0
	_joy_base.offset_left = 28.0
	_joy_base.offset_top = -(joystick_radius * 2.0 + 28.0)
	_joy_base.mouse_filter = Control.MOUSE_FILTER_STOP
	_joy_base.add_theme_stylebox_override("panel", _make_circle_style(Color(0.09, 0.11, 0.15, 0.45), Color(1, 1, 1, 0.55), int(joystick_radius)))
	_hud_layer.add_child(_joy_base)

	_joy_knob = Panel.new()
	_joy_knob.size = Vector2(52.0, 52.0)
	_joy_knob.position = _joy_base.size * 0.5 - _joy_knob.size * 0.5
	_joy_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_joy_knob.add_theme_stylebox_override("panel", _make_circle_style(Color(0.91, 0.36, 0.16, 0.9), Color(1, 1, 1, 0.85), 26, 2))
	_joy_base.add_child(_joy_knob)

	# دکمه شلیک سمت راست
	_fire_btn = Button.new()
	_fire_btn.text = "شلیک"
	_fire_btn.size = Vector2(96.0, 96.0)
	_fire_btn.anchor_left = 1.0
	_fire_btn.anchor_top = 1.0
	_fire_btn.anchor_right = 1.0
	_fire_btn.anchor_bottom = 1.0
	_fire_btn.offset_left = -124.0
	_fire_btn.offset_top = -124.0
	_fire_btn.focus_mode = Control.FOCUS_NONE
	_fire_btn.add_theme_stylebox_override("normal", _make_circle_style(Color(0.91, 0.36, 0.16, 0.88), Color(1, 1, 1, 0.85), 48))
	_fire_btn.add_theme_stylebox_override("pressed", _make_circle_style(Color(0.76, 0.23, 0.10, 0.98), Color(1, 0.9, 0.7, 1.0), 48))
	_fire_btn.button_down.connect(press_fire)
	_fire_btn.button_up.connect(release_fire)
	_hud_layer.add_child(_fire_btn)

	# دکمه ریلود کنار دکمه شلیک
	_reload_btn = Button.new()
	_reload_btn.size = Vector2(74.0, 74.0)
	_reload_btn.anchor_left = 1.0
	_reload_btn.anchor_top = 1.0
	_reload_btn.anchor_right = 1.0
	_reload_btn.anchor_bottom = 1.0
	_reload_btn.offset_left = -212.0
	_reload_btn.offset_top = -102.0
	_reload_btn.focus_mode = Control.FOCUS_NONE
	_reload_btn.add_theme_stylebox_override("normal", _make_circle_style(Color(0.10, 0.12, 0.18, 0.82), Color(1, 1, 1, 0.65), 37))
	_reload_btn.add_theme_stylebox_override("pressed", _make_circle_style(Color(0.20, 0.54, 0.44, 0.95), Color(1, 1, 1, 0.9), 37))
	_reload_btn.pressed.connect(trigger_reload)
	_hud_layer.add_child(_reload_btn)
	_update_reload_label()

func _update_reload_label() -> void:
	if _reload_btn == null:
		return
	if is_reloading:
		_reload_btn.text = "..."
	else:
		_reload_btn.text = "ریلود\n%d/%d" % [ammo, max_ammo]

func _is_over_hud_control(screen_pos: Vector2) -> bool:
	if _fire_btn != null and _fire_btn.visible and _fire_btn.get_global_rect().has_point(screen_pos):
		return true
	if _reload_btn != null and _reload_btn.visible and _reload_btn.get_global_rect().has_point(screen_pos):
		return true
	if _joy_base != null and _joy_base.visible and _joy_base.get_global_rect().has_point(screen_pos):
		return true
	return false

func _update_joy_knob(screen_pos: Vector2) -> void:
	if _joy_base == null or _joy_knob == null:
		return
	var center := _joy_base.global_position + _joy_base.size * 0.5
	var offset := (screen_pos - center).limit_length(joystick_radius)
	_joy_knob.position = _joy_base.size * 0.5 + offset - _joy_knob.size * 0.5
	var norm := offset / maxf(1.0, joystick_radius)
	_joystick_vec = Vector2.ZERO if norm.length() < 0.14 else norm

func _reset_joy_knob() -> void:
	_joystick_vec = Vector2.ZERO
	if _joy_base != null and _joy_knob != null:
		_joy_knob.position = _joy_base.size * 0.5 - _joy_knob.size * 0.5

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var te := event as InputEventScreenTouch
		if _uses_joystick() and _joy_base != null:
			if te.pressed and _joy_touch_id == -1 and _joy_base.get_global_rect().grow(18.0).has_point(te.position):
				_joy_touch_id = te.index
				_update_joy_knob(te.position)
			elif not te.pressed and te.index == _joy_touch_id:
				_joy_touch_id = -1
				_reset_joy_knob()
		elif _uses_touch_direct():
			if te.pressed and _move_touch_id == -1 and not _is_over_hud_control(te.position):
				_move_touch_id = te.index
				_touch_target = get_canvas_transform().affine_inverse() * te.position
				_has_touch_target = true
			elif not te.pressed and te.index == _move_touch_id:
				_move_touch_id = -1
	elif event is InputEventScreenDrag:
		var de := event as InputEventScreenDrag
		if de.index == _joy_touch_id:
			_update_joy_knob(de.position)
		elif de.index == _move_touch_id and _uses_touch_direct():
			_touch_target = get_canvas_transform().affine_inverse() * de.position
			_has_touch_target = true
	elif event is InputEventMouseButton and _uses_touch_direct():
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed and not _is_over_hud_control(mb.position):
			_touch_target = get_canvas_transform().affine_inverse() * mb.position
			_has_touch_target = true
	elif event is InputEventKey and event.pressed and not event.echo:
		var ke := event as InputEventKey
		if ke.keycode == KEY_R:
			trigger_reload()
		elif ke.keycode == KEY_SPACE:
			_try_fire()

func _get_move_input() -> Vector2:
	if _uses_touch_direct():
		if _has_touch_target:
			var to_target := _touch_target - global_position
			if to_target.length() <= 14.0:
				_has_touch_target = false
				return Vector2.ZERO
			return to_target.normalized()
		return Vector2.ZERO
	if _uses_joystick():
		var kb := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
		return _joystick_vec if _joystick_vec.length() > 0.05 else kb
	return Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")

func _try_fire() -> void:
	if is_reloading or _shoot_cd > 0.0:
		return
	if ammo <= 0:
		trigger_reload()
		return
	ammo -= 1
	_shoot_cd = fire_cooldown
	_shoot_anim_timer = 0.18
	ammo_changed.emit(ammo, max_ammo)
	fired.emit(facing)
	_update_reload_label()

func _step_combat_timers(delta: float) -> void:
	if _shoot_cd > 0.0:
		_shoot_cd = maxf(0.0, _shoot_cd - delta)
	if _shoot_anim_timer > 0.0:
		_shoot_anim_timer = maxf(0.0, _shoot_anim_timer - delta)
	if is_reloading:
		_reload_timer -= delta
		if _reload_timer <= 0.0:
			is_reloading = false
			ammo = max_ammo
			ammo_changed.emit(ammo, max_ammo)
			_update_reload_label()
	if fire_held:
		_try_fire()

func _ready() -> void:
	mobile_controls.movement_changed.connect(set_joystick_vector)
	mobile_controls.fire_pressed.connect(press_fire)
	mobile_controls.fire_released.connect(release_fire)
	mobile_controls.reload_pressed.connect(trigger_reload)
	anim_data = {
  	"idle": { "tex": tex_idle, "cols": 36, "fps": 36.0 },
  	"walk": { "tex": tex_walk, "cols": 40, "fps": 44.0 },
  	"shoot": { "tex": tex_shoot, "cols": 32, "fps": 48.0 },
  "reload": { "tex": tex_reload, "cols": 48, "fps": 44.0 },
  "hit": { "tex": tex_hit, "cols": 28, "fps": 44.0 },
  "death": { "tex": tex_death, "cols": 40, "fps": 40.0 },
	}
	_load_loadout()
	_init_mobile_controls()

func _load_loadout() -> void:
	if not FileAccess.file_exists(loadout_path):
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(loadout_path))
	if typeof(parsed) == TYPE_DICTIONARY:
		weapons = parsed.get("weapons", [])
		equipment = parsed.get("equipment", [])

func angle_to_row(dir: Vector2) -> int:
	var step := TAU / float(DIR_COUNT)
	var idx := roundi((PI * 0.5 - dir.angle()) / step)
	return posmod(idx, DIR_COUNT)

func _physics_process(delta: float) -> void:
	_step_combat_timers(delta)
	var input_dir := _get_move_input()
	velocity = input_dir * move_speed
	move_and_slide()

	if input_dir != Vector2.ZERO:
		facing = input_dir.normalized()

	if is_reloading:
		current_anim = "reload"
	elif _shoot_anim_timer > 0.0:
		current_anim = "shoot"
	elif input_dir != Vector2.ZERO:
		current_anim = "walk"
	else:
		current_anim = "idle"

	var meta: Dictionary = anim_data[current_anim]
	var tex: Texture2D = meta["tex"]
	if tex == null:
		return
	if sprite.texture != tex:
		sprite.texture = tex
		sprite.hframes = meta["cols"]
		sprite.vframes = DIR_COUNT

	var row := angle_to_row(facing)
	anim_time += delta * float(meta["fps"])
	var frame_i := int(anim_time) % int(meta["cols"])
	sprite.frame = row * int(meta["cols"]) + frame_i
