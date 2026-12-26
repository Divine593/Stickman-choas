#!/usr/bin/env python3
"""Create an original cinematic action-loop preview for Stickman Chaos."""
import math
import struct
import wave
from pathlib import Path

RATE = 24000
SECONDS = 48
BPM = 100
BEAT = 60.0 / BPM
BAR = BEAT * 4
ROOTS = [55.0, 49.0, 65.406, 73.416]  # A, G, C, D
# Warm minor/major suspended voicings: bass root, fifth, octave, ninth.
CHORDS = [
    [1.0, 1.498, 2.0, 2.245],
    [1.0, 1.498, 2.0, 2.245],
    [1.0, 1.335, 2.0, 2.245],
    [1.0, 1.498, 2.0, 2.245],
]
# A deliberate, memorable eight-bar motif, in semitones above A.
MELODY = [12, 15, 19, 22, 19, 15, 14, 12, 10, 14, 17, 22, 17, 14, 12, 10]

def env_attack_release(t, duration, attack=0.025, release=0.18):
    return min(1.0, t / attack) * min(1.0, (duration - t) / release) if 0 <= t < duration else 0.0

def osc(freq, t, harmonics=()):
    phase = 2.0 * math.pi * freq * t
    return math.sin(phase) + sum(a * math.sin(phase * h) for h, a in harmonics)

def render(t):
    bar_index = int(t / BAR) % 4
    bar_pos = t % BAR
    beat_pos = t % BEAT
    root = ROOTS[bar_index]
    chord = CHORDS[bar_index]

    # Wide-feeling warm synth/string pad, slowly swelling under the action.
    pad = 0.0
    for i, ratio in enumerate(chord):
        f = root * ratio
        detune = 1.003 if i % 2 else 0.997
        pad += osc(f, t, ((2, 0.18), (3, 0.045))) * 0.25
        pad += osc(f * detune, t, ((2, 0.12),)) * 0.18
    pad *= 0.115 * (0.68 + 0.32 * math.sin(2 * math.pi * bar_pos / BAR) ** 2)

    # Firm, rounded kick on every beat, with no harsh noise burst.
    kick_env = math.exp(-beat_pos * 17.0)
    kick_freq = 43.0 + 38.0 * kick_env
    kick = math.sin(2 * math.pi * kick_freq * beat_pos) * kick_env * 0.34

    # Deep bass follows the chord root with a restrained side-chain dip.
    bass_freq = root * 0.5
    bass_gate = 0.68 + 0.32 * (1.0 - math.exp(-beat_pos * 9.0))
    bass = osc(bass_freq, t, ((2, 0.22),)) * 0.20 * bass_gate

    # Soft tom/snare accents every second and fourth beat.
    beat_number = int(t / BEAT) % 4
    snare_offset = (t % (2 * BEAT)) - BEAT
    snare_env = math.exp(-max(0.0, snare_offset) * 23.0) if beat_number in (1, 3) else 0.0
    snare = (math.sin(2 * math.pi * 155 * max(0.0, snare_offset)) +
             0.35 * math.sin(2 * math.pi * 230 * max(0.0, snare_offset))) * snare_env * 0.12

    # Plucked motif enters after the intro, leaving space for combat effects.
    eighth = BEAT / 2
    step_index = int(t / eighth) % len(MELODY)
    step_pos = t % eighth
    semitone = MELODY[step_index]
    melody_freq = 220.0 * (2 ** (semitone / 12.0))
    pluck_env = math.exp(-step_pos * 8.5) if t > BAR * 0.5 else 0.0
    pluck = (osc(melody_freq, step_pos, ((2, 0.24), (3, 0.08))) *
             pluck_env * 0.095)

    # A low cinematic impact at each new four-bar phrase.
    phrase_pos = t % (BAR * 4)
    impact_env = math.exp(-phrase_pos * 3.8)
    impact = math.sin(2 * math.pi * (38 + 16 * impact_env) * phrase_pos) * impact_env * 0.16

    # Intro/outro fades; loop body itself remains rhythmically steady.
    fade_in = min(1.0, t / 1.4)
    fade_out = min(1.0, (SECONDS - t) / 1.6)
    return (pad + bass + kick + snare + pluck + impact) * fade_in * fade_out

out = Path("preview-pack/audio")
out.mkdir(parents=True, exist_ok=True)
path = out / "stickman_chaos_cinematic_action_preview.wav"
with wave.open(str(path), "wb") as wav:
    wav.setnchannels(2)
    wav.setsampwidth(2)
    wav.setframerate(RATE)
    frames = bytearray()
    for n in range(RATE * SECONDS):
        t = n / RATE
        mono = max(-0.88, min(0.88, render(t)))
        # Subtle stereo spread without phasey/random noise.
        left = mono
        right = mono * 0.985 + 0.012 * math.sin(2 * math.pi * 0.17 * t)
        frames.extend(struct.pack("<hh", int(left * 32767), int(right * 32767)))
    wav.writeframes(frames)
print(f"Generated {SECONDS}s stereo cinematic action preview: {path}")
