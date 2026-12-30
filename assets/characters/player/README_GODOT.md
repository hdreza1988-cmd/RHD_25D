# RHD 2D — Godot 4.8 Player Character Asset Integration (True 90° Overhead v2.0)

Target project path: `res://assets/characters/player/`

## Actual Directory Structure

```text
res://assets/characters/player/
├── manifest.json                     # v2.0.0 master index (32 types × 8 dirs = 256 slots)
├── overhead_preview.json             # 8/8 independent true 90° overhead turnaround metadata
├── overhead_batch1_metrics.json      # Per-sheet QA status, byte sizes, transparency & notes
├── README_GODOT.md
├── scripts/
│   ├── build_sprite_frames.gd        # @tool EditorScript -> compiles verified clips only
│   └── player_animator.gd            # 8-direction AnimatedSprite2D runtime controller
└── sprites/
    ├── overhead/                     # 8/8 independent true 90° overhead poses (320×320 RGBA)
    │   ├── south.png
    │   ├── south_east.png
    │   ├── east.png
    │   ├── north_east.png
    │   ├── north.png
    │   ├── north_west.png
    │   ├── west.png
    │   ├── south_west.png            # Independently drawn 7:30 heading (no mirror)
    │   └── overhead_8dir_strip.png   # 2560×320 combined turnaround reference strip
    └── overhead_anim/                # Batch 1 true 90° overhead sprite strips (24/24 verified)
        ├── idle_south.png            # 2560×320 (8f @ 6 FPS)  — verified
        ├── idle_south_east.png       # 2560×320 (8f @ 6 FPS)  — verified
        ├── idle_east.png             # 2560×320 (8f @ 6 FPS)  — verified
        ├── idle_north_east.png       # 2560×320 (8f @ 6 FPS)  — verified
        ├── idle_north.png            # 2560×320 (8f @ 6 FPS)  — verified
        ├── idle_north_west.png       # 2560×320 (8f @ 6 FPS)  — verified
        ├── idle_west.png             # 2560×320 (8f @ 6 FPS)  — verified
        ├── idle_south_west.png       # 2560×320 (8f @ 6 FPS)  — verified
        ├── walk_south.png            # 2560×320 (8f @ 10 FPS) — verified
        ├── walk_south_east.png       # 2560×320 (8f @ 10 FPS) — verified
        ├── walk_east.png             # 2560×320 (8f @ 10 FPS) — verified
        ├── walk_north_east.png       # 2560×320 (8f @ 10 FPS) — verified
        ├── walk_north.png            # 2560×320 (8f @ 10 FPS) — verified
        ├── walk_north_west.png       # 2560×320 (8f @ 10 FPS) — verified
        ├── walk_west.png             # 2560×320 (8f @ 10 FPS) — verified
        ├── walk_south_west.png       # 2560×320 (8f @ 10 FPS) — verified
        ├── run_south.png             # 3200×320 (10f @ 14 FPS) — verified
        ├── run_south_east.png        # 3200×320 (10f @ 14 FPS) — verified
        ├── run_east.png              # 3200×320 (10f @ 14 FPS) — verified
        ├── run_north_east.png        # 3200×320 (10f @ 14 FPS) — verified
        ├── run_north.png             # 3200×320 (10f @ 14 FPS) — verified
        ├── run_north_west.png        # 3200×320 (10f @ 14 FPS) — verified
        ├── run_west.png              # 3200×320 (10f @ 14 FPS) — verified
        └── run_south_west.png        # 3200×320 (10f @ 14 FPS) — verified
```

> Legacy 3/4-view archive folders remain separately preserved on disk and are **not** referenced by `manifest.json` v2.0.0 or `build_sprite_frames.gd`.

## Batch 1 Specifications — COMPLETE (24 / 24 Verified)

| Animation | Frames | Frame Size | Strip Size | FPS | Loop | Verified |
|---|---:|---:|---:|---:|---|---:|
| Idle | 8 | 320×320 | 2560×320 | 6 | Yes | **8 / 8** |
| Walk | 8 | 320×320 | 2560×320 | 10 | Yes | **8 / 8** |
| Run | 10 | 320×320 | 3200×320 | 14 | Yes | **8 / 8** |

**Total verified Batch 1 animated frames:** `208` (`64` Idle + `64` Walk + `80` Run), plus `8` independent turnaround poses = **`216` total RGBA frames**.

## Camera Perspective, Pivot & Naming

- **Camera**: True 90° straight-down bird's-eye overhead (no 3/4, isometric, or side projection).
- **Format**: 8-bit `RGBA` transparent PNG (`RGBA8_SRGB`), horizontal strip per animation.
- **Naming convention**: `<animation>_<direction>` (directions: `south`, `south_east`, `east`, `north_east`, `north`, `north_west`, `west`, `south_west`).
- **Pivot / Anchor**: Center pivot `(160, 160)` (`0.50, 0.50` normalized).
- **Godot `AnimatedSprite2D` setup**:
  - `centered = true`
  - `offset = Vector2.ZERO`
  - `texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR`
- **VFX rule**: Muzzle flashes, tracers, shells, and heal particles are spawned separately from `MuzzlePoint` (`Marker2D`) — never baked into the sprite sheets.

## Quick Setup in Godot 4.8

1. Copy the exported `player/` folder into `res://assets/characters/player/`.
2. Wait for Godot to import the PNGs (`Lossless` compression, `Alpha` enabled).
3. Open `res://assets/characters/player/scripts/build_sprite_frames.gd` in the Script Editor and press **File → Run** (`Ctrl+Shift+X`).
4. This generates `res://assets/characters/player/player_sprite_frames.tres` containing **all 24 verified Batch 1 clips** (pending Batch 2–4 entries are skipped safely).
5. Attach `player_animator.gd` to your player `Node2D`, assign `AnimatedSprite2D` (with `player_sprite_frames.tres`) and `MuzzlePoint`, and drive locomotion via `update_locomotion(velocity, aim_vector, is_sprinting)`.
