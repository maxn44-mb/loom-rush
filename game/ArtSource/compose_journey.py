"""Score the four upper and lower castle chapters with the lamp works' own instruments."""
from dataclasses import dataclass
from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory

from compose import OUTPUT, Tape


@dataclass(frozen=True)
class Part:
    world: str
    beats: int
    bpm: int
    voices: tuple
    bass: tuple
    melody: tuple
    answers: tuple
    pulse: tuple


# MIDI pitches and beat positions. Each four-bar call has a separately written
# answer. The percussion accents carry the metre even in the guardian variation.
PARTS = (
    Part("royal", 3, 100, ("reed", "brass", "pluck"),
         (48, 45, 50, 43, 53, 50, 43, 43),
         ((0, 72, 1.25), (1.5, 76, .34), (2, 79, .78),
          (3, 81, 1.45), (5, 76, .72), (6, 77, 1.25), (7.5, 74, .85), (9, 71, 1.6)),
         ((0, 77, 1.4), (1.5, 81, .34), (2, 84, .8),
          (3, 81, .85), (4, 77, .8), (5.5, 74, .42), (6, 79, 1.45), (8, 74, .72), (9, 71, 1.9)),
         (0, 1.5, 2)),
    Part("rooftops", 6, 186, ("pluck", "reed", "brass"),
         (50, 48, 43, 45, 50, 53, 45, 45),
         ((.5, 69, .6), (1.5, 74, .75), (3.5, 77, 1.5), (6.5, 76, .65), (7.5, 72, 1.25),
          (10, 67, .8), (12.5, 71, .8), (14.5, 74, .8), (16, 79, 1.3), (19, 76, 1.2), (21.5, 73, .85)),
         ((0, 74, .9), (2, 77, .8), (3.5, 81, 1.6), (6.5, 79, 1.25), (9, 77, 1.5),
          (12.5, 76, .7), (14, 73, 1.4), (16.5, 69, .9), (19, 76, 1.1), (21.5, 73, .8)),
         (0, 2.5, 3, 5)),
    Part("clouds", 4, 77, ("glass", "reed", "pluck"),
         (53, 55, 50, 48, 46, 50, 55, 48),
         ((0, 77, 2.7), (3, 79, .75), (4.5, 83, 2.7), (8, 81, 2.25),
          (11, 77, 1.6), (13.5, 76, 1.35)),
         ((0, 77, 2.65), (3, 81, .75), (4.5, 84, 2.6), (8, 83, 2),
          (10.5, 79, 1.35), (12.5, 76, 2.5)),
         (0, 2, 3.5)),
    Part("dungeons", 5, 114, ("reed", "glass", "pluck"),
         (38, 39, 43, 45, 38, 46, 39, 45),
         ((0, 62, 1.7), (2.5, 63, .45), (3, 69, 1.1), (5, 67, 1.5),
          (8.5, 63, .7), (10, 62, 2.4), (13.5, 58, 1.1), (16, 61, 2.3)),
         ((0, 62, 1.7), (2.5, 65, .45), (3, 70, 1.2), (5, 69, 1.6), (8, 65, 1.4),
          (10.5, 63, 1.7), (13, 58, 1.25), (15.5, 61, 2.7)),
         (0, 2, 3, 4.5)),
)


def perform(part, guardian, chamber):
    beat = 60 / (part.bpm * (1.18 if guardian else 1))
    bar = part.beats * beat
    tape = Tape(8 * bar, loop=True)
    lead, reply, string = part.voices
    # The chamber switch swaps the orchestration while retaining the written cue.
    voice = lead if chamber else {"reed": "brass", "pluck": "glass", "glass": "reed"}[lead]
    for half, phrase in enumerate((part.melody, part.answers)):
        for onset, pitch, length in phrase:
            t = half * 4 * bar + onset * beat
            tape.tone(t, length * beat, pitch, voice, .18, -.23)
            if guardian:
                tape.tone(t + .5 * beat, min(.65, length) * beat, pitch - 12, reply, .09, .33)
            elif length > 1.4:
                tape.tone(t + .6 * beat, .8 * length * beat, pitch - 12, reply, .07, .3)
    for i, root in enumerate(part.bass):
        t = i * bar
        tape.tone(t, bar * .57, root, "bass", .21, -.08)
        tape.tone(t + bar * .6, bar * .33, root + 7, string, .095, .28)
        for index, offset in enumerate(part.pulse):
            if guardian or index % 2 == 0:
                tape.tap(t + offset * beat, min(.16, beat * .4), .095 if guardian else .045,
                         1600 + i * 11 + index, "leather" if index == 0 else "brush", .12)
            if guardian or part.world == "royal":
                tape.tone(t + offset * beat, .42 * beat, root + (7, 12, 14, 7)[index],
                          string, .09, .30)
    return tape


if __name__ == "__main__":
    with TemporaryDirectory() as directory:
        master = Path(directory) / "score.wav"
        for part in PARTS:
            for guardian in (False, True):
                for chamber in (False, True):
                    name = ("cel_" if chamber else "") + "journey-" + part.world + ("-guardian" if guardian else "")
                    perform(part, guardian, chamber).save(master, .48, True)
                    encoded = Path(directory) / (name + ".m4a")
                    subprocess.run(["afconvert", "-f", "m4af", "-d", "aac ", "-b", "80000",
                                    str(master), str(encoded)], check=True)
                    (OUTPUT / encoded.name).write_bytes(encoded.read_bytes())
                    print(name, flush=True)
