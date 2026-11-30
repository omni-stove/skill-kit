# /// script
# requires-python = ">=3.10"
# dependencies = ["pedalboard>=0.9", "numpy>=1.24"]
# ///
"""Write the synthetic audio check.bats measures, with one known fault per check.

usage: fixture.py <dir>
Writes into <dir>, all 48 kHz 24-bit stereo and 20 s long:
  mix.wav   a second of silence, then kick + bass + noise with the bass out of phase
            between L and R, a full-scale run at 10 s and nothing else wrong
  ref.wav   the same parts with the bass in mono
  kick.wav  a 55 Hz kick every 0.5 s
  bass.wav  a 55 Hz bass held throughout
"""

import sys

import numpy as np
from pedalboard.io import AudioFile

out = sys.argv[1]
sr = 48000
t = np.arange(sr * 20) / sr
rng = np.random.default_rng(0)
kick = np.zeros_like(t)
for beat in np.arange(0, 20, 0.5):
    m = (t >= beat) & (t < beat + 0.25)
    tt = t[m] - beat
    kick[m] += np.sin(2 * np.pi * (55 + 120 * np.exp(-tt * 30)) * tt) * np.exp(-tt * 12)
bass = 0.5 * np.sin(2 * np.pi * 55 * t)
noise = rng.normal(0, 0.05, (2, t.size))

mix = np.vstack([0.4 * kick + bass + noise[0], 0.4 * kick - bass + noise[1]]) * 0.5
mix[:, :sr] = 0
mix[0, sr * 10:sr * 10 + 20] = 1.0
ref = np.vstack([0.4 * kick + 0.4 * bass + noise[0] * 2, 0.4 * kick + 0.4 * bass + noise[1] * 2]) * 0.5

for name, x in (("mix", mix), ("ref", ref), ("kick", np.vstack([kick, kick])), ("bass", np.vstack([bass, bass]))):
    with AudioFile(f"{out}/{name}.wav", "w", sr, 2, bit_depth=24) as f:
        f.write(x.astype(np.float32))
