راهنمای استفاده از دکمه‌های لمسی انیمیشنی در Godot 4
=====================================================

۱. پوشه‌های textures/ و anim_sheets/ را داخل پروژه Godot کپی کنید:
   res://assets/ui/mobile_controls/textures/
   res://assets/ui/mobile_controls/anim_sheets/

۲. فایل mobile_hud_controls.gd را کنار آن‌ها قرار دهید:
   res://assets/ui/mobile_controls/mobile_hud_controls.gd

۳. در Scene اصلی بازی یک نود CanvasLayer بسازید و اسکریپت بالا را
   به آن Attach کنید و فیلد Player Node را به کاراکتر وصل نمایید.

۴. انیمیشن‌های آماده در همین اسکریپت:
   - چرخش خودکار و روان حلقه‌های نئونی جوی‌استیک و دکمه شلیک (۶۰ فریم بر ثانیه)
   - افکت ضربه (Scale Bounce) روی فشردن دکمه‌های شلیک و ریلود
   - چرخش خودکار دکمه ریلود همراه با حلقه پیشرفت در هنگام پر کردن خشاب
   - فایل‌های ۸ فریمی آماده در پوشه anim_sheets/ در صورت استفاده با AnimatedSprite2D

مشخصات خروجی فعلی:
- اندازه تصویر: 256x256 (WEBP با پس‌زمینه شفاف)
- ضخامت حاشیه: 0.5 (ثابت)
- مدل جوی‌استیک: scifi_neon
- مدل دکمه شلیک: plasma_ring
- مدل دکمه ریلود: arc_reactor
