# Technical Plan

## Engine

Godot 4.8 stable, standard (GDScript) build. The project uses the GL Compatibility renderer as a conservative mobile baseline. Rendering quality and performance will be measured on actual Android devices before selecting final defaults.

## Runtime structure

- `scenes/main.tscn`: game entry scene.
- `scripts/main.gd`: arena composition, round lifecycle, HUD wiring and camera follow.
- `scripts/fighter.gd`: player movement, touch input bridge, health and melee attack.
- `scripts/enemy.gd`: enemy pursuit, attack timing, health and defeat.
- Future systems should be separated into fighter definitions, combat/hitboxes, enemy state machines, mission data, save data, audio, settings and monetization adapters.

## Design constraints

- Prefer data-driven fighter, weapon, enemy and mission definitions.
- Keep UI separate from combat simulation as the project grows.
- Avoid expensive real-time effects and excessive physics bodies on mobile.
- Pool frequently spawned effects/projectiles once those systems exist.
- Use collision layers and masks intentionally.
- Keep offline gameplay independent of ad or analytics availability.

## Android delivery

1. Validate scripts and scenes in CI.
2. Add and verify Android export templates and SDK configuration.
3. Produce a signed test APK through a controlled CI workflow.
4. Install and test on a physical Android phone.
5. Profile frame time, memory, thermal behaviour, touch input and app lifecycle.
6. Add store signing, privacy disclosures, consent and monetization only after gameplay QA.

## Monetization integration policy

AdMob and Play Billing are not included in the initial combat foundation. Their integration requires current SDK compatibility, consent/privacy handling, test ad units, policy review and device testing. Rewarded ads should be opt-in and must never interrupt active combat.

## Asset policy

Every external model, texture, sound, font or plugin must have a recorded source and license suitable for the intended commercial distribution. No ripped game assets or unverified asset packs.
