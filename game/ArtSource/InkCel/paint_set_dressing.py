"""Register original prop sheet cutouts and ink the playable sills, vents and textile cels."""
from math import cos, pi, sin
import random
import numpy as np
from PIL import Image, ImageDraw, ImageOps
from paint_scenery import AA, ART, PLATES, QUIET, originals, packed, rose_window, size3, transparent_prop
from cel_drawing import Cel, INK, HONEY, GOLD, IVORY, JADE, MINT, CORAL, strip

SHEETS={
 'joinery':['castle_threshold','castle_wicket','castle_wicket_closed','castle_wardrobe','castle_ledger',
            'castle_armillary','castle_lamp_warm','castle_nest','castle_memorial'],
 'garden':['castle_bellflowers','castle_vine_wall','castle_lantern_crown','castle_woven_bower','castle_swatches',
           'home_winder','atelier_dewJar','atelier_moonStandard','home_handloom'],
 'hardware':['mooring_brass','relay_open','relay_lit','fixture_valve','fixture_flywheel','fixture_leaf',
             'home_waypost','home_beacon','home_gateway']
}


def recolour(im, black, white, keep=.25):
    rgb=im.convert('RGB')
    duotone=ImageOps.colorize(ImageOps.grayscale(rgb),black,white)
    out=Image.blend(duotone,rgb,keep).convert('RGBA')
    out.putalpha(im.getchannel('A'))
    return out


def props():
    cells={}
    for sheet,names in SHEETS.items():
        master=Image.open(PLATES/(sheet+'.png')).convert('RGBA')
        w,h=master.size
        # The first sheet's door and lamp needle into the nominal square gutters.
        cols=[0,.31,.70,1] if sheet=='joinery' else [0,1/3,2/3,1]
        rows=[0,.323,.666,1] if sheet=='joinery' else [0,1/3,2/3,1]
        for i,name in enumerate(names):
            x,y=i%3,i//3
            cell=master.crop((round(w*cols[x]),round(h*rows[y]),round(w*cols[x+1]),round(h*rows[y+1])))
            # Drop isolated, almost invisible alpha left in the assembly gutters.
            alpha=cell.getchannel('A')
            solid=alpha.point(lambda a:255 if a>48 else 0)
            cell=cell.crop(solid.getbbox())
            cells[name]=cell
            transparent_prop(cell,name)
    for dest,source,lo,hi,keep in [
        ('castle_lamp_cold','castle_lamp_warm','#262838','#869c99',.02),
        ('fixture_lamp','castle_lamp_warm','#30333d','#efd08e',.7),
        ('mooring_grove','mooring_brass','#243b43','#b2c09c',.15),
        ('mooring_kiln','mooring_brass','#3c3543','#c68c6f',.25)]:
        transparent_prop(recolour(cells[source],lo,hi,keep),dest)
    # Tiny field-guide wayfinding engravings glow against the living castle.
    for nav,source in [('crew','castle_wardrobe'),('journal','castle_ledger'),('daily','castle_armillary'),('settings','fixture_valve')]:
        transparent_prop(cells[source],'home_nav_'+nav)
    island=Image.open(PLATES/'island.png').convert('RGBA')
    packed(island.resize((902,677),AA),'castle_island')
    parts=Image.open(PLATES/'arrivalfronds.png').convert('RGBA')
    w,h=parts.size
    for name,box,outw in [('arrival_willow',(0,0,1,.439),720),('arrival_reeds',(0,.439,1,.64),960),('arrival_moon',(.38,.649,.62,1),192)]:
        cropped=parts.crop(tuple(round(n*v) for n,v in zip(box,(w,h,w,h))))
        bounds=cropped.getchannel('A').point(lambda v:255 if v>55 else 0).getbbox()
        ow,oh=originals(name)
        packed(cropped.crop(bounds).resize((outw,round(outw*oh/ow)),AA),name)


def textiles():
    for kind in ['foxglove','tarnSilk','glassThread','honeyStitch']:
        c=Cel(32,32,size3('atelier_'+kind))
        if kind=='foxglove':
            c.path('M 4 27 Q 3 9 26 3 Q 30 19 12 27 Q 7 29 4 27 Z','#a97f9e',width=1.4)
            c.path('M 5 26 Q 11 19 23 7',None,'#f6d2be',1)
            for x,y in [(11,19),(16,14),(19,11)]:
                c.ellipse(x,y,2.3,1.9,'#61526d');c.ellipse(x,y,.95,.9,MINT)
        elif kind=='tarnSilk':
            s=c.at(angle=28,pivot=(16,16))
            s.path('M 9 8 Q 15 11 22 8 L 22 23 Q 15 27 9 23 Z','#5c9392')
            for y in range(10,24,2):s.path(f'M 10 {y} Q 15 {y+3} 21 {y}',None,'#b7d5bf',.8)
            for y in [7,24]:s.ellipse(15.5,y,8,2.5,GOLD,INK,.9)
            c.path('M 14 24 Q 23 23 24 27 Q 26 30 30 25',None,GOLD,1)
        elif kind=='glassThread':
            c.path('M 1 22 Q 6 9 16 16 Q 19 10 30 5 Q 29 23 10 25 Z',MINT,'#48696d',1.3)
            c.path('M 4 23 Q 17 19 25 11',None,IVORY,.9)
        else:
            c.path('M 2 18 Q 15 3 28 15 Q 24 25 10 23 Q 5 22 2 18 Z',None,GOLD,3)
            c.path('M 6 16 Q 15 9 23 12',None,IVORY,1.4)
        packed(c.done(),'atelier_'+kind)
    rng=random.Random(292)
    fabric=Image.new('RGB',(384,384),'#433d49')
    d=ImageDraw.Draw(fabric)
    for y in range(0,384,2):
        k=rng.choice(['#453e4b','#4b444e','#493e4a','#4c424e']);d.line((0,y,383,y),fill=k)
    for j in range(-16,416,32):
        for i in range(-16,416,32):
            x=i+(16 if j%64 else 0)
            d.arc((x,j,x+18,j+25),210,338,fill='#635559',width=2)
            d.line([(x+9,j+18),(x+10,j+11),(x+13,j+7)],fill='#665558',width=1)
    packed(fabric,'atelier_countercloth')


def painted_lips():
    """Keep the horizontal lip at y=0 and compress empty spans between braces."""
    sheet=Image.open(PLATES/'sills.png').convert('RGBA')
    w,h=sheet.size
    for j,biome in enumerate(('brass','grove','kiln')):
        source=sheet.crop((0,round(h*j/3),w,round(h*(j+1)/3)))
        alpha=np.asarray(source.getchannel('A'))
        # Ignore dry-brush flecks above the continuous load-bearing edge.
        occupied=alpha>90
        rows=np.where(occupied.mean(axis=1)>.62)[0]
        cols=np.where(occupied.sum(axis=0)>2)[0]
        bottom=np.where(occupied.sum(axis=1)>5)[0][-1]+1
        source=source.crop((int(cols[0]),int(rows[0]),int(cols[-1])+1,int(bottom)))
        width,height=source.size
        # Retain both beveled ends and the central keystone, reducing the
        # length of intermediate masonry to the actual platform proportions.
        cuts=[(0,.23),(.43,.58),(.77,1)]
        pieces=[source.crop((round(width*l),0,round(width*r),height)) for l,r in cuts]
        ledge=Image.new('RGBA',(sum(p.width for p in pieces),height))
        x=0
        for piece in pieces:
            ledge.alpha_composite(piece,(x,0))
            x+=piece.width
        asset='ledge_'+biome
        target=size3(asset)
        tile=ledge.resize(target,AA)
        # At most one texel of contact on the two rounded end caps. The rest
        # of the continuous highlight is the original painted sill surface.
        edge=tile.crop((5,0,6,1)).getpixel((0,0))
        rim=ImageDraw.Draw(tile)
        rim.line((0,0,5,0),fill=edge)
        rim.line((target[0]-5,0,target[0]-1,0),fill=edge)
        packed(tile,asset)
        # The continuous bridge uses the district's central stone/metal face.
        # Reflect its short tile at the butt joint for a seamless standing rim.
        ground='ground_'+biome
        gw,gh=size3(ground)
        face=source.crop((round(.32*width),0,round(.54*width),round(height*.59)))
        half=face.resize((gw//2,21),AA)
        lip=Image.new('RGBA',(gw,gh))
        lip.alpha_composite(half,(0,0))
        lip.alpha_composite(ImageOps.mirror(half),(gw//2,0))
        lower=source.crop((round(width*.32),round(height*.50),round(width*.54),height)).resize((gw,gh-21),AA)
        lip.alpha_composite(lower,(0,21))
        packed(lip,ground)


def painted_undercrofts():
    def edge_wash(distance, reach):
        t = np.clip(distance / reach, 0, 1)
        return t * t * (3 - 2 * t)

    shadows={'brass':'#36434b','grove':'#2e4a47','kiln':'#493d4a'}
    master=Image.open(QUIET/'undercrofts.jpg').convert('RGB')
    w,h=master.size
    for j,(name,shadow) in enumerate(shadows.items()):
        source=master.crop((2,h*j//3+5,w-2,(j+1)*h//3-5))
        source=Image.blend(source,Image.new('RGB',source.size,shadow),.14)
        # The close arcade belongs to the 320-unit deck. Keep the shrine bays
        # solid and dissolve its cut ends into the more distant service wash.
        bridge=Image.new('RGBA',(640,512))
        arch=source.resize((640,209),AA)
        x = np.arange(arch.width)
        side = edge_wash(np.minimum(x, x[::-1]), 48)
        alpha = edge_wash(np.arange(arch.height)[::-1], 43)[:,None] * side[None,:]
        arch=arch.convert('RGBA');arch.putalpha(Image.fromarray((alpha*255).astype('uint8')))
        bridge.alpha_composite(arch)
        packed(bridge,'bridge_'+name)
        service=ImageOps.fit(source,(810,240),method=AA)
        service=Image.blend(service,Image.new('RGB',service.size,'#212d3a'),.64).convert('RGBA')
        # This wider shadow projects past the deck. A square top at either
        # end, or an opaque bottom on a tall screen, exposes the paint canvas.
        x = np.arange(service.width)
        y = np.arange(service.height)
        side = edge_wash(np.minimum(x, x[::-1]), 159)
        vertical = edge_wash(y, 45) * edge_wash(y[::-1], 148)
        service.putalpha(Image.fromarray(np.rint(255 * vertical[:,None] * side[None,:]).astype('uint8')))
        packed(service,'service_works_'+name)


def sills():
    painted_undercrofts()
    painted_lips()
    for state in ['cold','warn','hot']:
        c=Cel(24,24,size3('fixture_vent_'+state))
        c.path('M 1 20 Q 1 17 5 17 L 6 14 Q 12 11 18 14 L 19 17 L 22 18 L 23 22 L 1 22 Z','#716165',width=1.2)
        c.path('M 4 18 Q 11 16 20 18',None,GOLD,.9)
        for x in [7,11.5,16]:c.path(f'M {x} 15 L {x+1.4} 17',None,'#2f303b',1)
        if state=='warn': c.path('M 9 12 Q 7 9 10 7 M 14 12 Q 18 8 14 5',None,'#e79e6a',1.3)
        if state=='hot':
            c.path('M 6 16 Q 3 11 8 9 Q 10 7 9 3 Q 13 4 13 9 Q 16 7 17 1 Q 22 9 18 15 Q 13 18 6 16 Z',CORAL,'#784542',1.1)
            c.path('M 10 15 Q 11 12 13 10 Q 13 14 16 11 Q 17 17 10 15 Z',HONEY,None)
        packed(c.done(),'fixture_vent_'+state)

def insects():
    for name,count,body in [('firefly_courier',2,'#bc8650'),('castle_velvet_moth',4,'#ab8999')]:
        w,h=originals(name);w//=count
        frames=[]
        for f in range(count):
            c=Cel(30,24,(w*3,h*3))
            if f==2:
                c.path('M 16 14 Q 11 13 6 3 Q 5 -1 9 1 Q 15 3 16 14 Z','#c4a8bf',width=.9)
                c.path('M 15 13 Q 16 5 18 2 Q 22 0 22 4 Q 22 8 15 13 Z','#d9c1c2',width=.8)
                c.path('M 15 11 Q 12 6 9 4',None,'#827084',.6)
            elif f==3:
                c.path('M 16 13 Q 7 19 2 18 Q 0 15 5 12 Q 11 9 16 13 Z','#b59bab',width=.9)
                c.path('M 16 13 Q 25 9 28 11 Q 31 13 25 15 Q 19 17 16 13 Z','#bcacb6',width=.8)
            elif f==0:
                c.path('M 16 14 Q 10 14 4 7 Q 0 0 5 2 Q 15 3 16 14 Z',MINT,width=.9)
                c.path('M 15 13 Q 15 4 21 2 Q 27 0 24 5 Q 23 10 15 13 Z','#c8c9b2',width=.8)
                c.path('M 14 12 Q 9 9 6 5',None,'#628f8b',.6)
            else:
                c.path('M 16 13 Q 9 16 2 14 Q -1 10 4 9 Q 12 8 16 13 Z','#bbd6bf',width=.9)
                c.path('M 16 12 Q 21 6 28 8 Q 30 10 24 13 Q 20 15 16 12 Z','#a4bdbc',width=.8)
            c.path('M 6 18 Q 9 12 18 10 Q 22 9 23 13 Q 22 16 17 17 Q 11 21 6 18 Z',body,width=1.3)
            c.ellipse(10,17,3.9,2.6,HONEY if name=='firefly_courier' else '#e0c1b0')
            c.ellipse(19.7,12.3,1.2,1.6,INK);c.ellipse(20,11.7,.45,.62,IVORY)
            c.path('M 19 11 Q 19 7 22 7 M 21 11 Q 22 8 25 9',None,INK,.7)
            frames.append(c.done())
        packed(strip(frames),name)

    centers=[(320,96),(336,100),(351,113),(355,133),(350,150),(337,162),
             (320,167),(303,162),(289,150),(285,134),(287,113),(304,100)]
    rose=rose_window((640*3,320*3)).convert('RGB')
    frames=[]
    y,x=np.indices((120,120))
    for index,(cx,cy) in enumerate(centers):
        angle=(index/12-.25)*2*pi
        px=cx+(x+.5)/3-20-320
        py=cy+(y+.5)/3-20-131
        u=px*cos(angle)+py*sin(angle);v=-px*sin(angle)+py*cos(angle)
        # Crocus-shaped glass inside the gold lead. The soft matte illuminates
        # each individual hand-painted pane without adding a second hard edge.
        half=6.4*np.sin(np.pi*np.clip((u-17)/32,0,1))**.65
        alpha=np.clip((half-abs(v))/.95,0,1)*np.clip(u-17,0,1)*np.clip(49-u,0,1)
        img=np.array(rose.crop((cx*3-60,cy*3-60,cx*3+60,cy*3+60)),dtype=float)
        for lit in [False,True]:
            color=img*np.array([.65,.74,.83]) if not lit else img*.57+np.array([134,94,29])
            cell=Image.fromarray(np.clip(color,0,255).astype('uint8')).convert('RGBA')
            cell.putalpha(Image.fromarray((alpha*247).astype('uint8')))
            frames.append(cell)
    packed(strip(frames),'firefly_leaves')


if __name__=='__main__':
    props()
    textiles()
    sills()
    insects()
