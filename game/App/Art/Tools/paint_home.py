"""Pixel masters for the Shuttle House doorway, mill furniture and cast-letter sign."""
import math
from draw_room_art import Ink

iron = '192c35'
shadow = '12232c'
teal = '315252'
edge = '60827a'
brass = 'bc9155'
gold = 'edd19a'
ivory = 'fff0be'
rust = '835844'

# Individually drawn outlines. The diagonals echo a throw of the shuttle;
# the bent crossbars on the O's carry a small flash of the keeper's antennae.
letters = {
    'L': (24, [[(2,0),(16,0),(13,4),(11,4),(11,22),(17,22),(24,16),(22,29),(0,29),(3,25),(3,4),(0,4)]]),
    'O': (27, [[(7,0),(20,0),(26,6),(26,22),(19,29),(6,29),(0,23),(0,7)],
               [(9,7),(13,5),(17,7),(17,22),(13,24),(9,22)]]),
    'M': (34, [[(0,0),(12,0),(17,11),(22,0),(34,0),(31,4),(31,25),(33,29),(20,29),(23,25),(23,12),(17,25),(10,12),(10,25),(12,29),(0,29),(3,25),(3,4)]]),
    'R': (28, [[(0,0),(19,0),(25,5),(25,13),(19,18),(27,29),(16,29),(10,19),(10,25),(12,29),(0,29),(3,25),(3,4)],
               [(10,5),(16,5),(18,7),(18,11),(16,13),(10,13)]]),
    'U': (28, [[(0,0),(14,0),(11,4),(11,21),(13,24),(17,23),(18,21),(18,4),(16,0),(28,0),(25,4),(25,22),(18,29),(7,29),(2,24),(2,4)]]),
    'S': (26, [[(6,0),(25,0),(22,10),(18,6),(10,6),(9,9),(20,14),(24,18),(24,23),(18,29),(0,29),(3,19),(7,23),(14,23),(16,21),(14,19),(4,15),(1,12),(1,6)]]),
    'H': (29, [[(0,0),(14,0),(11,4),(11,11),(19,11),(19,4),(16,0),(29,0),(26,4),(26,25),(29,29),(16,29),(19,25),(19,18),(11,18),(11,25),(14,29),(0,29),(3,25),(3,4)]])
}

def logo():
    p = Ink(146,72)
    for word, ox, oy, face, high, dim, bevel in [
            ('LOOM', 4, 1, 'f5dfab', 'fff1cb', 'ddbd87', 'a4764b'),
            ('RUSH', 19, 36, 'e4a855', 'ffcc74', 'c68949', '8a583c')]:
        mask = Ink(p.w,p.h)
        cursor = ox
        for ch in word:
            width, outlines = letters[ch]
            for i, ring in enumerate(outlines):
                coords = [(cursor+x+(29-y)//9,oy+y) for x,y in ring]
                mask.poly(coords, 'ffffff' if i == 0 else (0,0,0,0))
            cursor += width+3
        pts = {(x,y) for y in range(p.h) for x in range(p.w) if mask.data[y*p.w+x][3]}
        for x,y in pts:
            p.box(x-1,y,4,5,shadow)
        for x,y in pts:
            color = face if (y-oy)%30 < 20 else dim
            if (x,y-1) not in pts or (x-1,y) not in pts: color = high
            if (x,y+1) not in pts: color = bevel
            p.dot(x,y,color)
    # The left flourish is a shuttle, built up in three ribs like Loom's wing.
    for n,length in enumerate([16,12,7]):
        p.poly([(1+n*2,42+n*5),(length+n*2,45+n*5),(length+n*2-3,47+n*5),(5+n*2,46+n*5)],shadow)
        p.line(2+n*2,43+n*5,length+n*2-2,45+n*5,'91b4a0')
    return p

def station():
    p=Ink(104,107)
    # Low lean-to, enamel rain tiles and copper end grain.
    p.poly([(51,47),(90,45),(100,54),(100,97),(55,100)],shadow)
    p.poly([(59,54),(99,55),(97,95),(59,96)],'3b4242')
    for y in (57,68,79,90):
        p.box(58,y,40,2,'29373a')
        for x in (65+(y%3)*5,86+(y%4)):p.box(x,y+2,2,8,'29373a')
    for x in (73,82):
        p.box(x,62,7,17,'172c35');p.box(x+1,63,5,13,'776e4e')
        p.box(x+2,64,3,8,'ae9c63');p.box(x+1,68,5,1,'4c5146')
    p.poly([(58,40),(89,41),(103,53),(95,56),(54,52)],iron)
    p.line(60,41,90,43,edge);p.line(91,44,101,52,teal,2)
    p.box(91,26,5,16,shadow);p.box(89,24,9,4,teal);p.box(90,24,7,1,edge)
    # The pointed throat has overlapping archivolts, not a flat yellow hole.
    def arch(dx,base,tip,half,col):
        x=42+dx
        p.poly([(x-half,base),(x-half,tip+22),(x-half+4,tip+14),(x-8,tip+5),(x,tip),
                (x+8,tip+5),(x+half-4,tip+14),(x+half,tip+22),(x+half,base)],col)
    arch(0,102,4,34,shadow)
    arch(0,101,6,32,edge)
    arch(0,101,9,30,'456467')
    arch(0,101,13,27,iron)
    arch(0,100,16,25,brass)
    arch(0,100,19,22,'56483e')
    arch(0,100,22,20,'a85e39')
    arch(0,100,24,18,'dc9452')
    arch(0,100,27,16,'f5c47c')
    arch(0,100,30,14,'ffe1a0')
    # Passage recedes into a sunlit glasshouse and a second set of rails.
    p.box(28,91,29,8,'b4955e')
    p.path([(32,99),(40,86),(45,86),(51,99)],'ffe7a7',2)
    for x,h in [(28,10),(32,6),(52,8),(55,16)]:
        p.box(x,90-h,2,h,'c99356')
    p.path([(28,69),(42,57),(56,68)],'d89e61')
    p.path([(28,71),(42,59),(56,70)],'f1bb76')
    p.line(42,61,42,84,'dfa969')
    for base in (12,62):
        p.box(base,46,8,55,teal);p.box(base+1,46,1,54,edge)
        for y in (49,70,94):
            p.box(base-2,y,12,3,iron);p.line(base-1,y,base+8,y,brass)
    p.path([(11,40),(18,25),(30,14),(42,8),(57,19)],'82a08d')
    for x,y in ((15,32),(22,23),(30,16),(51,15),(60,23),(67,34)):
        p.box(x,y,3,3,iron);p.dot(x,y,gold)
    p.poly([(30,28),(42,15),(54,28),(42,39)],iron)
    p.poly([(35,28),(42,21),(49,28),(42,35)],brass)
    p.poly([(38,28),(42,23),(46,28),(42,32)],ivory)
    p.box(5,100,74,4,shadow);p.box(7,99,68,2,edge);p.box(11,98,55,1,gold)
    p.box(3,104,81,2,teal)
    for x in (4,78):
        p.box(x,85,2,14,iron)
        p.box(x-3,79,8,8,iron);p.box(x-2,80,6,5,'dba565');p.box(x,80,2,4,ivory)
        p.box(x-4,77,10,2,teal)
    return p

def bench():
    p=Ink(66,44)
    for x in (10,14,50,56):
        p.line(x,41,x+(1 if x<20 else -1),12,iron,3)
    for x in (7,51):
        p.box(x,10,9,24,shadow);p.box(x+1,9,6,3,edge)
        p.dot(x+3,23,brass)
    p.box(3,17,60,3,iron);p.box(3,17,60,1,edge)
    for x in range(19,49,2):
        p.line(x,16,x-4,32,'887d64');p.dot(x,18,'c2ad7b')
    p.line(6,30,57,30,rust,3);p.line(8,30,51,30,brass)
    p.box(4,34,57,3,iron)
    p.el(49,31,12,10,shadow);p.el(49,30,9,8,rust);p.el(49,30,7,6,brass)
    p.arc(49,30,7,6,180,285,'e3bd76')
    p.el(49,30,4,3,iron);p.dot(48,29,edge)
    p.path([(2,14),(0,11),(2,4),(7,2),(11,4),(11,8),(7,9)],teal,2)
    return p

def winding_table():
    p=Ink(52,30)
    for x in (4,44):
        p.poly([(x,1),(x+5,1),(x+4,29),(x,29)],shadow)
        p.line(x,3,x,24,teal);p.box(x-1,27,6,2,iron)
    p.line(7,24,43,5,iron,2);p.line(7,5,42,24,teal,2)
    p.box(4,1,45,3,iron);p.box(8,5,35,2,edge)
    # A skein wound around the roller, tapering as the thread feeds the loom.
    p.box(9,12,35,3,shadow)
    p.el(15,13,3,6,brass);p.box(15,8,17,10,'8e765c');p.el(32,13,3,5,rust)
    for x in (17,19,22,24,27,30):
        p.line(x,9,x-2,17,'d2bb81')
        p.dot(x,10,gold)
    p.box(9,10,2,7,teal);p.box(36,10,3,7,teal)
    p.path([(26,16),(29,21),(34,23),(39,19),(41,9)],brass)
    return p

def direction_sign():
    p=Ink(30,26)
    p.box(11,5,3,20,iron);p.dot(12,22,edge)
    p.poly([(1,3),(19,3),(19,0),(29,8),(19,15),(19,12),(1,12)],shadow)
    p.poly([(2,4),(19,4),(19,2),(26,8),(19,12),(19,10),(2,10)],brass)
    p.line(3,4,18,4,gold);p.path([(6,7),(18,7),(15,5)],iron)
    return p

def bollard():
    p=Ink(23,46)
    p.box(9,18,4,26,iron);p.box(9,18,1,25,edge)
    p.poly([(6,43),(16,43),(19,45),(3,45)],shadow)
    p.poly([(3,12),(11,3),(19,12),(16,21),(6,21)],iron)
    p.poly([(6,12),(11,7),(16,12),(14,18),(8,18)],'dc9b5d')
    p.box(9,10,4,7,ivory);p.box(10,21,2,3,brass)
    p.line(2,12,19,12,edge);p.dot(10,3,brass)
    return p

def nav_token(kind):
    p=Ink(22,22)
    if kind=='crew':
        for pts in [[(1,4),(8,7),(11,12),(8,16),(3,13)],[(20,3),(13,6),(11,12),(15,15),(19,11)]]:
            p.poly(pts,iron)
        p.path([(2,5),(7,8),(9,12)],gold,2);p.path([(19,4),(15,7),(12,12)],gold,2)
        p.path([(6,17),(10,12),(13,15),(11,19),(8,19)],teal,2)
        p.line(8,3,11,8,ivory);p.line(15,2,12,8,ivory);p.box(9,9,5,4,brass)
    elif kind=='journal':
        p.poly([(2,6),(10,3),(18,4),(20,6),(20,17),(11,19),(2,16)],shadow)
        p.poly([(4,6),(10,5),(12,6),(12,16),(4,14)],gold)
        p.poly([(13,6),(18,5),(18,15),(13,16)],brass)
        p.line(5,9,9,8,rust);p.line(5,11,10,10,rust);p.dot(16,8,ivory)
        p.box(14,13,2,6,'9f6249')
    elif kind=='daily':
        p.box(8,1,6,4,brass);p.el(11,12,8,8,shadow);p.el(11,11,8,8,brass)
        p.el(11,11,6,6,gold);p.line(11,7,11,11,iron,2);p.line(11,11,15,12,iron)
        p.dot(5,10,ivory);p.dot(17,10,rust)
    else:
        points=[]
        for i in range(8):
            for turn,r in [(-.4,7),(-.28,9),(.23,9),(.39,7)]:
                a=(i+turn)*math.tau/8
                points.append((11+math.cos(a)*r,11+math.sin(a)*r))
        p.poly(points,brass);p.arc(11,11,6,6,185,290,gold,2)
        p.el(11,11,3,3,shadow);p.dot(11,8,edge)
    return p

if __name__ == '__main__':
    for name, drawing in [('loom_wordmark',logo),('home_gateway',station),
                          ('home_handloom',bench),('home_winder',winding_table),('home_waypost',direction_sign),('home_beacon',bollard)]:
        drawing().write(name)
    for token in ('crew','daily','journal','settings'):
        nav_token(token).write('home_nav_'+token)
