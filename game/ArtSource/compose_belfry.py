"""The Crooked Peal, a Bellkeeper suite for the Loom Rush synthesizer."""
from pathlib import Path
from tempfile import TemporaryDirectory
import subprocess

from compose import OUTPUT, Tape

EIGHTH = 2.60 / 12
# D minor. The bell's split overtone (D, Ab, A) keeps returning in different registers.
# Each tuple is onset in eighth notes, MIDI pitch, written duration in eighth notes.
CALL = [
    [(0, 62, 1.65), (2, 68, .55), (3, 69, 2.3)],
    [(1, 65, 1.45), (3, 64, .85), (4.5, 61, .9)],
    [(0, 62, 2.4), (3.5, 57, .7), (5, 60, .7)],
    [(0, 58, 2.4), (3, 57, 1.3)],
    [(0, 62, 1.6), (2, 68, .65), (3, 69, 1.1), (4.5, 72, 1)],
    [(0, 70, 1.9), (2.5, 65, 1), (4, 67, 1.4)],
    [(0, 64, 1.3), (2, 62, .7), (3, 61, 2)],
    [(0, 57, 2.1), (4, 60, .55), (5, 61, .65)],
]
ANSWER = [
    [(0, 65, 3.3), (4, 69, 1.5)], [(0, 72, 2.5), (3, 70, 2)],
    [(1, 67, 2.4), (4, 64, 1.5)], [(0, 62, 3.8)],
    [(0, 58, 1.6), (2, 64, .7), (3, 65, 2.5)],
    [(0, 67, 2), (2.5, 65, 1.2), (4.5, 62, 1)],
    [(0, 61, 2.8), (3, 64, 1.8)], [(0, 57, 3), (4.5, 61, 1)],
]
ROOTS = [38, 33, 34, 31, 38, 34, 33, 33]
BRIDGE = [41, 34, 36, 38, 34, 31, 33, 33]


def battle(chamber):
    tape = Tape(24 * 6 * EIGHTH, True)
    for bar in range(24):
        middle = 8 <= bar < 16
        i = bar % 8
        root = (BRIDGE if middle else ROOTS)[i]
        start = bar * 6 * EIGHTH
        def note(beat, length, pitch, voice, gain, pan):
            tape.tone(start + beat * EIGHTH, length * EIGHTH, pitch, voice, gain, pan)

        for beat, pitch, length in (ANSWER if middle else CALL)[i]:
            note(beat, length, pitch, 'reed' if chamber or middle else 'brass', .25, -.23)
            if bar >= 16 and i in (0, 2, 4, 6):
                note(beat + .04, length * .84, pitch - 12, 'brass' if chamber else 'reed', .115, .17)
        bass = [(0, 0, 2.1), (3, 7, 1.2)] if middle else [(0, 0, 1.41), (2, 12, .66), (3, 7, 1.36), (5, 0, .78)]
        for beat, interval, length in bass:
            note(beat, length, root + interval, 'bass', .29 if beat == 0 else .17, -.04)
        # Pizzicato answers the call. The middle passage opens into long parallel thirds.
        if middle:
            for beat, pitch, length in [(0, root + 19, 2.6), (3, root + 15, 2.2)]:
                note(beat + .12, length, pitch, 'reed', .105, .39)
        else:
            for beat, interval in [(1, 19), (3.75, 12), (4.5, 19)]:
                note(beat, .85, root + interval, 'pluck', .16 if chamber else .12, .37)
        for beat in ((0, 3) if middle else (0, 2.5, 3)):
            tape.tap(start + beat * EIGHTH, .16, .14 if chamber else .20, 17 * bar, 'leather', -.13)
        for beat in ((2, 5) if middle else (1, 3.5, 5)):
            tape.tap(start + beat * EIGHTH, .08, .044 if chamber else .064, int(38*bar+beat), 'brush', .42)
        if i in (3, 7):
            note(4.5, .95, root + 24, 'pluck' if chamber else 'glass', .075, .46)
    return tape


def entrance(chamber):
    tape = Tape(12 * EIGHTH)
    for onset, pitch, length, gain in [(0, 38, 4.7, .16), (3, 50, 3.3, .19),
            (6, 56, 2.4, .24), (8, 57, 2.4, .29), (10.5, 61, 1.2, .34)]:
        tape.tone(onset * EIGHTH, length * EIGHTH, pitch, 'reed' if chamber else 'brass', gain, -.21)
    for j, beat in enumerate([3, 6, 7.5, 9, 10, 10.75, 11.25]):
        tape.tone(beat * EIGHTH, .13, [50, 56, 57, 60, 57, 60, 61][j], 'pluck', .09 + j*.025, .32)
        tape.tap(beat * EIGHTH, .11, .04 + j*.018, 118+j, 'leather')
    return tape


def release(chamber):
    tape = Tape(9 * EIGHTH)
    for onset, pitch, length, gain in [(0, 56, 1.2, .31), (.8, 57, 1.35, .28),
            (2, 62, 5.6, .34), (2.5, 66, 4.6, .19), (3.5, 69, 4.8, .145)]:
        tape.tone(onset * EIGHTH, length * EIGHTH, pitch, 'reed' if chamber else 'pluck', gain, -.16)
    tape.tone(0, .46, 38, 'bass', .42)
    tape.tap(0, .22, .16, 41, 'leather')
    tape.tone(3.5*EIGHTH, 5*EIGHTH, 74, 'glass', .105, .38)
    return tape


def render(chamber):
    for name, composer, peak in [('bell-overture', entrance, .52), ('last-bell', battle, .56),
                                 ('bell-release', release, .53)]:
        tape = composer(chamber)
        if chamber:
            with TemporaryDirectory() as tmp:
                wav = Path(tmp) / (name + '.wav')
                tape.save(wav, peak, True)
                subprocess.run(['afconvert', '-f', 'm4af', '-d', 'aac ', '-b', '64000',
                                str(wav), str(OUTPUT / ('cel_' + name + '.m4a'))], check=True)
        else:
            tape.save(OUTPUT / (name + '.wav'), peak, True)


if __name__ == '__main__':
    render(False)
    render(True)
