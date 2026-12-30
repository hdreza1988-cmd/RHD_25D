# RHD 2D — Godot 4.8 Player Character Asset Integration

Target project path: `res://assets/characters/player/`

## Directory Structure

```text
res://assets/characters/player/
├── manifest.json
├── asset_metrics.json
├── README_GODOT.md
├── scripts/
│   ├── build_sprite_frames.gd   # @tool EditorScript -> builds .tres SpriteFrames
│   └── player_animator.gd       # 8-direction AnimatedSprite2D runtime controller
└── sprites/
    ├── directions/              # 8 standalone RGBA directional poses + 8-frame strip
    │   ├── south.png
    │   ├── south_west.png
    │   ├── west.png
    │   ├── north_west.png
    │   ├── north.png
    │   ├── north_east.png
    │   ├── east.png
    │   ├── south_east.png
    │   └── turnaround_8dir_strip.png
    ├── idle/
    │   └── idle_south.png       # 1920x320 RGBA (6 frames @ 320x320)
    ├── walk/
    │   ├── walk_south.png       # 2560x320 RGBA (8 frames @ 320x320)
    │   └── walk_east.png        # 2560x320 RGBA (8 frames @ 320x320)
    └── run/
        └── run_south.png        # 2560x320 RGBA (8 frames @ 320x320)
```

## Animation Naming Convention

Every clip inside `SpriteFrames` follows:

```text
<animation>_<direction>
```

Examples:
- `idle_south`, `idle_south_west`, `idle_west`, `idle_north_west`, `idle_north`, `idle_north_east`, `idle_east`, `idle_south_east`
- `walk_south`, `walk_east`
- `run_south`
- `reload_tactical_north_east`
- `death_fade_south`

## Frame Dimensions & Anchor

- **Frame cell**: `320 x 320 px` (RGBA 8-bit, transparent background)
- **Foot anchor**: `(160, 294)` — bottom-center (`x = 0.50`, `y = 0.92`)
- **Godot `AnimatedSprite2D` setup**:
  - `centered = false`
  - `offset = Vector2(-160, -294)`
  - `texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS` (or `LINEAR` for crisp dark-outline hand-painted sprites on mobile)
- **VFX rule**: Muzzle flashes, bullet tracers, shells, and heal particles are separate `Node2D` / `GPUParticles2D` nodes attached to `MuzzlePoint`. None are baked into the PNG sprite sheets.

## Quick Setup in Godot 4.8

1. Copy the extracted `player/` folder into `res://assets/characters/player/`.
2. Wait for Godot to import the PNGs (default RGBA `Lossless`, `Filter` enabled, `Mipmaps` disabled for mobile readability).
3. Open `res://assets/characters/player/scripts/build_sprite_frames.gd` in the Script Editor and press **File -> Run** (`Ctrl+Shift+X`).
4. This generates `res://assets/characters/player/player_sprite_frames.tres` containing all verified `generated` clips.
5. Attach `player_animator.gd` to your player `Node2D`, assign `AnimatedSprite2D` (with `player_sprite_frames.tres`) and `MuzzlePoint` (`Marker2D`), then call `update_locomotion(velocity, aim_vector, is_sprinting)` in `_physics_process()`.
