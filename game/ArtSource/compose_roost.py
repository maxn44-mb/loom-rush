"""The sanctuary shift bell and its smaller partner one floor below."""
import array
import math
from pathlib import Path
import wave

RATE = 22_050
DEST = Path(__file__).resolve().parents[1] / "App/Media/Audio"


def strike(name, pitch, gain, reflected):
    samples = array.array("h")

    def resonances(t):
        if t <= 0:
            return 0.0
        return min(1.0, t * 230) * sum(
            amplitude * math.exp(-decay * t) * math.sin(math.tau * pitch * ratio * t)
            for ratio, amplitude, decay in [(1, 1.0, 3.8), (2.39, 0.26, 7.5), (3.02, 0.12, 10.8)]
        )

    for frame in range(int(1.5 * RATE)):
        t = frame / RATE
        note = resonances(t) + reflected * resonances(t - 0.09)
        samples.append(round(32767 * gain * note * min(1.0, (1.5 - t) * 30)))
    with wave.open(str(DEST / (name + ".wav")), "wb") as out:
        out.setparams((1, 2, RATE, 0, "NONE", "not compressed"))
        out.writeframes(samples.tobytes())


if __name__ == "__main__":
    strike("roostBell", 523.25, 0.24, 0.09)
    strike("roostAnswer", 783.99, 0.115, 0.36)
