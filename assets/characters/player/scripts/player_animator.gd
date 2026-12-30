extends Node2D
class_name PlayerAnimator
## RHD 2D — Godot 4.8 True 90-Degree Overhead Character Animation Controller
## Built for res://assets/characters/player/manifest.json (v2.0.0)
## Frame size: 320x320 RGBA | Center pivot: (160, 160)

const MANIFEST_PATH := "res://assets/characters/player/manifest.json"
const DIRECTIONS := [
	"south",
	"south_east",
	"east",
	"north_east",
	"north",
	"north_west",
	"west",
	"south_west",
]

## Separate muzzle flash / tracer VFX socket offsets relative to CENTER pivot (160, 160).
## Muzzle flashes and shells are separate Node2D / GPUParticles2D assets, never baked in.
const MUZZLE_OFFSETS := {
	"south": Vector2(0, 138),
	"south_east": Vector2(102, 86),
	"east": Vector2(138, 0),
	"north_east": Vector2(106, -86),
	"north": Vector2(0, -138),
	"north_west": Vector2(-106, -86),
	"west": Vector2(-138, 0),
	"south_west": Vector2(-102, 86),
}

## Temporary fallback mirroring used ONLY while remaining directional sheets are pending.
const FALLBACK_DIR_MAP := {
	"south_west": { "dir": "south_east", "flip_h": true },
	"north_east": { "dir": "north_west", "flip_h": true },
	"east": { "dir": "west", "flip_h": true },
}

@export var animated_sprite: AnimatedSprite2D
@export var muzzle_point: Marker2D
@export var allow_directional_fallback: bool = true

var current_animation: String = "idle"
var current_direction: String = "south"
var _locked_one_shot: bool = false

func _ready() -> void:
	if animated_sprite == null:
		animated_sprite = get_node_or_null("AnimatedSprite2D")
	if muzzle_point == null:
		muzzle_point = get_node_or_null("MuzzlePoint")
	if animated_sprite != null:
		# True 90-degree overhead character centers directly on the CollisionShape2D origin.
		animated_sprite.centered = true
		animated_sprite.offset = Vector2.ZERO
		animated_sprite.animation_finished.connect(_on_animation_finished)
	play_state("idle", current_direction)

func vector_to_direction(dir: Vector2) -> String:
	if dir.length_squared() < 0.0001:
		return current_direction
	var angle := dir.angle() # Godot 2D: 0 = East, PI/2 = South, -PI/2 = North
	var octant := int(round(angle / (PI / 4.0)))
	match octant:
		0: return "east"
		1: return "south_east"
		2: return "south"
		3: return "south_west"
		4, -4: return "west"
		-3: return "north_west"
		-2: return "north"
		-1: return "north_east"
	return "south"

func update_locomotion(velocity: Vector2, aim_vector: Vector2, is_sprinting: bool = false) -> void:
	var heading := aim_vector if aim_vector.length_squared() > 0.01 else velocity
	var new_dir := vector_to_direction(heading)
	var speed := velocity.length()

	var state := "idle"
	if speed > 280.0 or (is_sprinting and speed > 80.0):
		state = "sprint" if is_sprinting else "run"
	elif speed > 140.0:
		state = "run"
	elif speed > 12.0:
		state = "walk"

	if _locked_one_shot:
		current_direction = new_dir
		_update_muzzle_socket()
		return

	play_state(state, new_dir)

func play_state(anim_name: String, direction: String = "", lock_until_finished: bool = false) -> void:
	if animated_sprite == null or animated_sprite.sprite_frames == null:
		return
	if direction != "":
		current_direction = direction
	current_animation = anim_name
	_locked_one_shot = lock_until_finished

	var resolved := _resolve_clip(anim_name, current_direction)
	if resolved.is_empty():
		return

	animated_sprite.flip_h = resolved["flip_h"]
	var clip_name: String = resolved["name"]
	if animated_sprite.animation != clip_name or not animated_sprite.is_playing():
		animated_sprite.play(clip_name)
	_update_muzzle_socket()

func _resolve_clip(anim_name: String, direction: String) -> Dictionary:
	var frames := animated_sprite.sprite_frames
	var exact := "%s_%s" % [anim_name, direction]
	if frames.has_animation(exact):
		return { "name": exact, "flip_h": false }

	if not allow_directional_fallback:
		return {}

	if FALLBACK_DIR_MAP.has(direction):
		var fb: Dictionary = FALLBACK_DIR_MAP[direction]
		var fb_name := "%s_%s" % [anim_name, fb["dir"]]
		if frames.has_animation(fb_name):
			return { "name": fb_name, "flip_h": fb["flip_h"] }

	for fallback_name in ["%s_south" % anim_name, "walk_south", "idle_north", "turnaround_%s" % direction]:
		if frames.has_animation(fallback_name):
			return { "name": fallback_name, "flip_h": false }
	return {}

func _update_muzzle_socket() -> void:
	if muzzle_point != null and MUZZLE_OFFSETS.has(current_direction):
		muzzle_point.position = MUZZLE_OFFSETS[current_direction]

func _on_animation_finished() -> void:
	if _locked_one_shot:
		_locked_one_shot = false
		play_state("idle", current_direction)
