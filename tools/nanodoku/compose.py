#!/usr/bin/env python3
"""Procedural audio synthesizer for Nanodoku (tiny cat cafe at night).

Generates 3 seamless 32s (12 bars @ 90 BPM) mono 32kHz OGG Vorbis loops and
8 mono 32kHz OGG Vorbis SFX into android/app/src/main/res/raw/nano_*.ogg.
"""

from __future__ import annotations

import os
import subprocess
from pathlib import Path

import numpy as np

SR = 32000
BPM = 90.0
BEAT_SEC = 60.0 / BPM  # 0.666666...s
BAR_SEC = 4.0 * BEAT_SEC  # 2.666666...s
LOOP_BARS = 12
LOOP_SEC = LOOP_BARS * BAR_SEC  # 32.0s exact
LOOP_SAMPLES = int(round(LOOP_SEC * SR))  # 1,024,000

OUT_DIR = Path(__file__).resolve().parents[2] / "android" / "app" / "src" / "main" / "res" / "raw"

NOTE_BASE = {
    "C": 0, "C#": 1, "Db": 1, "D": 2, "D#": 3, "Eb": 3,
    "E": 4, "F": 5, "F#": 6, "Gb": 6, "G": 7, "G#": 8,
    "Ab": 8, "A": 9, "A#": 10, "Bb": 10, "B": 11,
}


def midi_to_hz(midi: float) -> float:
    return 440.0 * (2.0 ** ((midi - 69.0) / 12.0))


def note_hz(name: str) -> float:
    if name[-1].isdigit():
        pitch = name[:-1]
        octave = int(name[-1])
    else:
        raise ValueError(f"Invalid note: {name}")
    return midi_to_hz(12 * (octave + 1) + NOTE_BASE[pitch])


def add_circular(buf: np.ndarray, start_idx: int, grain: np.ndarray) -> None:
    """Add grain into buf with circular wrap-around for seamless looping."""
    n = len(buf)
    m = len(grain)
    if m == 0:
        return
    idx = (np.arange(m) + start_idx) % n
    np.add.at(buf, idx, grain)


def add_linear(buf: np.ndarray, start_idx: int, grain: np.ndarray) -> None:
    """Add grain into buf without wrapping (clamped to buffer end)."""
    if start_idx >= len(buf):
        return
    end = min(len(buf), start_idx + len(grain))
    if end > start_idx:
        buf[start_idx:end] += grain[: end - start_idx]


def soft_limit(x: np.ndarray, peak: float = 0.85) -> np.ndarray:
    """Gentle tanh soft-limiter and peak normalization to avoid harsh clipping."""
    max_val = np.max(np.abs(x))
    if max_val < 1e-9:
        return x.astype(np.float32)
    x = x / max(max_val, 1.0)
    x = np.tanh(x * 1.15) / np.tanh(1.15)
    m = np.max(np.abs(x))
    if m > 0:
        x = x * (peak / m)
    return x.astype(np.float32)


def write_ogg(path: Path, samples: np.ndarray, quality: str = "3") -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    pcm = np.asarray(samples, dtype=np.float32)
    cmd = [
        "ffmpeg",
        "-y",
        "-loglevel", "error",
        "-f", "f32le",
        "-ar", str(SR),
        "-ac", "1",
        "-i", "pipe:0",
        "-c:a", "libvorbis",
        "-q:a", quality,
        str(path),
    ]
    subprocess.run(cmd, input=pcm.tobytes(), check=True)


# ---------------------------------------------------------------------------
# Instrument synthesizers
# ---------------------------------------------------------------------------

def synth_felt_music_box(freq: float, dur: float, vel: float = 0.7) -> np.ndarray:
    """Warm felt-damped music box tine."""
    n = int(dur * SR)
    t = np.arange(n) / SR
    env = (1.0 - np.exp(-t / 0.008)) * np.exp(-t / (dur * 0.42 + 0.08))
    tone = (
        1.00 * np.sin(2 * np.pi * freq * t)
        + 0.28 * np.sin(2 * np.pi * (2.0 * freq) * t) * np.exp(-t / 0.25)
        + 0.08 * np.sin(2 * np.pi * (3.0 * freq) * t) * np.exp(-t / 0.12)
        + 0.04 * np.sin(2 * np.pi * (4.0 * freq) * t) * np.exp(-t / 0.06)
    )
    return (tone * env * vel * 0.38).astype(np.float32)


def synth_warm_bass(freq: float, dur: float, vel: float = 0.65) -> np.ndarray:
    """Soft upright/cafe bass."""
    n = int(dur * SR)
    t = np.arange(n) / SR
    env = (1.0 - np.exp(-t / 0.015)) * np.exp(-t / (dur * 0.65 + 0.1))
    tone = (
        1.00 * np.sin(2 * np.pi * freq * t)
        + 0.30 * np.sin(2 * np.pi * (2.0 * freq) * t) * np.exp(-t / 0.3)
        + 0.06 * np.sin(2 * np.pi * (3.0 * freq) * t) * np.exp(-t / 0.15)
    )
    return (tone * env * vel * 0.42).astype(np.float32)


def synth_brush_hit(rng: np.random.Generator, accent: float = 1.0) -> np.ndarray:
    """Soft brushed snare/shaker tap."""
    n = int(0.09 * SR)
    t = np.arange(n) / SR
    noise = rng.normal(0.0, 1.0, n)
    hp = np.diff(noise, prepend=0.0)
    lp = np.convolve(hp, np.ones(4) / 4.0, mode="same")
    env = (1.0 - np.exp(-t / 0.004)) * np.exp(-t / 0.025)
    return (lp * env * accent * 0.09).astype(np.float32)


def synth_harp(freq: float, dur: float, vel: float = 0.7) -> np.ndarray:
    """Plucked garden harp."""
    n = int(dur * SR)
    t = np.arange(n) / SR
    env = (1.0 - np.exp(-t / 0.005)) * np.exp(-t / (dur * 0.48 + 0.12))
    tone = (
        1.00 * np.sin(2 * np.pi * freq * t)
        + 0.42 * np.sin(2 * np.pi * (2.0 * freq) * t) * np.exp(-t / 0.35)
        + 0.16 * np.sin(2 * np.pi * (3.0 * freq) * t) * np.exp(-t / 0.18)
        + 0.05 * np.sin(2 * np.pi * (4.0 * freq) * t) * np.exp(-t / 0.08)
    )
    return (tone * env * vel * 0.36).astype(np.float32)


def synth_pad_note(freq: float, dur: float, vel: float = 0.25) -> np.ndarray:
    """Subtle warm pad with slow attack & release."""
    n = int(dur * SR)
    t = np.arange(n) / SR
    att = np.minimum(1.0, t / 0.45)
    rel = np.minimum(1.0, (dur - t) / 0.55)
    env = att * rel
    vib = 1.0 + 0.0018 * np.sin(2 * np.pi * 4.2 * t)
    phase = 2 * np.pi * freq * np.cumsum(vib) / SR
    tone = np.sin(phase) + 0.25 * np.sin(2.0 * phase)
    return (tone * env * vel * 0.25).astype(np.float32)


def synth_celesta(freq: float, dur: float, vel: float = 0.65) -> np.ndarray:
    """Dreamy celesta with bell-like upper partial."""
    n = int(dur * SR)
    t = np.arange(n) / SR
    env = (1.0 - np.exp(-t / 0.004)) * np.exp(-t / (dur * 0.40 + 0.10))
    tone = (
        1.00 * np.sin(2 * np.pi * freq * t)
        + 0.22 * np.sin(2 * np.pi * (2.0 * freq) * t) * np.exp(-t / 0.30)
        + 0.10 * np.sin(2 * np.pi * (4.0 * freq) * t) * np.exp(-t / 0.14)
    )
    return (tone * env * vel * 0.34).astype(np.float32)


def apply_circular_echo(buf: np.ndarray, delay_sec: float, decay: float, taps: int = 3) -> np.ndarray:
    out = buf.copy()
    n = len(buf)
    d = int(round(delay_sec * SR))
    for k in range(1, taps + 1):
        gain = decay ** k
        shift = (k * d) % n
        out += np.roll(buf, shift) * gain
    return out


# ---------------------------------------------------------------------------
# 3 Seamless Loops (32.0s @ 90 BPM, 12 bars, D F# A E signature motif)
# ---------------------------------------------------------------------------

def compose_menu(rng: np.random.Generator) -> np.ndarray:
    buf = np.zeros(LOOP_SAMPLES, dtype=np.float32)

    chords = [
        ("D3", ["D4", "F#4", "A4", "E5"]),
        ("B2", ["B3", "D4", "F#4", "A4"]),
        ("G2", ["G3", "B3", "D4", "F#4"]),
        ("A2", ["A3", "D4", "E4", "G4"]),
        ("D3", ["D4", "F#4", "A4", "E5"]),
        ("F#2", ["F#3", "A3", "C#4", "E4"]),
        ("G2", ["G3", "B3", "D4", "F#4"]),
        ("E2", ["E3", "G3", "B3", "D4"]),
        ("D3", ["D4", "F#4", "A4", "E5"]),
        ("B2", ["B3", "D4", "F#4", "A4"]),
        ("G2", ["G3", "B3", "D4", "A4"]),
        ("A2", ["A3", "E4", "G4", "C#5"]),
    ]

    motif = ["D5", "F#5", "A5", "E5"]

    for bar, (bass_n, chord_ns) in enumerate(chords):
        bar_t = bar * BAR_SEC

        add_circular(buf, int(bar_t * SR), synth_warm_bass(note_hz(bass_n), 1.4, 0.7))
        add_circular(buf, int((bar_t + 2.0 * BEAT_SEC) * SR), synth_warm_bass(note_hz(bass_n), 1.1, 0.55))

        for b_off, acc in [(0.0, 0.7), (1.0, 0.9), (1.62, 0.45), (2.0, 0.65), (3.0, 0.85)]:
            add_circular(buf, int((bar_t + b_off * BEAT_SEC) * SR), synth_brush_hit(rng, acc))

        for i, cn in enumerate(chord_ns):
            if bar % 4 == 3 and i == 3:
                continue
            t_on = bar_t + (i * 0.75) * BEAT_SEC
            add_circular(buf, int(t_on * SR), synth_felt_music_box(note_hz(cn), 1.4, 0.55))

        if bar in (0, 4, 8):
            for i, mn in enumerate(motif):
                t_on = bar_t + (i * 0.5 + 0.5) * BEAT_SEC
                add_circular(buf, int(t_on * SR), synth_felt_music_box(note_hz(mn), 1.6, 0.75))
        elif bar in (2, 6, 10):
            for i, mn in enumerate(["F#5", "E5", "D5"]):
                t_on = bar_t + (i * 1.0 + 0.5) * BEAT_SEC
                add_circular(buf, int(t_on * SR), synth_felt_music_box(note_hz(mn), 1.5, 0.62))

    return soft_limit(buf, 0.82)


def compose_garden() -> np.ndarray:
    buf = np.zeros(LOOP_SAMPLES, dtype=np.float32)

    chords = [
        ("D3", ["D4", "F#4", "A4", "E5"]),
        ("G2", ["G3", "B3", "D4", "F#4"]),
        ("B2", ["B3", "D4", "F#4", "A4"]),
        ("A2", ["A3", "E4", "A4", "C#5"]),
        ("D3", ["D4", "F#4", "A4", "E5"]),
        ("E2", ["E3", "G3", "B3", "D4"]),
        ("G2", ["G3", "B3", "D4", "F#4"]),
        ("A2", ["A3", "D4", "E4", "G4"]),
        ("D3", ["D4", "F#4", "A4", "E5"]),
        ("F#2", ["F#3", "A3", "C#4", "E4"]),
        ("G2", ["G3", "B3", "D4", "A4"]),
        ("A2", ["A3", "E4", "G4", "B4"]),
    ]

    for bar, (root_n, harp_ns) in enumerate(chords):
        bar_t = bar * BAR_SEC
        add_circular(buf, int(bar_t * SR), synth_pad_note(note_hz(root_n) * 2.0, BAR_SEC * 1.05, 0.30))
        add_circular(buf, int(bar_t * SR), synth_pad_note(note_hz(harp_ns[1]), BAR_SEC * 1.05, 0.20))

        pattern = [0, 1, 2, 3, 2, 1]
        for idx_p, p in enumerate(pattern):
            if bar % 4 == 3 and idx_p >= 4:
                continue
            t_on = bar_t + idx_p * 0.5 * BEAT_SEC
            add_circular(buf, int(t_on * SR), synth_harp(note_hz(harp_ns[p]), 1.8, 0.62))

        if bar in (1, 5, 9):
            for i, mn in enumerate(["D5", "F#5", "A5", "E5"]):
                t_on = bar_t + (1.0 + i * 0.5) * BEAT_SEC
                add_circular(buf, int(t_on * SR), synth_harp(note_hz(mn), 2.0, 0.72))

    buf = apply_circular_echo(buf, delay_sec=BEAT_SEC * 0.75, decay=0.22, taps=2)
    return soft_limit(buf, 0.82)


def compose_moon() -> np.ndarray:
    buf = np.zeros(LOOP_SAMPLES, dtype=np.float32)

    chords = [
        ["D4", "F#4", "A4", "E5"],
        ["B3", "D4", "F#4", "A4"],
        ["G3", "B3", "D4", "F#4"],
        ["A3", "E4", "G4", "B4"],
        ["D4", "F#4", "A4", "E5"],
        ["F#3", "A3", "C#4", "E4"],
        ["G3", "B3", "D4", "F#4"],
        ["E3", "G3", "B3", "D4"],
        ["D4", "F#4", "A4", "E5"],
        ["B3", "D4", "F#4", "A4"],
        ["G3", "B3", "D4", "A4"],
        ["A3", "D4", "E4", "G4"],
    ]

    for bar, ns in enumerate(chords):
        bar_t = bar * BAR_SEC
        for i, n_name in enumerate(ns):
            t_on = bar_t + i * 0.75 * BEAT_SEC
            add_circular(buf, int(t_on * SR), synth_celesta(note_hz(n_name), 2.1, 0.52))

        if bar in (0, 4, 8):
            for i, mn in enumerate(["D5", "F#5", "A5", "E5"]):
                t_on = bar_t + (0.5 + i * 0.75) * BEAT_SEC
                add_circular(buf, int(t_on * SR), synth_celesta(note_hz(mn), 2.4, 0.68))

    buf = apply_circular_echo(buf, delay_sec=BEAT_SEC * 0.75, decay=0.32, taps=3)
    return soft_limit(buf, 0.80)


# ---------------------------------------------------------------------------
# 8 SFX
# ---------------------------------------------------------------------------

def sfx_tap(rng: np.random.Generator) -> np.ndarray:
    """Wood button tap."""
    dur = 0.085
    n = int(dur * SR)
    t = np.arange(n) / SR
    env = np.exp(-t / 0.014)
    body = np.sin(2 * np.pi * 420.0 * t) + 0.45 * np.sin(2 * np.pi * 890.0 * t) * np.exp(-t / 0.008)
    click = rng.normal(0.0, 0.15, n) * np.exp(-t / 0.003)
    return soft_limit((body * env + click) * 0.8, 0.82)


def sfx_mark(rng: np.random.Generator) -> np.ndarray:
    """Very short soft pencil tick."""
    dur = 0.05
    n = int(dur * SR)
    t = np.arange(n) / SR
    noise = rng.normal(0.0, 1.0, n)
    hp = np.diff(noise, prepend=0.0)
    env = (1.0 - np.exp(-t / 0.002)) * np.exp(-t / 0.009)
    tick = np.sin(2 * np.pi * 1250.0 * t) * np.exp(-t / 0.006) * 0.35
    return soft_limit((hp * 0.25 + tick) * env, 0.72)


def sfx_cat() -> np.ndarray:
    """Adorable short synthetic rising mew with formant & pluck."""
    dur = 0.32
    n = int(dur * SR)
    t = np.arange(n) / SR
    f0 = 520.0 + 360.0 * np.sin(np.pi * np.minimum(1.0, t / 0.24))
    phase = 2 * np.pi * np.cumsum(f0) / SR
    raw = (
        1.0 * np.sin(phase)
        + 0.55 * np.sin(2 * phase)
        + 0.25 * np.sin(3 * phase)
        + 0.10 * np.sin(4 * phase)
    )
    env = (1.0 - np.exp(-t / 0.018)) * np.exp(-np.maximum(0.0, t - 0.12) / 0.09)
    pluck = synth_harp(note_hz("E5"), 0.18, 0.45)
    out = raw * env * 0.45
    add_linear(out, 0, pluck)
    return soft_limit(out, 0.85)


def sfx_miss() -> np.ndarray:
    """Gentle descending boop."""
    dur = 0.22
    n = int(dur * SR)
    t = np.arange(n) / SR
    f0 = 330.0 * np.exp(-t / 0.28)
    phase = 2 * np.pi * np.cumsum(f0) / SR
    env = (1.0 - np.exp(-t / 0.01)) * np.exp(-t / 0.09)
    return soft_limit(np.sin(phase) * env, 0.78)


def sfx_hint() -> np.ndarray:
    """Magical two-note chime (A5 -> E6)."""
    dur = 0.50
    out = np.zeros(int(dur * SR), dtype=np.float32)
    add_linear(out, 0, synth_celesta(note_hz("A5"), 0.38, 0.75))
    add_linear(out, int(0.11 * SR), synth_celesta(note_hz("E6"), 0.38, 0.80))
    return soft_limit(out, 0.84)


def sfx_win() -> np.ndarray:
    """Short victorious cat-themed chord flourish (D F# A E)."""
    dur = 1.15
    out = np.zeros(int(dur * SR), dtype=np.float32)
    notes = [("D5", 0.00), ("F#5", 0.08), ("A5", 0.16), ("E6", 0.25), ("D6", 0.36)]
    for name, onset in notes:
        add_linear(out, int(onset * SR), synth_celesta(note_hz(name), 0.75, 0.75))
    add_linear(out, int(0.25 * SR), synth_harp(note_hz("D4"), 0.85, 0.55))
    return soft_limit(out, 0.86)


def sfx_island() -> np.ndarray:
    """Longer triumph."""
    dur = 2.20
    out = np.zeros(int(dur * SR), dtype=np.float32)
    seq = [
        ("D4", 0.00, 0.9), ("A4", 0.10, 0.9), ("D5", 0.20, 0.9),
        ("F#5", 0.32, 1.0), ("A5", 0.44, 1.0), ("E5", 0.58, 1.0),
        ("D6", 0.74, 1.35),
    ]
    for name, onset, d in seq:
        add_linear(out, int(onset * SR), synth_harp(note_hz(name), d, 0.72))
        add_linear(out, int(onset * SR), synth_celesta(note_hz(name), d, 0.55))
    add_linear(out, int(0.74 * SR), synth_pad_note(note_hz("D4"), 1.35, 0.40))
    return soft_limit(out, 0.86)


def sfx_prize() -> np.ndarray:
    """Sparkling bell."""
    dur = 0.85
    out = np.zeros(int(dur * SR), dtype=np.float32)
    for i, name in enumerate(["A5", "C#6", "E6", "A6"]):
        add_linear(out, int(i * 0.055 * SR), synth_celesta(note_hz(name), 0.65, 0.72))
    return soft_limit(out, 0.85)


def main() -> None:
    os.environ.setdefault("OMP_NUM_THREADS", "1")
    rng = np.random.default_rng(42)

    assets = {
        "nano_menu.ogg": compose_menu(rng),
        "nano_garden.ogg": compose_garden(),
        "nano_moon.ogg": compose_moon(),
        "nano_tap.ogg": sfx_tap(rng),
        "nano_mark.ogg": sfx_mark(rng),
        "nano_cat.ogg": sfx_cat(),
        "nano_miss.ogg": sfx_miss(),
        "nano_hint.ogg": sfx_hint(),
        "nano_win.ogg": sfx_win(),
        "nano_island.ogg": sfx_island(),
        "nano_prize.ogg": sfx_prize(),
    }

    for fname, audio in assets.items():
        # Reserve headroom for simultaneous cues. Leave wrapped music tails intact.
        if len(audio) == LOOP_SAMPLES:
            audio *= 0.50
        else:
            attack, release = int(0.002 * SR), int(0.014 * SR)
            audio[:attack] *= np.linspace(0, 1, attack)
            audio[-release:] *= np.linspace(1, 0, release)
            audio *= 0.40 if fname in ("nano_miss.ogg", "nano_cat.ogg") else 0.57
        write_ogg(OUT_DIR / fname, audio, quality="3")
        print(f"Wrote {OUT_DIR / fname} ({len(audio) / SR:.3f}s)")


if __name__ == "__main__":
    main()
