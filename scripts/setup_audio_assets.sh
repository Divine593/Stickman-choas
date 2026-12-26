#!/usr/bin/env bash
set -euo pipefail
BASE="https://raw.githubusercontent.com/GeorgeQLe/assets-sfx-combat/main/assets/kenney"
OUT="assets/audio"
mkdir -p "$OUT"
fetch() {
  local source="$1" target="$2"
  curl --fail --location --silent --show-error --connect-timeout 20 --max-time 90 --retry 10 --retry-all-errors --retry-delay 3 --retry-max-time 180 "$BASE/$source" -o "$OUT/$target"
  test -s "$OUT/$target"
}
# Kenney Impact Sounds (CC0-1.0)
fetch "impact-sounds/Audio/impactGeneric_light_000.ogg" "punch_light.ogg"
fetch "impact-sounds/Audio/impactMetal_medium_000.ogg" "impact_generic.ogg"
fetch "impact-sounds/Audio/impactMetal_heavy_000.ogg" "impact_metal_heavy.ogg"
fetch "impact-sounds/Audio/impactPlate_heavy_000.ogg" "impact_plate_heavy.ogg"
fetch "impact-sounds/Audio/impactMining_000.ogg" "impact_mining.ogg"
fetch "impact-sounds/Audio/impactBell_heavy_000.ogg" "impact_bell_heavy.ogg"
# Kenney Sci-Fi Sounds (CC0-1.0)
fetch "sci-fi-sounds/Audio/forceField_000.ogg" "force_field.ogg"
fetch "sci-fi-sounds/Audio/forceField_001.ogg" "force_field_alt.ogg"
fetch "sci-fi-sounds/Audio/laserLarge_000.ogg" "laser_large.ogg"
fetch "sci-fi-sounds/Audio/laserLarge_001.ogg" "laser_large_alt.ogg"
fetch "sci-fi-sounds/Audio/thrusterFire_000.ogg" "thruster_fire.ogg"
fetch "sci-fi-sounds/Audio/thrusterFire_001.ogg" "thruster_fire_alt.ogg"
fetch "sci-fi-sounds/Audio/lowFrequency_explosion_000.ogg" "low_frequency_explosion.ogg"
fetch "sci-fi-sounds/Audio/explosionCrunch_000.ogg" "explosion_crunch.ogg"
fetch "sci-fi-sounds/Audio/slime_000.ogg" "slime.ogg"
fetch "sci-fi-sounds/Audio/spaceEngineLarge_000.ogg" "space_engine_large.ogg"
fetch "sci-fi-sounds/Audio/spaceEngine_000.ogg" "space_engine.ogg"
# A short whoosh is represented by a real thruster transient, not generated noise.
cp "$OUT/thruster_fire.ogg" "$OUT/dash_whoosh.ogg"
echo "Downloaded $(find "$OUT" -maxdepth 1 -name '*.ogg' | wc -l) CC0 audio assets."
