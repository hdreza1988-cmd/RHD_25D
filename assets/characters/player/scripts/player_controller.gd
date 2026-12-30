extends CharacterBody2D

@export var walk_speed: float = 160.0
@export var run_speed: float = 280.0

var movement_input: Vector2 = Vector2.ZERO
var is_sprinting: bool = false
var joystick_input: Vector2 = Vector2.ZERO

@onready var player_animator: PlayerAnimator = get_node_or_null("PlayerAnimator")

func set_joystick_input(direction: Vector2) -> void:
	joystick_input = direction

func _physics_process(_delta: float) -> void:
	var keyboard_input := Input.get_vector(
		"move_left",
		"move_right",
		"move_up",
		"move_down"
	)
	
	var input_direction := joystick_input if joystick_input.length() > 0.1 else keyboard_input

	movement_input = input_direction

	var current_speed := run_speed if is_sprinting else walk_speed

	velocity = movement_input * current_speed
	move_and_slide()

	if player_animator:
		var aim_direction := movement_input

		if aim_direction == Vector2.ZERO:
			aim_direction = Vector2.DOWN

		player_animator.update_locomotion(
			velocity,
			aim_direction,
			is_sprinting
		)


func _on_mobile_controls_joystick_moved(direction: Vector2) -> void:
	set_joystick_input(direction)
