# Shadow Knight gameplay integration

## Integrated player animations
The playable hero now uses the imported transparent PNG frames from `assets/shadow_knight/` through a runtime-built Godot `SpriteFrames` resource and an `AnimatedSprite2D` child.

| State | Frames | Playback |
|---|---:|---|
| Idle | 6 | 6 FPS, looping |
| Run | 6 | 12 FPS, looping |
| Jump | 6 | 10 FPS, one-shot; holds the final airborne pose until landing |
| Attack | 6 | 14 FPS, one-shot |

Movement direction flips the sprite horizontally. The original combat hit detection, health, dodge, and touch controls remain in the existing side-scroller script. The procedural enemy remains temporary; this commit does not claim that the full fighter roster, allies, or bosses have been illustrated.

## Visual review
The frame-audit workflow generated a contact sheet for all 24 frames. The crops show the full character and attack arcs against transparency. Alpha inspection reports separate fully transparent, partially transparent, and fully opaque pixel counts; this pack contains antialiased semi-transparent edges.

## Verification
The Android export is being rerun against the integrated source. A successful CI export verifies the build pipeline, not real-device gameplay or frame pacing. Device testing is still required.
