"""Foreground silhouettes, crescent and reflection for Loom's flight across the tarn."""
import math
import random
from draw_room_art import Ink

def willow():
    p = Ink(226, 148)
    rng = random.Random(6771)
    p.poly([(0,0),(116,0),(108,4),(83,9),(56,18),(38,22),(19,34),(0,42)], '102027')
    p.path([(0,43),(18,33),(37,22),(59,16),(93,6)],'22343a',2)
    for _ in range(36):
        x = rng.randrange(-8,216)
        length = (1-x/245)*rng.randrange(20,108)
        points = [(x, -4)]
        for j in range(1,10):
            dx = math.sin(j*.29+x)*(.7+j*.17) - j*.25
            xx, yy = x+dx, -4+length*j/9
            points.append((xx,yy))
            if j > 1:
                side = (-1 if (j + int(x)) % 2 else 1)
                p.poly([(xx,yy),(xx+side*(2+j*.27),yy+1),(xx+side*(1+j*.3),yy+5),(xx,yy+2)],'1d3235' if x%4==0 else '14292c')
        p.path(points, '192c30')
    p.write('arrival_willow')

def shore():
    p = Ink(410, 97)
    rng = random.Random(1928)
    heights = [69+8*math.sin(x*.037)+5*math.sin(x*.059+.7) for x in range(p.w)]
    for x,y in enumerate(heights):
        p.box(x,y,1,97-y,'10242b')
    for _ in range(112):
        x=rng.randrange(410); y=heights[x]+3
        h=rng.randrange(4,27); bend=rng.choice([-1,1])*rng.randrange(0,8)
        p.path([(x,y),(x+bend*.3,y-h*.53),(x+bend,y-h)],'1a3036')
        if h>22:
            p.line(x+bend,y-h+2,x+bend+1,y-h-3,'365051',2)
    p.write('arrival_reeds')

def moon():
    p=Ink(56,56)
    for y in range(56):
        for x in range(56):
            if (x-27)**2+(y-27)**2 < 23.3**2 and (x-35)**2+(y-21)**2 > 22.5**2:
                p.dot(x,y,'dcd5af' if (x-27)**2+(y-27)**2<22**2 else '94adb1')
    p.write('arrival_moon')

if __name__=='__main__':
    willow()
    shore()
    moon()
