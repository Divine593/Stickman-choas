# Stickman Chaos — Preview Pack

This ZIP is separate from the full Android game and is designed to be easy to inspect on a phone.

## Character and boss source

The gallery scene uses the actual procedural character-building code from the game:
- 9 playable fighters
- 5 enemy archetypes
- 6 bosses

The `source/` and `scenes/` folders contain Godot 4.8 source files. They are not standalone PNG images or imported 3D model files; open them in Godot to inspect the procedural models. The preview scene is included so a developer can run the gallery.

## Audio files

The `audio/` folder contains the actual OGG files used by the updated game audio manager. Android music players can play these individually. They are curated game-ready effects from Kenney's CC0 audio packs, not the rejected synthetic sound generator.

Character signatures:
- Vanguard — earth impact + low blast
- Striker — crunchy burst + metal impact
- Phantom — phase field + spatial engine
- Sentinel — barrier field + resonant bell
- Volt — electrical/energy discharge
- Reaper — dark organic pulse + implosion
- Velocity — propulsion burst
- Titan — mining strike + heavy plate impact
- Tempest — spatial engine surge + phase field

Bosses also have separate paired attack cues.

See [audio/README.txt](audio/README.txt) for exact asset sources and license details.

## Music

No background soundtrack is included. The previous synthesized music preview was rejected and is not used as the game's soundtrack. We will select and review a suitable cinematic track separately rather than ship another placeholder.

## Download

Download the `StickmanChaos-Preview-Pack` ZIP artifact from the GitHub Actions run. It is separate from the Android APK.
