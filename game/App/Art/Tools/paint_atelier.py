"""Paint the wardrobe overlays on Loom’s own eight cels, castle textiles, glass and insects."""
import math
import random
from draw_room_art import Ink, fern, mascot, mix, rgba, strip, vine

gold, amber, deep = 'e8bd78', 'a57a52', '30353c'
mint, leaf, spruce = 'b8d3ac', '80a38b', '385d58'


def garment(kind, frame):
    bob = (0, 0, -1, 0, 1, -1, 0, 2)[frame]
    original = mascot('wick', frame)
    dyed = mascot('wick', frame, ('c390b5', '926f9c', '655e88', 'c8e6c0'))
    layer = Ink(33, 34)
    for y in range(34):
        for x in range(33):
            color = original.data[y * 33 + x]
            if kind == 'tarnSilk' and color == rgba('de7152'):
                edge = (x + y - bob) % 7 == 1
                layer.dot(x, y, gold if edge else ('86c3b6' if y % 2 == 0 else '558a90'))
            if kind == 'foxglove' and color != dyed.data[y * 33 + x]:
                # Repaint only exposed wing fabric. Foreground cheek, clasp and
                # scarf occlude even the raised wing in the real painter's order.
                silk = dyed.data[y * 33 + x]
                if (x * 2 + y - bob) % 9 == 1:
                    silk = 'e4dcbb'
                layer.dot(x, y, silk)
    return layer


def silk_spool():
    p = Ink(30, 30)
    p.poly([(5,18),(13,6),(21,12),(16,22),(12,24)], '3f565d')
    for j in range(7):
        p.line(10-j*.66,11+j,19-j*.68,15+j,'74a8aa' if j%2 else '94c4b8')
    p.path([(9,10),(12,6),(22,12),(20,15)], gold,2)
    p.path([(4,18),(13,24),(16,21)], amber,2)
    p.path([(14,19),(20,20),(19,24),(24,25),(26,23)], '97c7ba',2)
    p.dot(24,25,gold)
    return p


def eyespot():
    p = Ink(30,30)
    p.poly([(22,4),(21,15),(15,23),(5,26),(3,22),(7,12),(12,8)],'4d4663')
    p.poly([(20,7),(17,16),(12,22),(5,24),(7,16),(12,11)],'a8799a')
    p.path([(19,8),(12,14),(7,21)],'dbb1b3')
    for x,y in [(13,15),(9,20),(16,11)]:
        p.el(x,y,2,2,'76648b');p.dot(x,y,mint)
    return p


def thread(petal):
    p = Ink(17,13)
    if petal:
        p.poly([(2,9),(3,4),(8,5),(13,1),(13,6),(9,9),(4,10)],spruce)
        p.poly([(4,8),(5,5),(9,6),(12,3),(10,7),(6,9)],mint)
        p.dot(2,9,gold)
    else:
        p.path([(2,7),(6,4),(12,5),(14,7),(10,9),(5,9),(2,7)],amber)
        p.path([(3,7),(7,5),(12,5)],'ffdda0')
        p.dot(13,7,'d39d63')
    return p


def terrarium():
    p=Ink(32,39)
    p.el(16,34,13,3,deep)
    p.poly([(4,30),(5,18),(10,12),(12,9),(20,9),(23,13),(27,18),(28,30)],'435b61')
    p.poly([(6,29),(7,19),(11,14),(13,11),(19,11),(22,15),(25,19),(26,30)],'30494b')
    p.el(16,30,10,2,'6b6850')
    fern(p,15,29,13,'89ab82',1);fern(p,17,30,10,'587963',-1)
    p.path([(7,23),(8,18),(12,13)],'b2c5b0')
    p.dot(23,23,'b8dbbf');p.dot(19,25,gold);p.dot(13,19,mint)
    p.line(5,31,27,31,amber,2);p.line(8,32,21,32,gold)
    p.box(12,7,8,3,amber);p.box(14,5,4,3,gold);p.dot(14,4,'d5e1c7')
    return p


def standard():
    p = Ink(35,61)
    p.poly([(5,55),(7,50),(10,49),(12,52),(16,55)],deep)
    p.line(9,52,9,3,amber,2);p.line(9,8,28,8,gold,2)
    p.poly([(13,10),(27,10),(27,40),(22,37),(19,44),(13,39)],'624d68')
    p.path([(14,11),(14,38),(18,42)],'aa8095')
    p.el(20,20,4,5,gold);p.el(22,18,4,5,'624d68')
    for x,y in [(23,26),(17,30),(24,33),(16,15)]:
        p.dot(x,y,mint)
    for x,y in [(18,44),(27,40),(29,9)]:
        p.line(x,y,x,y+3,amber);p.el(x,y+4,2,2,gold);p.line(x-2,y+6,x+2,y+6,amber)
    p.el(10,4,2,2,gold)
    return p


def crown():
    p=Ink(85,72)
    p.line(42,0,42,24,deep,2)
    for j in range(0,23,4): p.dot(42,j,gold)
    p.path([(42,18),(36,30),(20,38),(11,38)],amber)
    p.path([(42,18),(48,30),(63,38),(74,38)],amber)
    for x,y in [(11,37),(27,43),(42,48),(57,43),(74,37)]:
        p.path([(42,32),(42+(x-42)*.5,42),(x,y+4)],'776c5b',2)
        p.line(x,y-8,x,y,gold)
        p.poly([(x-5,y),(x-3,y-3),(x+3,y-3),(x+5,y),(x+3,y+9),(x,y+12),(x-3,y+9)],deep)
        p.poly([(x-3,y),(x+3,y),(x+2,y+6),(x,y+9),(x-2,y+6)],'b6885a')
        p.poly([(x-2,y+1),(x+1,y+1),(x+1,y+6),(x,y+8),(x-1,y+6)],'ebba78')
        p.line(x-1,y+2,x-1,y+5,'ffe3a3')
        p.line(x-4,y,x+4,y,'bd9b66')
        p.line(x+2,y+1,x+1,y+7,'665e53');p.line(x-2,y+7,x+2,y+7,'91734e')
        p.dot(x,y+12,gold)
    return p


def canopy():
    p=Ink(78,65)
    for x in (7,69):
        p.line(x,58,x,13,'5a5050',3)
        p.line(x,50,x,15,amber)
        p.el(x+1,11,3,3,gold)
    p.poly([(4,13),(39,5),(73,14),(72,23),(67,28),(61,23),(57,29),(50,22),(42,26),(36,20),(28,25),(22,20),(14,24),(6,22)],'665569')
    p.path([(5,14),(38,7),(73,15)],'c9a283',2)
    for x in range(10,71,6):p.path([(x,16),(x+2,19),(x+4,16)],'a9868a')
    p.poly([(8,21),(18,22),(13,34),(11,46),(6,51),(10,34)],'806279')
    p.poly([(62,23),(70,21),(67,34),(74,49),(67,45),(63,32)],'896c81')
    p.path([(7,42),(13,40)],gold);p.path([(65,40),(71,42)],gold)
    return p


def vine_wall():
    p=Ink(74,68);r=random.Random(260)
    p.path([(2,0),(3,10),(10,14),(21,12),(34,16),(54,10),(69,13),(74,9)],spruce,2)
    for x in (4,10,25,38,42,61,70):
        length = r.randint(18,48)
        vine(p,x,8,length,3,r,'526f61')
        for d in range(11,length,9):
            y=8+d;xx=x + math.sin(d/14)*3
            p.poly([(xx,y),(xx+5,y-2),(xx+3,y+2)],leaf)
            if r.random()<.48:p.el(xx-2,y+2,2,2,'ab8298');p.dot(xx-2,y+1,'dec29f')
    return p


def moth(frame):
    p=Ink(13,10)
    width=[5,3,2,4][frame]
    for sign in [-1,1]:
        p.poly([(6,5),(6+sign*width,1),(6+sign*width,5),(6+sign*2,7),(6,6)],'b997a2')
        p.dot(6+sign*(width-1),3,'f3d4b0')
    p.line(6,3,6,7,amber)
    return p


def countercloth():
    # Dark woven serge, selvage stitching and tarnished brass corner caps.
    p=Ink(128,128,'1a2931')
    rng=random.Random(497)
    for y in range(128):
        for x in range(128):
            if (x-y)%6==0:
                p.dot(x,y,'1d2d34')
            elif rng.randrange(5)==0:
                p.dot(x,y,'1b2b32')
    for r,c in [(0,'333238'),(1,'70513d'),(2,'967450'),(3,'554c40'),(4,'263438')]:
        p.path([(r,r),(127-r,r),(127-r,127-r),(r,127-r),(r,r)],c)
    for i in range(12,116,4):
        for v in [6,121]:
            p.line(i,v,i+1,v,'545c51')
            p.line(v,i,v,i+1,'47554e')
    for ox,oy,dx,dy in [(0,0,1,1),(127,0,-1,1),(127,127,-1,-1),(0,127,1,-1)]:
        def point(x,y):return ox+x*dx,oy+y*dy
        p.poly([point(x,y) for x,y in [(2,2),(18,2),(15,5),(7,5),(5,7),(5,15),(2,18)]],'9b7850')
        p.path([point(2,16),point(2,2),point(17,2)],'c39c66')
        p.dot(*point(4,4),'4b493d')
    return p


def fabrics():
    p=Ink(40,20)
    for i,col in enumerate(['557e81','92718c','aa875e']):
        x=3+i*10;y=8-i*2
        p.poly([(x,y),(x+6,y-2),(x+10,y+3),(x+4,y+7),(x,y+5)],col)
        p.path([(x,y+1),(x+5,y+4),(x+9,y+1)],mix(col,'fbdeb5',.40))
    p.path([(1,17),(38,17),(38,13)],amber,2)
    return p


if __name__ == '__main__':
    for key in ('tarnSilk','foxglove'):
        strip('wear_'+key,[garment(key,f) for f in range(8)])
    for name,plate in [('tarnSilk',silk_spool()),('foxglove',eyespot()),('honeyStitch',thread(False)),
                       ('glassThread',thread(True)),('dewJar',terrarium()),('moonStandard',standard())]:
        plate.write('atelier_'+name)
    for name,plate in [('lantern_crown',crown()),('woven_bower',canopy()),('vine_wall',vine_wall()),('swatches',fabrics())]:
        plate.write('castle_'+name)
    strip('castle_velvet_moth',[moth(i) for i in range(4)])
    countercloth().write('atelier_countercloth')
