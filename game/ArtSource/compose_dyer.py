"""A tapped thimble, shuttle click and two sympathetic glass overtones for a purchase."""
import array
import math
from pathlib import Path
import random
import wave

rate = 22050
rng = random.Random(627)
samples = array.array('h')
for n in range(int(rate * 1.18)):
    t = n / rate
    mix = 0.0
    for onset, pitch, gain in [(0, 518.5, .19), (.095, 777.75, .16), (.205, 1037, .14)]:
        age = t - onset
        if age >= 0:
            attack = min(1.0, age * 185)
            mix += gain * attack * math.exp(-age * 6.2) * (math.sin(math.tau * pitch * age)
                     + .39 * math.sin(math.tau * pitch * 2.017 * age) * math.exp(-age * 10))
    mix += rng.uniform(-1, 1) * .045 * math.exp(-78 * t)
    samples.append(round(32767 * mix))
dest = Path(__file__).resolve().parents[1] / 'App/Media/Audio/dyerBell.wav'
with wave.open(str(dest), 'wb') as wav:
    wav.setparams((1, 2, rate, 0, 'NONE', 'not compressed'))
    wav.writeframes(samples.tobytes())
