# Shadow Knight asset pack

- `shadow_knight_atlas.png`: 6 columns × 4 rows, each cell 256×256 RGBA.
- `idle_01..06.png`: idle loop candidates.
- `run_01..06.png`: run cycle candidates.
- `jump_01..06.png`: jump/movement poses.
- `attack_01..06.png`: sword attack sequence.
- `animation_manifest.json`: suggested animation names and starting FPS.

Godot 4 import: use the atlas with `AtlasTexture` regions of 256×256, or load individual frames. Keep filtering enabled for smooth presentation; set the character pivot near the feet for grounded movement. The attack sequence is non-looping. Verify the frame order and pivots in-game before treating this as final production art.
