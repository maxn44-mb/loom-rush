"""Draw the six registered creature studies used to direct the generated paint passes.

Regenerate with Python and Pillow. Each strip shares one camera and registration
point. Distinct brass bells, glass optics and wing markings also read at 25 points.
"""
import math
from pathlib import Path
from cel_drawing import Cel, strip, INK, IVORY, GOLD, HONEY, RUSSET, MINT, JADE, PETROL, CORAL

ART = Path(__file__).resolve().parents[2] / 'App/Art/RoomArt'
CINNABAR='#ab5149'
BRASS='#bc865d'
SHADOW='#674950'
TEAL='#79a49c'
OCHRE='#d19b61'
LEMON='#fff3ac'

def leg(p,x,y,kx,ky,tx,ty,c=BRASS,w=3):
    d=f'M{x} {y} Q{kx} {ky-2} {kx} {ky} Q{kx} {ky+2} {tx} {ty} Q{tx+1} {ty+1} {tx+3} {ty}'
    p.path(d,None,INK,w+2)
    p.path(d,None,c,w)
    p.ellipse(kx,ky,w*.6,w*.6,GOLD,INK,.7)

def hinge(p,x,y,r=3):
    p.ellipse(x,y,r,r,BRASS,INK,1.15)
    p.ellipse(x-.5,y-.6,r*.42,r*.42,HONEY)
    p.path(f'M{x-1} {y+1} L{x+1.2} {y-1}',None,SHADOW,.8)

def watch(p,x,y,squint,shock,look=0):
    q=p.at(x=x,y=y,sy=.65 if squint else 1)
    q.ellipse(0,0,4.7,4.8,INK)
    q.ellipse(.2,0,3.6,3.8,CORAL)
    q.ellipse(.9+look*.4,-.1,1.4,2.6,LEMON)
    q.ellipse(-1.0,-1.8,.84,1.0,IVORY)
    if squint:q.path('M-5 -4 Q-1 -2 4 -3',None,INK,1.8)
    if shock:q.path('M-4 -6 Q-1 -10 4 -7',None,INK,1.6)

def fins(p,x,y,deg,outer,inner,mark=True):
    q=p.at(x=x,y=y,angle=deg)
    q.path('M0 0 C-9 -1 -21 -6 -32 -14 C-36 -18 -36 -25 -32 -26 C-24 -27 -13 -22 -9 -15 C-7 -12 -2 -7 0 0 Z',outer,INK,1.65)
    q.path('M-1 -1 C-11 -4 -25 -12 -32 -23 C-26 -21 -16 -18 -10 -10 Z',inner,None)
    q.path('M-2 -2 Q-17 -9 -30 -23 M-14 -10 Q-17 -14 -17 -17',None,SHADOW,.85)
    if mark:
        q.ellipse(-25,-17,3.1,2.4,SHADOW)
        q.ellipse(-25.5,-17.5,1.4,1.2,HONEY)
    q.path('M0 0 Q-11 5 -25 1 Q-31 -1 -30 -5 Q-19 -9 -1 -2 Z',outer,INK,1.2)
    q.path('M-4 -1 Q-17 -3 -27 -3',None,inner,1.3)

def scarab(p,n):
    walk,wind,release,ouch,dying=n
    squeeze=3*wind-2*release+dying
    s=p.at(y=squeeze,angle=-5*release+5*ouch,pivot=(43,44))
    for i,x in enumerate((24,39,51)):
        k=x+(-1 if i==1 else 1)*walk*4
        leg(s,x,51,k-4,59,k-7+walk*3,65-squeeze,BRASS,2)
    s.path('M10 48 C9 33 22 20 38 21 C53 21 64 31 64 45 Q62 53 50 56 C33 63 15 60 10 51 Z',CINNABAR)
    s.path('M12 46 C15 29 29 23 40 24 C49 24 56 28 60 34 Q44 28 33 35 Q19 40 17 48 Z',CORAL,None)
    s.path('M17 48 C23 34 35 27 48 30 C61 35 53 48 43 48 C35 48 31 42 36 38 Q40 35 44 39 Q41 38 39 41 Q42 46 47 42',None,SHADOW,2.1)
    s.path('M17 38 Q22 29 36 27',None,'#ffc18a',2.0)
    s.path('M15 51 Q28 59 51 51',None,SHADOW,1.5)
    s.ellipse(58,49,12,9,PETROL,INK,1.75)
    watch(s,62,46,wind,ouch)
    spread=10*wind+6*release+3*dying
    for m in (-1,1):
        q=s.at(angle=m*spread,pivot=(65,50))
        q.path(f'M63 {48+m*2} Q75 {46+m*3} 80 {42+m*6} Q78 {54+m*6} 66 {54+m*2} Z',BRASS)
        q.path(f'M68 {50+m*2} Q74 {50+m*3} 78 {46+m*5}',None,HONEY,.9)

def moth(p,n):
    walk,wind,release,ouch,dying=n
    b=p.at(y=1.8*walk,angle=-16*wind+18*release+16*dying,pivot=(51,42))
    fins(b,54,42,25-42*walk+43*wind,'#8a6987','#c58f96')
    fins(b,47,44,-10+34*walk-35*wind+15*dying,'#bf91aa','#f0b99e')
    b.path('M28 45 Q29 39 44 38 Q58 36 69 41 Q74 49 61 54 Q44 57 32 51 Z',PETROL)
    b.path('M30 45 Q36 44 39 47 Q44 50 48 51',None,TEAL,1.6)
    b.path('M58 37 Q59 25 67 25 M62 39 Q70 28 77 31',None,INK,2)
    b.ellipse(67,25,2.4,2,BRASS); b.ellipse(77,31,2.3,2,BRASS)
    b.path('M44 52 Q41 61 36 59 M50 52 Q50 57 47 61',None,BRASS,1.8)
    watch(b,59,42,wind,ouch);watch(b,66,40,wind,ouch)
    b.path('M59 50 Q62 52 66 48',None,INK,1.1)

def hopper(p,n):
    walk,wind,release,ouch,dying=n
    bounce=2*walk+7*wind-8*release+4*dying
    b=p.at(y=bounce,angle=-8*wind+9*release,pivot=(45,42))
    leg(b,40,47,27,30,18-5*release,62-bounce,'#839865',4)
    b.path('M25 48 C26 37 33 29 45 26 Q61 22 71 33 Q75 43 62 49 Q43 55 29 53 Z','#829469')
    b.path('M30 44 Q33 30 48 28 Q56 25 62 32 Q48 31 37 43 Z','#b6bf80',None)
    b.path('M33 46 Q43 37 55 34 M40 39 L38 34 M45 37 L48 30',None,'#526653',1)
    b.path('M55 29 C56 19 48 19 48 14 Q48 11 51 12 M60 30 Q65 17 71 18',None,INK,1.8)
    b.ellipse(51,12,2.1,2.1,GOLD)
    leg(b,45,48,31+4*wind,36+2*wind,14-7*release,63-bounce,'#91a16b',3.7)
    leg(b,59,49,64+5*release,54,65+8*release,65-bounce,OCHRE,2)
    watch(b,63,35,wind,ouch);b.path('M60 45 Q65 45 67 41',None,INK,1.3)

def sentry(p,n):
    walk,wind,release,ouch,dying=n
    for x,k,foot in [(37,26,16),(46,56,67),(41,39,36)]:leg(p,x,50,k,60,foot,66,BRASS,2.5)
    b=p.at(angle=-7*walk-12*wind+11*release+22*dying,pivot=(41,49))
    b.path('M14 44 C12 31 22 22 38 23 Q51 22 59 32 L55 46 Q48 55 30 54 Q17 53 14 44 Z',JADE)
    b.path('M19 35 Q24 25 39 26 L44 30 Q30 28 22 39 Z',MINT,None)
    b.path('M18 45 Q33 53 48 44',None,PETROL,2)
    b.path('M29 24 Q27 15 20 17',None,INK,2); b.ellipse(20,17,2.8,2,GOLD)
    barrel=b.at(x=4*wind-9*release)
    barrel.path('M39 32 Q44 28 53 30 L76 26 Q83 27 82 34 L80 41 L46 45 Z',OCHRE)
    barrel.path('M50 33 L74 29 L73 32 L51 36 Z',GOLD,None)
    barrel.path('M68 28 L70 42 M73 27 L75 41',None,SHADOW,1.8)
    barrel.ellipse(80,33.2,3.8,7.1,INK,INK,1.3)
    barrel.ellipse(80.6,33,2.3,4.7,CORAL if not wind else HONEY)
    b.ellipse(41,40,8,8,BRASS,INK,1.7);watch(b,42,40,False,ouch)

def charger(p,n):
    walk,wind,release,ouch,dying=n
    b=p.at(y=2*walk+4*wind,angle=4*wind-6*release+8*dying,pivot=(52,47))
    for i,x in enumerate((23,32,52,60)):
        pace=walk*(1 if i%2 else -1)
        leg(b,x,49,x+pace*5,57,x+pace*8+3*release,63-2*walk-2*wind,RUSSET,3)
    b.path('M8 45 Q8 32 22 26 C34 19 49 18 61 26 Q75 33 69 48 C62 58 39 60 20 55 Q9 54 8 45 Z',RUSSET)
    b.path('M11 43 Q14 29 32 25 Q45 21 54 26 C40 25 31 30 28 38 Z',OCHRE,None)
    for x in (25,39,51):
        b.path(f'M{x} 26 Q{x+8} 35 {x+3} 46',None,SHADOW,2.1)
        b.path(f'M{x+2} 26 Q{x+8} 32 {x+6} 36',None,GOLD,.8)
    b.path('M51 43 Q60 38 66 33 Q76 29 85 17 C85 31 75 44 63 46 Z',IVORY)
    b.path('M62 43 Q76 33 84 21 Q79 38 65 45 Z',BRASS,None)
    watch(b,63,48,wind,ouch)

def bell(p,n,index):
    walk,wind,release,ouch,dying=n
    # The crown steadies the suspension while the skirt and clapper counter-swing.
    bank=10*walk+12*wind-16*release+20*dying
    if index==10: bank=-16
    frenzy=index==12
    p.path('M45 19 C44 12 48 7 51 4 Q55 3 55 7 C53 13 50 17 49 20 Z',BRASS)
    b=p.at(y=-3*wind+3*release,angle=bank*.50,pivot=(50,18))
    for side in [-1,1]:
        wrist=46+walk*7*side-17*wind+8*release+2*dying
        if index==9:wrist-=12 if side>0 else 0
        if index==10:wrist+=10 if side>0 else -9
        q=b if side==1 else b.at(x=100,sx=-1)
        q.path(f'M71 43 C78 35 84 30 87 36 C94 41 86 {wrist-4} 87 {wrist} L84 {wrist+4} Q82 43 81 39 Q78 38 75 47 Z',BRASS)
        q.ellipse(84,wrist+4,6.9,7.4,RUSSET,INK,2)
        q.path(f'M78 {wrist+4} Q82 {wrist} 85 {wrist+1}',None,GOLD,1.6)
        hinge(q,81,37,3)
    k=b.at(angle=-bank*1.6,pivot=(49,59))
    k.path('M48 58 Q47 69 52 79 L55 82',None,INK,4)
    for j in range(3):k.ellipse(48.7+j*.9,67+j*3,2.1,2.8,BRASS,INK,.85)
    k.path('M54 76 Q62 80 62 87 L54 95 Q46 88 46 84 Z',CORAL,INK,1.9)
    k.path('M54 80 L58 85 L54 89 L51 85 Z',HONEY,None)
    b.path('M17 66 C27 56 25 34 35 24 C42 16 55 16 64 22 C75 31 73 51 82 62 C92 72 79 77 50 78 C24 79 9 76 17 66 Z',BRASS,INK,2.4)
    b.path('M22 63 C32 53 29 34 40 25 Q47 20 55 21 C43 32 42 48 39 61 Z','#e6ab70',None)
    b.path('M68 29 C71 39 70 51 81 65 Q74 70 65 69 Q70 49 62 35 Z',SHADOW,None)
    b.path('M20 65 C38 70 65 67 80 61 M17 70 C31 76 65 75 83 67',None,INK,2)
    b.path('M19 69 C37 75 68 71 80 66',None,HONEY,1.9)
    b.path('M33 32 Q50 23 67 29 M34 34 Q53 26 67 31',None,GOLD,1.4)
    for z in (34,62):hinge(b,z,32.5,1.65)
    for t in (-1,1):
        q=b if t==1 else b.at(x=100,sx=-1)
        q.path('M53 44 Q61 43 67 36 Q69 45 64 52 Q57 56 53 53 Z',INK)
        q.path('M55 46 Q61 45 65 41 Q66 48 61 51 L56 51 Z',HONEY if frenzy or wind else CORAL,None)
        q.ellipse(61+(1 if index==9 else 0),47,1.5,2.7,IVORY)
    b.path('M49 28 L46 34 L51 36 L48 42',None,SHADOW,1.5)
    # An iris opens in the breast for the ring, the beam sight opens to one side for aim.
    if index in (4,9,10,11,12):
        q=b.at(x=2 if index==9 else 0)
        q.path('M50 39 L59 47 L57 55 L50 61 L42 55 L41 47 Z',SHADOW,INK,1.5)
        q.ellipse(50,50,5.1,6.5,CORAL,BRASS,1)
        q.path('M50 44 Q56 51 50 55 Q46 53 48 49 Z',IVORY,None)
    else:
        b.path('M39 58 Q43 56 46 59 Q51 63 55 57 Q59 59 62 55',None,SHADOW,1.9)
    b.ellipse(50,18,7,7,BRASS,INK,1.6); b.ellipse(50,18,3,3,SHADOW)
    for x,sign in [(40,-1),(61,1)]:
        b.path(f'M{x} 26 Q{x+6*sign} 20 {x+8*sign} 10',None,INK,3)
        b.path(f'M{x} 24 Q{x+5*sign} 19 {x+7*sign} 11',None,GOLD,1.25)

def draw_enemy(kind,index):
    big=kind=='bellkeeper'
    cel=Cel(100,100 if big else 79,(160,151) if big else (112,90))
    c=cel
    state=( [0,1,0,-1][index%4], int(index in (4,9,10,11)), int(index in (5,8)), int(index==7), max(0,index-12)/3)
    if index==6:c=c.at(sx=.88,sy=.84,pivot=(50,62))
    if index>=13:c=c.at(angle=-7*(index-12),sx=1+.03*(index-12),sy=1-.10*(index-12),pivot=(50,63))
    if big:bell(c,state,index)
    else: {'crawler':scarab,'moth':moth,'sentry':sentry,'hopper':hopper,'charger':charger}[kind](c,state)
    if index>=13:
        for i in range(2+index-13):
            x=22+i*17;y=20+(i%2)*3-(index-13)*4
            c.path(f'M{x} {y+3} Q{x} {y} {x-2} {y-2} Q{x} {y-1} {x+2} {y-4} Q{x+1} {y} {x+3} {y+1} Z',GOLD,None)
    return cel.done()

if __name__=='__main__':
    studies=Path(__file__).resolve().parent/'Studies'
    studies.mkdir(exist_ok=True)
    for kind in ('crawler','moth','hopper','sentry','charger','bellkeeper'):
        drawings=[draw_enemy(kind,i) for i in (0,4,5,7,9,10,11,15)]
        strip(drawings).save(studies/f'{kind}-blocking.png',optimize=True)
