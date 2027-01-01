Godot 4 Character Bundle (32 Directions (11.25° step))
Character: والکری کیهانی (celestial)
Format: WEBP (92%)
Cell Size: 128x128 px
Exclusive Weapons: 20 | Exclusive Equipment: 30
Target Folder in Godot: res://assets/characters/celestial/
Files:
- sprite_frames.tres (drag directly onto AnimatedSprite2D -> Sprite Frames)
- godot_player_32dir.gd (gapless controller + auto loadout.json reader)
- sheets/*.webp (6 animations)
- weapons/*.webp & equipment/*.webp + loadout.json
- (Master skipped: exceeds 16384px limit; /sheets/ used automatically)
Godot 4 Mobile Recommended Structure (res://assets/)
====================================================

res://assets/
  characters/<hero_id>/
    sheets/            -> Per-animation sprite sheets (.webp or .png)
    weapons/           -> Exclusive weapons of THIS hero
    equipment/         -> Exclusive equipment icons (with rarity crests)
    atlas.json         -> Frame coordinates & direction angles
    loadout.json       -> Hero stats + exclusive weapons + equipment stats
    sprite_frames.tres -> Ready-to-drop Godot 4 SpriteFrames resource
    godot_player_*.gd  -> Gapless 360° / 16-dir / 32-dir controller script
  inventory/           -> Unified all-character inventory DB & atlas
  enemies/<enemy_id>/  -> Sheets + stats.json + sprite_frames.tres + .gd
  bosses/<boss_id>/    -> Sheets + stats.json + sprite_frames.tres + .gd
  maps/<map_id>/
    tiles/             -> Native 1:1 9000x6000 seamless tiles (WebP/PNG)
    *_data.json        -> Spawn, islands, bridges, water & colliders
    godot_<map_id>.gd  -> Camera-distance streaming loader + StaticBody2D
    water_animated.gdshader -> Lightweight ripple shader for Compatibility mode

Godot 4 Mobile Tips:
1. Set Project Settings -> Rendering -> Renderer -> "Compatibility" for widest Android/iOS support.
2. In Import tab for sprite sheets, keep Filter = Linear (or Nearest for crisp pixel style) and Mipmaps = Off.
3. For tiled maps, attach godot_<map_id>.gd to a Node2D and assign your Camera2D so far tiles auto-hide/unload.
