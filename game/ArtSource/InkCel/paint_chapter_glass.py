"""Paint the twelve-light hanging glasses and register their thirteen light states.

One sitting, 112 × 120 model units. The hammered case, socket and figure stay
registered while each earned pane changes from cold glass to lit enamel.
"""
from math import cos, radians, sin
from pathlib import Path

from PIL import Image, ImageDraw

from cel_drawing import Cel, strip

ART = Path(__file__).resolve().parents[2] / 'App/Art/RoomArt'
INK, LEAD, GOLD, LIGHT = '#362e38', '#645550', '#b18a55', '#e3c999'
# Body shadow, feather-light face, resting pane, lamp glass, central panel.
GLASS = {
    'works': ('#485653', '#a2946d', '#6d8276', '#efc977', '#455d59'),
    'royal': ('#665364', '#c5a272', '#947883', '#f1ca82', '#6c5265'),
    'rooftops': ('#48616b', '#b89171', '#73858a', '#e9b478', '#46616c'),
    'clouds': ('#66788a', '#b4b8a1', '#94a9a8', '#f1d79b', '#627c87'),
    'dungeons': ('#494955', '#98937b', '#607779', '#e6b76c', '#465861'),
}
# Shoulder and lower profiles grow from the setting: rose, lancet, compass,
# scalloped cloud glass and the octagonal iron inspection hatch of the sluice.
PROFILES = {
    'works': 'M 56 12 C 64 19 77 11 84 24 Q 98 25 98 40 C 109 47 104 60 106 66 Q 103 79 95 84 Q 95 99 80 101 Q 68 109 56 114 Q 43 107 31 101 Q 17 98 17 85 Q 6 75 7 62 Q 7 49 14 40 Q 14 28 28 25 Q 38 13 48 18 Z',
    'royal': 'M 56 9 Q 61 20 72 22 L 72 17 Q 84 23 86 30 Q 99 35 99 49 Q 106 53 104 65 L 95 82 L 93 94 Q 76 96 68 103 L 56 115 L 43 103 Q 32 96 19 94 L 17 81 Q 8 72 8 60 Q 8 50 15 47 Q 15 36 26 31 Q 31 21 40 17 L 40 23 Q 50 20 56 9 Z',
    'rooftops': 'M 56 9 L 62 21 L 81 25 L 85 20 L 89 31 L 98 42 L 96 51 L 110 61 L 98 69 L 95 83 L 90 84 L 86 98 L 64 103 L 56 116 L 48 104 L 28 99 L 23 87 L 16 82 L 15 71 L 3 62 L 15 54 L 16 42 L 26 32 L 27 23 L 37 26 L 50 21 Z',
    'clouds': 'M 56 14 C 67 13 73 18 75 25 C 86 19 101 29 98 42 C 113 46 112 60 103 67 C 112 80 98 92 88 88 C 89 103 72 108 65 102 Q 59 107 56 115 Q 50 105 45 103 C 33 109 20 99 23 88 C 7 91 3 77 11 68 C 0 61 5 47 15 44 C 11 31 23 20 36 25 C 40 18 47 14 56 14 Z',
    'dungeons': 'M 38 18 L 72 17 L 91 29 L 102 46 L 103 78 L 91 95 L 70 106 L 62 105 L 56 114 L 49 106 L 37 105 L 18 93 L 9 77 L 10 46 L 20 29 Z',
}

def motif(c, name, enamel):
    # A little leaded picture. Leave a broad uninterrupted shape around it.
    if name == 'works':
        c.path('M 55 62 Q 42 43 30 46 Q 30 62 49 68 Q 35 64 38 73 Q 42 80 54 70 L 57 76 L 60 69 Q 72 78 77 71 Q 78 64 65 65 Q 79 60 83 47 Q 69 44 58 61 Z', enamel, INK, 1.8)
        c.path('M 55 68 Q 59 62 59 56 M 57 57 Q 53 51 51 53 M 59 55 Q 62 48 65 50',None,GOLD,1.7)
    elif name == 'royal':
        c.path('M 34 52 Q 39 55 46 64 L 54 42 Q 56 40 58 44 L 65 63 L 79 50 L 72 73 Q 57 79 39 73 Z', enamel,INK,2)
        c.path('M 39 71 Q 55 76 72 70 L 71 75 Q 54 81 40 75 Z',GOLD,INK,1.2)
        c.path('M 55 51 L 60 60 L 55 66 L 51 60 Z','#967275',INK,1.1)
    elif name == 'rooftops':
        c.path('M 33 58 L 42 49 L 43 54 Q 55 59 63 56 L 57 45 Q 74 46 75 54 L 81 56 L 75 60 Q 71 69 57 64 L 53 70 L 45 69 L 48 63 L 33 66 L 38 61 Z',enamel,INK,1.8)
        c.path('M 55 65 L 55 76 M 38 74 L 72 72 L 69 69 M 72 72 L 68 76',None,GOLD,2.1)
    elif name == 'clouds':
        c.path('M 31 69 Q 31 60 43 60 Q 40 47 52 46 Q 63 44 67 54 Q 78 52 79 62 Q 85 64 79 70 Q 58 77 35 74 Z',enamel,INK,1.9)
        c.path('M 39 66 Q 46 61 51 64 M 55 53 Q 62 51 64 58',None,LIGHT,1.5)
    else:
        c.path('M 37 78 L 37 56 Q 38 39 56 39 Q 73 40 75 55 L 75 78 L 69 77 L 69 57 Q 68 46 56 45 Q 44 46 43 56 L 43 78 Z',enamel,INK,1.8)
        for x in (47,56,65):
            c.path(f'M {x-1} 52 L {x+1} 51 L {x+1} 67 L {x} 72 L {x-1} 68 Z',GOLD,INK,1)
        c.path('M 34 76 Q 42 71 49 75 Q 56 78 63 74 Q 70 71 78 74 M 41 80 Q 46 77 52 79 Q 58 82 66 78',None,'#95ab9b',1.6)

def paint(world, lit):
    shadow, metal, cold, lamp, center = GLASS[world]
    c=Cel(112,120,(168,180))
    c.ellipse(56,10,4.5,7,INK,INK,1.5)
    c.ellipse(56,9,2.4,4.6,metal)
    c.ellipse(56,9,1.2,2.8,shadow)
    c.path(PROFILES[world], shadow,INK,2.1)
    c.ellipse(56,62,42,42,metal,INK,1.4)
    c.ellipse(56,62,39,39,shadow,LEAD,1)
    c.ellipse(56,62,25,25,center,INK,1.5)
    c.path('M 36 49 Q 42 39 57 39 M 72 77 Q 65 85 52 85',None,metal,1.25)
    motif(c,world,metal if lit==0 else lamp)
    for i in range(12):
        a=radians(i*30)
        s=c.at(56+33*sin(a),62-33*cos(a),angle=i*30)
        s.path('M 0 -8 Q 5 -4 4 1 Q 4 5 0 8 Q -4 5 -4 1 Q -4 -4 0 -8 Z',
               lamp if i<lit else cold,INK,1.45)
        s.path('M -2 1 Q -2 -3 0 -5',None,'#fff0bb' if i<lit else metal,1.0)
    return gutter(c.done())


def gutter(pane):
    # SpriteKit samples across a packed strip unless both neighbours are clear.
    ImageDraw.Draw(pane).rectangle((0, 0, pane.width - 1, pane.height - 1),
                                   outline=(0, 0, 0, 0))
    return pane

def main():
    # The original moth seal remains on the Works' printed pages. The four
    # later windows are reproduced from the architectural master paintings.
    world = 'works'
    states=[paint(world,i) for i in range(13)]
    strip(states).save(ART/f'cel_chapter_glass_{world}.png', optimize=True)
    old=[]
    for src in states:
        img=src.resize((42,45),Image.Resampling.BOX)
        col=img.convert('RGB').quantize(24,dither=Image.Dither.NONE).convert('RGBA')
        col.putalpha(img.getchannel('A').point(lambda a: 255 if a>=100 else 0))
        old.append(gutter(col))
    strip(old).save(ART/f'chapter_glass_{world}.png',optimize=True)
    from ChapterWindows.register import WINDOWS, expose
    for world in WINDOWS:
        expose(world)
if __name__ == '__main__': main()
