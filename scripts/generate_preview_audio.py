#!/usr/bin/env python3
"""Generate an original, loopable 45-second Stickman Chaos preview soundtrack."""
import math, random, struct, wave
from pathlib import Path

RATE = 22050
SECONDS = 45
random.seed(593)
notes = [55.0, 65.41, 73.42, 82.41]  # A minor / F / D / E low roots
melody = [0, 7, 12, 7, 3, 10, 7, 3, 0, 7, 15, 12, 10, 7, 3, 5]
samples = []
for n in range(RATE * SECONDS):
    t = n / RATE
    bar = int(t // 3.0) % 4
    beat = t % 0.75
    root = notes[bar]
    # Sub bass pulse with a tight, slightly distorted harmonic.
    bass_phase = 2 * math.pi * (root * 0.5) * t
    bass_env = math.exp(-beat * 3.8)
    bass = (math.sin(bass_phase) + 0.22 * math.sin(2*bass_phase)) * bass_env * 0.23
    # Driving four-on-the-floor kick and bright metallic snare.
    kick_env = math.exp(-beat * 19.0)
    kick = math.sin(2 * math.pi * (48 + 70 * kick_env) * t) * kick_env * 0.42
    half = (t % 0.75) - 0.375
    snare_env = math.exp(-abs(half) * 34.0)
    snare = (random.random() * 2 - 1) * snare_env * (0.10 if int(t / .75) % 2 else 0.0)
    # Syncopated arpeggio, deliberately restrained so it loops beneath gameplay.
    step = int(t / 0.1875) % len(melody)
    semitone = melody[step] + [0, 3, 5, 7][bar]
    freq = 220.0 * (2 ** (semitone / 12.0))
    phase = 2 * math.pi * freq * t
    gate = 1.0 if (t % 0.1875) < 0.145 else 0.0
    arp = (math.sin(phase) + 0.28 * math.sin(2*phase)) * gate * 0.085
    # Airy high pulse adds movement without overpowering sound effects.
    shimmer = math.sin(2 * math.pi * (freq * 2.01) * t) * gate * 0.018
    fade = min(1.0, t / 0.25, (SECONDS - t) / 0.35)
    value = max(-0.92, min(0.92, (bass + kick + snare + arp + shimmer) * fade))
    samples.append(struct.pack("<h", int(value * 32767)))
out = Path("preview-pack/audio")
out.mkdir(parents=True, exist_ok=True)
with wave.open(str(out / "stickman_chaos_arena_loop.wav"), "wb") as wav:
    wav.setnchannels(1)
    wav.setsampwidth(2)
    wav.setframerate(RATE)
    wav.writeframes(b"".join(samples))
print("Generated original 45-second mono 22.05 kHz soundtrack.")
