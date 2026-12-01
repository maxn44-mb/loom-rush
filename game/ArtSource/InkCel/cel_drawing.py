"""Small Bézier ink-and-paint drawing surface used by the registered character cels.

Coordinates use the model sheet's top-left origin. Cubics are sampled before
supersampling, so very small facial curves remain legible in a texture atlas.
"""
import math
import re
from functools import lru_cache
from PIL import Image, ImageDraw

INK = '#302837'
IVORY = '#fff0ca'
GOLD = '#f1bc70'
HONEY = '#ffdb83'
RUSSET = '#aa684c'
MINT = '#b6d9bc'
JADE = '#528587'
PETROL = '#375460'
CORAL = '#db7962'

@lru_cache(maxsize=1500)
def contour(d):
    tokens = iter(re.findall(r"[MCLQZ]|-?(?:\d+(?:\.\d*)?|\.\d+)", d))
    paths, line = [], []
    def pt():
        return (float(next(tokens)), float(next(tokens)))
    for op in tokens:
        if op == 'M':
            if line: paths.append(line)
            line = [pt()]
        elif op == 'L':
            line.append(pt())
        elif op in ('Q','C'):
            p = line[-1]
            controls = [pt() for _ in range(2 if op == 'Q' else 3)]
            for i in range(1,11):
                t = i/10
                points = [p, *controls]
                while len(points) > 1:
                    points = [tuple((1-t)*a[k]+t*b[k] for k in (0,1)) for a,b in zip(points,points[1:])]
                line.append(points[0])
        elif op == 'Z':
            line.append(line[0])
        else:
            raise ValueError(f'Expected path verb at {op} in {d}')
    if line: paths.append(line)
    return paths


class Cel:
    def __init__(self, w=100, h=104, resolution=(128,132), image=None, matrix=(1,0,0,1,0,0)):
        self.w, self.h, self.output = w, h, resolution
        self.scale = resolution[0]*3/w
        self.im = image if image is not None else Image.new('RGBA',(round(w*self.scale),round(h*self.scale)))
        self.draw = ImageDraw.Draw(self.im)
        self.matrix = matrix

    def at(self, x=0, y=0, angle=0, sx=1, sy=1, pivot=(0,0)):
        rad = math.radians(angle)
        a,b,c,d = sx*math.cos(rad),sx*math.sin(rad),-sy*math.sin(rad),sy*math.cos(rad)
        px,py=pivot
        e,f=x+px-px*a-py*c,y+py-px*b-py*d
        A,B,C,D,E,F=self.matrix
        return Cel(self.w,self.h,self.output,self.im,
                   (A*a+C*b,B*a+D*b,A*c+C*d,B*c+D*d,A*e+C*f+E,B*e+D*f+F))

    def coords(self,x,y):
        a,b,c,d,e,f=self.matrix
        return ((a*x+c*y+e)*self.scale,(b*x+d*y+f)*self.scale)

    def path(self,d,fill=None,stroke=INK,width=1.7):
        for points in contour(d):
            xy = [self.coords(*p) for p in points]
            if fill: self.draw.polygon(xy,fill)
            if stroke:
                w = max(1,round(self.scale*width))
                self.draw.line(xy,stroke,width=w,joint='curve')
                for x,y in [xy[0],xy[-1]]:
                    self.draw.ellipse((x-w/2,y-w/2,x+w/2,y+w/2),fill=stroke)

    def ellipse(self,x,y,rx,ry,fill,stroke=None,width=1.5):
        points = [self.coords(x+rx*math.cos(i*math.tau/48),y+ry*math.sin(i*math.tau/48)) for i in range(49)]
        self.draw.polygon(points,fill)
        if stroke: self.draw.line(points,stroke,width=max(1,round(width*self.scale)),joint='curve')

    def done(self): return self.im.resize(self.output, Image.Resampling.LANCZOS)


def strip(frames):
    w,h=frames[0].size
    sheet=Image.new('RGBA',(w*len(frames),h))
    for i,frame in enumerate(frames): sheet.paste(frame,(w*i,0))
    return sheet
