"""Draw Loom Rush's original low-resolution stage paintings and animated actor cels.

No fonts, source images or dependencies are needed. Rerun with Python 3 from
any directory. Raster coordinates below use top-left light and clockwise outlines.
"""
import binascii
import math
import pathlib
import random
import struct
import zlib

OUT = pathlib.Path(__file__).resolve().parents[1] / "RoomArt"
OUT.mkdir(exist_ok=True)
TAU = math.tau


def rgba(c):
    if isinstance(c, tuple):
        return c
    c = c.lstrip("#")
    return tuple(bytes.fromhex(c)) + (255,) if len(c) == 6 else tuple(bytes.fromhex(c))


def mix(a, b, n):
    return tuple(round(x + (y - x) * n) for x, y in zip(rgba(a), rgba(b)))


class Ink:
    def __init__(self, w, h, fill=(0, 0, 0, 0)):
        self.w, self.h = w, h
        self.data = [rgba(fill)] * (w * h)

    def dot(self, x, y, c):
        x, y = round(x), round(y)
        if 0 <= x < self.w and 0 <= y < self.h:
            self.data[y * self.w + x] = rgba(c)

    def box(self, x, y, w, h, c):
        lo, hi = max(0, round(x)), min(self.w, round(x + w))
        if hi <= lo:
            return
        band = [rgba(c)] * (hi - lo)
        for j in range(max(0, round(y)), min(self.h, round(y + h))):
            self.data[j * self.w + lo:j * self.w + hi] = band

    def line(self, x, y, u, v, c, width=1):
        dx, dy = u - x, v - y
        steps = math.ceil(max(abs(dx), abs(dy), 1))
        for k in range(steps + 1):
            t = k / steps
            self.box(round(x + dx * t), round(y + dy * t), width, width, c)

    def path(self, pts, c, width=1):
        for (x, y), (u, v) in zip(pts, pts[1:]):
            self.line(x, y, u, v, c, width)

    def poly(self, pts, c):
        for y in range(math.floor(min(p[1] for p in pts)), math.ceil(max(p[1] for p in pts)) + 1):
            scan = y + 0.45
            xs = []
            for (x, a), (u, b) in zip(pts, pts[1:] + pts[:1]):
                if min(a, b) <= scan < max(a, b):
                    xs.append(x + (u - x) * (scan - a) / (b - a))
            xs.sort()
            for p, q in zip(xs[::2], xs[1::2]):
                self.box(math.ceil(p), y, math.ceil(q) - math.ceil(p), 1, c)
        self.path(pts + [pts[0]], c)

    def el(self, x, y, rx, ry, c):
        if rx <= 0 or ry <= 0:
            return
        for v in range(math.ceil(y-ry), math.floor(y+ry)+1):
            dx = rx * math.sqrt(max(0, 1-((v-y)/ry)**2))
            lo, hi = math.ceil(x-dx), math.floor(x+dx)
            self.box(lo, v, hi-lo+1, 1, c)

    def arc(self, x, y, rx, ry, start, stop, c, width=1):
        n = math.ceil((abs(stop-start)/360) * TAU * max(rx,ry))
        pts = [(round(x+rx*math.cos(math.radians(a))),round(y+ry*math.sin(math.radians(a))))
               for a in [start+(stop-start)*i/max(n,1) for i in range(n+1)]]
        self.path(pts,c,width)

    def write(self, name):
        def chunk(kind, data):
            return struct.pack(">I",len(data))+kind+data+struct.pack(">I",binascii.crc32(kind+data)&0xffffffff)
        raw = bytearray()
        for i in range(self.h):
            raw.append(0)
            for c in self.data[i*self.w:(i+1)*self.w]:
                raw.extend(c)
        (OUT / (name + ".png")).write_bytes(b"\x89PNG\r\n\x1a\n" +
            chunk(b"IHDR",struct.pack(">IIBBBBB",self.w,self.h,8,6,0,0,0)) +
            chunk(b"IDAT",zlib.compress(raw,9))+chunk(b"IEND",b""))


STAGES = {
    # sky, lit glass, far silhouettes, masonry edge, machinery, masonry shadow, warm fixtures
    "brass": ["12282d","487067","254b49","37584e","243f3e","172f32","9c8456"],
    "grove": ["17282b","52705d","2c5146","47624c","2a453c","19332f","a39461"],
    "kiln":  ["29242c","92634a","5e4442","624d42","453a39","2d2b32","ad7a54"]
}


def lantern(p,x,y,s):
    # Small caged wall lamps, contrasted weakly enough to remain architecture.
    p.line(x,y-7,x,y-2,s[3]); p.box(x-3,y,7,2,s[2])
    p.poly([(x-2,y+2),(x+2,y+2),(x+2,y+6),(x,y+8),(x-2,y+6)],s[6])
    p.line(x-3,y+2,x-2,y+7,s[4]); p.line(x+3,y+2,x+2,y+7,s[4])
    p.box(x-2,y+7,5,2,s[3]); p.dot(x-1,y+3,mix(s[6],"dfca86",0.38))


def cog(p,x,y,r,c,inside,offset=0):
    pts=[]
    for i in range(12):
        for progress,dist in [(0,r-2),(.18,r-2),(.24,r),(.62,r),(.7,r-2)]:
            a=(i+progress)*TAU/12+offset
            pts.append((x+dist*math.cos(a), y+dist*math.sin(a)))
    p.poly(pts,c); p.el(x,y,r*.72,r*.72,inside)
    for i in range(6):
        a=i*TAU/6+offset
        p.line(x,y, x+(r-4)*math.cos(a), y+(r-4)*math.sin(a),c,2)
    p.el(x,y,3,3,c); p.dot(x,y,inside)


def fern(p,x,y,h,c,sign=1):
    tip=(x+sign*h*.48,y-h)
    p.line(x,y,*tip,c)
    for k in range(1,8):
        u=k/9; cx=x+sign*h*.48*u; cy=y-h*u
        size=(1-u)*h*.33+1
        p.poly([(cx,cy+1),(cx-sign*size,cy-size*.83),(cx-sign*size*.4,cy-size*.13)],c)
        p.poly([(cx,cy),(cx+sign*size*1.2,cy-size*.37),(cx+sign*size*.37,cy+1)],c)


def vine(p,x,y,h,wind,r,c):
    pts=[]
    for v in range(0,h+1,3):
        xx=round(x+math.sin(v/14)*wind+v*.035)
        pts.append((xx,y+v))
        if v>6 and r.random()<.4:
            dr=r.choice([-1,1]); length=r.randint(3,8)
            p.poly([(xx,y+v),(xx+dr*length,y+v-2),(xx+dr*(length-2),y+v+2)],c)
    p.path(pts,c)


def paint_stage(name, s, seed):
    p=Ink(320,280,s[0]); r=random.Random(seed)
    # One large architectural image, composed behind the tiers of platforms.
    for y in range(280):
        for x in range(320):
            radial=1-math.sqrt(((x-160)/201)**2+((y-88)/179)**2)
            value=max(0,min(1,.08+radial*1.08 + (.011 if (x%4==0 and y%4==1) else 0)))
            p.dot(x,y,mix(s[0],s[1],round(value*37)/37))
    # Perspective aisle, sequences of small distant mullions and roof panes.
    for x in range(-10,350,27):
        p.line(x,0,160+(x-160)*.76,160,mix(s[1],s[2],.65))
    for y in (16,39,64,93,126):
        p.path([(-4,y+8),(61,y),(146,y-5),(240,y),(325,y+9)],mix(s[1],s[2],.63))
    for x in range(-17,321,14):
        h=r.randint(4,25); y=152+r.randrange(-7,8)
        p.box(x,y-h,6,h+17,s[2]); p.line(x+2,y-h,x+2,y-h-5,s[2])
        p.box(x+1,y-h+3,2,1,mix(s[1],s[2],.5))
    # A monumental window or machine is the visual signature of each chamber.
    if name!="kiln":
        cy=78 if name=="brass" else 80
        center=160; radius=48 if name=="brass" else 43
        p.el(center,cy,radius+6,radius+6,s[2]); p.el(center,cy,radius+3,radius+3,mix(s[1],s[3],.5))
        p.el(center,cy,radius,radius,mix(s[0],s[1],.84))
        for k in range(10):
            a=(k*36-90)*math.pi/180
            b=a+math.pi/10; c=a+math.pi/5
            rr=radius
            # Leaded panels with alternating desaturated stained glass and
            # a solid inner rosette. Each coloured pane has its own contour.
            ped=[(center+12*math.cos(a),cy+12*math.sin(a)),
                 (center+rr*.65*math.cos(a),cy+rr*.65*math.sin(a)),
                 (center+(rr-3)*math.cos(b),cy+(rr-3)*math.sin(b)),
                 (center+rr*.65*math.cos(c),cy+rr*.65*math.sin(c)),
                 (center+12*math.cos(c),cy+12*math.sin(c))]
            pane=mix(s[1],s[6],.20 if k%3==0 else .04)
            p.poly(ped,pane); p.path(ped+[ped[0]],s[2],1)
            p.line(center,cy,center+rr*math.cos(a),cy+rr*math.sin(a),s[2],1)
        p.el(center,cy,13,13,s[2]); p.el(center,cy,10,10,mix(s[6],s[1],.5))
        p.poly([(160,cy-8),(165,cy),(160,cy+7),(156,cy)],s[3])
        # Broken strips of reflected pale sky on the leaded glass.
        p.arc(center,cy,radius+7,radius+7,199,298,mix(s[1],s[6],.24))
        for x in (64,85,235,256):
            p.line(x,0,x,174,s[2],2); p.line(x+2,11,x+2,151,s[3])
        for distance in (100,114):
            p.arc(160,131,distance,131,180,360,s[2],2)
        p.line(0,126,319,126,s[2],2); p.line(0,129,319,129,s[3])
    else:
        # Chimney hood and a bank of arched fire doors with grilles.
        for x,y,rx,ry in [(158,82,59,51),(68,107,18,25),(249,105,21,27)]:
            p.el(x,y,rx+6,ry+6,s[2]); p.box(x-rx-6,y,rx*2+13,69,s[2])
            p.el(x,y,rx,ry,mix(s[1],s[6],.33)); p.box(x-rx,y,rx*2+1,68,mix(s[1],s[6],.33))
            for v in range(y-ry+4,y+65,5):
                p.line(x-rx+5,v,x+rx-5,v,mix(s[1],s[6],.17))
            for xx in range(x-rx+6,x+rx,9):
                yy=y-math.sqrt(max(0,1-((xx-x)/rx)**2))*ry+3
                p.line(xx,yy,xx,y+61,s[2],2)
            p.arc(x,y,rx+8,ry+8,184,357,s[3],2)
        for x in range(83,246,11):
            p.line(x,30,156+(x-156)*.35,0,s[2],2)
        for y in (18,26):
            p.line(93,y,224,y,s[3],2)
    # Soft shafts of dusty light, dotted in a restricted Bayer pattern.
    if name!="kiln":
        for xoff,w in [(87,19),(123,7),(223,12)]:
            for y in range(20,170):
                start=round(xoff-(y-20)*.38)
                for xx in range(start,start+w):
                    if (xx+3*y)%7==0 and 0<=xx<320:
                        idx=y*p.w+xx
                        p.data[idx]=mix(p.data[idx],s[1],.16)
    # Mid-distance catwalks and structural ribs. No bright playable-looking edges.
    for x0,x1,y in [(-2,75,112),(227,321,111),(40,120,168),(187,300,173),(90,237,201)]:
        p.box(x0,y,x1-x0,4,s[4]); p.line(x0,y-6,x1,y-6,s[2])
        for x in range(x0,x1,7):
            p.line(x,y-6,x,y,s[4]); p.line(x,y+4,min(x+7,x1),y+8,s[4])
    for x in range(0,320,15):
        yy=180+round(8*math.sin(x/42))
        if name=="grove":
            fern(p,x,yy,r.randrange(7,21),s[4],r.choice([-1,1]))
        else:
            p.box(x,yy-r.randint(0,8),9,25,s[4])
    p.poly([(0,173),(40,181),(93,199),(164,185),(231,197),(278,174),(319,183),(319,280),(0,280)],s[4])
    # Lower hall. Masonry courses, recessed vents, four distant service lights.
    for y in range(195,280,7):
        for x in range(-18+(y%2)*9,321,20):
            if r.random()<.75: p.line(x+1,y,x+r.randint(8,19),y,mix(s[4],s[5],.32))
            p.line(x,y+1,x,y+4,mix(s[4],s[5],.38))
    for x in [29,67,245,283]:
        p.el(x,210,9,15,s[5]); p.box(x-9,210,19,22,s[5])
        for k in range(-6,8,3): p.line(x+k,203,x+k,230,s[4])
    # Overhead ribs and support columns create a near silhouette around the image.
    for side in [-1,1]:
        def xx(v): return v if side==1 else 319-v
        p.poly([(xx(0),0),(xx(72),0),(xx(31),12),(xx(14),31),(xx(5),95),(xx(0),103)],s[5])
        p.path([(xx(4),76),(xx(14),27),(xx(34),9),(xx(69),0)],s[3],2)
        for h in (33,76,133,167,218):
            p.box(xx(5)-3,h,7,2,s[3])
        p.line(xx(5),28,xx(5),249,s[4],3)
        if name=="kiln":
            p.path([(xx(9),68),(xx(25),68),(xx(31),76),(xx(31),180)],s[3],4)
            p.path([(xx(8),68),(xx(24),68),(xx(29),75),(xx(29),181)],s[4],3)
        else:
            for j in range(6):
                vine(p,xx(13+j*8),0,r.randint(9,36),r.uniform(1,3),r,s[4])
        for y in (102,152,250):
            fern(p,xx(4),y,r.randint(9,22),s[5],side)
    # Individual chains and lamps; their scale recedes along the hall.
    for x,y in [(46,48),(278,55),(82,97),(230,91)]:
        for k in range(0,y-6,4):
            p.line(x,k,x,k+2,s[3]); p.dot(x+1,k+1,s[2])
        lantern(p,x,y,s)
    if name=="brass":
        for x,y,rr in [(16,184,24),(42,202,16),(292,186,18),(312,202,13)]:
            cog(p,x,y,rr,s[5],s[4],.4)
    if name=="grove":
        for k in range(35):
            x=r.randint(0,319); y=r.randint(208,260)
            fern(p,x,y,r.randint(9,26),s[5],r.choice([-1,1]))
        for x,h in [(39,57),(76,25),(220,37),(274,68)]:
            vine(p,x,0,h,4,r,s[4])
    # A worn decorative wall plinth and slats at the very bottom.
    for y in [251,255,267]:
        p.line(0,y,320,y,s[5])
    for x in range(2,320,8):
        p.line(x,260,x+3,263,s[5],2)
    # Keep the initial value studies out of the shipping resource bundle.
    study = OUT.parent / "Studies"
    study.mkdir(exist_ok=True)
    p.write("../Studies/hall_"+name)


def strip(name, frames):
    first=frames[0]; sheet=Ink(first.w*len(frames),first.h)
    for i,f in enumerate(frames):
        for j in range(f.h):
            a=j*sheet.w+i*f.w
            sheet.data[a:a+f.w]=f.data[j*f.w:(j+1)*f.w]
    sheet.write(name)


def mascot(pilot,frame,wing_colors=None):
    p = Ink(33,34)
    ink, shadow, wool, ivory = "242537","a7b3aa","e4e4c2","fff4cf"
    coats = {"wick": ("344958","57727b","de7152"), "fern": ("3c5d55","81a579","dca15d"),
             "cinder": ("794b53","a86660","86c2b2")}
    coat, lapel, scarf = coats[pilot]
    # Two planted strides, an open-wing rise, a cupped descent, a low landing.
    rear, fore = [(12,21),(11,22),(6,23),(15,17),(19,12),(7,22),(9,21),(10,23)][frame]
    bob = [0,0,-1,0,1,-1,0,2][frame]
    airborne = frame in (5,6)
    for hip, boot, ankle in [(14,rear,26 if airborne else 31),(19,fore,29 if airborne else 32)]:
        p.path([(hip,23+bob),(hip-1,26+bob),(boot,ankle-2),(boot+3,ankle-1)],ink,3)
        p.line(boot,ankle-2,boot+3,ankle-2,"b78c65")
        p.box(boot+1,ankle,4,1,"5e5956")
    def poly(points, color):
        p.poly([(x,y+bob) for x,y in points], color)
    def line(points, color, width=1):
        p.path([(x,y+bob) for x,y in points], color, width)
    def box(x,y,w,h,color):
        p.box(x,y+bob,w,h,color)
    if frame == 5:
        wing=[(14,18),(10,11),(1,6),(1,14),(4,18),(12,21)]
        feather=[(3,9),(8,12),(12,17),(10,18),(5,15)]
    elif frame == 6:
        wing=[(15,18),(8,13),(1,13),(0,16),(6,22),(12,23)]
        feather=[(2,15),(7,15),(12,18),(10,20),(6,19)]
    else:
        s = 2 if frame in (2,4) else 0
        wing=[(15,17),(10,15),(5,18),(1,26-s),(2,29-s),(8,28-s),(14,23)]
        feather=[(12,17),(7,18),(3,26-s),(6,26-s),(11,22)]
    wing_wool, wing_shadow, wing_spot, wing_light = wing_colors or (wool, shadow, "8d8c82", ivory)
    poly(wing,ink); poly(feather,wing_wool)
    if airborne:
        line([(3,12 if frame==5 else 16),(7,16 if frame==5 else 18),(10,17 if frame==5 else 19)],wing_shadow)
    else:
        line([(10,18),(7,21),(6,24-s)],wing_shadow)
        box(6,22-s,2,2,wing_spot);box(6,22-s,1,1,wing_light)
    # The orange neckerchief and pennant break away from the pale wing.
    shift = -2 if frame in (2,5) else 0
    poly([(14,16),(9,15),(4,14+shift),(2,14+shift),(5,17+shift),(2,19+shift),(9,19),(14,18)],ink)
    line([(13,17),(8,17),(4,16+shift)],scarf,2)
    poly([(13,17),(20,16),(23,20),(23,26),(18,28),(10,26),(11,21)],ink)
    poly([(14,18),(19,17),(20,22),(21,25),(15,26),(11,24)],coat)
    poly([(15,18),(18,18),(16,22),(12,24)],lapel)
    line([(11,24),(16,25),(20,24)],"a48060")
    box(17,24,3,2,ink);box(18,24,1,1,"f3bc74")
    # Large pale mask and feathered feelers; the forward eye remains one solid
    # cluster at phone scale, with the lamp and cheek on different value planes.
    poly([(10,10),(13,7),(21,7),(25,10),(25,15),(22,18),(15,19),(10,16)],ink)
    poly([(12,10),(20,8),(23,10),(24,14),(21,17),(16,17),(12,15)],wool)
    poly([(12,12),(16,12),(17,16),(14,16),(12,15)],shadow)
    box(20,10,3,4,ink);box(21,10,1,1,"575b59")
    box(18,14,2,2,ivory);box(23,14,2,1,"d5a47c")
    line([(14,9),(11,6),(6,3),(3,3)],ink,2)
    poly([(4,2),(9,3),(12,6),(8,6)],wool)
    line([(7,2),(10,4)],ivory)
    line([(19,8),(19,5),(24,1),(28,1)],ink,2)
    poly([(20,6),(22,2),(27,0),(26,3),(23,5)],wool)
    box(25,1,2,1,ivory)
    poly([(9,10),(11,7),(14,5),(20,5),(22,7),(26,8),(25,10),(18,10),(12,12)],ink)
    poly([(11,9),(13,7),(17,6),(20,7),(20,8),(15,10)],"bc8656")
    line([(11,9),(15,8),(17,8)],"efb269")
    box(19,5,5,5,ink);box(20,5,3,4,"ffbe63");box(21,5,2,2,"fff3ba")
    line([(11,16),(15,18),(19,17)],scarf,2)
    # Swung match-lantern. The handle, cage, and window form a single readable
    # facing cue, even on the anticipation frame with the feet tucked under.
    arm = 1 if frame in (2,3,5) else 0
    box(20,18,3,4,coat);box(22,19,3,2,wool)
    line([(24,22),(25,19),(28+arm,19),(29+arm,22)],ink)
    poly([(24,21),(30+arm,21),(30+arm,26),(27+arm,29),(24,26)],ink)
    box(25,22,4+arm,4,"ffc16d");box(25,22,2,3,"fff6ca")
    box(25,26,4,1,"b47c58")
    return p


def beast(kind,f):
    p = Ink(51,48) if kind == "bellkeeper" else Ink(31,25)
    dark, red, hot, glint = "282536","cf695d","ffad71","fff0b3"
    dull, brass, steel, light = "875e55","d19a6a","65918d","bcd1bc"
    wind, release = f == 4, f == 5
    cycle = f % 4
    if kind == "crawler":
        # Scarab riveter. The coiled red shell and paired open mandibles are
        # distinct from the burner's straight tube and the ram's single horn.
        for i,x in enumerate((7,13,18)):
            toe = x + [(-3,1),(0,3),(3,-2),(0,-3)][cycle][i%2]
            p.path([(x,14),(x-1,17),(toe,19),(toe+1,21)],dark,2)
            p.dot(toe+1,20,brass)
        p.poly([(2,15),(2,12),(5,8),(6,6),(12,5),(17,6),(20,9),(21,14),(17,17),(7,18)],dark)
        p.poly([(4,13),(5,10),(8,7),(13,7),(17,9),(18,12),(15,15),(8,16)],red)
        p.path([(5,12),(8,9),(12,8)],"f2af7a")
        p.path([(7,13),(9,10),(13,10),(15,12),(13,14),(11,13)],"8b5559")
        p.dot(12,11,"ffd18b");p.box(5,15,8,1,"98575b")
        p.poly([(16,13),(19,11),(23,11),(25,14),(23,18),(18,18)],dark)
        p.box(19,13,4,2,hot);p.dot(21,13,glint)
        gap = 2 if wind or release else cycle%2
        p.path([(22,12),(25,11-gap),(27,8-gap)],brass,2)
        p.path([(23,16),(26,17+gap),(28,14+gap)],brass)
        p.dot(28,8-gap,glint);p.dot(28,14+gap,"eac692")
    elif kind == "sentry":
        # A tripod with a hinged optical rangefinder and two-stage enamel barrel.
        # The lens irises open and the barrel kicks back when the charge leaves.
        p.path([(9,16),(7,19),(4,22),(2,22)],dark,2)
        p.path([(13,16),(14,20),(17,22),(20,22)],dark,2)
        p.line(8,18,5,21,brass);p.line(15,20,17,21,steel)
        p.box(9,14,5,6,dark);p.box(10,17,3,2,steel)
        p.poly([(3,13),(4,10),(7,6),(14,5),(19,8),(20,11),(17,16),(9,17),(5,16)],dark)
        p.poly([(5,12),(7,9),(11,7),(14,7),(17,9),(15,12),(10,14),(6,14)],steel)
        p.path([(6,11),(9,8),(13,7)],light)
        p.box(8,10,3,2,"86b8aa")
        p.box(6,14,6,2,"3b5b64")
        tip = 29 if wind else (23 if release else 27)
        lift = -2 if wind else 0
        p.poly([(13,10),(17,8+lift),(tip-2,8+lift),(tip,10+lift),(tip,13+lift),
                (tip-3,15+lift),(15,15)],dark)
        p.box(16,10+lift,tip-16,2,"af7c63")
        p.box(18,9+lift,tip-18,1,"d8b38a")
        p.box(tip-4,9+lift,2,5,"6a6d6a")
        p.box(tip-1,9+lift,2,4,hot if wind else "eb9369")
        p.box(tip,10+lift,1,2,glint)
        p.el(13,12,4,4,dark);p.el(13,12,2 if wind else 1,2,hot);p.dot(13,11,glint)
        p.path([(8,6),(7,3),(6,3)],dark,2);p.dot(6,3,light)
    elif kind == "moth":
        tips=[(0,2),(0,7),(3,14),(1,9),(0,4),(1,14)]
        x,y=tips[f]
        p.poly([(15,13),(x+4,y),(x,y+1),(x+1,y+7),(8,16),(12,17)],dark)
        p.poly([(13,13),(x+4,y+2),(x+2,y+2),(x+3,y+6),(9,14)],"b28a9d")
        p.path([(x+3,y+3),(x+5,y+5),(10,13)],"f4b59b");p.dot(x+4,y+5,dark)
        p.poly([(15,13),(18,y+3),(23,y),(24,y+4),(20,13),(16,16)],dark)
        p.path([(18,12),(21,y+5),(22,y+3)],"e1ab9a",2)
        p.poly([(10,13),(15,10),(19,11),(22,14),(19,18),(13,18),(9,16)],dark)
        p.box(16,12,5,3,red);p.box(18,12,3,2,hot);p.dot(20,12,glint)
        p.path([(19,11),(21,8),(24,7)],brass);p.path([(16,11),(16,8),(13,6)],brass)
        p.path([(13,18),(12,20),(9,21)],"b38779")
    elif kind == "hopper":
        crouch=3 if wind else (0 if release else cycle%2)
        p.path([(12,14+crouch),(8,9+crouch),(4,13+crouch),(8,18),(3,21),(8,21)],dark,2)
        p.path([(11,13+crouch),(8,11+crouch),(6,13+crouch)],"aeb577",2)
        p.path([(12,15+crouch),(10,19),(6,21)],brass)
        p.poly([(8,15+crouch),(10,10+crouch),(15,7+crouch),(21,8+crouch),(24,12+crouch),
                (22,16+crouch),(14,18+crouch)],dark)
        p.poly([(10,14+crouch),(13,10+crouch),(17,9+crouch),(20,11+crouch),(17,14+crouch)],"91a375")
        p.path([(11,13+crouch),(14,10+crouch),(17,9+crouch)],"d9d79c")
        p.path([(16,8+crouch),(15,4+crouch),(12,2+crouch)],dark,2)
        p.dot(12,2+crouch,hot);p.box(20,11+crouch,4,2,hot);p.dot(23,11+crouch,glint)
        foot = 17 if release else 23
        p.path([(19,16+crouch),(20,19),(foot,22),(foot+2,22)],dark,2)
    elif kind == "charger":
        for x in (7,16):
            toe = x+[-2,1,3,-1][cycle]
            p.path([(x,15),(x-1,18),(toe,20),(toe+2,20)],dark,3)
            p.dot(toe+1,19,brass)
        p.poly([(1,14),(3,9),(9,6),(15,5),(21,8),(23,13),(21,17),(13,18),(5,17)],dark)
        p.poly([(4,12),(6,9),(12,7),(16,7),(19,10),(15,14),(7,15)],"a47150")
        p.path([(5,11),(9,8),(13,8)],"e2af78");p.path([(10,7),(12,11),(11,14)],dull)
        p.path([(15,8),(17,11),(17,13)],dull)
        tip = 30 if release else 28
        lift = 2 if wind else 0
        p.poly([(19,12),(23,10),(tip,5+lift),(tip-2,11+lift),(22,15)],dark)
        p.poly([(21,12),(25,10),(tip-1,7+lift),(tip-3,11+lift),(22,13)],"efcf9d")
        p.box(18,14,4,2,red);p.dot(20,14,glint)
    else:
        # Counterweighted cathedral bell with chained clapper, crank arms,
        # three glowing inspection slits and a cracked engraved shell.
        for x,sign in [(10,-1),(39,1)]:
            wrist_y = (18 if wind else 28) + [0,3,0,-3][cycle] * sign
            wrist_x = x + sign * 6
            p.path([(x+sign,17),(wrist_x,20),(wrist_x-2*sign,wrist_y)],dark,3)
            p.path([(x+sign,17),(wrist_x,20),(wrist_x-2*sign,wrist_y-1)],"ae8970")
            p.el(wrist_x,wrist_y,4,5,dark); p.el(wrist_x,wrist_y-1,3,3,"aa8064")
            p.box(wrist_x-1,wrist_y-3,2,2,"edbf85")
        # Suspended chain and an incandescent faceted clapper visibly swing
        # in opposite directions across the four frames of the cycle.
        clapper_x = [25,30,25,20,25,31][f]
        p.path([(25,31),(25,35),(clapper_x,40)],dark,3)
        p.path([(25,33),(clapper_x,40)],brass)
        p.poly([(clapper_x,38),(clapper_x+5,42),(clapper_x+4,45),
                (clapper_x,47),(clapper_x-4,45),(clapper_x-5,42)],dark)
        p.poly([(clapper_x,39),(clapper_x+3,42),(clapper_x,45),(clapper_x-3,42)],hot)
        p.box(clapper_x-1,40,2,2,"fff1b3")
        p.poly([(7,33),(10,28),(13,14),(17,9),(21,7),(29,7),(34,10),(37,15),(39,27),(44,32),(43,35),(37,37),(14,37),(7,35)],dark)
        p.poly([(10,32),(13,27),(16,14),(20,10),(29,9),(33,12),(35,16),(37,28),(41,32),(37,34),(14,34)],"916448")
        p.poly([(12,30),(15,25),(17,15),(21,11),(24,10),(20,24),(18,29)],"c58b57")
        p.poly([(32,13),(35,17),(37,29),(40,32),(34,32),(30,27)],"674946")
        p.path([(12,29),(20,31),(32,30),(37,28)],dark)
        p.path([(10,32),(18,34),(35,33),(41,31)],"efb774",2)
        p.path([(16,15),(23,12),(31,12),(34,14)],brass)
        p.poly([(16,19),(34,17),(33,24),(18,26)],dark)
        p.poly([(17,20),(23,21),(25,23),(22,24),(18,23)],hot)
        p.poly([(27,21),(33,18),(32,22),(28,24)],hot)
        p.path([(18,20),(21,21)],glint);p.path([(29,21),(32,19)],glint)
        p.path([(26,13),(24,16),(27,17),(25,19)],dull)
        p.el(25,7,6,5,dark);p.el(25,7,3,3,"c79362");p.el(25,7,1,1,dark)
        for x, sign in [(16,-1),(33,1)]:
            p.path([(x,12),(x+sign*3,8),(x+sign*4,2)],dark,3)
            p.path([(x,11),(x+sign*3,8),(x+sign*4,3)],brass)
            p.dot(x+sign*4,2,glint)
        if wind:
            p.poly([(19,20),(25,16),(31,20),(31,24),(25,27),(20,25)],dark)
            p.poly([(21,21),(25,18),(29,21),(28,24),(25,25),(22,24)],hot)
            p.box(24,20,3,4,glint);p.box(25,20,1,2,"fffde6")
        p.path([(17,26),(20,28),(22,26),(25,28),(28,26),(30,27),(33,25)],"b59472")
    return p


def platform(kind,ground):
    if not ground:
        p = Ink(88,15)
        shades = {"brass": ("28313b","455253","697876","ab9273","e9be83"),
                  "grove": ("243a3e","3c5653","5b7462","9aab7c","d3d599"),
                  "kiln": ("382f3c","59474b","89615b","b47c64","e8aa83")}
        ink, dark, metal, rim, light = shades[kind]
        # One shelf has two end caps, a continuous landing line, and a single
        # support structure. Its visual mass describes its district's material.
        p.poly([(0,1),(2,0),(85,0),(87,1),(86,5),(3,5)],ink)
        p.box(2,0,84,1,light)
        p.box(1,1,86,2,rim)
        p.box(3,3,82,1,metal)
        for x in (6,29,50,78):
            p.box(x,1,1,2,dark)
            p.dot(x+1,1,light)
        for x in (3,80):
            p.box(x,1,4,6,dark); p.box(x,1,4,1,light); p.box(x+1,3,2,2,rim)
        if kind == "brass":
            p.poly([(4,5),(83,5),(80,8),(69,8),(61,11),(22,11),(15,8),(6,8)],dark)
            p.path([(10,5),(20,7),(67,7),(78,5)],metal)
            p.box(24,8,35,1,"667b77");p.box(32,9,20,1,"739088")
            p.box(41,6,5,6,ink);p.box(42,7,3,1,rim)
            p.path([(7,7),(9,10),(12,10),(17,6)],rim)
            p.path([(71,6),(76,9),(79,9),(81,7)],metal)
        elif kind == "grove":
            p.poly([(3,5),(82,5),(80,8),(52,7),(39,10),(14,9)],dark)
            p.path([(4,5),(18,7),(34,6),(49,7),(64,5)],metal)
            p.path([(11,6),(16,9),(27,10),(37,8)],"6f8767")
            for x,y in [(14,7),(17,9),(24,9),(31,8),(64,4),(69,3)]:
                p.poly([(x,y),(x+2,y),(x+5,y+3),(x+2,y+2)],"8a9a6d")
            p.path([(69,5),(72,7),(73,12),(76,13),(78,11)],"536c58")
        else:
            p.poly([(3,5),(84,5),(79,9),(57,9),(53,11),(37,11),(32,9),(8,9)],dark)
            for x in (12,22,32,46,56,66):
                p.box(x,5,7,3,ink);p.box(x+1,5,5,1,"9d665a")
            p.box(33,8,23,1,metal);p.box(41,10,8,1,metal)
        return p
    p=Ink(48,26 if ground else 13)
    schemes={"brass":("dfb878","a97948","79573f","46504a","273933","203032"),
             "grove":("ced28e","98a067","71825c","51634e","344b3f","223b36"),
             "kiln":("efb48a","bb805c","8f6454","69514b","483e41","332f36")}
    edge,rim,metal,plate,sh,ink=schemes[kind]
    p.box(0,1,48,6,ink); p.box(0,0,48,2,rim);p.box(0,0,48,1,edge)
    for x in [5,15,30,40]:
        p.box(x,0,1,1,rim)
    p.box(0,3,48,2,metal)
    for x in [1,16,32,47]:
        p.box(x,1,1,4,sh)
        p.dot(x+1,3,edge)
    # A continuous walkable lip with a lower, open-work iron frame. Large
    # bays alternate with solid mounting lugs, keeping the silhouette open.
    for x in [0,24]:
        p.box(x+1,5,21,2,sh)
        p.path([(x+1,6),(x+3,8),(x+4,11),(x+6,11),(x+8,8),(x+12,6)],ink,2)
        p.path([(x+1,5),(x+4,8),(x+5,10),(x+7,8),(x+11,6)],metal)
        p.path([(x+11,6),(x+16,9),(x+19,9),(x+22,6)],plate)
        p.box(x+3,10,4,2,plate);p.dot(x+4,10,rim)
        p.box(x+16,4,6,1,plate);p.dot(x+19,4,rim)
        if kind=="grove":
            p.path([(x+9,2),(x+10,4),(x+12,4),(x+13,6),(x+13,8)],"6e8c56")
            p.dot(x+11,3,"a0ad6c");p.dot(x+14,7,"789760")
        elif kind=="kiln":
            p.box(x+7,1,1,3,sh);p.box(x+10,3,2,1,rim)
        else:
            p.dot(x+10,2,edge)
    if ground:
        p.box(0,7,48,19,ink)
        for x in [0,24]:
            p.box(x+1,8,22,15,sh);p.box(x+2,9,14,1,plate)
            p.box(x+3,11,17,10,ink)
            for t in range(0,14,4):
                p.line(x+4+t,12,x+3+t,18,sh,2)
            p.dot(x+2,22,metal);p.dot(x+21,22,metal)
        p.box(0,24,48,1,sh)
    return p


def icons():
    for name in ["needle","ember","hostile","wave","shard","orbit","coin","spark","warning"]:
        fs=[]
        for f in range(4):
            p=Ink(15,15)
            if name=="coin":
                w=[3,2,1,2][f]
                p.poly([(7,2),(7+w,4),(7+w,9),(7,12),(7-w,10),(7-w,5)],"62412f")
                p.poly([(7,3),(7+w-1,5),(7+w-1,8),(7,10),(7-w+1,9),(7-w+1,5)],"ffca64")
                p.line(7-w+1,5,7,4,"fff2bc")
                if w>1:p.line(7,6,7,8,"c78648")
            elif name=="orbit":
                p.poly([(7,1),(11,4),(13,7),(10,11),(7,13),(3,10),(2,7),(4,4)],"193942")
                p.poly([(7,2),(9,5),(12,7),(8,9),(7,12),(5,9),(3,7),(6,5)],"79dfc7")
                p.dot(7,6,"ffffd6");p.dot(8,7,"fff2af")
            elif name=="needle":
                p.poly([(1,6),(7,6),(10,4),(14,7),(10,9),(5,8)],"ad7749")
                p.line(5,6,10,6,"fbd178");p.line(9,6,13,7,"fff5c7")
            elif name=="hostile":
                p.poly([(7,2),(10,4),(12,6),(12,9),(9,12),(6,12),(3,10),(2,7),(4,4)],"5d3242")
                p.el(7,7,4,4,"e56e63");p.box(5,5,3,2,"fff3c0");p.dot(9,8,"ffac7e")
            elif name=="wave":
                p.poly([(2,12),(3,7),(6,3),(9,1),(7,6),(11,4),(10,9),(13,9),(11,13)],"a54e4a")
                p.path([(3,11),(5,7),(8,4)],"ffbd83",2)
            elif name in ["shard","ember"]:
                p.poly([(2,8),(6,6),(8,3),(13,5),(11,9),(7,10)],"5a515a" if name=="shard" else "85434d")
                p.line(6,7,10,5,"8dddc9" if name=="shard" else "ffba6c",2);p.dot(10,5,"fff1ba")
            elif name=="spark":
                p.path([(7,2),(7,12)],"f0cf90");p.path([(3,7),(11,7)],"eaba79")
                p.box(6,6,3,3,"fff2c7")
            else:
                p.poly([(7,0),(14,12),(13,14),(1,14),(0,12)],"4b313b")
                p.poly([(7,2),(12,12),(2,12)],"ffb279")
                p.box(7,5,1,4,"4b313b");p.dot(7,10,"4b313b")
            fs.append(p)
        strip("prop_"+name,fs)


if __name__=="__main__":
    for i,(name,scheme) in enumerate(STAGES.items()):
        paint_stage(name,scheme,177+i)
        for ground in (True,False):
            platform(name,ground).write(("ground_" if ground else "ledge_")+name)
    for pilot in ["wick","fern","cinder"]:
        strip("pilot_"+pilot,[mascot(pilot,f) for f in range(8)])
    for kind in ["crawler","moth","hopper","sentry","charger","bellkeeper"]:
        strip("foe_"+kind,[beast(kind,f) for f in range(6)])
    icons()


def fixture(style):
    p=Ink(24,24)
    if style=="lamp":
        p.box(11,10,3,12,"283b37");p.box(10,21,5,2,"684f3f");p.box(12,10,1,11,"8b7150")
        p.path([(8,5),(9,3),(13,3),(15,5)],"8a7152")
        p.poly([(7,6),(16,6),(15,12),(12,14),(9,12)],"253533")
        p.poly([(9,7),(14,7),(14,11),(12,12),(10,11)],"ddaf65")
        p.box(10,7,2,3,"fff0ae");p.box(8,6,8,1,"9f865c");p.box(9,12,6,1,"9d7650")
    elif style=="leaf":
        fern(p,12,23,15,"456349",-1);fern(p,11,23,12,"67845a",1);fern(p,13,23,7,"839765",1)
        p.box(8,22,11,2,"6d704a")
    elif style=="valve":
        p.path([(4,22),(6,17),(17,17),(21,22)],"584a43",3)
        p.box(10,9,3,12,"73604e")
        cog(p,11,12,7,"987456","3c3d3a",0)
    else:
        for i in range(3):
            xx=3+i*7
            p.box(xx,19,4,4,"a67e58");p.box(xx+1,19,2,2,"433238")
            if style=="vent_hot":
                p.poly([(xx-2,18),(xx,13-i%2*3),(xx,16),(xx+2,8+i),(xx+3,14),(xx+5,11),(xx+4,18)],"e88a65")
                p.poly([(xx,18),(xx+2,14),(xx+3,18)],"ffe09a")
            elif style=="vent_warn":
                p.box(xx,18,4,1,"ffae74");p.dot(xx+1,14+i%2,"dfa66f")
        p.box(1,22,22,2,"614a42")
    return p

if __name__=="__main__":
    for style in ["lamp","leaf","valve","vent_hot","vent_cold","vent_warn"]:
        fixture(style).write("fixture_"+style)

if __name__=="__main__":
    p=Ink(15,15)
    p.poly([(1,9),(1,4),(5,7),(7,2),(9,7),(13,4),(13,9),(11,12),(3,12)],"65414c")
    p.poly([(2,8),(2,5),(5,8),(7,4),(9,8),(12,5),(12,9),(3,10)],"e6a376")
    p.box(3,10,9,1,"ffe2a8")
    strip("prop_crest",[p]*4)

if __name__=="__main__":
    p=Ink(72,72)
    for y in range(72):
        for x in range(72):
            t=max(0,1-math.hypot((x+0.5-36)/36,(y+0.5-36)/36))
            p.dot(x,y,(255,209,128,round(255*t**2.3)))
    p.write("prop_halo")

if __name__=="__main__":
    # The relay sockets share the lamp factory's materials but have a tall,
    # unmistakable diamond window. An empty socket stays dark inside the ring.
    for lit in (False,True):
        p=Ink(21,27);r="ffce7d" if not lit else "a9f4d5";s="c28c56" if not lit else "61ae93"
        p.box(4,24,14,2,"4c4740");p.box(5,23,12,1,"b59b70")
        p.box(8,16,6,7,"25383a");p.box(8,18,2,5,s);p.box(8,19,6,1,"77694e")
        p.poly([(3,11),(9,4),(12,4),(18,11),(16,16),(12,19),(8,19),(4,16)],"263339")
        p.poly([(4,11),(10,4),(12,5),(17,11),(12,17),(9,17)],s)
        p.poly([(6,11),(10,7),(12,7),(15,11),(11,15),(9,14)],"20363a")
        p.path([(5,11),(10,5),(12,6)],r)
        if lit:
            p.poly([(8,11),(11,7),(14,11),(11,14)],r);p.dot(10,9,"fff9dd")
        else:
            p.dot(10,10,"ffde89");p.dot(10,11,"dbb97d")
        p.box(9,2,4,2,"655844");p.box(10,1,2,1,r)
        p.write("relay_" + ("lit" if lit else "open"))
    p=Ink(15,15)
    p.poly([(0,3),(4,5),(7,1),(10,5),(14,3),(13,11),(7,14),(1,11)],"673d46")
    p.path([(1,4),(4,6),(7,2),(10,6),(13,4),(12,10),(7,13),(2,10),(1,4)],"ffe1a0")
    p.poly([(4,8),(7,5),(10,8),(7,11)],"ea8a65");p.dot(7,7,"fff3bc")
    strip("prop_warden",[p]*4)

def control_glyphs():
    # The move vane is cut on the fold. The leaping moth and the threaded
    # needle keep different silhouettes even in peripheral vision.
    vane = Ink(36, 36)
    vane.poly([(5,18),(22,6),(19,14),(30,13),(26,18),(30,23),(19,22),(22,30)],"17232d")
    vane.poly([(7,18),(20,9),(17,16),(27,15),(24,18),(27,20),(17,20),(20,26)],"d9dbbe")
    vane.path([(8,18),(18,12),(15,17),(24,16)],"fff4d7")
    vane.poly([(9,19),(17,19),(18,23)],"94a79b")
    right = Ink(36,36)
    right.data = [vane.data[y*36+35-x] for y in range(36) for x in range(36)]

    jump = Ink(36,36)
    jump.poly([(3,21),(9,14),(18,4),(26,13),(33,19),(26,20),
               (29,24),(20,23),(18,30),(14,24),(7,25),(10,20)],"1f2530")
    jump.poly([(5,19),(11,14),(18,6),(25,14),(30,18),(23,18),
               (26,22),(20,21),(18,26),(15,21),(9,23),(12,18)],"e6c68e")
    jump.path([(7,18),(12,14),(18,7),(24,14),(28,17)],"fff2c6",1)
    jump.path([(11,19),(16,16),(18,12),(20,16),(24,18)],"aa865e")
    jump.path([(17,22),(18,18),(19,21)],"fff3ce")
    jump.path([(15,28),(18,31),(21,27)],"dfbc84")

    rush = Ink(36,36)
    rush.poly([(4,24),(10,18),(8,17),(18,14),(32,6),(23,20),
               (16,23),(10,29),(11,24)],"182a31")
    rush.poly([(6,23),(12,18),(10,18),(19,15),(29,9),(22,18),
               (16,21),(12,26),(13,22)],"a4e0c8")
    rush.path([(12,20),(18,16),(28,10)],"eff2ce")
    rush.path([(16,21),(21,18),(25,14)],"649990")
    rush.line(6,16,12,13,"d5e6c4")
    rush.line(16,26,21,22,"95c6b7")
    rush.dot(4,26,"d8eac9")
    strip("control_glyphs",[vane,right,jump,rush])


def bridge_ironwork(kind):
    # The upper lip is the only walkable edge. Open stays expose the sky
    # behind the service space on tall displays.
    p = Ink(320,256)
    palettes = {
        "brass": ("202a33","344247","52605d","8a7860","bab28c"),
        "grove": ("203137","334b46","526554","818c68","aaa984"),
        "kiln": ("312c35","4a4045","6e5753","9a705a","b89a78")
    }
    ink,shadow,metal,brass,light = palettes[kind]
    for x, flipped in [(4,False),(315,True)]:
        direction = -1 if flipped else 1
        def path(points, color, width=1):
            p.path([(x+direction*dx,y) for dx,y in points],color,width)
        path([(0,0),(0,255)],ink,7)
        path([(2,3),(2,255)],metal,2)
        for y in range(15,256,29):
            path([(-1,y),(6,y)],shadow,3)
            p.dot(x+direction*3,y,brass)
        path([(4,62),(50,9),(62,4)],ink,6)
        path([(4,60),(49,8),(62,3)],metal,2)
        path([(6,57),(6,24),(24,24)],shadow,2)
        path([(8,50),(14,26),(26,17)],brass)
        path([(4,71),(7,70),(13,59)],shadow,2)
    for left,right,drop in [(10,89,31),(90,183,24),(186,310,37)]:
        for offset,c in [(2,ink),(0,metal)]:
            points = []
            for j in range(51):
                t = j/50
                points.append((left+(right-left)*t,3+offset+4*t*(1-t)*drop))
            p.path(points,c)
    for x in [59,135,191,259]:
        p.box(x,0,3,12,ink); p.box(x,9,4,4,brass)
    if kind == "brass":
        p.path([(67,11),(67,77),(72,82),(87,82),(92,77),(92,7)],ink,2)
        for cx,cy,r in [(72,75,6),(89,77,4)]:
            p.el(cx,cy,r,r,ink); p.arc(cx,cy,r-1,r-1,20,278,metal)
            p.dot(cx,cy,brass)
        p.box(206,8,1,47,shadow); p.box(205,55,3,4,brass)
        p.poly([(203,60),(207,56),(211,60),(210,68),(205,70)],ink)
        p.box(205,60,3,5,brass); p.dot(206,60,light)
    elif kind == "grove":
        for x,h in [(26,39),(82,47),(174,27),(274,55),(286,37)]:
            vine(p,x,2,h,3,random.Random(x),metal)
            fern(p,x+1,7,-12,brass,1)
    else:
        for cx,h in [(61,32),(76,49),(82,41),(241,56),(247,38)]:
            p.path([(cx,4),(cx,h-4),(cx+3,h)],ink,4)
            p.line(cx,7,cx,h-5,metal)
            p.box(cx-1,h-8,6,2,brass)
    # The lower gallery is seen from the side. Its diagonal belts, suspended
    # weights, deep boilers and roots never look like additional landing lines.
    if kind == "brass":
        p.path([(39,16),(39,132),(44,140),(52,140),(58,132),(58,36)],shadow,2)
        p.path([(41,16),(41,130),(45,136),(52,136)],metal)
        p.poly([(36,124),(43,118),(53,118),(61,123),(61,164),(57,171),(42,171),(36,164)],ink)
        p.poly([(39,125),(44,122),(45,164),(40,162)],shadow)
        for y in [127,143,159]:
            p.box(38,y,21,3,shadow); p.box(39,y,7,1,brass)
        # The return belt of a capstan crosses the open bay at a steep angle.
        p.path([(287,33),(223,181),(226,184),(292,38)],shadow,2)
        p.path([(303,42),(249,192)],metal)
        p.el(232,199,29,29,ink)
        p.arc(232,199,25,25,160,358,shadow,3)
        p.arc(232,199,24,24,220,308,metal)
        for k in range(7):
            a = .2+k*math.tau/7
            p.line(232+6*math.cos(a),199+6*math.sin(a),232+22*math.cos(a),199+22*math.sin(a),shadow,3)
        p.el(232,199,8,8,shadow); p.el(232,199,4,4,metal)
        p.poly([(228,203),(236,204),(250,255),(212,255)],ink)
        p.path([(227,213),(218,253)],shadow,3)
        p.path([(302,94),(267,174),(276,183),(312,113)],ink,4)
    elif kind == "grove":
        for x,h,direction in [(19,183,1),(34,122,1),(295,152,-1),(280,117,-1)]:
            pts=[(x,1),(x+2*direction,31),(x-3*direction,57),(x+7*direction,h//2),(x+2*direction,h)]
            p.path(pts,shadow,3);p.path([(u+direction,v) for u,v in pts],metal)
            fern(p,x+2*direction,h,24,shadow,direction)
            fern(p,x+4*direction,h-16,18,metal,-direction)
        for x,y,direction in [(4,250,1),(14,239,1),(314,247,-1),(299,253,-1)]:
            fern(p,x,y,61,ink,direction); fern(p,x+8*direction,y,44,shadow,direction)
    else:
        for x,y,r in [(5,203,35),(304,232,54)]:
            p.el(x,y,r,r,ink);p.box(x-r,y,r*2,256-y,ink)
            p.arc(x,y,r-3,r-3,184,354,shadow,3)
            for k in range(5):
                a=(215+k*22)*math.pi/180
                p.box(x+(r-6)*math.cos(a),y+(r-6)*math.sin(a),2,2,metal)
            for d in range(-16,17,5):
                p.box(x+d,y-9,2,15,shadow)
                p.box(x+d,y-8,1,7,brass)
        p.path([(249,17),(249,113),(257,122),(271,122),(278,129),(278,216)],ink,5)
        p.path([(250,25),(250,112),(258,120),(270,120)],metal)
    p.write("bridge_"+kind)

    # A pair of brake lamps mark the collision limits of the suspended
    # platform wherever a wide window shows beyond its ends.
    post = Ink(14,44)
    post.poly([(3,43),(3,35),(5,33),(5,15),(3,12),(3,8),
               (6,6),(7,1),(9,6),(12,8),(12,12),(10,15),(10,32),(13,35),(13,43)],ink)
    post.path([(6,31),(6,15),(4,12)],metal,2)
    post.box(5,9,5,5,brass); post.box(6,9,2,3,light)
    post.box(4,7,7,2,shadow); post.box(5,13,6,2,brass)
    post.box(3,35,10,2,metal); post.box(4,38,6,2,shadow)
    post.write("mooring_"+kind)


def service_works(kind):
    # Ground is the bright walking edge in the separate bridge drawing.
    # The section below it continues into side bays outside the playable span.
    p = Ink(540, 160)
    if kind == "brass":
        shadow, iron, rim, brass = "16272c", "2b3937", "42504a", "837556"
        for x,y,r in [(91,51,26),(124,40,13),(433,54,31),(479,57,18)]:
            cog(p,x+2,y+2,r+1,shadow,iron,.16)
            cog(p,x,y,r,iron,shadow,.16)
            p.arc(x,y,r-3,r-3,196,287,rim)
            p.el(x,y,5,5,rim); p.box(x-2,y-2,3,3,brass)
        for x,s in [(67,1),(502,-1)]:
            p.path([(x,160),(x,62),(x+5*s,56),(x+13*s,53)],shadow,9)
            p.path([(x+s,157),(x+s,64),(x+6*s,58)],iron,3)
        # A driving belt sags below the walking deck between two bearing boxes.
        for dy in [0,4]:
            p.path([(126,29+dy),(159,20+dy),(209,23+dy),(239,27+dy),
                    (281,30+dy),(318,29+dy),(380,25+dy),(427,23+dy)],shadow,3)
        p.path([(127,28),(159,19),(209,22),(238,26)],rim)
        for x,y in [(173,21),(275,30),(366,26)]:
            p.box(x-3,y-3,7,9,shadow);p.box(x-2,y-2,4,4,iron);p.dot(x-1,y-1,brass)
    elif kind == "grove":
        soil, root, raised, light = "22302e","354638","58614b","8e8962"
        rng = random.Random(318)
        edge = [(0,15),(35,20),(64,14),(93,22),(110,4)]
        for x in range(116,430,7):
            edge.append((x,rng.randint(6,19)))
        edge.extend([(430,4),(451,21),(489,15),(514,23),(539,21)])
        p.poly([(0,0),(539,0)]+list(reversed(edge)),soil)
        for x in range(20,530,16):
            y = rng.randint(0,9)
            p.line(x,y,x+rng.randint(2,5),y+1,root)
        for x,y,d,length in [(38,8,1,45),(99,6,1,69),(136,5,-1,37),(177,8,1,56),
                               (255,6,-1,32),(339,5,1,49),(405,7,-1,50),(456,6,1,72),(513,8,-1,44)]:
            pts=[(x,y),(x+3*d,y+8),(x-4*d,y+17),(x+6*d,y+27),(x+10*d,y+length)]
            p.path(pts,root,4);p.path(pts[:-1],raised)
            p.path([(x-4*d,y+17),(x-11*d,y+22),(x-13*d,y+33)],raised)
            for dx,dy in [(11,27),(-12,21)]:
                p.poly([(x+dx*d,y+dy),(x+(dx+8)*d,y+dy-2),(x+(dx+5)*d,y+dy+4)],root)
        for x,y in [(81,31),(196,32),(455,37)]:
            p.el(x,y,4,3,root);p.box(x-1,y-1,2,1,light)
        # The walkable sill ends at x=110 and x=430 in this wider painting.
        # Taper the exposed root banks below it, including their little soil
        # highlights, so neither corner reads as another flat landing.
        clear = (0, 0, 0, 0)
        p.poly([(0,0),(110,0),(93,3),(77,7),(63,6),(44,10),
                (32,9),(16,13),(0,16)],clear)
        p.poly([(430,0),(539,0),(539,22),(526,17),(512,14),
                (494,12),(478,7),(460,8),(445,4)],clear)
    else:
        recess,brick,mortar,ember = "302a32","4a3a3c","64504b","ad6848"
        # Stepped kiln throats disappear into the foundations. Broken parapets
        # give the service level an irregular silhouette at both ends.
        for center,top,width in [(72,17,34),(159,5,44),(290,8,48),(405,5,38),(492,26,32)]:
            p.poly([(center-width,top),(center+width,top),(center+width-4,top+60),
                    (center+width-14,top+64),(center+width-16,top+23),
                    (center+8,top+14),(center-7,top+14),(center-width+14,top+25),
                    (center-width+13,top+66),(center-width+5,top+69)],recess)
            p.path([(center-width+11,top+35),(center-width+12,top+23),(center-10,top+11),
                    (center+9,top+11),(center+width-11,top+23),(center+width-9,top+46)],brick,5)
            for row in range(3):
                for col in range(3):
                    x=center-width+4+col*9+(row%2)*3
                    p.box(x,top+row*4,8,3,brick)
                    if (col+row)%3==0:p.line(x,top+row*4,x+4,top+row*4,mortar)
            for dx in [-10,-7,-4,-1,2,5,8]:
                h=3+(dx+12)%5;p.box(center+dx,top+27-h,1,h,ember)
            p.path([(center-13,top+28),(center+12,top+28)],brick,2)
    p.write("service_works_"+kind)


if __name__ == "__main__":
    control_glyphs()
    for district in STAGES:
        bridge_ironwork(district)
        service_works(district)
