"""Draw the four reference studies and the five live restoration/decor sprites.

The architectural plates and furniture derived from the studies are separate,
checked-in image-generator outputs. Only the reference art goes in Studies.
"""
import math
import random

from draw_room_art import Ink, fern, mix, vine
from paint_districts import bough

W, H = 792, 360
BRASS = 'b88e56'
SUN = 'ffe1a2'


def pointed(cx, tip, half, spring, bottom):
    """Two compound arcs meet in a high point; the springers carry their load."""
    rise = spring - tip
    side = [(cx + half * t, tip + rise * (1 - (1 - t) ** .54))
            for t in (0, .19, .37, .54, .69, .81, .90, .96, .992, 1)]
    return [(cx-half,bottom)] + [(2*cx-x,y) for x,y in reversed(side)] + side[1:] + [(cx+half,bottom)]


def bezel(p, x, y, r, colors):
    for inset,col in colors:
        p.el(x,y,r-inset,r-inset,col)


def panorama(garden=False):
    rng = random.Random(641)
    p = Ink(W,H)
    sky = (['182a42','31536a','77a3a3','6d9189'] if not garden else
           ['252d4a','54657b','b69a83','74978b'])
    for y in range(H):
        t = y / (H-1) * 3
        i = min(2,int(t))
        p.box(0,y,W,1,mix(sky[i],sky[i+1],round((t-i)*23)/23))
    for _ in range(310):
        x,y = rng.randrange(W),rng.randrange(253)
        p.dot(x,y,rng.choice(['749a9f','526e83','698b99','b2b5a1']))
        if rng.randrange(23)==0: p.line(x,y-1,x,y+1,'9baeb0')
    mx,my = ((424,95) if not garden else (451,116))
    p.el(mx,my,22,22,'c6ccc0')
    p.el(mx-2,my-1,20,20,'e7dfb9')
    for _ in range(30):
        dx,dy=rng.randint(-17,17),rng.randint(-17,17)
        if dx*dx+dy*dy < 269:
            p.el(mx+dx,my+dy,rng.randint(1,4),rng.randint(1,2),'ccceb8')
    for x,y in [(41,165),(376,141),(563,96),(227,99),(430,106),(751,112)]:
        p.poly([(x-48,y+2),(x-14,y),(x-6,y-4),(x+10,y-5),(x+23,y-2),(x+40,y),(x+64,y+2)],'64858f')
    for level,(base,col) in enumerate([(219,'668792'),(235,'517680'),(252,'40606d'),(271,'334e5a')]):
        pts=[(-8,base)]
        for x in range(-8,W+14,9):
            y = base - 13*math.sin(x*.014+level) - 12*math.sin(x*.027-level) + rng.randrange(-3,4)
            pts.append((x,y))
        p.poly(pts+[(W,H),(-8,H)],col)
        for k in range(4+2*level):
            x = rng.randrange(W); y = base-rng.randint(9,30)
            p.box(x-2,y,5,45,col)
            p.poly([(x-4,y),(x,y-11),(x+4,y)],col)
            if level==2:
                p.dot(x,y+2,'bbaf89')
    for x in range(-8,W+7,5):
        y = 258 + math.sin(x*.037)*14+rng.randrange(-8,8)
        h = rng.randint(7,20)
        for i in range(3):
            p.poly([(x,y-h+i*4),(x-2-i*1.8,y-h/2+i*5),(x+3+i*1.4,y-h/2+i*5)],'2b4853')
    return p


def masonry(p, x0, y0, w, h, seed, base, row=12):
    rng=random.Random(seed)
    for j,y in enumerate(range(y0,y0+h,row)):
        x=x0-rng.randrange(29)
        while x < x0+w:
            width=rng.randrange(18,43)
            col=mix(base,rng.choice(['6e8181','102331','46514f']),rng.uniform(.035,.15))
            start=max(x0,x)
            p.box(start,y,min(x0+w,x+width)-start,row-1,col)
            if rng.randrange(4)==0:
                p.line(start+2,y+1,min(start+width*.48,x0+w-1),y+1,mix(base,'87958d',.18))
            if rng.randrange(6)==0:
                p.path([(start+6,y+row-2),(start+7,y+row-4),(start+9,y+row-5)],base)
            x+=width+1


def window(p,view,x,top,r,spring,bottom):
    for inset,col in [(-9,'182935'),(-7,'42515b'),(-5,'526267'),(-4,'263943'),(-2,'78807a'),(0,'202f36')]:
        p.poly(pointed(x,top+inset,r-inset,spring,bottom),col)
    mask=Ink(r*2+1,bottom-top+2)
    mask.poly(pointed(r,0,r-2,spring-top,bottom-top),'ffffff')
    for yy in range(mask.h):
        row=(yy+top)*W+x-r
        for xx in range(mask.w):
            if mask.data[yy*mask.w+xx][3]:
                p.dot(x-r+xx,top+yy,view.data[row+xx])
    # Copper tracery, with the landscape visible between its narrow ribs.
    for dx in [-r*.47,r*.47]:
        px=x+dx
        rib=pointed(px,top+(spring-top)*.73,r*.44,spring+8,bottom)
        p.path(rib,'3b5359',3)
        p.path(rib,'889385')
    for y in range(spring+11,bottom,26):
        p.line(x-r+2,y,x+r-1,y,'435b62')
    p.box(x-r-7,bottom,2*r+15,3,'6a7976')
    p.box(x-r-5,bottom+3,2*r+12,5,'283d47')


def medallion(p,x,y,r):
    def at(t,dist):
        return (x+r*dist*math.cos(t),y+r*dist*math.sin(t))
    bezel(p,x,y,r,[(0,'243640'),(1,'798780'),(3,'414f56'),(5,'8d8b78'),(6,'263a43'),(9,'799394'),(10,'567f85')])
    for k in range(12):
        a = math.tau*k/12 - math.pi/2
        def petal(v): return at(a+v[0],v[1])
        palette = [('779d9e','abc1af','58848a'),('758b9b','a5afa9','546e88'),
                   ('b5977e','d9bb91','827a78'),('658c92','a5b6a3','507783')]
        mid,high,low=palette[k%4]
        pts=[petal(s) for s in [(-.055,.30),(-.19,.58),(-.165,.73),(0,.84),(.165,.73),(.19,.58),(.055,.30)]]
        p.poly(pts,'324a51')
        p.poly([petal(s) for s in [(-.06,.37),(-.15,.59),(-.128,.71),(0,.79),(.13,.71),(.152,.59),(.06,.37)]],mid)
        p.poly([petal(s) for s in [(-.12,.58),(0,.76),(0,.56),(-.02,.42)]],high)
        p.poly([petal(s) for s in [(.14,.60),(.12,.71),(.03,.76),(.025,.56),(.03,.45)]],low)
        p.path([at(a,.37),at(a,.56),at(a-.12,.60)],'516f72')
        p.line(*at(a+.23,.74),*at(a+.23,.86),'a9afa0')
        p.dot(*at(a,.93),'bcc0a7')
    bezel(p,x,y,r*.33,[(0,'243b44'),(2,'afa380'),(3,'385963'),(4,'6b9694')])
    # The moth keeper's wings form the heart of the rose, a motif repeated on the threshold.
    for s in [-1,1]:
        p.poly([(x,y+2),(x+s*r*.25,y-r*.14),(x+s*r*.22,y+.02*r),(x+s*r*.08,y+.10*r)],'dfca99')
        p.path([(x,y+2),(x+s*r*.19,y-r*.08),(x+s*r*.10,y+.01*r)],'ad987e')
        p.poly([(x,y+3),(x+s*r*.16,y+.11*r),(x+s*r*.10,y+.19*r),(x,y+.11*r)],'a5b3a0')
    p.line(x,y-4,x,y+7,'f2d899',2)
    p.path([(x,y-3),(x-3,y-7),(x-4,y-7)],'e6d3a4')
    p.path([(x+1,y-3),(x+4,y-7),(x+5,y-7)],'e6d3a4')


def pillar(p,x,top,bottom,w):
    p.poly([(x-w,top),(x+w,top),(x+w*.65,top+18),(x+w*.64,bottom-12),(x+w,bottom),(x-w,bottom),(x-w*.64,bottom-12),(x-w*.64,top+18)],'1a2934')
    for dx,thick,col in [(-.62,.24,'596467'),(-.33,.17,'344953'),(-.15,.22,'43555d'),(.09,.26,'2f414d'),(.41,.15,'4d5b60')]:
        p.box(x+w*dx,top+12,max(1,w*thick),bottom-top-21,col)
    for yy in [top+8,top+12,bottom-11,bottom-7,bottom-3]:
        p.box(x-w,yy,2*w+1,3,'2f434b');p.box(x-w,yy,2*w,1,'69736f')
    for yy in range(top+42,bottom-14,43):
        p.box(x-w*.62,yy,w*1.27,2,'273a45')
        p.box(x-w*.62,yy+2,w*.3,1,'576368')


def hall():
    rng=random.Random(658)
    p=Ink(W,H,'283641')
    masonry(p,0,0,W,H,683,'35434e')
    view=panorama()
    # A continuous band of traceried lancets behind the doors and the playable gallery.
    for x in range(12,W+42,96):
        window(p,view,x,83,30,151,259)
    # The great west window occupies an entire bay of its own.
    window(p,view,396,28,79,135,255)
    medallion(p,396,137,57)
    for k in range(3):
        cx=365+31*k
        rib=pointed(cx,187,13,207,254)
        p.path(rib,'324d56',3);p.path(rib,'88938a')
        p.line(cx,204,cx,254,'698284')
    for xx in range(-36,W+74,96):
        for offset,col in [(0,'1d2b38'),(4,'485760'),(6,'354551')]:
            p.path([(xx+offset,-4),(xx+offset-4,20),(xx+offset-19,44),(xx+offset-38,61),(xx+offset-46,78)],col,3)
            p.path([(xx+offset,-4),(xx+offset+3,20),(xx+offset+18,44),(xx+offset+38,61),(xx+offset+46,78)],col,3)
    for x in [60,156,252,540,636,732]:
        pillar(p,x,82,313,13)
    # Ribs spring away from the rose at the upper corners instead of crossing its glass.
    for side in [-1,1]:
        for dx,line,col in [(0,7,'1b2c39'),(-1,2,'67716f'),(4,3,'47565e')]:
            p.path([(396+side*(16+dx),-3),(396+side*(70+dx),16),(396+side*(116+dx),49),
                    (396+side*(143+dx),84),(396+side*(144+dx),98)],col,line)
        xx=396+side*111
        # Weathered swallowtail standards carry the moon and spool crest.
        p.line(xx-13,76,xx+14,76,'7c7767',2)
        p.poly([(xx-12,78),(xx+12,78),(xx+11,139),(xx+4,135),(xx,145),(xx-9,139)],'344852')
        p.poly([(xx-10,79),(xx-6,79),(xx-7,135),(xx-10,136)],'49616a')
        p.poly([(xx-5,80),(xx+5,80),(xx+5,138),(xx,141),(xx-4,137)],'405460')
        p.path([(xx,94),(xx+7,106),(xx,118),(xx-7,106),(xx,94)],'a2997a')
        p.arc(xx,107,4,4,45,300,'b5a183')
        p.dot(xx,126,'aa997d')
        for tail in [0,4,10]:
            p.dot(xx-10+tail,134+tail%3,'9a8e75')
    # Low choir screen and a shadowed cloister, below the stained glass.
    p.box(0,268,W,3,'283a45')
    for x in range(-4,W+40,32):
        p.poly(pointed(x,270,12,283,307),'273b45')
        p.path(pointed(x,271,11,283,306),'485b61')
        p.line(x-11,285,x-11,306,'617177')
    p.box(0,307,W,3,'5a6666')
    p.box(0,311,W,49,'2b3b43')
    masonry(p,0,315,W,45,119,'384950',8)
    # Cold moonbeams cross the stone in soft, broad bands with a feathered edge.
    for y in range(162,H):
        for center,w,strength in [(358-(y-162)*.48,11+(y-162)*.05,.107),
                                  (416-(y-162)*.48,5+(y-162)*.035,.08)]:
            for x in range(max(0,int(center-w)), min(W,int(center+w)+1)):
                a=max(0,1-abs(x-center)/w)*strength
                sample=p.data[y*W+x];p.dot(x,y,mix(sample,'adc9ba',round(a*22)/22))
    for xx in [17,173,619,761]:
        vine(p,xx,-4,rng.randint(44,88),5,rng,'324f50')
    return p


def sanctuary():
    rng=random.Random(916)
    p=panorama(True)
    # The sanctuary is a glass conservatory cut into the old west tower.
    for x in range(-35,W+40,67):
        p.path([(x-15,0),(x-8,83),(x+11,163),(x+22,235),(x+26,320)],'3c545c',4)
        p.path([(x-15,0),(x-8,83),(x+11,163),(x+22,235),(x+26,320)],'708380')
    for y in [54,128,205,264]:
        p.path([(0,y+11),(161,y+2),(340,y-4),(468,y-4),(638,y+1),(792,y+10)],'435961',3)
    for xx in [134,658]:
        pillar(p,xx,0,H,17)
    for x in range(W):
        y=284+5*math.sin(x*.028)+9*math.sin(x*.011)
        p.box(x,y,1,H-y,'324f51')
    for xx in range(-12,W+15,9):
        fern(p,xx,293+rng.randint(-4,5),rng.randint(8,27),rng.choice(['47675d','567769','648370']),rng.choice([-1,1]))
    # A single sweeping bough shelters Loom's bed. Blossom is earned separately.
    for x,y,s in [(214,352,1),(578,345,-1)]:
        pts=[(x,y),(x+s*19,270),(x+s*7,217),(x+s*25,165),(x+s*65,136),(x+s*91,93)]
        for color,width,shift in [('293e44',13,0),('51635c',5,-3),('677a66',2,-4)]:
            p.path([(xx+shift,yy) for xx,yy in pts],color,width)
        bough(p,[(x+s*17,206),(x-s*8,174),(x-s*41,151),(x-s*52,130)],5,'384e4c','4d6c5d',16,rng)
        for k in range(5):
            xx,yy=pts[2+k%4]
            u,v=xx+s*rng.randrange(8,32), yy-rng.randrange(25,45)
            bough(p,[(xx,yy),(u,v),(u+s*18,v-13)],4,'40584f','688771',16,rng)
    for x,y in [(301,86),(532,121),(275,146)]:
        p.line(x,y-46,x,y-8,'4b5d5e')
        p.poly([(x-7,y-6),(x,y-14),(x+7,y-6),(x+5,y+7),(x,y+11),(x-5,y+7)],'485656')
        p.poly([(x-4,y-5),(x,y-9),(x+4,y-5),(x+3,y+4),(x,y+6),(x-3,y+4)],'d8b285')
        p.box(x-1,y-6,2,8,'f3d59c')
    p.box(0,301,W,5,'607975');p.box(0,306,W,54,'334a4d')
    masonry(p,0,311,W,49,62,'3f5654',9)
    for xx in range(-11,W+12,15):
        if rng.choice([True,False]):
            fern(p,xx,358,rng.randint(8,21),rng.choice(['405e52','47695a']),rng.choice([-1,1]))
    return p


def crypt():
    rng=random.Random(93)
    p=Ink(544,236,'1e2e36')
    masonry(p,0,0,544,236,721,'293b40',10)
    for x in range(0,545,68):
        for inset,col in [(0,'354a4c'),(3,'52605b'),(4,'293e43'),(7,'122733')]:
            p.poly(pointed(x,11+inset,31-inset,42,218),col)
        p.path(pointed(x,22,20,44,220),'243d44',3)
        for v in range(5):
            xx=x+rng.randrange(-15,16); y=53+rng.randrange(138)
            p.box(xx,y,3,1,'2c4448')
        pillar(p,x+34,40,202,6)
    p.box(0,0,544,3,'718077');p.box(0,3,544,3,'435354');p.box(0,7,544,2,'172f36')
    for x in range(-15,544,16):
        p.box(x,6,7,3,'56635d')
    for x in range(7,544,31):
        vine(p,x,0,rng.randrange(12,57),3,rng,'34524d')
    return p


def doorway(main=False, open_door=True):
    w,h=(99,114) if main else (53,69);p=Ink(w,h);x=w//2
    r=(34 if main else 20); sy=(44 if main else 30)
    for i,c in [(0,'101f2b'),(2,'697371'),(4,'40555b'),(7,'263944'),(9,'9d8b6e'),(10,'526367'),(12,'152934')]:
        k=i if main else round(i*.6)
        p.poly(pointed(x,3+k,r-k,sy,h-3),c)
    outer=r-(13 if main else 8); top=(18 if main else 11)
    colors=(['644e47','a27659','dfa565','f3c779','ffe0a2'] if main else
            ['334a51','4d6163','657d76','7f9585','a9ad8d'] if open_door else
            ['2b3842','35444b','3a494f','3a494f','3a494f'])
    for i,col in enumerate(colors):
        p.poly(pointed(x,top+i*2,outer-i,sy+3,h-6),col)
    if open_door:
        # Depth inside the arch: overlapping stair risers, nested portal and lamp.
        p.poly(pointed(x,sy+9,outer*.54,sy+21,h-9),colors[1])
        p.poly(pointed(x,sy+13,outer*.39,sy+23,h-10),colors[3])
        for i in range(4):
            yy=h-12-i*i*.98
            p.box(x-outer+1+i*2,yy,2*(outer-i*2)-2,1,colors[1])
        p.dot(x-1,sy+22,SUN if main else 'c0c9a4')
    else:
        for dx in [-9,-5,0,5,9]:
            p.line(x+dx,sy+2,x+dx,h-6,'2a3940')
        p.path([(x-12,h-24),(x+11,h-34)],'5c5e57',3)
        p.box(x-1,h-25,4,6,'b18a62')
    for side in [-1,1]:
        xx=x+side*(r-4)
        for yy in range(sy+2,h-6,14 if main else 11):
            p.box(xx-3,yy,8,2,'263944');p.box(xx-3,yy+2,7,1,'6c7670')
        p.box(xx-5,sy-2,11,3,'596b6c')
        p.box(xx-6,h-10,13,4,'394e52')
        p.line(xx-5,h-10,xx+5,h-10,'a19378')
    for side in [-1,1]:
        if main:
            pts=[(x,20),(x+side*14,10),(x+side*12,19),(x+side*5,23),(x,22)]
            p.poly(pts,'bba16f');p.line(x+side*3,20,x+side*11,14,'f3d298')
    p.box(x-r-4,h-5,2*r+9,3,'33494b');p.box(x-r-5,h-5,2*r+11,1,'b5a484')
    return p


def lamp(lit):
    p=Ink(18,28);x=8
    p.path([(x-6,3),(x-1,3),(x+2,7),(x+2,10)],'586863',2)
    p.dot(x-5,3,'a49878')
    p.poly([(x-6,14),(x+1,7),(x+8,14),(x+6,22),(x+1,25),(x-4,22)],'25383f')
    p.poly([(x-4,14),(x+1,10),(x+6,14),(x+4,21),(x+1,23),(x-2,20)],'e0ab6f' if lit else '43575a')
    p.poly([(x-1,14),(x+2,12),(x+3,16),(x+1,20),(x-1,19)],'ffe7ac' if lit else '5c6c68')
    p.line(x-5,14,x+7,14,'9e8b68' if lit else '61716a')
    p.dot(x+1,26,BRASS)
    return p


def bed():
    p=Ink(64,35)
    for xx in [6,55]:
        p.box(xx,16,4,17,'314b49');p.box(xx,13,7,3,'7c8b73')
    p.poly([(2,17),(10,18),(24,23),(42,23),(56,17),(62,13),(59,24),(49,30),(20,31),(6,25)],'385048')
    p.path([(3,18),(19,25),(40,26),(57,20),(62,15)],'a09973',2)
    p.poly([(9,20),(15,16),(23,14),(37,16),(47,18),(54,17),(45,23),(26,24),(18,22)],'899b82')
    p.poly([(12,20),(19,16),(26,17),(22,21)],'c5c5a3')
    for x in range(3,20,3):
        p.line(x,28,x+4,30,'5a725d')
    fern(p,7,19,16,'719477',-1)
    return p


def flower():
    p=Ink(39,36)
    fern(p,20,34,27,'547b63',-1);fern(p,19,34,23,'809779',1)
    p.path([(18,34),(18,23),(22,16),(24,8),(28,5)],'a7ae83')
    for x,y in [(28,5),(11,13),(23,17)]:
        p.poly([(x-4,y),(x-2,y-2),(x,y),(x+1,y-3),(x+3,y-2),(x+3,y+2),(x,y+4)],'d69488')
        p.dot(x,y+1,'f8d39a')
    return p


def memorial():
    p=Ink(38,50)
    for x in (3,31):
        p.box(x,4,4,44,'4c605c');p.box(x,5,1,38,'839080')
    p.box(2,3,34,4,'66766b');p.line(3,3,33,3,'b7aa8b')
    p.box(16,7,4,6,'9b8a69')
    p.poly([(8,32),(11,28),(12,20),(15,15),(20,14),(24,17),(26,22),(27,29),(30,33),(29,36),(9,36)],'8f7255')
    p.path([(10,31),(14,26),(15,20),(18,17)],'d1ae74',2)
    p.box(9,32,20,2,'cba46c');p.box(16,36,5,4,'a88e66')
    p.box(1,46,36,3,'3e4e4e')
    return p


if __name__ == '__main__':
    for name, study in [('nave', hall()), ('conservatory', sanctuary()), ('crypt', crypt()),
                        ('threshold', doorway(True))]:
        study.write('../Studies/castle_' + name + '_study')
    for name,plate in [('lamp_cold',lamp(False)),('lamp_warm',lamp(True)),('nest',bed()),
                       ('bellflowers',flower()),('memorial',memorial())]:
        plate.write('castle_'+name)
