"""Compose the Loom Rush score and sound effects. Python standard library only."""
from array import array
from math import exp, pi, sin
from pathlib import Path
import random
import sys
import wave

RATE = 22050
TAU = 2 * pi
OUTPUT = Path(__file__).resolve().parents[1] / "App/Media/Audio"
OUTPUT.mkdir(parents=True, exist_ok=True)


def freq(midi_note):
    return 440 * 2 ** ((midi_note - 69) / 12)


class Tape:
    """Stereo additive mix with circular writes so note releases survive the loop."""
    def __init__(self, seconds, loop=False):
        self.count = round(RATE * seconds)
        self.l = array('f', [0]) * self.count
        self.r = array('f', [0]) * self.count
        self.loop = loop

    def put(self, index, samples, level, pan):
        lg = level * (1 - pan) ** 0.5
        rg = level * (1 + pan) ** 0.5
        for offset, value in enumerate(samples):
            target = index + offset
            if target >= self.count:
                if self.loop:
                    target %= self.count
                else:
                    break
            self.l[target] += lg * value
            self.r[target] += rg * value

    def tone(self, time, seconds, midi, voice, level, pan=0.0, glide=0.0):
        index = round(time * RATE)
        duration = round(seconds * RATE)
        hz = freq(midi)
        data = array('f')
        phase = 0.0
        # Keep attacks and endings continuous even for very short percussion.
        for frame in range(duration):
            t = frame / RATE
            p = frame / max(1, duration - 1)
            speed = hz * 2 ** (glide * p / 12)
            phase += TAU * speed / RATE
            edge = min(1., t / .007) * min(1., (1 - p) * seconds / .021)
            if voice == 'glass':
                val = sin(phase) * exp(-3.8 * p)
                val += .42 * sin(phase * 2.986) * exp(-8.5 * p)
                val += .15 * sin(phase * 5.03) * exp(-14 * p)
            elif voice == 'reed':
                val = (sin(phase + .018 * sin(t * 31))
                       + .24 * sin(phase * 2) + .10 * sin(phase * 3))
                val *= min(1., t / .055) * (.8 + .2 * exp(-10 * p)) * (1 - p ** 2)
            elif voice == 'pluck':
                val = sin(phase + .7 * exp(-9 * p) * sin(phase * 2)) * exp(-4 * p)
                val += .25 * sin(phase * 2) * exp(-7 * p)
            elif voice == 'bass':
                val = (sin(phase) + .33 * sin(phase * 2) + .10 * sin(phase * 3))
                val *= (1 - p) ** 1.4
            elif voice == 'brass':
                val = (sin(phase + 1.2 * exp(-3 * p) * sin(phase))
                       + .33 * sin(2.01 * phase)) * exp(-3.5 * p)
            else:
                raise ValueError(voice)
            data.append(val * edge)
        self.put(index, data, level, pan)
        if self.loop and voice in ('glass', 'reed', 'pluck'):
            self.put(index + int(.157 * RATE), data, level * .14, -pan)
            self.put(index + int(.279 * RATE), data, level * .065, pan)

    def tap(self, time, seconds, level, seed, kind, pan=0):
        rng = random.Random(seed)
        data = array('f')
        previous, low = 0., 0.
        phase = 0.
        for i in range(round(seconds * RATE)):
            t = i / RATE
            p = t / seconds
            noise = rng.uniform(-1., 1.)
            high = noise - previous
            previous = noise
            low = .86 * low + .14 * noise
            if kind == 'leather':
                phase += TAU * (47 + 84 * exp(-t * 35)) / RATE
                val = .85 * sin(phase) * exp(-5.5 * p) + .35 * low * exp(-13 * p)
            elif kind == 'brush':
                val = (.55 * high + .1 * noise) * exp(-6.0 * p)
            elif kind == 'bolt':
                val = sin(TAU * 318 * t + 1.1 * sin(TAU * 901 * t))
                val = .43 * val * exp(-8.0 * p) + .27 * noise * exp(-16 * p)
            else:
                val = .75 * low * exp(-4.6 * p) + .2 * high * exp(-11 * p)
            data.append(val * min(1., t / .003) * min(1., (1 - p) * 20))
        self.put(round(time * RATE), data, level, pan)

    def save(self, path, peak, stereo):
        maximum = max(max(map(abs, self.l)), max(map(abs, self.r)), .001)
        left = array('h')
        for i in range(self.count):
            if stereo:
                left.extend([int(self.l[i] * peak * 32767 / maximum),
                             int(self.r[i] * peak * 32767 / maximum)])
            else:
                left.append(int((self.l[i] + self.r[i]) * .5 * peak * 32767 / maximum))
        if sys.byteorder != 'little':
            left.byteswap()
        with wave.open(str(path), 'wb') as f:
            f.setparams((2 if stereo else 1, 2, RATE, self.count, 'NONE', 'PCM'))
            f.writeframes(left.tobytes())


# The two eight-bar phrases share the same four-note pickup. Their answers
# diverge in the second half, then resolve into the opening on the next loop.
MELODY = [
    [(0.5, 69, .69), (1.5, 72, .36), (2, 76, 1.3)],
    [(.5, 74, .69), (1.5, 72, .4), (2.25, 69, 1.1)],
    [(0, 67, .78), (1, 69, .77), (2.5, 72, .9)],
    [(.5, 71, 1.23), (2.5, 67, .7)],
    [(.5, 69, .69), (1.5, 72, .36), (2, 76, .68), (3.25, 79, .48)],
    [(0, 77, 1.), (1.5, 74, .75), (3, 72, .61)],
    [(.5, 71, .77), (1.5, 69, .48), (2.5, 67, .98)],
    [(.25, 68, 1.38), (3.25, 64, .47)],
]
HARMONY = [(45, [57, 60, 64, 71]), (50, [57, 62, 65, 69]),
           (41, [57, 60, 64, 65]), (43, [55, 59, 62, 67]),
           (45, [57, 60, 64, 67]), (38, [53, 57, 60, 65]),
           (43, [55, 59, 62, 69]), (40, [56, 59, 62, 64])]


def workshop():
    b = 60 / 106
    tape = Tape(16 * 4 * b, True)
    for bar in range(16):
        root, chord = HARMONY[bar % 8]
        start = bar * 4 * b
        for beat, note, length in MELODY[bar % 8]:
            n = note + (12 if bar in [12, 13] and beat >= 2 else 0)
            tape.tone(start + beat * b, (length + .15) * b, n, 'reed', .127, -.17)
            if bar >= 8 and beat < 2:
                tape.tone(start + beat * b, .55, n + 12, 'glass', .036, .33)
        for i, n in enumerate([chord[1], chord[3], chord[2], chord[0]]):
            t = [.0, .76, 1.75, 3.25][i]
            tape.tone(start + t * b, .63, n + 12, 'pluck', [.1, .065, .087, .07][i], .30)
        for beat, note, length, strength in [(0, root, 1.32, .23), (1.73, root+7, .41, .15),
                                              (2.5, root+12, .53, .16), (3.48, root+7, .38, .115)]:
            tape.tone(start + beat*b, length*b, note, 'bass', strength, -.03)
        for half in range(8):
            tape.tap(start + (half*.5 + (.045 if half % 2 else 0)) * b,
                     .11, .086 if half in (2,6) else .035, bar*8+half, 'brush', -.43)
        for beat in (0, 2.5):
            tape.tap(start+beat*b, .16, .16, bar, 'leather')
        for beat in (1, 3):
            tape.tap(start+beat*b, .13, .13, bar, 'bolt', .24)
        if bar % 4 == 3:
            tape.tone(start+3.5*b, .6*b, chord[-1]+19, 'glass', .10, .48)
    return tape


def effects(only=None):
    # time, duration, MIDI pitch, resonator, amplitude, pitch glide (semitones)
    score = {
        'jump': (.19, [(0,.12,61,'pluck',.8,8),(.045,.11,72,'reed',.30,5)], []),
        'land': (.15, [(0,.06,40,'bass',.3,-3)], [(0,.13,.9,'stone')]),
        'attack': (.12, [(0,.09,73,'brass',.42,-15)], [(0,.07,.38,'brush')]),
        'hurt': (.39, [(0,.19,57,'brass',.85,-10),(.07,.25,44,'bass',.82,-6)], [(0,.12,.38,'stone')]),
        'defeat': (.32, [(0,.12,64,'pluck',.9,-5),(.065,.2,75,'glass',.62,4)], [(0,.14,.55,'bolt')]),
        'coin': (.34, [(0,.22,83,'glass',.8,0),(.045,.25,90,'glass',.5,0)], []),
        'reward': (.83, [(i*.085,.45,n,'glass',.9-i*.09,0) for i,n in enumerate((69,73,76,83))], []),
        'upgrade': (.72, [(i*.085,.43,n,'pluck',.83,0) for i,n in enumerate((64,71,76,78))], [(.19,.22,.28,'brush')]),
        'room': (.6, [(0,.33,57,'brass',.76,0),(.15,.42,69,'glass',.70,0)], [(0,.12,.85,'bolt')]),
        'boss': (.72, [(0,.59,38,'brass',.85,0),(.065,.57,56,'glass',.31,0)], [(0,.18,.62,'leather')]),
        'victory': (.93, [(0,.29,56,'brass',.66,-.35),(.17,.30,57,'pluck',.55,0),(.43,.49,74,'glass',.66,0)], [(0,.15,.65,'leather')]),
        'death': (1.16, [(0,.5,74,'reed',.60,-1),(.18,.45,69,'glass',.82,0),(.43,.65,57,'pluck',.88,-1)], [(0,.25,.42,'brush')]),
        'menu': (.16, [(0,.13,70,'pluck',.85,4)], []),
        'stomp': (.34, [(0,.15,46,'bass',.92,-10),(.07,.16,66,'glass',.49,7)], [(0,.16,.9,'leather')]),
        # A wingstroke ends on a low mechanical catch. The return stroke rings up
        # a fifth, so the player can hear whether a projectile was caught.
        'rush': (.21, [(0,.112,59,'reed',.72,-14),(.082,.09,42,'pluck',.44,-5)],
                 [(0,.13,.48,'brush'),(.083,.09,.40,'leather')]),
        'rushReady': (.185, [(0,.085,78,'pluck',.42,0),(.046,.134,85,'glass',.54,0)], []),
        'parry': (.42, [(0,.10,80,'brass',.50,3),(.025,.26,81,'glass',.71,0),
                        (.087,.30,88,'glass',.60,0)], [(0,.055,.55,'bolt')]),
        # The same damaged bell announces three distinct patterns. The warning
        # ends before the attack, including the boss's shorter second phase.
        'bellAim': (.39, [(0,.34,66,'glass',.83,0)], [(0,.065,.50,'bolt')]),
        'bellSweep': (.53, [(0,.22,43,'brass',.84,-1),(.22,.28,43,'brass',.78,-1)],
                      [(0,.13,.32,'leather'),(.22,.13,.32,'leather')]),
        'bellRing': (.63, [(0,.23,57,'glass',.72,0),(.15,.25,64,'glass',.69,0),
                          (.30,.32,69,'glass',.75,0)], []),
    }
    # Lamps sound in the order reached, even when the player reverses route.
    for name, note in [('lampOne', 69), ('lampTwo', 73), ('lampThree', 76)]:
        notes = [(0,.36,note,'glass',.82,0),(.012,.25,note-12,'pluck',.38,0)]
        if name == 'lampThree':
            notes.extend([(.085,.37,81,'glass',.46,0),(.095,.43,69,'reed',.25,0)])
        score[name] = (.56, notes, [(0,.06,.22,'bolt')])
    peaks = {'land':.34, 'attack':.36, 'jump':.48, 'coin':.50, 'menu':.43, 'rush':.51, 'rushReady':.32}
    for name, (duration, notes, taps) in score.items():
        if only is not None and name not in only:
            continue
        tape = Tape(duration)
        for time, length, note, voice, level, glide in notes:
            tape.tone(time, length, note, voice, level, glide=glide)
        for time, length, level, kind in taps:
            tape.tap(time, length, level, len(name)*53, kind)
        tape.save(OUTPUT / (name+'.wav'), peaks.get(name, .68), False)


if __name__ == '__main__':
    effects()
    workshop().save(OUTPUT / 'clockglass.wav', .74, True)
    from compose_belfry import render
    render(chamber=False)
