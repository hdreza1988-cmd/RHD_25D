راهنمای استفاده از پکیج نمایش استیج‌ها در Godot 4
================================================

۱. پوشه‌های stage_art/، textures/ و anim_sheets/ را داخل پروژه Godot کپی کنید:
   res://assets/maps/ui/stages/stage_art/
   res://assets/maps/ui/stages/textures/
   res://assets/maps/ui/stages/anim_sheets/

۲. فایل stage_map_ui.gd و stages_data.json را کنار آن‌ها قرار دهید:
   res://assets/maps/ui/stages/stage_map_ui.gd
   res://assets/maps/ui/stages/stages_data.json

۳. در صحنه منوی مراحل (StageSelect)، یک نود Control (یا درون ScrollContainer) بسازید و
   اسکریپت stage_map_ui.gd را به آن Attach کنید. سپس به سیگنال stage_selected متصل شوید.

۴. فایل‌های همراه پکیج:
   - ۶ تصویر هنری جزایر شناور فانتزی (پوشه stage_art/) برش‌خورده و آماده برای قاب‌ها
   - تصاویر شفاف تمام وضعیت‌های استیج (باز، فعال، تکمیل‌شده، قفل‌شده، باس)
   - حلقه نئونی چرخان جداگانه stage_current_ring_anim.webp برای انیمیشن روان ۶۰ فریم
   - شیت ۸ فریمی anim_sheets/stage_current_anim_8f.webp برای AnimatedSprite2D
   - آیکون‌های ستاره پر/خالی، قفل و نقطه‌های مسیر
   - شیدر stage_glass_neon.gdshader (سازگار با Compatibility Renderer)

مشخصات خروجی فعلی:
- اندازه تصویر: 512x512 (WEBP شفاف)
- مدل نود: cyber_glass_orb
- چیدمان پیش‌فرض: slider_3d
- مدل مسیر: neon_dots
- تعداد استیج‌ها: 5
- ضخامت حاشیه: 0.5 (ثابت)
