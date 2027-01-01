extends CanvasLayer
# کنترلر لمسی انیمیشنی آماده Godot 4 (سبک سایبرپانک شیشه‌ای فانتزی)
# مدل جوی‌استیک: scifi_neon | شلیک: plasma_ring | ریلود: arc_reactor
# خروجی (256x256):
#   textures/joystick_base.webp, joystick_ring_anim.webp, joystick_knob.webp, joystick_knob_active.webp
#   textures/btn_fire_normal.webp, btn_fire_pressed.webp, btn_fire_ring_anim.webp
#   textures/btn_reload_normal.webp, btn_reload_pressed.webp, btn_reload_ring.webp
#   anim_sheets/*_8f.webp (شیت ۸ فریمی انیمیشنی برای AnimatedSprite2D)

signal joystick_changed(vec: Vector2)
signal fire_pressed
signal fire_released
signal reload_pressed

@export var textures_dir: String = "res://assets/ui/mobile_controls/textures"
@export var player_node: NodePath
@export var joystick_size: float = 172.0
@export var fire_button_size: float = 116.0
@export var reload_button_size: float = 86.0
@export var side_margin: float = 40.0
@export var bottom_margin: float = 36.0
@export var deadzone: float = 0.14
@export var dynamic_joystick: bool = false
@export var enable_idle_animations: bool = true
@export var ring_spin_speed: float = 1.25

var _joy_base: TextureRect
var _joy_ring: TextureRect
var _joy_knob: TextureRect
var _joy_tex_normal: Texture2D
var _joy_tex_active: Texture2D
var _fire_btn: TextureButton
var _fire_ring: TextureRect
var _reload_btn: TextureButton
var _reload_ring: TextureProgressBar
var _ammo_label: Label

var _joy_touch_index: int = -1
var _joy_center: Vector2 = Vector2.ZERO
var _joy_radius: float = 64.0
var _joy_vector: Vector2 = Vector2.ZERO
var _player: Node = null

var _anim_time: float = 0.0
var _reload_duration: float = 0.0
var _reload_elapsed: float = 0.0

func _ready() -> void:
	layer = 20
	_joy_radius = joystick_size * 0.42
	if not player_node.is_empty():
		_player = get_node_or_null(player_node)
	_build_controls()
	get_viewport().size_changed.connect(_layout_controls)
	_layout_controls()

func _load_tex(file_name: String) -> Texture2D:
	var path := textures_dir.path_join(file_name)
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null

func _build_controls() -> void:
	# جوی‌استیک لمسی + حلقه چرخان انیمیشنی
	_joy_base = TextureRect.new()
	_joy_base.name = "JoystickBase"
	_joy_base.texture = _load_tex("joystick_base.webp")
	_joy_base.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_joy_base.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_joy_base.size = Vector2(joystick_size, joystick_size)
	_joy_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_joy_base)

	_joy_ring = TextureRect.new()
	_joy_ring.name = "JoystickAnimRing"
	_joy_ring.texture = _load_tex("joystick_ring_anim.webp")
	_joy_ring.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_joy_ring.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_joy_ring.size = Vector2(joystick_size, joystick_size)
	_joy_ring.pivot_offset = _joy_ring.size * 0.5
	_joy_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_joy_base.add_child(_joy_ring)

	_joy_tex_normal = _load_tex("joystick_knob.webp")
	_joy_tex_active = _load_tex("joystick_knob_active.webp")
	_joy_knob = TextureRect.new()
	_joy_knob.name = "JoystickKnob"
	_joy_knob.texture = _joy_tex_normal
	_joy_knob.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_joy_knob.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var knob_size := joystick_size * 0.56
	_joy_knob.size = Vector2(knob_size, knob_size)
	_joy_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_joy_base.add_child(_joy_knob)

	# دکمه شلیک + حلقه انرژی چرخان
	_fire_btn = TextureButton.new()
	_fire_btn.name = "FireButton"
	_fire_btn.texture_normal = _load_tex("btn_fire_normal.webp")
	_fire_btn.texture_pressed = _load_tex("btn_fire_pressed.webp")
	_fire_btn.ignore_texture_size = true
	_fire_btn.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	_fire_btn.size = Vector2(fire_button_size, fire_button_size)
	_fire_btn.pivot_offset = _fire_btn.size * 0.5
	_fire_btn.button_down.connect(_on_fire_down)
	_fire_btn.button_up.connect(_on_fire_up)
	add_child(_fire_btn)

	_fire_ring = TextureRect.new()
	_fire_ring.name = "FireAnimRing"
	_fire_ring.texture = _load_tex("btn_fire_ring_anim.webp")
	_fire_ring.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_fire_ring.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_fire_ring.size = Vector2(fire_button_size * 1.12, fire_button_size * 1.12)
	_fire_ring.position = Vector2(-fire_button_size * 0.06, -fire_button_size * 0.06)
	_fire_ring.pivot_offset = _fire_ring.size * 0.5
	_fire_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fire_btn.add_child(_fire_ring)

	# دکمه ریلود + حلقه پیشرفت چرخان
	_reload_btn = TextureButton.new()
	_reload_btn.name = "ReloadButton"
	_reload_btn.texture_normal = _load_tex("btn_reload_normal.webp")
	_reload_btn.texture_pressed = _load_tex("btn_reload_pressed.webp")
	_reload_btn.ignore_texture_size = true
	_reload_btn.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	_reload_btn.size = Vector2(reload_button_size, reload_button_size)
	_reload_btn.pivot_offset = _reload_btn.size * 0.5
	_reload_btn.pressed.connect(_on_reload_pressed)
	add_child(_reload_btn)

	_reload_ring = TextureProgressBar.new()
	_reload_ring.name = "ReloadRing"
	_reload_ring.fill_mode = TextureProgressBar.FILL_CLOCKWISE
	_reload_ring.texture_progress = _load_tex("btn_reload_ring.webp")
	_reload_ring.nine_patch_stretch = true
	_reload_ring.min_value = 0.0
	_reload_ring.max_value = 100.0
	_reload_ring.value = 0.0
	_reload_ring.visible = false
	_reload_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_reload_ring.size = Vector2(reload_button_size + 12.0, reload_button_size + 12.0)
	_reload_ring.position = Vector2(-6.0, -6.0)
	_reload_btn.add_child(_reload_ring)

	_ammo_label = Label.new()
	_ammo_label.name = "AmmoLabel"
	_ammo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ammo_label.add_theme_font_size_override("font_size", 14)
	_ammo_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_ammo_label.add_theme_constant_override("outline_size", 3)
	_ammo_label.text = ""
	_reload_btn.add_child(_ammo_label)

func _layout_controls() -> void:
	var vp := get_viewport().get_visible_rect().size
	_joy_base.position = Vector2(side_margin, vp.y - joystick_size - bottom_margin)
	_joy_center = _joy_base.position + _joy_base.size * 0.5
	_reset_knob()

	_fire_btn.position = Vector2(vp.x - fire_button_size - side_margin, vp.y - fire_button_size - bottom_margin)
	_reload_btn.position = Vector2(
		_fire_btn.position.x - reload_button_size - 22.0,
		_fire_btn.position.y + fire_button_size - reload_button_size - 6.0
	)
	_ammo_label.size = Vector2(reload_button_size, 20.0)
	_ammo_label.position = Vector2(0.0, -24.0)

func _process(delta: float) -> void:
	_anim_time += delta
	if enable_idle_animations:
		_joy_ring.rotation += delta * ring_spin_speed * (1.8 if _joy_touch_index != -1 else 0.9)
		_fire_ring.rotation -= delta * ring_spin_speed * 1.15
		var pulse := 1.0 + sin(_anim_time * 3.8) * 0.032
		_fire_ring.scale = Vector2(pulse, pulse)
		_joy_ring.modulate.a = 0.78 + sin(_anim_time * 3.2) * 0.2

	if _reload_duration > 0.0:
		_reload_elapsed += delta
		var pct := clampf(_reload_elapsed / _reload_duration, 0.0, 1.0)
		_reload_ring.value = pct * 100.0
		_reload_btn.rotation += delta * 4.5
		if pct >= 1.0:
			_reload_duration = 0.0
			_reload_ring.visible = false
			_reload_ring.value = 0.0
			_reload_btn.rotation = 0.0

func _input(event: InputEvent) -> void:
	var vp := get_viewport().get_visible_rect().size
	if event is InputEventScreenTouch:
		var te := event as InputEventScreenTouch
		if te.pressed and _joy_touch_index == -1 and te.position.x < vp.x * 0.5:
			if dynamic_joystick:
				_joy_center = te.position
				_joy_base.position = _joy_center - _joy_base.size * 0.5
			_joy_touch_index = te.index
			if _joy_tex_active:
				_joy_knob.texture = _joy_tex_active
			_update_joystick(te.position)
		elif not te.pressed and te.index == _joy_touch_index:
			_joy_touch_index = -1
			_reset_knob()
	elif event is InputEventScreenDrag:
		var de := event as InputEventScreenDrag
		if de.index == _joy_touch_index:
			_update_joystick(de.position)

func _update_joystick(screen_pos: Vector2) -> void:
	var delta := screen_pos - _joy_center
	var dist := delta.length()
	var clamped := delta if dist <= _joy_radius else delta.normalized() * _joy_radius
	_joy_knob.position = (_joy_base.size - _joy_knob.size) * 0.5 + clamped
	var raw_vec := clamped / _joy_radius
	_joy_vector = Vector2.ZERO if raw_vec.length() < deadzone else raw_vec
	joystick_changed.emit(_joy_vector)
	if _player and _player.has_method("set_joystick_vector"):
		_player.call("set_joystick_vector", _joy_vector)

func _reset_knob() -> void:
	_joy_knob.position = (_joy_base.size - _joy_knob.size) * 0.5
	if _joy_tex_normal:
		_joy_knob.texture = _joy_tex_normal
	_joy_vector = Vector2.ZERO
	joystick_changed.emit(Vector2.ZERO)
	if _player and _player.has_method("set_joystick_vector"):
		_player.call("set_joystick_vector", Vector2.ZERO)

func _on_fire_down() -> void:
	create_tween().tween_property(_fire_btn, "scale", Vector2(0.92, 0.92), 0.06)
	fire_pressed.emit()
	if _player and _player.has_method("press_fire"):
		_player.call("press_fire")

func _on_fire_up() -> void:
	create_tween().tween_property(_fire_btn, "scale", Vector2.ONE, 0.09)
	fire_released.emit()
	if _player and _player.has_method("release_fire"):
		_player.call("release_fire")

func _on_reload_pressed() -> void:
	var tw := create_tween()
	tw.tween_property(_reload_btn, "scale", Vector2(0.9, 0.9), 0.06)
	tw.tween_property(_reload_btn, "scale", Vector2.ONE, 0.1)
	reload_pressed.emit()
	if _player and _player.has_method("trigger_reload"):
		_player.call("trigger_reload")

func start_reload_progress(duration_sec: float) -> void:
	_reload_duration = maxf(0.1, duration_sec)
	_reload_elapsed = 0.0
	_reload_ring.value = 0.0
	_reload_ring.visible = true

func set_ammo(current_ammo: int, max_ammo: int) -> void:
	_ammo_label.text = "%d / %d" % [current_ammo, max_ammo]

func get_joystick_vector() -> Vector2:
	return _joy_vector
