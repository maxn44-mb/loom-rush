"""Compose Lantern Margins, five chamber cues and seven gestures. No sample libraries."""
from pathlib import Path
from tempfile import TemporaryDirectory
import subprocess
import sys
sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from compose import OUTPUT, Tape

# The flute leans on the second degree; the celesta answers with its inversion.
# At the restored window the same score acquires a high, off-beat string part.
PHRASE = ((0, 2, 7), (9, 7), (5, 2, 0), (4,), (7, 9, 12), (10, 7), (2, 5, 4), (2, 0))
BASS = (0, -5, -2, -7, -3, -8, -5, -7)

def picture(name, bar, root, restored=False, chase=False):
    tape = Tape(bar * 8, True)
    for i, pitches in enumerate(PHRASE):
        start = i * bar
        bass = root - 24 + BASS[i]
        tape.tone(start, bar * .76, bass, 'bass', .23, -.2)
        tape.tone(start + bar * .44, bar * .49, bass + 7, 'reed', .075, .33)
        for k, interval in enumerate(pitches):
            onset = start + bar * (.08, .43, .68)[k]
            tape.tone(onset, bar * (.48 if len(pitches) < 3 else .28),
                      root + interval, 'reed', .13, -.28)
            tape.tone(onset + .08, bar * .5, root + interval + 12, 'glass', .058, .42)
        if i % 2 == 0 or restored or chase:
            for k, step in enumerate((0, 7, 14)):
                tape.tone(start + (.24 + .25*k)*bar, bar*.22, bass+12+step, 'pluck', .115, .15)
        if chase:
            for k in range(3):
                tape.tap(start + bar*k/3, .12, .053 if k else .11, 701+i*3+k, 'brush', -.4)
        if restored and i >= 2:
            tape.tone(start+bar*.22, bar*.67, root+12+pitches[-1], 'reed', .044, .5)
    save(tape, name, .50)

def save(tape, name, strength):
    with TemporaryDirectory() as scratch:
        wav = Path(scratch) / "cue.wav"
        tape.save(wav, strength, True)
        subprocess.run(["afconvert", "-f", "m4af", "-d", "aac ", "-b", "64000", str(wav),
                        str(OUTPUT / ("cel_" + name + ".m4a"))], check=True)

if __name__ == "__main__":
    picture("last-window", 3.75, 65)
    picture("last-window-in-bloom", 3.75, 65, restored=True)
    picture("clockglass", 1.95, 67, chase=True)
    from compose_belfry import render
    render(chamber=True)
    goodbye = Tape(3.0)
    for when, pitch, length in ((0, 74, .7), (.38, 69, 1.3), (.95, 65, 1.85)):
        goodbye.tone(when, length, pitch, 'glass', .52)
        goodbye.tone(when+.06, length, pitch-12, 'reed', .17, -.2)
    save(goodbye, "returning-spark", .43)
    for name, pitch, glide, timbre, length in (
        ('jump', 67, 6, 'reed', .19), ('rush', 74, -12, 'reed', .23),
        ('land', 43, -2, 'pluck', .14), ('attack', 80, -7, 'pluck', .13),
        ('hurt', 57, -4, 'brass', .25), ('coin', 83, 0, 'glass', .36),
        ('menu', 72, 0, 'pluck', .18)):
        cue = Tape(length+.08)
        cue.tone(0, length, pitch, timbre, .5, glide=glide)
        if name == 'coin':
            cue.tone(.075, length*.8, pitch+5, 'glass', .23)
        if name in ('land', 'rush', 'attack'):
            cue.tap(0, length*.8, .12, 618, 'brush')
        cue.save(OUTPUT / ("cel_" + name + ".wav"), .27, False)
