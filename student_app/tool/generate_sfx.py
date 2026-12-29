#!/usr/bin/env python3
"""Synthesize Mothakira's answer and session-complete cues.

All four cues are built from one bell voice (stacked sine partials with
exponential decays) so they feel like one family: a bright rising fifth for a
right answer, a soft falling third for a wrong one, a single quiet tick when an
open answer is merely saved, and an ascending bloom for finishing.

Nothing is sampled or downloaded; every byte is generated here.

Usage: python tool/generate_sfx.py
Writes 44.1 kHz mono 16-bit WAV files to assets/audio/sfx/.
"""

from __future__ import annotations

import math
import os
import wave

import numpy as np

SAMPLE_RATE = 44100

# (frequency ratio, amplitude, decay seconds) — a struck bell with an
# inharmonic shimmer partial, not a pure sine beep.
BELL = (
    (1.00, 1.00, 0.62),
    (2.00, 0.26, 0.38),
    (2.76, 0.13, 0.24),
    (4.07, 0.06, 0.14),
)

OUT_DIR = os.path.join(
    os.path.dirname(os.path.dirname(os.path.abspath(__file__))),
    "assets",
    "audio",
    "sfx",
)


def ring(freq: float, duration: float, decay_scale: float = 1.0) -> np.ndarray:
    """One struck note: 4 ms attack, exponential tail, no click at the edge."""
    count = int(SAMPLE_RATE * duration)
    t = np.arange(count) / SAMPLE_RATE
    phase = 2.0 * math.pi * freq * t
    tone = np.zeros(count)
    for ratio, amplitude, decay in BELL:
        envelope = np.exp(-t / (decay * decay_scale))
        tone += amplitude * envelope * np.sin(phase * ratio)
    attack = np.minimum(1.0, t / 0.004)
    return tone * attack


def mix(events: list[tuple[float, np.ndarray]], total: float) -> np.ndarray:
    """Sum notes at their offsets into one buffer of `total` seconds."""
    buffer = np.zeros(int(SAMPLE_RATE * total))
    for offset, note in events:
        start = int(SAMPLE_RATE * offset)
        end = min(start + note.size, buffer.size)
        buffer[start:end] += note[: end - start]
    return buffer


def finish(buffer: np.ndarray, peak: float) -> np.ndarray:
    """Normalize to a fixed peak, then fade the last 30 ms so nothing clicks."""
    top = float(np.max(np.abs(buffer)))
    if top > 0:
        buffer = buffer * (peak / top)
    fade = min(int(SAMPLE_RATE * 0.03), buffer.size)
    buffer[-fade:] *= np.linspace(1.0, 0.0, fade)
    return buffer


def write(name: str, buffer: np.ndarray) -> None:
    os.makedirs(OUT_DIR, exist_ok=True)
    path = os.path.join(OUT_DIR, name)
    samples = np.clip(buffer, -1.0, 1.0)
    pcm = (samples * 32767.0).astype("<i2")
    with wave.open(path, "wb") as handle:
        handle.setnchannels(1)
        handle.setsampwidth(2)
        handle.setframerate(SAMPLE_RATE)
        handle.writeframes(pcm.tobytes())
    peak_db = 20 * math.log10(max(float(np.max(np.abs(samples))), 1e-9))
    print(f"{name}: {len(samples) / SAMPLE_RATE:.2f}s peak {peak_db:+.1f} dBFS")


def correct() -> np.ndarray:
    """Rising fifth, E5 -> B5, bright but short."""
    events = [
        (0.000, ring(659.25, 0.90)),
        (0.085, ring(987.77, 0.75, decay_scale=0.85)),
    ]
    return finish(mix(events, 0.95), 0.42)


def incorrect() -> np.ndarray:
    """Falling third, G4 -> Eb4, quieter than the right-answer cue."""
    events = [
        (0.000, ring(392.00, 0.70, decay_scale=0.85)),
        (0.110, ring(311.13, 0.60, decay_scale=0.80)),
    ]
    return finish(mix(events, 0.72), 0.33)


def sent() -> np.ndarray:
    """A single soft tick: the answer was saved, no judgement yet."""
    return finish(mix([(0.0, ring(880.00, 0.18, decay_scale=0.28))], 0.20), 0.22)


def complete() -> np.ndarray:
    """Ascending C-major bloom with a small high sparkle at the top."""
    events = [
        (0.000, ring(523.25, 1.10)),
        (0.080, ring(659.25, 1.00)),
        (0.160, ring(783.99, 0.95)),
        (0.260, ring(1046.50, 1.10)),
        # Three tiny chimes answer the chord, each one quieter than the last.
        (0.520, ring(1567.98, 0.55, decay_scale=0.35)),
        (0.585, ring(1975.53, 0.45, decay_scale=0.30)),
        (0.650, ring(2637.02, 0.38, decay_scale=0.25)),
        (0.720, ring(3135.96, 0.30, decay_scale=0.20)),
    ]
    buffer = mix(events, 1.95)
    # A slow, low fifth under the tail gives the flourish a floor without
    # turning it into a chord progression.
    tail = ring(130.81, 1.20, decay_scale=1.6) * 0.18
    start = int(SAMPLE_RATE * 0.30)
    buffer[start : start + tail.size] += tail[: buffer.size - start]
    return finish(buffer, 0.48)


def main() -> None:
    write("answer_correct.wav", correct())
    write("answer_incorrect.wav", incorrect())
    write("answer_sent.wav", sent())
    write("session_complete.wav", complete())


if __name__ == "__main__":
    main()
