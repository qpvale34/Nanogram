"""Render Nanodoku's twelve voices and paired placement sounds. Requires numpy and ffmpeg."""
from pathlib import Path
import subprocess

import numpy as np

RATE = 32000
TAU = 2 * np.pi
RAW = Path(__file__).resolve().parents[1] / "android/app/src/main/res/raw"
# Duration, melodic contour (Hz), vocal tract scale, trill, bell note, interval.
VOICES = [
    # Misket: quick questioning rise
    (.51, [435, 525, 673, 690, 647, 572, 506, 552], 1.11, .05, 659, 1.50),
    # Bulut: breathy fall
    (.70, [370, 445, 535, 537, 495, 442, 381, 318], .97, .04, 523, 2.00),
    # Tarçın: low rolling chirrup
    (.54, [270, 318, 330, 437, 467, 415, 350, 276], .88, .31, 392, 1.25),
    # Boncuk: two short squeaks
    (.49, [506, 676, 601, 530, 570, 772, 733, 602], 1.17, .03, 784, 1.33),
    # Luna: sustained, lilting glide
    (.78, [340, 415, 516, 580, 550, 515, 539, 443], 1.04, .08, 587, 1.67),
    # Sultan: rich, resonant purr
    (.67, [246, 290, 348, 359, 342, 313, 280, 222], .78, .20, 330, 1.50),
    # Mocha: bright, bouncy chirp
    (.38, [690, 810, 740, 890, 960, 870, 780], .72, .06, 520, 1.15),
    # Şimşek: warm, gentle trill
    (.56, [340, 395, 430, 410, 380, 425, 360], .86, .12, 360, 1.40),
    # Vanilya: playful double-mew
    (.44, [520, 610, 480, 590, 670, 540, 490], .76, .08, 460, 1.22),
    # Benek: sleepy, soft sigh-mew
    (.72, [260, 310, 295, 270, 245, 220], .94, .18, 290, 1.65),
    # Pus: sweet, melodic lilting mew
    (.52, [440, 515, 585, 620, 570, 510, 465], .80, .10, 430, 1.30),
    # Sakura: eager, high-energy squeak
    (.34, [760, 845, 920, 990, 910, 830], .68, .05, 560, 1.10),
]


def voice(index, short):
    length, notes, tract, trill, root, interval = VOICES[index]
    duration = length * .45 if short else length
    t = np.arange(round((duration + (.19 if short else .04)) * RATE)) / RATE
    x = t / duration
    rng = np.random.default_rng(51 + index)
    # Continuous phase glides with slight vibrato and irregular glottal pulses.
    pitch = np.interp(x, np.linspace(0, 1, len(notes)), notes)
    pitch *= (1.06 if short else 1) + .016 * np.sin(TAU * (7 + index * .6) * t)
    phase = TAU * np.cumsum(pitch + rng.normal(0, 6, t.size)) / RATE
    mouth = np.interp(x, [0, .15, .38, .68, 1], [0, .32, 1, .76, .04])
    f1 = (410 + 730 * mouth) * tract
    f2 = np.interp(x, [0, .21, .48, .86], [1300, 2950, 2080, 990]) * tract
    sound = np.zeros_like(t)
    for k in range(1, 15):
        hz = k * pitch
        amp = (.25 + 1.1 * np.exp(-((hz - f1) / 480) ** 2)
               + .74 * np.exp(-((hz - f2) / 610) ** 2)
               + .33 * np.exp(-((hz - 3750 * tract) / 800) ** 2))
        sound += amp * np.sin(k * phase + .12 * k) / k ** 1.08
    sound = np.tanh(sound * 1.18) + rng.normal(0, .016, t.size)
    sound *= 1 - trill * (.5 + .5 * np.cos(TAU * 24 * t))
    if index == 3:
        sound *= 1 - .96 * np.exp(-((x - .44) / .09) ** 2)
    envelope = np.interp(x, [0, .08, .30, .54, .80, 1], [0, .42, 1, .90, .53, 0])
    sound *= envelope
    if short:
        # Two soft mallet notes: immediate tactile attack and a rising answer.
        sound *= .39
        for delay, hz, gain in [(0, root, .55), (.086, root * interval, .36)]:
            u = np.maximum(0, t - delay)
            body = np.sin(TAU * hz * u) + .22 * np.sin(TAU * hz * 2.01 * u)
            sound += gain * body * (1 - np.exp(-640 * u)) * np.exp(-15 * u)
    sound *= np.clip((t[-1] - t) / .024, 0, 1)
    rms = np.sqrt(np.mean(sound ** 2))
    return sound * min(.78 / abs(sound).max(), (.123 if short else .143) / rms)


if __name__ == "__main__":
    import sys
    ids = [int(a) for a in sys.argv[1:]] if len(sys.argv) > 1 else list(range(len(VOICES)))
    for i in ids:
        for kind in ("voice", "place"):
            pcm = voice(i, kind == "place")
            subprocess.run([
                "ffmpeg", "-loglevel", "error", "-y", "-f", "f32le", "-ar", str(RATE),
                "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "5",
                str(RAW / f"nano_{kind}_{i}.ogg"),
            ], input=pcm.astype("<f4").tobytes(), check=True)
