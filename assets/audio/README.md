# Stickman Chaos audio assets

The Android build downloads a small, pinned set of game-ready OGG effects into `assets/audio/` immediately before Godot import/export.

## Sources and licenses

The selected files come from the Kenney Impact Sounds and Kenney Sci-Fi Sounds packs, mirrored in [GeorgeQLe/assets-sfx-combat](https://github.com/GeorgeQLe/assets-sfx-combat). The original Kenney packs are released under **CC0 1.0** (public domain dedication), allowing commercial use without attribution.

- [Kenney Impact Sounds](https://kenney.nl/assets/impact-sounds)
- [Kenney Sci-Fi Sounds](https://kenney.nl/assets/sci-fi-sounds)
- [CC0 1.0 legal code](https://creativecommons.org/publicdomain/zero/1.0/)

The workflow uses exact source filenames in `scripts/setup_audio_assets.sh`. It checks that every download is non-empty before the Godot import step.

## Character sound identities

- Vanguard: mining impact + low-frequency blast
- Striker: crunchy burst + metal impact
- Phantom: force-field phase + spatial engine
- Sentinel: force-field barrier + resonant heavy bell
- Volt: large electrical/energy discharge
- Reaper: organic low pulse + implosive field
- Velocity: propulsion/thruster burst
- Titan: mining strike + heavy plate impact
- Tempest: spatial engine surge + phase field

Bosses have separate paired cues for Iron Warden, Volt Tyrant, Void Reaper, Frost Colossus, Ashen Overlord and Storm Empress.

## Important quality note

These are curated, game-ready sound-design assets, not raw field recordings or a commissioned AAA studio sound package. They replace the rejected procedural beeps/noise generator and provide distinct sound palettes. Final mix levels and in-device listening still need human approval before release.
