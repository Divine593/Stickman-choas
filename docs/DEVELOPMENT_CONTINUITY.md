# Stickman Chaos — Development Continuity Log

Last reviewed: 2026-12-26
Repository: Divine593/Stickman-choas
Engine: Godot 4.8
Primary target: Android ARM64

This file is the source-of-truth handover for future development sessions. Update it whenever a feature, build, asset, or test status changes. Never infer that a feature is device-tested merely because CI passed.

## User's non-negotiable product direction

- Build a substantial, polished 3D action game, not a tiny demo or placeholder.
- Android-first; user develops and tests on an Android phone and has no PC.
- Keep existing working systems intact. Make focused, incremental changes and validate before proceeding.
- The user wants an ambitious visual/audio target; current near-term package target is 100–130 MB only when real content justifies it. Do not add junk data to inflate size.
- Smooth performance matters. Aim for stable 60 FPS where practical, with scalable settings/fallbacks; physical-device profiling is required before claiming this.
- Do not automatically grant player stat upgrades. Players must spend earned in-game currency to purchase upgrades manually.
- Enemies should grow gradually stronger by wave/level independently of player purchases.
- No ads during active combat; monetization must not undermine the core game.
- Be candid about what is implemented, CI-validated, and physically tested.

## Current implemented systems (code-level; not all device-tested)

### Fighters and combat
- Nine fighters: Vanguard, Striker, Phantom, Sentinel, Volt, Reaper, Velocity, Titan and Tempest.
- Three special attacks per fighter, with mobile buttons and cooldowns.
- Ability effects include damage, movement, healing, invulnerability and visual effects. Many effects are procedural; do not describe them as bespoke motion-captured or fully rigged animations.
- Fighter upgrade stats are manually purchased with coins: Power, Vitality, Agility and Skill Mastery.
- Upgrade ranks can show procedural aura/crown effects.

### Allies
- Four recruitable allies: Blade, Medic, Guardian and Ranger.
- Follow/attack behaviour and ally-specific support/attack skills.
- Blade has Blade Rush: a fast dash that slashes enemies along its path.
- Medic has squad healing and emergency revival/support skills.
- Guardian has defensive shielding and area knockback/damage skills.
- Ranger has multi-shot and piercing ranged attacks.
- Ally stat upgrades are manual coin purchases, not automatic.

### Enemies and bosses
- Enemy progression scaling is applied independently by wave: health +2% per level, attack damage +1% per level, movement speed +0.35% per level, and attack interval gradually decreases with a floor.
- Boss roster: Iron Warden, Volt Tyrant, Void Reaper, Frost Colossus, Ashen Overlord and Storm Empress.
- Boss signature visual effects exist, but much of the underlying AI is shared. Do not claim every boss has a fully unique AI/moveset.

### UI, settings and persistence
- Title/menu, fighter selection, gameplay HUD and pause flow exist.
- Settings overlay provides independent music and SFX volume sliders, reset, save/close, and persisted values in user:// settings.
- Upgrade Lab has Fighter and Ally tabs, four upgrade stats, five levels per stat, coin costs, and persistent profile progression.
- Current settings are audio-focused; do not claim graphics, sensitivity or button-layout customization exists unless later implemented.

### Audio
- Build workflow downloads 18 curated CC0 Kenney combat SFX into assets/audio immediately before Godot import/export. They are not committed as binary files in the repository.
- Character/boss sound palettes and ally skill SFX hooks are implemented in code.
- These are curated game-ready effects, not a commissioned AAA sound package; in-device mix approval remains outstanding.
- Intended background track: “Retribution” by StudioKolomna from Pixabay: https://pixabay.com/music/main-title-retribution-136785/
- IMPORTANT: the user reported the Pixabay download returned HTTP 403. The music workflow is marked continue-on-error, so a successful APK build does NOT prove the track is included. Latest known build should be treated as missing this soundtrack until its presence is explicitly verified. Do not silently substitute another track.

## Latest verified CI build

- Commit: 9724974581bec993af14eba59ce6efc1d8c87666
- Android build run: https://github.com/Divine593/Stickman-choas/actions/runs/51995075245
- CI conclusion: success.
- Artifact name: StickmanChaos-Android-debug
- GitHub Actions artifact reported size_in_bytes: 35,256,477 bytes (about 33.6 MiB / 35.3 MB decimal). This is the artifact ZIP size reported by GitHub, not a verified extracted APK size.
- Do not describe this as a verified 33.6 MB APK. Extracted APK size must be measured from the artifact itself.
- User recalls an earlier build reported as 78 MB. This discrepancy is unresolved. Do not dismiss the user's recollection or invent an explanation. Compare the actual older artifact (if retained) with the current artifact and distinguish ZIP size from extracted APK size.
- Artifact retention is 14 days in the current workflow.

## CI / release workflow

- Android build workflow: .github/workflows/android-build.yml
- Validation workflow: .github/workflows/validate.yml
- Build uses Godot 4.8, Android ARM64 debug export.
- A successful CI build means import/parse/export steps passed; it does not prove gameplay, touch controls, sound mix, frame rate, save persistence or lifecycle behaviour on the user's phone.

## Next priorities — preserve order and validate each

1. Inspect and measure future APK and artifact ZIP sizes separately; retain exact bytes and commit IDs. The 80.91 MB APK screenshot resolves the earlier confusion.
2. Verify whether the current APK contains retribution.mp3 and the 18 SFX files; inspect the final exported APK rather than relying only on workflow step success.
3. Get the user to install and test the current build on their phone. Collect issues from fighter selection, touch controls, combat, allies, boss fights, audio, save/load and performance before making broad gameplay changes.
4. Improve the visual production pipeline with real, licensed assets: distinct fighter/boss models or meshes, animation sets, richer arenas, materials, lighting and impact VFX. Prioritize actual quality over file size.
5. Improve sound design and ensure the selected soundtrack is reliably packaged with its license/source documented.
6. Add graphics/performance options only after profiling and validating on target Android hardware.

## Testing status

- CI validation/build: successful for the commit above.
- Physical Samsung/Helio G99 testing: NOT confirmed.
- Actual FPS/thermal/memory profiling: NOT done.
- User's in-device audio approval: NOT done.
- User's fighter-selection/control/combat test: awaiting user feedback.


## Approved presentation direction — 2026-12-26

The user selected option 2: **Shadow Fighter-style side-scrolling action combat** as the visual/gameplay presentation reference.

Interpretation:
- Build a polished side-view / 2.5D action fighter presentation: movement primarily across the horizontal combat plane, layered scenic backgrounds, readable character silhouettes, deliberate attack spacing, impactful hit reactions and special-move choreography.
- Keep the project in Godot 4.8 and retain 3D character/lighting capability where it serves the presentation; side-scrolling does not automatically mean converting the entire project to 2D sprites.
- The user's reference is a quality/presentation target, not permission to copy Shadow Fighter's proprietary characters, art, UI, music, levels or other assets. Create original assets and designs.
- Preserve the existing nine fighter identities and their three specials each, four allies and skills, bosses, manual coin upgrades, gradual enemy scaling, audio settings and monetization safeguards wherever technically appropriate.
- The current free-roam top-down arena is not the approved final presentation. Plan a controlled migration to side-view combat, with a safe baseline/branch and staged validation before replacing the playable scene.
- First design and document the target camera/combat plane, movement and collision model, character scale/rig requirements, animation state machine, enemy approach/spacing, background parallax, arena layout and mobile control layout. Then implement a vertical slice with one fighter, one enemy type, one arena and core movement/attack/hit reaction. Validate Android export and ask the user to test before migrating the remaining roster.
- Do not add new unrelated features until the vertical slice proves the new presentation works.
- Do not promise a premium result until actual character art, animation, environments and combat feel are visibly delivered and device-tested.
