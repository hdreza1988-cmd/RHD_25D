extends Node
class_name DefaultControlSkin

@export var textures_dir: String = "res://assets/control/textures"

@export var joystick_size: float = 172.0
@export var fire_button_size: float = 116.0
@export var reload_button_size: float = 86.0

@export var side_margin: float = 40.0
@export var bottom_margin: float = 36.0

@export var enable_idle_animations: bool = true
@export var ring_spin_speed: float = 1.25

var controls_root: Control
var manager: ControlManager

var joystick_base: TextureRect
var joystick_ring: TextureRect
var joystick_knob: TextureRect

var fire_button: TextureButton
var fire_ring: TextureRect

var reload_button: TextureButton
var reload_ring: TextureProgressBar
var ammo_label: Label

var joy_touch_index := -1
var joy_center := Vector2.ZERO
var joy_radius := 64.0
var joy_vector := Vector2.ZERO
var anim_time := 0.0


func _ready() -> void:
	controls_root = $HUDLayer/ControlsRoot
	manager = get_parent()

	if manager == null:
		push_error("ControlManager parent not found!")
	elif not manager.has_method("set_movement_vector"):
		push_error("ControlManager script is missing!")

	_build_controls()
	_layout_controls()

	get_viewport().size_changed.connect(_layout_controls)


func get_texture(file_name: String) -> Texture2D:
	var path := textures_dir.path_join(file_name)
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null


func _build_controls() -> void:
	joy_radius = joystick_size * 0.42

	joystick_base = TextureRect.new()
	joystick_base.name = "JoystickBase"
	joystick_base.texture = get_texture("joystick_base.webp")
	joystick_base.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	joystick_base.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	joystick_base.size = Vector2.ONE * joystick_size
	joystick_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	controls_root.add_child(joystick_base)

	joystick_ring = TextureRect.new()
	joystick_ring.name = "JoystickRing"
	joystick_ring.texture = get_texture("joystick_ring_anim.webp")
	joystick_ring.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	joystick_ring.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	joystick_ring.size = Vector2.ONE * joystick_size
	joystick_ring.pivot_offset = joystick_ring.size * 0.5
	joystick_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	joystick_base.add_child(joystick_ring)

	joystick_knob = TextureRect.new()
	joystick_knob.name = "JoystickKnob"
	joystick_knob.texture = get_texture("joystick_knob.webp")
	joystick_knob.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	joystick_knob.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	joystick_knob.size = Vector2.ONE * joystick_size * 0.56
	joystick_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	joystick_base.add_child(joystick_knob)

	fire_button = TextureButton.new()
	fire_button.name = "FireButton"
	fire_button.texture_normal = get_texture("btn_fire_normal.webp")
	fire_button.texture_pressed = get_texture("btn_fire_pressed.webp")
	fire_button.ignore_texture_size = true
	fire_button.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	fire_button.size = Vector2.ONE * fire_button_size
	fire_button.pivot_offset = fire_button.size * 0.5
	fire_button.button_down.connect(_on_fire_down)
	fire_button.button_up.connect(_on_fire_up)
	controls_root.add_child(fire_button)

	fire_ring = TextureRect.new()
	fire_ring.name = "FireRing"
	fire_ring.texture = get_texture("btn_fire_ring_anim.webp")
	fire_ring.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fire_ring.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	fire_ring.size = Vector2.ONE * fire_button_size * 1.12
	fire_ring.position = Vector2.ONE * -fire_button_size * 0.06
	fire_ring.pivot_offset = fire_ring.size * 0.5
	fire_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fire_button.add_child(fire_ring)

	reload_button = TextureButton.new()
	reload_button.name = "ReloadButton"
	reload_button.texture_normal = get_texture("btn_reload_normal.webp")
	reload_button.texture_pressed = get_texture("btn_reload_pressed.webp")
	reload_button.ignore_texture_size = true
	reload_button.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	reload_button.size = Vector2.ONE * reload_button_size
	reload_button.pivot_offset = reload_button.size * 0.5
	reload_button.pressed.connect(_on_reload_pressed)
	controls_root.add_child(reload_button)

	reload_ring = TextureProgressBar.new()
	reload_ring.name = "ReloadRing"
	reload_ring.fill_mode = TextureProgressBar.FILL_CLOCKWISE
	reload_ring.texture_progress = get_texture("btn_reload_ring.webp")
	reload_ring.min_value = 0
	reload_ring.max_value = 100
	reload_ring.value = 0
	reload_ring.visible = false
	reload_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	reload_ring.size = Vector2.ONE * (reload_button_size + 12.0)
	reload_ring.position = Vector2.ONE * -6.0
	reload_button.add_child(reload_ring)

	ammo_label = Label.new()
	ammo_label.name = "AmmoLabel"
	ammo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ammo_label.add_theme_font_size_override("font_size", 14)
	ammo_label.text = ""
	ammo_label.size = Vector2(reload_button_size, 20)
	ammo_label.position = Vector2(0, -24)
	reload_button.add_child(ammo_label)


func _layout_controls() -> void:
	var size := get_viewport().get_visible_rect().size

	joystick_base.position = Vector2(
		side_margin,
		size.y - joystick_size - bottom_margin
	)
	joy_center = joystick_base.position + joystick_base.size * 0.5
	_reset_joystick()

	fire_button.position = Vector2(
		size.x - fire_button_size - side_margin,
		size.y - fire_button_size - bottom_margin
	)

	reload_button.position = Vector2(
		fire_button.position.x - reload_button_size - 22.0,
		fire_button.position.y + fire_button_size - reload_button_size - 6.0
	)


func _process(delta: float) -> void:
	anim_time += delta

	if enable_idle_animations:
		joystick_ring.rotation += delta * ring_spin_speed * 0.9
		fire_ring.rotation -= delta * ring_spin_speed * 1.15

		var pulse := 1.0 + sin(anim_time * 3.8) * 0.032
		fire_ring.scale = Vector2.ONE * pulse
		joystick_ring.modulate.a = 0.78 + sin(anim_time * 3.2) * 0.2


func _input(event: InputEvent) -> void:
	var viewport_width := get_viewport().get_visible_rect().size.x

	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch

		if touch.pressed and joy_touch_index == -1 and touch.position.x < viewport_width * 0.5:
			joy_touch_index = touch.index
			joystick_knob.texture = get_texture("joystick_knob_active.webp")
			_update_joystick(touch.position)

		elif not touch.pressed and touch.index == joy_touch_index:
			joy_touch_index = -1
			_reset_joystick()

	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag

		if drag.index == joy_touch_index:
			_update_joystick(drag.position)


func _update_joystick(position: Vector2) -> void:
	var delta := position - joy_center
	var clamped := delta.limit_length(joy_radius)

	joystick_knob.position = (
		joystick_base.size - joystick_knob.size
	) * 0.5 + clamped

	joy_vector = clamped / joy_radius
	if joy_vector.length() < 0.14:
		joy_vector = Vector2.ZERO

	manager.set_movement_vector(joy_vector)


func _reset_joystick() -> void:
	joystick_knob.position = (
		joystick_base.size - joystick_knob.size
	) * 0.5

	joystick_knob.texture = get_texture("joystick_knob.webp")
	joy_vector = Vector2.ZERO
	manager.set_movement_vector(Vector2.ZERO)


func _on_fire_down() -> void:
	manager.press_fire()


func _on_fire_up() -> void:
	manager.release_fire()


func _on_reload_pressed() -> void:
	manager.trigger_reload()
