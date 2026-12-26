# Stickman Chaos — Preview Asset Pack

This pack contains reusable assets from the **actual Godot game project**, not unrelated concept art.

## Contents
- `scenes/preview_gallery.tscn` and `scripts/preview_gallery.gd`: a standalone 3-page model viewer.
- The gallery loads the real procedural fighter, enemy, and boss models from `scripts/fighter.gd` and `scripts/enemy.gd`.
- `audio/stickman_chaos_cinematic_action_preview.wav`: an original 48-second cinematic action soundtrack preview generated for this project.
- `source/`: copies of the scripts required to understand the models.

## View the characters
1. Open the full project in Godot 4.8.
2. Open `scenes/preview_gallery.tscn`.
3. Press F6 (Run Current Scene).
4. Tap FIGHTERS, ENEMIES, or BOSSES to switch galleries.

The preview gallery uses the same runtime model-building code as the game. The characters are procedural 3D models, not imported Blender/FBX assets.

## Audio
Play `audio/stickman_chaos_arena_loop.wav` in any audio player. This is a preview soundtrack asset; it has not yet been approved or integrated into the game's live audio mix.

## Download
The GitHub Actions workflow **Preview Asset Pack** creates a ZIP artifact named `StickmanChaos-Preview-Pack`. Download that ZIP from the workflow run's Artifacts section. The Android APK is not included.
