"""Five small panes answering the firefly at the instant its feet meet the glass."""
from math import sin, tau, exp
from pathlib import Path
from array import array
import wave

RATE = 22050
OUT = Path(__file__).resolve().parents[1] / 'App/Media/Audio'
# The home tune's open D/A catches in the five differently cut panes.
NOTES = [('Works', 659.25, 2.58), ('Royal', 783.99, 2.17), ('Rooftops', 880.0, 2.84),
         ('Clouds', 987.77, 2.02), ('Dungeons', 587.33, 2.66)]

for name, note, overtone in NOTES:
    duration=.54
    data=array('h')
    for i in range(int(RATE*duration)):
        t=i/RATE
        onset=1-exp(-t*360)
        body=(.64*exp(-t*8.6)*sin(tau*note*t)
              +.29*exp(-t*20)*sin(tau*note*overtone*t)
              +.11*exp(-t*32)*sin(tau*note*3.72*t))
        data.append(round(32767*.57*onset*body*min(1,(duration-t)*50)))
    with wave.open(str(OUT/f'pane{name}.wav'),'wb') as f:
        f.setparams((1,2,RATE,0,'NONE','not compressed'))
        f.writeframes(data.tobytes())
