"""Paint the three Loom Rush backdrops at their native pixel resolution.

Run with the system Python. Each chamber is a view into the same lampworks at
a different elevation. Coordinates are the artist's composition, in pixels.
"""
import math
import random

from draw_room_art import Ink, mix

W, H = 416, 300
DITHER = ((0, 8, 2, 10), (12, 4, 14, 6), (3, 11, 1, 9), (15, 7, 13, 5))


def air(colors):
    p = Ink(W, H)
    for y in range(H):
        index = next(i for i in range(1, len(colors)) if y <= colors[i][0])
        y0, start = colors[index - 1]
        y1, end = colors[index]
        level = (y - y0) / (y1 - y0) * 12
        step = int(level)
        a = mix(start, end, step / 12)
        b = mix(start, end, min(1, (step + 1) / 12))
        for x in range(W):
            p.dot(x, y, b if DITHER[y % 4][x % 4] < (level - step) * 16 else a)
    return p


def mist(p, y, color, rng, span=90):
    for _ in range(9):
        x = rng.randint(-45, W)
        width = rng.randint(25, span)
        h = rng.randint(2, 6)
        yy = y + rng.randrange(-6, 7)
        p.poly([(x, yy), (x + width // 4, yy - 1), (x + width // 3, yy - h),
                (x + width // 2, yy - h), (x + width * 2 // 3, yy - 2),
                (x + width, yy), (x + width - 10, yy + 1)], color)


def roofs(p, baseline, color, rng, close):
    x = -12
    while x < W:
        width = rng.randint(12, 36)
        y = baseline - rng.randint(0, 14)
        p.box(x, y + 4, width + 1, H - y, color)
        if rng.randrange(4):
            ridge = rng.randint(3, 9)
            p.poly([(x - 1, y + 4), (x + 4, y - ridge), (x + width - 5, y - ridge),
                    (x + width + 1, y + 4)], color)
        if rng.randrange(3) == 0:
            cx = x + width // 2
            ch = rng.randint(7, 22)
            p.box(cx, y - ch, 3, ch + 3, color)
            p.box(cx - 1, y - ch, 5, 2, color)
        if close and width > 20:
            for xx in range(x + 4, x + width - 2, 7):
                if rng.randrange(4) < 2:
                    p.box(xx, y + 9, 2, 4, close)
        x += width


def lattice(p, a, b, edge, dark, width):
    p.line(*a, *b, dark, width)
    p.line(a[0], a[1], b[0], b[1], edge)
    for i in range(8):
        t = (i + 0.5) / 8
        p.dot(a[0] + (b[0]-a[0])*t + 2, a[1] + (b[1]-a[1])*t + 1, edge)


def cable(p, a, b, sag, color):
    pts = []
    for i in range(33):
        t = i / 32
        pts.append((a[0]+(b[0]-a[0])*t, a[1]+(b[1]-a[1])*t+4*t*(1-t)*sag))
    p.path(pts, color)


def pulley(p, x, y, r):
    rim, shade, lit = '514e50', '333745', '857564'
    p.el(x, y, r+2, r+2, shade)
    p.el(x, y, r, r, rim)
    p.el(x, y, r-3, r-3, shade)
    p.el(x, y, r-5, r-5, (0,0,0,0))
    for k in range(6):
        a = k*math.tau/6 + 0.15
        def polar(radius, offset):
            return (x+radius*math.cos(a+offset),y+radius*math.sin(a+offset))
        p.poly([polar(5,-.2),polar(19,-.25),polar(32,-.10),polar(32,.11),
                polar(19,-.03),polar(9,.35)],rim)
        p.path([polar(9,.25),polar(19,-.04),polar(30,.1)],'676064')
        p.dot(*polar(r-2,0),lit)
    p.arc(x, y, r, r, 208, 315, lit)
    p.arc(x,y,15,15,8,88,rim,3)
    p.el(x+14,y+2,3,3,shade);p.dot(x+14,y+1,lit)
    p.el(x, y, 8, 8, shade)
    p.el(x, y, 5, 5, rim)
    p.box(x-1, y-3, 2, 3, lit)


def next_plane(p, planes):
    if planes is None:
        return p
    planes.append(p)
    return Ink(W, H)


def winding_hall(planes=None):
    rng = random.Random(811)
    p = air([(0,'202b3c'),(89,'485567'),(157,'998276'),(218,'585463'),(299,'22303b')])
    # Far beyond the cable drum, the last sun hangs over the foundry roofs.
    p.el(178, 126, 16, 16, 'a28f82')
    for _ in range(80):
        x, y = rng.randrange(W), rng.randrange(72)
        p.dot(x, y, rng.choice(['515966','475564','657079']))
    mist(p, 66, '5d646e', rng)
    mist(p, 116, '8e7d78', rng)
    p.box(160, 124, 36, 2, '8f8181')
    p.box(163, 131, 36, 2, '958683')
    p.box(172, 136, 25, 1, '958683')
    p = next_plane(p, planes)
    roofs(p, 180, '69636b', rng, None)
    # The shaft house has sawtooth glazing and a pair of overhead cranes.
    for x,y in [(261,147),(90,156)]:
        p.box(x,y,4,46,'535561')
        lattice(p,(x-20,y-8),(x+33,y-15),'68616a','555762',2)
        p.path([(x-18,y-8),(x+2,y-18),(x+31,y-15)],'555762')
        p.line(x+28,y-13,x+28,y-2,'62616a')
    roofs(p, 203, '454756', rng, '827467')
    for x in range(116, 213, 19):
        p.poly([(x,193),(x+18,179),(x+18,201),(x,201)],'444756')
        p.line(x+3,191,x+14,183,'6a6670')
        for j in range(2):
            p.box(x+4+j*6,197,3,4,'726b69')
    p = next_plane(p, planes)
    cable(p, (40,118), (416,107), 41, '55545c')
    cable(p, (40,123), (416,112), 41, '55545c')
    # One offset counterweight and carriage. Dark recesses separate the spokes.
    p.poly([(224,224),(255,129),(264,129),(246,226)],'343846')
    p.poly([(264,130),(279,131),(309,229),(291,229)],'393d49')
    p.line(255,135,228,221,'605a5a',2)
    p.line(276,135,305,227,'555259',2)
    p.path([(231,209),(285,183),(245,168),(271,151)],'484952',3)
    # The moving wheel is a separate transparent cel with its own axle.
    p.line(265,79,416,51,'393e4b',2)
    p.line(292,92,416,68,'3e424b',2)
    p.line(229,115,228,190,'3a3e4b',2)
    p.box(223,182,11,25,'343845')
    p.box(226,184,2,20,'5c5355')
    for yy in (186,198,202):
        p.box(223,yy,11,2,'51505a')
    p.poly([(0,244),(38,223),(77,223),(94,211),(169,221),(208,208),(237,224),
            (277,216),(295,225),(344,204),(416,211),(416,300),(0,300)],'303442')
    roofs(p, 261, '242e39', rng, '5c5656')
    p = next_plane(p, planes)
    # The stamped valance of the hoist canopy frames the open sky overhead.
    for x in range(-9,W,39):
        p.path([(x,1),(x+17,10),(x+22,10),(x+36,1)],'323c48',2)
        p.path([(x+3,1),(x+18,8),(x+22,8),(x+34,1)],'54515a')
        p.box(x+16,9,8,2,'444653')
    p.box(0,0,W,3,'293541')
    # Near freight hoist, with a lower tinted reflection along its strong edge.
    for x in [17,389]:
        lattice(p,(x,-3),(x+3,300),'524e50','202b35',8)
        for y in range(14,282,39):
            p.box(x-2,y,13,3,'383c43')
    lattice(p,(11,58),(82,-3),'514c51','242e39',5)
    lattice(p,(339,-1),(393,42),'46464d','28303c',4)
    return p


def leaf(p, x, y, angle, length, width, color):
    dx, dy = math.cos(angle), math.sin(angle)
    points = [(x,y), (x+dx*length*.46-dy*width,y+dy*length*.46+dx*width),
              (x+dx*length,y+dy*length),
              (x+dx*length*.65+dy*width*.55,y+dy*length*.65-dx*width*.55)]
    p.poly(points,color)


def bough(p, points, width, color, leaf_color, length, rng):
    for i, ((x,y),(u,v)) in enumerate(zip(points,points[1:])):
        p.line(x,y,u,v,color,max(1,width-i))
        for j in range(2,9,2):
            a = j / 10
            xx, yy = x+(u-x)*a, y+(v-y)*a
            angle = math.atan2(v-y,u-x) + (0.64 if j%4 == 0 else -0.85)
            leaf(p,xx,yy,angle,length*rng.uniform(.65,1.25),4,leaf_color)


def dewglass(planes=None):
    rng = random.Random(4442)
    p = air([(0,'162c41'),(99,'345771'),(166,'669a9a'),(228,'316465'),(299,'183a42')])
    for y in range(90,131):
        for x in range(225,266):
            if (x-245)**2+(y-110)**2 <= 400 and (x-251)**2+(y-104)**2 >= 19**2:
                p.dot(x,y,'98b1a2')
    mist(p,123,'628791',rng)
    mist(p,139,'72979a',rng)
    p = next_plane(p, planes)
    # Two banks of glass roofs disappear into the blue mist.
    for x,y in [(-12,162),(75,170),(168,170),(254,158),(343,167)]:
        p.poly([(x-12,y+12),(x+25,y-15),(x+53,y-15),(x+92,y+12)],'537f83')
        for k in range(4):
            p.line(x+28+k*8,y-13,x+2+k*8,y+7,'628d8e')
        p.box(x-12,y+13,98,20,'52797e')
    for x in range(-12,438,11):
        y = rng.randint(167,185)
        p.el(x,y,14,10,'467476')
        p.box(x-12,y,26,120,'467476')
    p = next_plane(p, planes)
    # Curved glazing ribs, behind the specimen vine.
    for x in [-15,88,194,300,407]:
        p.path([(x-30,-3),(x-10,28),(x+7,72),(x+18,124),(x+20,198)],'416575',2)
    for y in [44,117]:
        p.path([(-1,y+8),(83,y),(174,y-4),(265,y-4),(358,y+1),(416,y+8)],'426573')
    for x in range(0,445,20):
        y=rng.randint(196,219)
        bough(p,[(x,284),(x-8,y),(x-4,y-9)],3,'355c60','3b6869',16,rng)
    # A single huge nasturtium with distinct shield leaves and open corollas.
    bough(p,[(76,315),(81,255),(107,220),(127,196),(140,162),(165,134)],
          8,'2c565a','356265',23,rng)
    bough(p,[(116,215),(92,176),(73,168),(56,165)],5,'365d61','416b6d',22,rng)
    bough(p,[(132,186),(158,167),(180,161),(193,150)],4,'365d60','3a6567',18,rng)
    for x,y,rad in [(122,192,14),(96,186,16),(147,158,12),(72,167,15),(109,227,18),(165,146,12)]:
        p.poly([(x-rad,y-3),(x-rad*.6,y-rad*.7),(x+2,y-rad),(x+rad*.8,y-rad*.5),
                (x+rad,y+4),(x+4,y+rad*.68),(x-rad*.55,y+rad*.4)],'406d6c')
        for angle in [-2.6,-1.5,-.65,.53,2.5]:
            p.line(x,y,x+rad*.76*math.cos(angle),y+rad*.68*math.sin(angle),'527c75')
    for x,y,r in [(172,132,8),(189,146,5),(66,154,6)]:
        for angle in [-2.2,-1.1,-.1,1.1,2.35]:
            p.el(x+math.cos(angle)*r*.62,y+math.sin(angle)*r*.62,r*.62,r*.48,'9b7774')
        p.box(x-2,y-2,4,4,'bb9b80')
        p.line(x-3,y-3,x-7,y-5,'b18a7b')
    for x in range(-16,430,13):
        y=rng.randint(217,249); r=rng.randint(11,20)
        p.el(x,y,r,11,'264c51')
        p.box(x-r,y,2*r+1,92,'264c51')
    p = next_plane(p, planes)
    for x,y in [(-2,123),(420,45),(326,-8)]:
        side = 1 if x < 100 else -1
        bough(p,[(x,y),(x+side*24,y+9),(x+side*48,y+28),(x+side*61,y+52)],
              5,'253f4c','2d5159',24,rng)
    for x in range(-10,440,21):
        bough(p,[(x,309),(x+6,279),(x+rng.randint(-9,11),rng.randint(246,270))],
              4,'1c3944','21454a',18,rng)
    return p


def glass_kiln(planes=None):
    rng = random.Random(288)
    p=air([(0,'302b40'),(94,'584154'),(166,'9c665e'),(216,'674c57'),(299,'302f41')])
    mist(p,74,'634855',rng)
    mist(p,121,'895e60',rng)
    p = next_plane(p, planes)
    # Stacks and heat plumes at the far end of the casting yard.
    for x,y,w in [(21,128,8),(59,150,7),(174,133,9),(195,145,6),(321,129,11),(348,142,7)]:
        p.poly([(x-3,195),(x,y),(x+w,y),(x+w+3,195)],'67505d')
        p.box(x-1,y,w+2,2,'856264')
        p.line(x+1,y+4,x,181,'765763')
        for yy in range(y+7,184,11):
            p.box(x,yy,w,1,'624b59')
        p.path([(x+w//2,y-2),(x+4,y-8),(x-5,y-13),(x-19,y-15)],'795963',3)
    roofs(p,191,'584454',rng,'966562')
    # The roof is open to a line of furnace mouths. The main pot pours a
    # ribbon of molten glass into a low receiver, below the skyline.
    for x,y,w in [(51,163,21),(109,170,12),(310,169,16),(366,165,20)]:
        p.el(x,y,w,w*1.38,'544353')
        p.box(x-w,y,2*w+1,80,'544353')
        p.el(x,y,w-4,w*1.13,'ac725e')
        p.box(x-w+4,y,2*w-7,29,'94615b')
        for k in range(9):
            a=(k+.12)*math.pi/9 + math.pi
            b=(k+.91)*math.pi/9 + math.pi
            p.poly([(x+(w-2)*math.cos(a),y+(w*1.23)*math.sin(a)),
                    (x+(w+2)*math.cos(a),y+(w*1.49)*math.sin(a)),
                    (x+(w+2)*math.cos(b),y+(w*1.49)*math.sin(b)),
                    (x+(w-2)*math.cos(b),y+(w*1.23)*math.sin(b))],'77565d' if k%3!=0 else '805a5e')
        for gx in range(x-w+6,x+w-3,5):
            roof=y-(w*1.08)*math.sqrt(max(0,1-((gx-x)/(w-3))**2))
            p.line(gx,roof,gx,197,'704e55',2)
    p = next_plane(p, planes)
    # Cable, riveted cradle, sensor and flowing material.
    for xx, bottom in [(222,99),(263,94)]:
        p.line(xx,-1,xx,bottom,'4f4051',2)
        for yy in range(7,bottom,7):
            p.box(xx-1,yy,4,3,'6d525a')
            p.dot(xx+1,yy+1,'554351')
        p.el(xx,bottom,4,5,'4d3d4e');p.el(xx,bottom,2,3,'866261')
        p.dot(xx-1,bottom-2,'a27468')
    p.path([(218,94),(220,117),(256,136),(271,118),(263,95)],'4d3e4e',4)
    p.poly([(216,104),(241,90),(274,103),(262,127),(247,140),(221,132)],'604450')
    p.poly([(217,103),(241,88),(278,101),(254,115),(229,117)],'85585a')
    p.poly([(224,104),(241,94),(269,102),(252,110),(233,111)],'b97c63')
    p.path([(228,104),(241,97),(260,101)],'cc8d6c')
    p.path([(234,107),(250,102),(260,103),(249,107)],'dd9e72')
    p.path([(236,111),(249,109),(258,106)],'b97c63')
    p.path([(216,104),(229,115),(253,114),(277,101)],'b77a64',2)
    p.path([(222,125),(246,134),(262,125)],'9c695e',2)
    p.poly([(224,114),(230,118),(238,118),(241,129),(227,124)],'8d5c5a')
    p.poly([(245,118),(253,116),(266,108),(258,123),(247,129)],'795158')
    p.path([(229,117),(232,121),(232,126)],'b47664')
    p.path([(252,116),(252,122),(249,128)],'97635b')
    for x,y in [(226,116),(239,120),(257,113),(261,110)]:
        p.box(x,y,2,2,'4e3b4c');p.dot(x,y,'b7816b')
    p.el(223,117,5,5,'463b4b');p.el(223,117,2,2,'936762')
    # The flaring lip projects clear of the pot. Follow the incandescent
    # edge down to the lowest vessel; both vessels have a thick, dark shell.
    p.poly([(262,103),(271,99),(278,99),(284,103),(281,108),(275,108),
            (269,105),(262,108)],'845a59')
    p.path([(264,104),(272,101),(278,101),(282,103)],'d49674',2)
    p.poly([(280,103),(284,103),(285,109),(281,121),(279,140),(278,156),(276,175),
            (272,181),(274,153),(274,133),(278,115),(281,109)],'bf8068')
    p.path([(282,105),(283,109),(279,123),(277,140),(277,156)],'da9b74',2)
    p.poly([(250,178),(283,173),(302,179),(285,187),(262,184)],'9c6a60')
    p.poly([(255,178),(281,175),(295,178),(281,182),(266,182)],'b77c62')
    p.path([(262,179),(273,176),(282,177),(288,179),(280,180)],'d59870')
    p.poly([(251,179),(274,182),(300,178),(288,200),(262,199)],'654952')
    p.path([(252,180),(271,185),(295,181)],'a46e60',2)
    p.path([(256,187),(270,191),(291,187)],'855c59',2)
    p.box(261,194,6,9,'513e4c');p.box(282,194,6,9,'513e4c')
    for x in range(0,440,27):
        y=rng.randrange(201,225)
        p.box(x-5,y,33,100,'453b4b')
        p.path([(x-5,y),(x+10,y-6),(x+28,y)],'51414e',3)
        if rng.randrange(3)==0:
            p.box(x+4,y+7,5,3,'88595a')
    p = next_plane(p, planes)
    for x in [7,76,337,404]:
        p.box(x,0,5,300,'433747')
        p.line(x,0,x,300,'594451')
        for j in range(28,280,42):
            p.box(x-2,j,9,3,'54414d')
    p.poly([(0,231),(46,245),(93,233),(132,251),(214,237),(261,249),(337,232),
            (397,236),(416,222),(416,300),(0,300)],'332f40')
    # Worn brick in the near wall makes the scale of the distant ironwork clear.
    for y in range(248,296,8):
        for x in range(-8+(y//8%2)*11,W,23):
            if rng.randrange(4):
                p.line(x+1,y,x+rng.randrange(5,19),y,'3b3444')
                p.line(x,y+1,x,y+5,'302d3c')
    lattice(p,(-3,30),(48,-3),'654953','3d3544',6)
    lattice(p,(361,-3),(418,39),'574350','3b3443',5)
    return p


if __name__ == '__main__':
    for district, scene in [('brass', winding_hall), ('grove', dewglass), ('kiln', glass_kiln)]:
        scene().write('atrium-' + district)
    wheel = Ink(75, 75)
    pulley(wheel,37,37,35)
    wheel.write('fixture_flywheel')
    dust = Ink(3,2)
    dust.box(0,1,2,1,'ffffff')
    dust.box(1,0,2,1,'ffffff')
    dust.write('prop_dust')
    shadow = Ink(21,5)
    shadow.el(10,2,10,2,(11,24,32,130))
    shadow.el(10,2,6,1,(11,24,32,205))
    shadow.write('prop_shadow')
    impact = Ink(31,31)
    for a in range(0,360,90):
        rad = math.radians(a)
        dx, dy = math.cos(rad), math.sin(rad)
        def at(distance, side):
            return (15+dx*distance-dy*side,15+dy*distance+dx*side)
        impact.poly([at(15,0),at(8,2),at(4,0),at(8,-1)],'bff9df')
        impact.line(*at(12,0),*at(8,0),'ffffdb')
    impact.path([(15,8),(22,15),(15,22),(8,15),(15,8)],'7bdac4')
    impact.write('prop_return')
