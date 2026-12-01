"""Ink the small reflective fittings, effect exposures and farewell embroidery."""
from math import cos, sin, pi
from PIL import Image
from cel_drawing import Cel, strip, INK, IVORY, GOLD, HONEY, RUSSET, MINT, JADE, PETROL, CORAL
from paint_company import ART, BRASS, SHADOW, TEAL

def star(p,x,y,r,color=HONEY,tilt=0):
    q=p.at(x=x,y=y,angle=tilt,sx=r/14,sy=r/14)
    q.path('M0 -14 C1 -5 3 -2 11 0 C3 2 2 4 0 15 C-2 6 -4 2 -11 1 C-4 -2 -2 -4 0 -14 Z',color,None)

def shot(name,f):
    c=Cel(40,40,(60,60))
    bob=[0,-1,1,0][f]
    q=c.at(y=bob)
    if name=='coin':
        rx=[11.2,8,3.1,7.9][f]
        q=c.at(sx=rx/11.2,pivot=(20,20))
        q.ellipse(20,21,11.2,13.3,RUSSET,INK,1.7)
        q.ellipse(18.8,19,10.5,12.0,GOLD,INK,1.1)
        q.ellipse(18.8,19,8.25,9.9,HONEY,'#b88959',.95)
        q.path('M18 25 C18 19 12 19 14 14 Q18 13 19 20 Q20 13 24 12 Q27 17 21 21 L19 25 Z',BRASS,None)
        q.path('M12 14 Q13 11 17 10',None,IVORY,1.45)
    elif name=='needle':
        q.path('M1 20 C8 20 11 17 17 17 L28 14 L38 18 L28 23 L17 22 Q10 22 3 25 Q7 22 11 20 Z',GOLD,INK,1.3)
        q.path('M15 20 Q25 16 34 18 Q22 19 16 21 Z',IVORY,None)
    elif name in ('ember','shard'):
        q.path('M4 25 Q11 21 8 14 Q14 17 15 19 Q16 12 20 8 Q22 14 24 15 Q30 10 34 13 Q38 19 30 23 Q26 28 18 26 Q9 27 4 29 Z',
               JADE if name=='shard' else CORAL,INK,1.3)
        q.path('M13 24 Q19 23 19 16 Q21 21 24 17 Q29 14 32 16 Q31 21 25 22 Q19 25 13 24 Z', MINT if name=='shard' else HONEY,None)
    elif name=='hostile':
        q.path('M10 23 Q5 19 9 15 Q8 10 14 11 Q17 6 22 10 Q29 8 30 14 Q35 17 31 23 Q32 29 25 28 Q18 34 15 28 Q10 29 10 23 Z',CORAL,INK,1.9)
        q.ellipse(20,19,8,8,'#ed946c',SHADOW,1)
        q.path('M13 21 Q16 15 19 13 Q18 18 23 17 Q19 23 14 24 Z',IVORY,None)
    elif name=='wave':
        q.path('M2 32 C6 27 5 20 12 15 Q16 9 23 4 Q18 13 20 18 Q26 11 30 12 Q29 20 25 25 L34 22 Q33 29 36 31 Z',CORAL,INK,1.65)
        q.path('M8 29 Q10 23 16 16 Q13 26 18 23 Q24 17 26 17 Q24 24 18 29 Z',HONEY,None)
    elif name=='orbit':
        star(q,20,20,14,MINT,10+f*8)
        q.ellipse(20,20,4,4.5,IVORY,PETROL,1)
        q.path('M4 25 Q7 32 19 29 M23 28 Q29 25 33 17',None,JADE,1.5)
    elif name=='spark':
        star(q,19,19,14-f,HONEY,f*13)
        q.ellipse(19,19,3.1,3.5,IVORY)
        q.ellipse(29,9+f,1.5,1.8,GOLD)
    elif name=='warning':
        q.path('M17 4 Q20 0 23 5 L36 29 Q38 34 32 34 Q19 32 6 34 Q2 34 4 30 Z',CORAL,INK,2)
        q.path('M20 7 L30 28 Q20 26 10 29 Z',HONEY,None)
        q.path('M20 13 Q22 13 21 19 L20 23 Q19 24 18 21 L18 15 Z',INK,None)
        q.ellipse(20,26,1.4,1.4,INK)
    elif name in ('warden','crest'):
        q.path('M5 11 L13 16 L20 5 L26 15 L35 10 L32 27 Q26 34 20 35 Q12 33 7 26 Z',BRASS,INK,1.8)
        q.path('M9 16 L15 20 L20 11 L25 19 L32 14 L29 25 Q22 28 13 26 Z',HONEY,None)
        if name=='warden':
            q.path('M20 16 Q24 21 27 21 Q23 27 20 29 Q15 26 13 22 Z',CORAL,SHADOW,1)
            q.ellipse(20,22,2,3,IVORY)
    return c.done()

def still_art(name):
    dim={'farewell_cloth':(168,112,(420,280)), 'farewell_blazon':(138,34,(345,85)),
         'prop_shadow':(44,12,(88,24))}.get(name,(48,48,(96,96)))
    c=Cel(*dim)
    if name=='prop_shadow':
        c.ellipse(22,6,20,5,(47,39,44,93)); c.ellipse(23,6,12,2,(40,37,37,80))
    elif name=='prop_dust':
        c.ellipse(25,23,5.4,6.5,IVORY);c.ellipse(34,16,2,2.3,GOLD)
    elif name=='prop_return':
        star(c,23,23,15,HONEY)
        for i in range(8):
            q=c.at(angle=i*45+12,pivot=(24,24))
            q.path('M24 2 Q25 7 24 12 Q23 7 24 2 Z',MINT,None)
    elif name=='farewell_seed':
        c.path('M10 40 C17 35 18 25 23 20 Q29 12 37 9 Q34 18 25 23 Q18 35 12 41 Z',GOLD,SHADOW,1.1)
        c.path('M23 22 Q19 13 28 5 Q31 14 23 22 Z',IVORY,BRASS,.95)
    elif name=='farewell_wick':
        c.path('M24 2 C23 14 32 14 32 24 C36 33 29 40 24 45 C20 39 13 36 15 29 C17 22 24 16 24 2 Z',GOLD,SHADOW,1.0)
        c.path('M25 17 Q26 23 29 27 Q30 34 24 39 Q18 34 20 29 Q25 24 25 17 Z',IVORY,None)
    elif name=='farewell_cloth':
        c.path('M2 2 Q43 4 84 2 Q131 4 166 2 L162 99 Q131 103 84 111 Q46 105 6 99 Z','#293941',INK,1.6)
        c.path('M7 6 Q45 8 84 6 Q131 8 161 6 L158 95 Q114 103 84 106 Q49 100 10 95 Z',None,BRASS,1.3)
        for j in range(6):
            x=15+j*5
            for q in (c,c.at(x=168,sx=-1)):
                q.path(f'M{x} 91 Q{x+3} 87 {x+3} 82 Q{x+6} 89 {x} 91 Z',TEAL,None)
    elif name=='farewell_blazon':
        for sign in (1,-1):
            q=c if sign==1 else c.at(x=138,sx=-1)
            q.path('M68 18 C63 6 49 2 43 3 Q46 15 65 20 Q52 13 49 17 Q49 26 65 24 Z',GOLD,SHADOW,1.1)
            q.path('M65 18 Q56 11 47 6',None,IVORY,.85)
            q.path('M65 27 Q45 30 32 22 Q18 12 5 15',None,BRASS,1.4)
            for x,y in [(14,15),(24,18),(33,23),(42,26)]:
                q.path(f'M{x} {y} Q{x-5} {y-9} {x-8} {y-6} Q{x-8} {y-1} {x} {y} Z',TEAL,None)
        star(c,69,19,11,HONEY)
    return c.done()

def smear(f):
    c=Cel(84,32,(168,64))
    q=c.at(x=2*f,y=0)
    q.path('M3 9 C18 11 40 2 65 8 C48 8 30 15 3 12 L14 11 Z',MINT,None)
    q.path('M9 19 Q32 22 53 14 Q64 11 74 12 Q66 13 57 17 Q32 26 9 21 Z',IVORY,None)
    q.path('M21 26 Q41 26 57 20 Q46 28 22 28 Z',JADE,None)
    return c.done()

def poof(f):
    c=Cel(48,32,(96,64))
    for i,(x,y,r) in enumerate([(11,22,6),(18,20,9),(27,22,7),(34,24,5),(42,19,2)]):
        x+= (i-2)*f*.9;y-=f*(1.1+i%2)
        rr=max(1.1,r*(1-f*.18))
        q=c.at(x=x,y=y,sx=rr/10,sy=rr/10)
        q.path('M-9 4 C-14 -1 -9 -9 -4 -8 Q1 -14 6 -7 Q14 -6 10 1 Q12 7 5 7 Q-2 12 -6 6 Z','#ead7b1',SHADOW,1.3)
        q.path('M-5 4 Q0 8 4 3 Q3 1 1 1',None,BRASS,1)
    return c.done()

if __name__=='__main__':
    for key in ('coin','spark','ember','needle','hostile','shard','wave','orbit','warning','crest','warden'):
        strip([shot(key,i) for i in range(4)]).save(ART/f'cel_prop_{key}.png',optimize=True)
    for key in ('prop_return','prop_dust','prop_shadow','farewell_wick','farewell_seed','farewell_blazon','farewell_cloth'):
        still_art(key).save(ART/f'cel_{key}.png',optimize=True)
    halo=Image.new('RGBA',(96,96))
    halo.putdata([(255,221,162,round(250*max(0,1-((x-47.5)**2+(y-47.5)**2)**.5/48)**2.6))
                 for y in range(96) for x in range(96)])
    halo.save(ART/'cel_prop_halo.png',optimize=True)
    strip([smear(i) for i in range(4)]).save(ART/'cel_rush_lines.png',optimize=True)
    strip([poof(i) for i in range(4)]).save(ART/'cel_foot_dust.png',optimize=True)
