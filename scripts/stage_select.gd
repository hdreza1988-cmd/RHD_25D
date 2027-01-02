extends Control

@onready var stage_map := $ScrollContainer/StageMapNode
@onready var stage_levels := $StageLevelsNode

func _ready() -> void:
	# ۱. نمایش وضعیت فعلی بازیکن روی نقشه استیج‌ها
	stage_map.set_progress(
		ProgressManager.unlocked_stage,
		ProgressManager.current_stage,
		ProgressManager.get_stage_stars_summary()
	)

	# ۲. وقتی بازیکن روی یک استیج کلیک کرد -> ۱۵ مرحله داخلی همان استیج باز شود
	stage_map.stage_selected.connect(_on_stage_selected)

	# ۳. وقتی بازیکن روی یکی از ۱۵ مرحله کلیک کرد -> بازی شروع شود
	stage_levels.level_selected.connect(_on_level_selected)

func _on_stage_selected(stage_number: int) -> void:
	var unlocked_lvl := ProgressManager.get_unlocked_level_for_stage(stage_number)
	var stars_dict := ProgressManager.get_stars_dict_for_stage(stage_number)
	stage_levels.open_for_stage(stage_number, unlocked_lvl, stars_dict)

func _on_level_selected(stage_number: int, level_number: int, level_data: Dictionary) -> void:
	ProgressManager.active_stage = stage_number
	ProgressManager.active_level = level_number
	ProgressManager.active_level_data = level_data
	# این مسیر را به صحنه اصلی گیم‌پلی بازی خودتان تغییر دهید:
	get_tree().change_scene_to_file("res://scenes/GameArena.tscn")
