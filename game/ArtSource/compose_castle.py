"""The Last Window, an original eight-bar nocturne for glass, bass flute and felted strings."""
from array import array
from math import pi, sin
from compose import Tape, RATE, TAU, OUTPUT, freq

BAR = 3.75
# One phrase spans the flight. The returning third introduces the player to the hall.
HARMONY = [(50,57),(46,53),(48,55),(45,52),(43,50),(46,53),(48,55),(50,57)]
PHRASE = [[(.35,69),(1.15,72)], [(0,65),(2.25,67)], [(.5,64),(1.2,67),(2.5,69)],
          [(.28,64)], [(0,65),(1.55,69),(2.1,74)], [(.25,72),(1.0,69)],
          [(.65,67),(2.0,64)], [(.15,62),(1.75,69)]]

def swell(tape, when, note, level, pan, duration):
    data=array('f')
    hz=freq(note)
    for i in range(round(duration*RATE)):
        t=i/RATE
        # Bowed harmonics emerge on the second half of the note.
        env=sin(pi*t/duration)**1.5
        phi=TAU*hz*t+.045*sin(TAU*3.6*t)
        data.append(env*(sin(phi)+.19*sin(2*phi)+.13*env*sin(3.004*phi)))
    tape.put(round(when*RATE),data,level,pan)

def window(restored):
    tape=Tape(BAR*8,True)
    for bar,(root,fifth) in enumerate(HARMONY):
        t=bar*BAR
        swell(tape,t+.1,root,.069,-.19,4.4)
        swell(tape,t+.82,fifth,.040,.36,3.6)
        # A distant breath through the empty gallery, with no percussive downbeat.
        tape.tap(t+.13,2.8,.020,871+bar,'stone',-.46 if bar%2 else .53)
        for beat,pitch in PHRASE[bar]:
            tape.tone(t+beat,1.9,pitch,'glass',.12,-.14)
            tape.tone(t+beat+.04,1.45,pitch-12,'pluck',.075,.26)
        if 3 <= bar <= 5 or restored:
            swell(tape,t+.46,root+19,.040,.32,3.7)
        if restored:
            for moment,note in [(0.7,root+12),(1.7,fifth+12),(2.7,root+24)]:
                tape.tone(t+moment,1.45,note,'pluck',.062,.4)
        if bar == 4:
            tape.tone(t+.17,3.5,74,'glass',.083,.5)
        if bar == 6:
            tape.tone(t+.28,3.3,79,'glass',.052,-.53)
    return tape

if __name__=='__main__':
    # A single drip has a short rising bubble and a quiet reflection. The window
    # responds with two sympathetic partials from the same D-minor phrase.
    drip = Tape(.64)
    drip.tone(0, .13, 71, 'pluck', .6, glide=9)
    drip.tone(.19, .24, 69, 'glass', .12)
    drip.tap(.02, .14, .13, 514, 'stone')
    drip.save(OUTPUT/'tarnDrop.wav', .16, False)
    call = Tape(1.5)
    call.tone(0, 1.43, 74, 'glass', .59)
    call.tone(.16, 1.18, 81, 'glass', .31)
    call.tone(.31, 1.01, 62, 'reed', .12)
    call.save(OUTPUT/'windowCall.wav', .26, False)

    for restored,file in [(False,'last-window'),(True,'last-window-in-bloom')]:
        window(restored).save(OUTPUT/(file+'.wav'),.57,True)
