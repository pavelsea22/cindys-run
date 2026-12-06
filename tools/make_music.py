#!/usr/bin/env python3
"""Generates Cindy's Run's music with the same little chiptune synth.

- The theme: an original, bouncy loop written from scratch for this game (C major, 132 BPM,
  16 bars, A and B sections), so the project owns it outright.
- The funeral march: the first two bars of the melody of Chopin's Funeral March (Piano Sonata
  No. 2, 1839; public domain), arranged here for square and triangle waves. Plays once when
  a player falls, while their tombstone is up.

Re-run to regenerate after editing the notes below:

    python3 tools/make_music.py      # needs numpy and ffmpeg (brew install ffmpeg)

Output: game/audio/cindys_theme.ogg (loops seamlessly), game/audio/funeral_march.ogg (plays once).
"""
import os
import subprocess
import tempfile
import wave

import numpy as np

RATE = 32000
BPM = 132
EIGHTH = 60.0 / BPM / 2  # seconds
BARS = 16
LENGTH = int(round(BARS * 8 * EIGHTH * RATE))

NOTE = {n: i for i, n in enumerate(["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"])}


def midi(name: str) -> int:
    """'E5' -> 76."""
    return 12 * (int(name[-1]) + 1) + NOTE[name[:-1]]


def freq(m: int) -> float:
    return 440.0 * 2 ** ((m - 69) / 12)


# Lead melody, one bar per line, eight eighth notes per bar; "-" is a rest.
MELODY = """
E5 G5 C6 G5 E5 G5 C6 -
A5 - E5 - C5 E5 A5 -
F5 A5 C6 A5 F5 A5 C6 D6
B5 - G5 - D5 - G5 -
E5 G5 C6 G5 E5 G5 C6 E6
D6 C6 A5 - E5 - A5 -
F5 A5 C6 - D5 G5 B5 -
C6 - G5 - C5 - - -
A5 - A5 C6 - A5 G5 F5
G5 - G5 B5 - G5 F5 D5
E5 - E5 G5 - B5 G5 E5
A5 - - C6 B5 A5 G5 E5
F5 - F5 A5 C6 A5 F5 A5
G5 - B5 - D6 - B5 -
D6 C6 A5 F5 D5 G5 B5 D6
C6 - E6 - C6 - - -
"""

# Chord roots per bar; "F G" splits the bar in half.
CHORDS = ["C", "A", "F", "G", "C", "A", "F G", "C",
          "F", "G", "E", "A", "F", "G", "D G", "C"]


def envelope(n: int, attack: float, decay_to: float, release: float) -> np.ndarray:
    t = np.arange(n) / RATE
    env = np.minimum(1.0, t / attack) * (decay_to + (1 - decay_to) * np.exp(-t * 18))
    tail = int(release * RATE)
    if tail and n > tail:
        env[-tail:] *= np.linspace(1, 0, tail)
    return env


def square(f: float, n: int, duty: float = 0.25) -> np.ndarray:
    phase = (np.arange(n) * f / RATE) % 1.0
    return np.where(phase < duty, 1.0, -1.0)


def triangle(f: float, n: int) -> np.ndarray:
    phase = (np.arange(n) * f / RATE) % 1.0
    return 4 * np.abs(phase - 0.5) - 1


def add(buf: np.ndarray, start_s: float, sound: np.ndarray, wrap: bool = True) -> None:
    """Mixes a sound in. With wrap, anything past the end wraps to the start, so a loop is
    seamless; without it, the buffer must be long enough."""
    start = int(round(start_s * RATE))
    idx = start + np.arange(len(sound))
    if wrap:
        idx %= len(buf)
    np.add.at(buf, idx, sound)


def render() -> np.ndarray:
    buf = np.zeros(LENGTH)
    rng = np.random.default_rng(7)

    # Lead: staccato 25% square wave.
    for bar, line in enumerate(MELODY.strip().splitlines()):
        for i, tok in enumerate(line.split()):
            if tok == "-":
                continue
            n = int(EIGHTH * 0.72 * RATE)
            tone = square(freq(midi(tok)), n) * envelope(n, 0.004, 0.55, 0.02)
            add(buf, (bar * 8 + i) * EIGHTH, 0.16 * tone)

    # Bass: "oom-pah" triangle, root then octave, on every eighth.
    for bar, chord in enumerate(CHORDS):
        roots = chord.split()
        for i in range(8):
            root = roots[0] if len(roots) == 1 or i < 4 else roots[1]
            m = midi(root + "2") + (12 if i % 2 else 0)
            n = int(EIGHTH * 0.85 * RATE)
            add(buf, (bar * 8 + i) * EIGHTH, 0.28 * triangle(freq(m), n) * envelope(n, 0.003, 0.7, 0.03))

    # Drums: kick on 1 and 3, snare on 2 and 4, soft hi-hat on every eighth.
    kick_n = int(0.14 * RATE)
    t = np.arange(kick_n) / RATE
    kick = np.sin(2 * np.pi * np.cumsum(150 * np.exp(-t * 25) + 45) / RATE) * np.exp(-t * 22)
    snare_n = int(0.12 * RATE)
    ts = np.arange(snare_n) / RATE
    snare = (rng.uniform(-1, 1, snare_n) * 0.7 + np.sin(2 * np.pi * 190 * ts) * 0.3) * np.exp(-ts * 30)
    hat_n = int(0.035 * RATE)
    hat = np.diff(rng.uniform(-1, 1, hat_n + 1)) * np.exp(-np.arange(hat_n) / RATE * 90)
    for beat in range(BARS * 4):
        at = beat * 2 * EIGHTH
        add(buf, at, (0.45 if beat % 2 == 0 else 0.0) * kick)
        add(buf, at, (0.22 if beat % 2 == 1 else 0.0) * snare)
        add(buf, at, 0.05 * hat)
        add(buf, at + EIGHTH, 0.035 * hat)

    return buf / np.max(np.abs(buf)) * 0.89  # about -1 dBFS peak


# --- Funeral march (Chopin, 1839) -----------------------------------------------------------

MARCH_BPM = 100
SIXTEENTH = 60.0 / MARCH_BPM / 4  # seconds
MARCH_BARS = 2
# Melody as (note, length in sixteenths): "dum, da-dum, dum | dum-da dum-da dum-da dum".
MARCH_MELODY = [
    ("A#4", 4), ("A#4", 3), ("A#4", 1), ("A#4", 8),
    ("C#5", 3), ("C5", 1), ("C5", 3), ("A#4", 1), ("A#4", 3), ("A4", 1), ("A#4", 4),
]
# Left hand, one chord per beat over a low B-flat: B-flat minor, then G-flat over B-flat.
MARCH_CHORDS = [["C#4", "F4"], ["C#4", "F#4"]]
MARCH_TAIL = 1.2  # seconds for the last note and chord to ring out


def render_march() -> np.ndarray:
    beats = MARCH_BARS * 4
    buf = np.zeros(int(round((beats * 4 * SIXTEENTH + MARCH_TAIL) * RATE)))
    beat = 4 * SIXTEENTH

    # Lead: a fuller 50% square, held (legato), with a slow vibrato on long notes.
    at = 0.0
    for name, length in MARCH_MELODY:
        if length == 0:
            continue
        last = at + length * SIXTEENTH >= beats * beat - 1e-9
        dur = length * SIXTEENTH * (0.92 if not last else 1.0) + (MARCH_TAIL * 0.8 if last else 0.0)
        n = int(dur * RATE)
        t = np.arange(n) / RATE
        f = freq(midi(name)) * (1 + 0.006 * np.sin(2 * np.pi * 5.0 * t) * np.minimum(1.0, t / 0.4))
        phase = np.cumsum(f) / RATE % 1.0
        tone = np.where(phase < 0.5, 1.0, -1.0) * envelope(n, 0.01, 0.75, 0.06 if not last else 0.5)
        add(buf, at, 0.15 * tone, wrap=False)
        at += length * SIXTEENTH

    # Left hand: low triangle B-flat and a soft square chord on every beat; a muffled drum.
    drum_n = int(0.35 * RATE)
    td = np.arange(drum_n) / RATE
    drum = np.sin(2 * np.pi * np.cumsum(70 * np.exp(-td * 12) + 48) / RATE) * np.exp(-td * 9)
    for b in range(beats):
        last = b == beats - 1
        dur = beat * 0.9 + (MARCH_TAIL if last else 0.0)
        n = int(dur * RATE)
        add(buf, b * beat, 0.32 * triangle(freq(midi("A#1")), n) * envelope(n, 0.005, 0.8, 0.1 if not last else 0.6), wrap=False)
        for name in MARCH_CHORDS[b % 2]:
            add(buf, b * beat, 0.05 * square(freq(midi(name)), n, 0.125) * envelope(n, 0.01, 0.6, 0.1 if not last else 0.6), wrap=False)
        add(buf, b * beat, (0.4 if b % 2 == 0 else 0.25) * drum, wrap=False)

    return buf / np.max(np.abs(buf)) * 0.89


def write_ogg(samples: np.ndarray, out: str) -> None:
    pcm = (samples * 32767).astype(np.int16)
    with tempfile.TemporaryDirectory() as tmp:
        wav_path = os.path.join(tmp, "music.wav")
        with wave.open(wav_path, "wb") as w:
            w.setnchannels(1)
            w.setsampwidth(2)
            w.setframerate(RATE)
            w.writeframes(pcm.tobytes())
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav_path,
                        "-c:a", "libvorbis", "-q:a", "4", out], check=True)
    print(f"{out}: {len(samples) / RATE:.1f} s, {os.path.getsize(out) // 1024} KB")


def main() -> None:
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    audio = os.path.join(root, "game", "audio")
    os.makedirs(audio, exist_ok=True)
    write_ogg(render(), os.path.join(audio, "cindys_theme.ogg"))
    write_ogg(render_march(), os.path.join(audio, "funeral_march.ogg"))


if __name__ == "__main__":
    main()
