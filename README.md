# STICKMAN CHAOS

**A 3D arena action game by Kinetic Harbor Interactive.**

Repository: [Divine593/Stickman-choas](https://github.com/Divine593/Stickman-choas)  
Engine: Godot 4.8 stable · GDScript · Mobile-oriented GL Compatibility renderer

## Current milestone: Arena Combat Foundation

The first milestone is a real playable combat loop, not a menu mock-up:

- Third-person arena camera and a generated 3D arena.
- Player movement, sprint-ready movement model, jump and close-range attacks.
- Enemy pursuit and attack behaviour.
- Health, hit feedback, enemy defeat, round completion and restart.
- Touch-friendly on-screen controls plus keyboard controls for desktop testing.
- Procedural low-poly visuals so the project has a consistent original art direction before external assets are introduced.

## Run

For a local Godot 4.8 editor setup, run `bash scripts/setup_admob_plugin.sh` once first, then open the folder and press **F6** or **F5**. The main scene is `scenes/main.tscn`. The GitHub validation workflow installs the pinned Android plugin automatically.

Desktop controls:
- WASD / arrow keys: move
- Space: jump
- J: attack
- Shift: dodge (brief damage immunity; cooldown applies)
- R: restart after a round ends

On-screen controls are available for Android touch testing: directional pad, jump, hit and dodge.

## Project principles

1. Ship complete playable systems in tested milestones.
2. Keep the visual style cohesive; do not mix unrelated asset packs.
3. Prefer original procedural assets or assets with documented commercial-use rights.
4. Optimize for mid-range Android hardware and measure performance on real devices.
5. Keep core gameplay playable offline while supporting optional online ads and services. Add advertising only with consent, policy compliance, test inventory and verified reward callbacks.

## Roadmap

- [x] Project foundation and engine configuration
- [ ] Playable arena combat vertical slice (under development: movement, melee, enemy wind-up attacks, dodge, round loop and first arena pass)
- [ ] Character selection and fighter data
- [ ] Campaign missions, enemy archetypes and boss encounters
- [ ] Audio, effects, animation and visual polish
- [ ] Save data, settings and accessibility
- [x] Android ARM64 debug APK export through GitHub Actions (debug signing; test ads only)
- [ ] Physical Android installation, device profiling and QA
- [ ] Production-signed AAB and Play release
- [x] Online/offline architecture and monetization plan (docs/ONLINE_MONETIZATION_ARCHITECTURE.md)
- [x] Local coin economy, revive-token shop and persistent profile
- [x] Rewarded-ad shop placement and consent-gated AdMob manager (test configuration only)
- [ ] Physical Android AdMob test with test inventory and consent verification
- [ ] Production AdMob app/ad unit IDs and privacy policy
- [ ] Optional Play Billing cosmetics and remove-interstitials purchase
- [ ] Store compliance, privacy policy and carefully placed monetization

## Build the Android debug APK

GitHub Actions workflow: **Android Debug APK**. It exports an ARM64 debug APK and uploads the `StickmanChaos-Android-debug` artifact. Download the ZIP from the successful workflow run's **Artifacts** section, extract the APK, then install it on an Android test device. The artifact is temporary and is retained for 14 days.

The current build uses Google's sample AdMob app/ad test configuration. It is for development and device QA, not a production monetized release.

## Honest build status

The Android ARM64 debug APK now exports successfully in CI. It has not yet been installed or tested on a physical Android device. A successful CI export is not a Play Store release; production ad IDs, privacy policy, release signing, AAB export and store compliance remain outstanding.
