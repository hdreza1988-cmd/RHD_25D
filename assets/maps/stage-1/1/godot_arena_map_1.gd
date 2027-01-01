extends Node2D
# لودر پیشرفته نقشه اصلی ۱:۱ (9000×6000) با بارگذاری پس‌زمینه (Threaded) مخصوص Godot 4 موبایل
# تایل‌های GPU-بهینه 1024×1024 با فرمت WEBP + برخورد کامل ساحل جزیره‌ها، نرده پل‌ها و دریاچه‌ها!
# پوشه tiles، فایل JSON و شیدر water_animated.gdshader را در res://assets/maps/arena_map_1/ قرار دهید.

@export var map_folder := "res://assets/maps/stage-1/1/tiles"
@export var map_data_path := "res://assets/maps/stage-1/1/arena_map_1_tiled_1024_9000x6000_data.json"
@export var target_camera: Camera2D
@export var stream_margin := 700.0
@export var prefetch_margin := 1400.0
@export var unload_far_tiles := true

var spawn_point := Vector2.ZERO
var _tile_entries: Array = []
var _tex_cache: Dictionary = {} # اشتراک‌گذاری یک بافت واحد بین تایل‌های تکراری (کاهش شدید VRAM)
var _pending_paths: Dictionary = {}
var _tiles_root: Node2D

func _ready() -> void:
	if not FileAccess.file_exists(map_data_path):
		push_warning("Map JSON not found: " + map_data_path)
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(map_data_path))
	if typeof(parsed) != TYPE_DICTIONARY:
		return

	_tiles_root = Node2D.new()
	_tiles_root.name = "MapTiles"
	_tiles_root.z_index = -10
	add_child(_tiles_root)

	var grid: Dictionary = parsed.get("meta", {}).get("tileGrid", {})
	for t in grid.get("tiles", []):
		_tile_entries.append({
			"rect": Rect2(float(t["x"]), float(t["y"]), float(t["w"]), float(t["h"])),
			"path": map_folder + "/" + str(t["file"]),
			"sprite": null,
		})

	_build_collisions(parsed)
	_update_visible_tiles(true)

func _process(_delta: float) -> void:
	_update_visible_tiles(false)

func _get_view_rect(margin: float) -> Rect2:
	var cam := target_camera if target_camera != null else get_viewport().get_camera_2d()
	if cam == null:
		return Rect2(spawn_point - Vector2(1200, 900), Vector2(2400, 1800)).grow(margin)
	var vp_size := get_viewport_rect().size / cam.zoom
	var center := cam.get_screen_center_position()
	return Rect2(center - vp_size * 0.5, vp_size).grow(margin)

func _spawn_tile_sprite(entry: Dictionary, tex: Texture2D) -> void:
	var spr := Sprite2D.new()
	spr.centered = false
	spr.texture = tex
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	spr.position = entry["rect"].position.round()
	_tiles_root.add_child(spr)
	entry["sprite"] = spr

func _update_visible_tiles(sync_initial: bool) -> void:
	var active_rect := _get_view_rect(stream_margin)
	var prefetch_rect := _get_view_rect(prefetch_margin)
	var in_use_paths: Dictionary = {}

	for entry in _tile_entries:
		var tile_rect: Rect2 = entry["rect"]
		var path: String = entry["path"]
		var spr: Sprite2D = entry["sprite"]

		if active_rect.intersects(tile_rect):
			in_use_paths[path] = true
			if spr != null:
				spr.visible = true
			elif _tex_cache.has(path):
				_spawn_tile_sprite(entry, _tex_cache[path])
			elif sync_initial:
				var tex_now: Texture2D = load(path)
				if tex_now != null:
					_tex_cache[path] = tex_now
					_spawn_tile_sprite(entry, tex_now)
			else:
				_ensure_threaded_load(path)
				var status := ResourceLoader.load_threaded_get_status(path)
				if status == ResourceLoader.THREAD_LOAD_LOADED:
					var tex_async: Texture2D = ResourceLoader.load_threaded_get(path)
					_pending_paths.erase(path)
					if tex_async != null:
						_tex_cache[path] = tex_async
						_spawn_tile_sprite(entry, tex_async)
		elif prefetch_rect.intersects(tile_rect):
			in_use_paths[path] = true
			if not _tex_cache.has(path):
				_ensure_threaded_load(path)
		elif spr != null:
			if unload_far_tiles:
				spr.queue_free()
				entry["sprite"] = null
			else:
				spr.visible = false

	if unload_far_tiles:
		for cached_path in _tex_cache.keys():
			if not in_use_paths.has(cached_path):
				_tex_cache.erase(cached_path)

func _ensure_threaded_load(path: String) -> void:
	if not _pending_paths.has(path):
		var err := ResourceLoader.load_threaded_request(path, "Texture2D")
		if err == OK:
			_pending_paths[path] = true

var _islands: Array = []
var _bridges: Array = []
var _lakes: Array = []

func _build_collisions(parsed: Dictionary) -> void:
	var sp: Dictionary = parsed.get("spawnCenter", {})
	spawn_point = Vector2(float(sp.get("x", 0)), float(sp.get("y", 0)))
	_islands = parsed.get("islands", [])
	_bridges = parsed.get("bridges", [])
	_lakes = parsed.get("water", {}).get("lakes", [])

	# ۱) موانع داخلی نقشه (درخت، سنگ، تنه، دیوار خرابه، صندوق، کریستال، برج و ...)
	var obstacles := StaticBody2D.new()
	obstacles.name = "MapObstacles"
	obstacles.collision_layer = 1
	obstacles.collision_mask = 0
	add_child(obstacles)

	var col: Dictionary = parsed.get("collisions", {})
	for c in col.get("circles", []):
		var cs := CollisionShape2D.new()
		var shape := CircleShape2D.new()
		shape.radius = max(1.0, float(c["r"]))
		cs.shape = shape
		cs.position = Vector2(float(c["x"]), float(c["y"]))
		obstacles.add_child(cs)

	for b in col.get("boxes", []):
		var cs := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = Vector2(max(2.0, float(b["w"])), max(2.0, float(b["h"])))
		cs.shape = shape
		cs.position = Vector2(float(b["x"]), float(b["y"]))
		cs.rotation = float(b.get("angle", 0.0))
		obstacles.add_child(cs)

	# ۲) دیوارهای مرزی جزیره‌ها، نرده‌های کنار پل‌ها، دریاچه‌ها و کادر بیرونی نقشه
	var bounds := StaticBody2D.new()
	bounds.name = "MapBoundaries"
	bounds.collision_layer = 1
	bounds.collision_mask = 0
	add_child(bounds)

	var bwalls: Array = parsed.get("boundaries", {}).get("walls", [])
	for w in bwalls:
		var cs := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = Vector2(max(2.0, float(w["w"])), max(2.0, float(w["h"])))
		cs.shape = shape
		cs.position = Vector2(float(w["x"]), float(w["y"]))
		cs.rotation = float(w.get("angle", 0.0))
		bounds.add_child(cs)

	for lk in _lakes:
		var poly_arr: Array = lk.get("polygon", [])
		if poly_arr.size() >= 3:
			var cp := CollisionPolygon2D.new()
			var pts := PackedVector2Array()
			for p in poly_arr:
				pts.append(Vector2(float(p["x"]), float(p["y"])))
			cp.polygon = pts
			bounds.add_child(cp)

	if bwalls.is_empty() and _islands.size() > 0:
		push_warning("Map JSON has no boundaries.walls — please re-export the map ZIP to get shoreline & bridge-rail colliders.")

func _wobbly_mul(seed_val: float, angle: float, amp := 0.09) -> float:
	var s1 := fmod(seed_val, 97.0) * 0.13
	var s2 := fmod(seed_val * 7.0, 101.0) * 0.19
	var s3 := fmod(seed_val * 13.0, 89.0) * 0.23
	return 1.0 + sin(angle * 3.0 + s1) * amp * 0.58 + cos(angle * 5.0 + s2) * amp * 0.34 + sin(angle * 7.0 + s3) * amp * 0.18

func _point_in_island(pos: Vector2, isl: Dictionary, pad := 0.0) -> bool:
	var d := pos - Vector2(float(isl["x"]), float(isl["y"]))
	var rot := float(isl.get("rot", 0.0))
	var l := d.rotated(-rot)
	var rx0 := maxf(1.0, float(isl["rx"]))
	var ry0 := maxf(1.0, float(isl["ry"]))
	var ang := atan2(l.y / ry0, l.x / rx0)
	var wob := _wobbly_mul(float(isl.get("seed", 0.0)), ang, 0.09) if isl.has("seed") else 1.0
	var rx := maxf(16.0, rx0 * wob + pad)
	var ry := maxf(16.0, ry0 * wob + pad)
	return (l.x * l.x) / (rx * rx) + (l.y * l.y) / (ry * ry) <= 1.0

func _point_in_bridge(pos: Vector2, br: Dictionary, pad := 0.0, width_pad := -6.0) -> bool:
	var d := pos - Vector2(float(br["x"]), float(br["y"]))
	var l := d.rotated(-float(br.get("angle", 0.0)))
	var hl := float(br["length"]) * 0.5 + pad
	var hw := maxf(12.0, float(br["width"]) * 0.5 + width_pad)
	return absf(l.x) <= hl and absf(l.y) <= hw

func is_walkable(pos: Vector2, entity_radius := 20.0) -> bool:
	var shore_pad := entity_radius * 0.65
	for br in _bridges:
		if _point_in_bridge(pos, br, 16.0, -shore_pad):
			return true
	for isl in _islands:
		if _point_in_island(pos, isl, -shore_pad):
			return true
	return _islands.is_empty()

func resolve_position(pos: Vector2, entity_radius := 20.0) -> Vector2:
	if is_walkable(pos, entity_radius):
		return pos
	var shore_pad := entity_radius * 0.65
	var best := spawn_point
	var best_d := INF
	for isl in _islands:
		var center := Vector2(float(isl["x"]), float(isl["y"]))
		var rot := float(isl.get("rot", 0.0))
		var l := (pos - center).rotated(-rot)
		var rx0 := maxf(1.0, float(isl["rx"]))
		var ry0 := maxf(1.0, float(isl["ry"]))
		var ang := atan2(l.y / ry0, l.x / rx0)
		var wob := _wobbly_mul(float(isl.get("seed", 0.0)), ang, 0.09) if isl.has("seed") else 1.0
		var irx := maxf(20.0, rx0 * wob - shore_pad)
		var iry := maxf(20.0, ry0 * wob - shore_pad)
		var norm := sqrt((l.x * l.x) / (irx * irx) + (l.y * l.y) / (iry * iry))
		if norm <= 0.0001:
			norm = 1.0
		var cand := center + (l / norm).rotated(rot)
		var dist := pos.distance_to(cand)
		if dist < best_d:
			best_d = dist
			best = cand
	for br in _bridges:
		var center := Vector2(float(br["x"]), float(br["y"]))
		var ang := float(br.get("angle", 0.0))
		var l := (pos - center).rotated(-ang)
		var max_lx := float(br["length"]) * 0.5 + 14.0
		var max_ly := maxf(12.0, float(br["width"]) * 0.5 - shore_pad)
		var cl := Vector2(clampf(l.x, -max_lx, max_lx), clampf(l.y, -max_ly, max_ly))
		var cand := center + cl.rotated(ang)
		var dist := pos.distance_to(cand)
		if dist < best_d:
			best_d = dist
			best = cand
	return best
