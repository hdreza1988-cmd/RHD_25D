@tool
extends EditorScript
## RHD 2D — Godot 4.8 SpriteFrames Resource Builder (True 90° Overhead v2.0)
## Reads res://assets/characters/player/manifest.json and builds
## res://assets/characters/player/player_sprite_frames.tres using ONLY
## verified generated PNG sprite sheets (skips pending and QA-rejected sheets).

const MANIFEST_PATH := "res://assets/characters/player/manifest.json"
const OUTPUT_RES_PATH := "res://assets/characters/player/player_sprite_frames.tres"
const BASE_DIR := "res://assets/characters/player/"

func _run() -> void:
	if not FileAccess.file_exists(MANIFEST_PATH):
		push_error("Manifest not found: " + MANIFEST_PATH)
		return

	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(MANIFEST_PATH))
	if data.is_empty():
		push_error("Failed to parse manifest JSON.")
		return

	var sprite_frames := SpriteFrames.new()
	if sprite_frames.has_animation("default"):
		sprite_frames.remove_animation("default")

	var built := 0
	var skipped := 0

	for entry in data.get("animations", []):
		if entry.get("status", "pending") != "generated":
			skipped += 1
			continue
		if entry.get("qa_status", "pending") != "verified":
			# Only auto-compile QA-verified strips into production SpriteFrames
			push_warning("Skipping unverified/review clip: %s (%s)" % [entry["id"], entry.get("qa_note", "")])
			skipped += 1
			continue

		var rel_path := String(entry.get("sprite_sheet", ""))
		if not rel_path.begins_with("sprites/overhead_anim/"):
			push_warning("Skipping non-overhead path: %s (%s)" % [entry["id"], rel_path])
			skipped += 1
			continue

		var tex_path := BASE_DIR + rel_path
		if not ResourceLoader.exists(tex_path):
			push_warning("Missing PNG: " + tex_path)
			skipped += 1
			continue

		var frame_order: Array = entry.get("frame_order", [])
		if frame_order.is_empty():
			push_warning("Empty frame_order for clip: " + entry["id"])
			skipped += 1
			continue

		var sheet_tex: Texture2D = load(tex_path)
		var clip_name: String = entry["id"]
		var fw: int = int(entry["frame_width"])
		var fh: int = int(entry["frame_height"])
		if sheet_tex.get_width() < frame_order.size() * fw or sheet_tex.get_height() < fh:
			push_warning("Unexpected texture size for %s: %dx%d (expected %dx%d)" % [clip_name, sheet_tex.get_width(), sheet_tex.get_height(), frame_order.size() * fw, fh])
			skipped += 1
			continue

		sprite_frames.add_animation(clip_name)
		sprite_frames.set_animation_speed(clip_name, float(entry.get("fps", 8)))
		sprite_frames.set_animation_loop(clip_name, bool(entry.get("loop", true)))

		for frame_idx in frame_order:
			var atlas := AtlasTexture.new()
			atlas.atlas = sheet_tex
			atlas.region = Rect2(int(frame_idx) * fw, 0, fw, fh)
			atlas.filter_clip = true
			sprite_frames.add_frame(clip_name, atlas)

		built += 1

	var err := ResourceSaver.save(sprite_frames, OUTPUT_RES_PATH)
	if err == OK:
		print("RHD 2D: Saved %s (%d verified clips built, %d pending/review skipped)." % [OUTPUT_RES_PATH, built, skipped])
	else:
		push_error("Save failed. Code: %d" % err)
