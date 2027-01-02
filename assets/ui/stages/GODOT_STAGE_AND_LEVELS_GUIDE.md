# راهنمای کامل اسکلت داینامیک اسلایدر ۳بعدی استیج‌ها و مراحل در Godot 4

این سیستم به عنوان یک **اسکلت آماده، انعطاف‌پذیر و ۱۰۰٪ داینامیک** برای Godot 4 طراحی شده است:
- **استیج‌ها**: اسلایدر ۳بعدی (Coverflow) با پشتیبانی از کشیدن لمسی/ماوس و دکمه‌های چپ/راست
- **مراحل داخلی هر استیج**: اسلایدر ۳بعدی (Coverflow) با نوار شماره مرحله‌های افقی
- **تعداد استیج و تعداد مرحله بدون محدودیت ثابت**: هر آرایه‌ای با ۵، ۱۰، ۱۵، ۳۰ یا ۱۰۰ استیج و هر تعداد مرحله دلخواه را می‌توانید بدون دست‌زدن به کدهای UI نمایش دهید!
- **هماهنگی دقیق ۱:۱ با استودیو**: تمام انتخاب‌های شما در استودیو (مدل قاب، شکل نشان مرحله، اندازه کارت‌ها، فاصله و زاویه اسلایدر ۳بعدی، رنگ‌ها، نمایش/عدم نمایش ستاره و عنوان و شیدر نئون) مستقیماً به عنوان `@export` داخل کد گودوت قرار می‌گیرند.

---

## قدم اول: شخصی‌سازی و خروجی گرفتن از استودیو

1. وارد تب **«استیج‌ها»** شوید.
2. در پنل سمت راست از ۴ تب تنظیمات ظاهری را دقیقاً مطابق سلیقه خود بسازید:
   - **قاب و شکل**: انتخاب یکی از ۶ قالب قاب استیج، ۶ شکل نشان مرحله، اندازه کارت استیج و مرحله، ضخامت حاشیه، گردی گوشه، درخشش نئون، بازتاب شیشه‌ای و زوم تصویر.
   - **اسلایدر ۳D**: فاصله بین کارت‌ها، زاویه چرخش سه‌بعدی (Tilt)، مقیاس کارت‌های کناری، تعداد کارت قابل مشاهده در طرفین و سرعت انیمیشن.
   - **رنگ و اجزا**: پالت‌های آماده یا ۸ انتخابگر دقیق رنگ (فعال، باز، تکمیل، باس، قفل، پس‌زمینه، ستاره، متن)، موقعیت و اندازه شماره، اندازه ستاره و سوییچ‌های نمایش/مخفی کردن هر بخش.
   - **دیتا و خروجی**: تست با تعداد استیج و مرحله متغیر + الگوی باس دلخواه، سپس دانلود پکیج کامل ZIP.

---

## قدم دوم: انتقال فایل‌ها به پروژه Godot 4

محتویات فایل ZIP دانلودشده را در مسیر زیر داخل پروژه Godot قرار دهید:

```text
res://
└── assets/
    └── ui/
        └── stages/
            ├── textures/                  ← تکسچرهای stage_*، level_*، ستاره‌ها و قفل
            ├── stage_art/                 ← تصاویر هنری جزایر
            ├── anim_sheets/               ← اسپرایت‌شیت ۸ فریم
            ├── stages_data.json           ← فایل نمونه ساختار داینامیک (اختیاری)
            ├── stage_map_ui.gd            ← اسکریپت اسکلت اسلایدر ۳بعدی استیج‌ها (StageMapUI)
            ├── stage_levels_ui.gd         ← اسکریپت اسکلت اسلایدر ۳بعدی مراحل (StageLevelsUI)
            └── stage_glass_neon.gdshader  ← شیدر شیشه‌ای نئونی
```

> ⚠️ **برای خروجی گرفتن نهایی (APK / EXE):**
> در مسیر **Project → Export → Resources → Filters to export non-resource files/folders** عبارت `*.json` را اضافه کنید تا در صورت استفاده از `stages_data.json`، فایل هنگام بیلد حذف نشود.

---

## قدم سوم: چیدمان نودهای صحنه `StageSelect.tscn`

فقط ۳ نود بسازید! تمام کارت‌ها، ستاره‌ها، حلقه‌های چرخان و دکمه‌های اسلایدر خودکار ساخته می‌شوند:

```text
StageSelect (Control)           ← Layout: Full Rect | اسکریپت stage_select.gd به این وصل شود
├── StageMapNode (Control)      ← Layout: Full Rect | اسکریپت: stage_map_ui.gd
└── StageLevelsNode (Control)   ← Layout: Full Rect | اسکریپت: stage_levels_ui.gd
```

> **نکته مهم:** دیگر نیازی به گذاشتن `ScrollContainer` دور `StageMapNode` نیست چون اسلایدر ۳بعدی خودش عرض کامل صفحه را می‌گیرد و با کشیدن انگشت یا کلیک جابجا می‌شود.

---

## قدم چهارم: تزریق دیتای متغیر به اسلایدر استیج و مراحل

اسکریپت‌های `StageMapUI` و `StageLevelsUI` هیچ تعداد ثابتی در کد خود ندارند. هر زمان استیج یا مرحله جدیدی به بازی خود اضافه کردید، فقط آرایه ورودی را به `set_stages(...)` و `set_levels(...)` بدهید:

```gdscript
extends Control

@onready var stage_map := $StageMapNode
@onready var stage_levels := $StageLevelsNode

var _selected_stage_id: Variant = ""

func _ready() -> void:
	# ۱. دریافت لیست داینامیک استیج‌ها و نمایش در اسلایدر ۳بعدی
	var stages_list := ProgressManager.build_stages_for_ui()
	stage_map.set_stages(stages_list)

	# ۲. وقتی بازیکن روی استیج وسطی کلیک کرد -> لیست مراحل داخلی همان استیج را بفرست
	stage_map.stage_selected.connect(_on_stage_selected)

	# ۳. وقتی بازیکن روی یک مرحله کلیک کرد -> ورود به صحنه بازی
	stage_levels.level_selected.connect(_on_level_selected)

func _on_stage_selected(stage_id: Variant, stage_data: Dictionary) -> void:
	_selected_stage_id = stage_id
	var title := str(stage_data.get("title", "استیج"))
	var levels_list := ProgressManager.build_levels_for_ui(stage_id)
	stage_levels.set_levels(title, levels_list)

func _on_level_selected(level_id: Variant, _level_data: Dictionary) -> void:
	ProgressManager.active_stage_id = _selected_stage_id
	ProgressManager.active_level_id = level_id
	get_tree().change_scene_to_file("res://scenes/GameArena.tscn")
```

### ساختار هر آیتم در `set_stages(stages_list)`

```gdscript
{
	"id": "stage_1",            # شناسه دلخواه (عدد یا متن)
	"number": 1,                  # شماره نمایشی روی قاب
	"title": "جزیره جنگلی",      # عنوان زیر کارت
	"state": "current",           # "unlocked" | "current" | "completed" | "locked"
	"stars": 2,                   # 0 تا 3
	"is_boss": false,             # آیا قاب و تاج باس نمایش داده شود؟
	"art_texture": "res://assets/ui/stages/stage_art/forest_island.webp"
}
```

### ساختار هر آیتم در `set_levels(stage_title, levels_list)`

```gdscript
{
	"id": "s1_l5",                # شناسه دلخواه مرحله
	"number": 5,                  # شماره مرحله
	"title": "دره باس",           # نام مرحله
	"state": "unlocked",          # "unlocked" | "current" | "completed" | "locked"
	"stars": 0,                   # 0 تا 3
	"is_boss": true               # نمایش نشان باس و تاج ویژه
}
```

---

## قدم پنجم: استفاده سریع با `stages_data.json` (بدون آرایه‌سازی دستی)

اگر می‌خواهید فعلاً با همان دیتای خروجی استودیو تست کنید:
1. ویژگی `auto_load_json_on_ready` روی `StageMapNode` به صورت پیش‌فرض `true` است و به محض اجرا استیج‌ها را از `stages_data.json` می‌خواند.
2. هنگام انتخاب استیج، می‌توانید مستقیم از متد آماده `open_from_stage_dict` استفاده کنید:

```gdscript
func _on_stage_selected(_stage_id: Variant, stage_data: Dictionary) -> void:
	stage_levels.open_from_stage_dict(stage_data, 5, {1: 3, 2: 3, 3: 2, 4: 3})
```

---

## قدم ششم: الگو پیشنهادی `ProgressManager.gd` داینامیک (Autoload)

این اسکریپت به هیچ عدد ثابتی (مثل ۱۵) وابسته نیست؛ هر تعداد استیج و مرحله داخل `game_catalog` تعریف کنید، UI خودکار خود را با آن هماهنگ می‌کند:

```gdscript
extends Node
## ثبت در Autoload با نام: ProgressManager

const SAVE_PATH := "user://game_progress.json"

var unlocked_stage_index: int = 0
var current_stage_index: int = 0
var active_stage_id: Variant = "stage_1"
var active_level_id: Variant = "lvl_1"
var level_progress: Dictionary = {} # key -> { "unlocked": true, "stars": 0..3 }

# می‌توانید بعداً هر استیج یا مرحله جدیدی را فقط به این آرایه اضافه کنید
var game_catalog: Array = [
	{
		"id": "stage_1",
		"number": 1,
		"title": "جنگل زمردی",
		"art": "res://assets/ui/stages/stage_art/forest_island.webp",
		"levels_count": 15,
		"boss_numbers": [5, 10, 15],
	},
	{
		"id": "stage_2",
		"number": 2,
		"title": "واحه طلایی",
		"art": "res://assets/ui/stages/stage_art/desert_oasis.webp",
		"levels_count": 15,
		"boss_numbers": [5, 10, 15],
	},
]

func _ready() -> void:
	load_progress()

func build_stages_for_ui() -> Array:
	var result: Array = []
	for i in range(game_catalog.size()):
		var st: Dictionary = game_catalog[i]
		var state := "locked"
		if i == current_stage_index and i <= unlocked_stage_index:
			state = "current"
		elif i <= unlocked_stage_index:
			state = "unlocked"
		result.append({
			"id": st["id"],
			"number": st["number"],
			"title": st["title"],
			"state": state,
			"stars": 0,
			"is_boss": false,
			"art_texture": st.get("art", ""),
		})
	return result

func build_levels_for_ui(stage_id: Variant) -> Array:
	var target: Dictionary = {}
	for st in game_catalog:
		if st["id"] == stage_id:
			target = st
			break
	if target.is_empty():
		return []

	var count := int(target.get("levels_count", 15))
	var bosses: Array = target.get("boss_numbers", [])
	var list: Array = []
	for l in range(1, count + 1):
		var key := "%s_%d" % [str(stage_id), l]
		var entry: Dictionary = level_progress.get(key, {"unlocked": l == 1, "stars": 0})
		var unlocked := bool(entry.get("unlocked", false))
		var stars := int(entry.get("stars", 0))
		var state := "locked"
		if unlocked:
			state = "completed" if stars > 0 else "current"
		list.append({
			"id": key,
			"number": l,
			"title": "مرحله %d" % l,
			"state": state,
			"stars": stars,
			"is_boss": l in bosses,
		})
	return list

func save_progress() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({
			"unlocked_stage_index": unlocked_stage_index,
			"current_stage_index": current_stage_index,
			"level_progress": level_progress,
		}, "\t"))

func load_progress() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if parsed is Dictionary:
		unlocked_stage_index = int(parsed.get("unlocked_stage_index", 0))
		current_stage_index = int(parsed.get("current_stage_index", 0))
		level_progress = parsed.get("level_progress", {})
```

---

## نکات سریع و تنظیمات Inspector

- هر ویژگی ظاهری که در استودیو تغییر می‌دهید، در اسکریپت‌های خروجی به صورت `@export` ذخیره می‌شود (مثل `frame_style`، `card_size`، `level_card_size`، `slider_spacing`، `side_scale`، `perspective_squeeze`، `visible_sides`، `anim_duration`، `number_position` و `text_color`).
- حتی بعد از وارد کردن به گودوت، می‌توانید هر کدام از این مقادیر را مستقیم از **Inspector** تغییر دهید و روی `StageMapNode` یا `StageLevelsNode` تست کنید.
- اگر خطای قدیمی در گودوت دیدید، پس از جایگزینی فایل‌های جدید یک بار گزینه **Project → Reload Current Project** را بزنید.
