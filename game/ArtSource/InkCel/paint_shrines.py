"""Make the chapel's registered 24-unit altar and its two light states."""
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageOps

HERE=Path(__file__).resolve().parent
ART=HERE.parents[1]/'App/Art/RoomArt'
INK='#27333a'
SLATE='#556b70'
LIGHT='#a2ac96'
BRASS='#b29668'


def classic(lit):
    im=Image.new('RGBA',(24,30))
    d=ImageDraw.Draw(im)
    # A moth chapel. Wing-shaped side stones and its crescent make it
    # identifiable even while the little round well is unlit.
    d.polygon([(11,0),(13,0),(12,2),(14,3),(16,2),(15,4),(13,5),(10,4),(9,2)],fill=BRASS)
    d.line((11,0,10,2,12,4),fill='#e2cb88')
    d.polygon([(11,5),(13,5),(15,8),(17,10),(20,12),(18,14),(19,22),(21,24),(21,27),(2,27),(3,23),(4,15),(3,12),(7,10),(10,7)],fill=INK)
    d.polygon([(11,7),(11,11),(6,13),(4,12)],fill='#b6af8f')
    d.polygon([(12,7),(17,11),(19,12),(13,11)],fill='#697e7b')
    d.line((4,13,9,11,12,9,15,11,18,13),fill=BRASS)
    d.polygon([(8,13),(10,12),(12,11),(16,13),(16,23),(8,23)],fill='#44585e')
    for right in (False,True):
        at=lambda x:23-x if right else x
        d.polygon([(at(7),13),(at(5),14),(at(2),17),(at(0),22),(at(1),23),(at(4),22),(at(7),19)],fill=INK)
        d.polygon([(at(6),14),(at(4),16),(at(2),19),(at(1),22),(at(3),21),(at(6),18)],fill=SLATE if right else '#85958f')
        d.line((at(4),17,at(2),20),fill='#9aa493' if right else '#c4c3a3')
        d.rectangle((min(at(6),at(7)),14,max(at(6),at(7)),23),fill='#8d805f')
        d.point((at(6),14),fill='#e0c68a')
    d.polygon([(8,18),(9,16),(11,14),(12,14),(15,17),(15,20),(13,22),(10,22),(8,20)],fill='#a59169' if lit else '#727c74')
    d.polygon([(9,18),(11,16),(12,16),(14,18),(14,20),(12,21),(10,20)],fill='#d88d4e' if lit else '#334850')
    d.rectangle((10,17,13,19),fill='#ffd277' if lit else '#4b6165')
    d.rectangle((11,17,12,18),fill='#fff1ab' if lit else '#81928c')
    d.rectangle((4,23,19,24),fill=INK);d.line((5,23,18,23),fill='#968f79')
    d.rectangle((3,25,20,27),fill=SLATE);d.line((4,25,19,25),fill=LIGHT)
    d.rectangle((1,27,22,29),fill=INK);d.line((2,27,21,27),fill='#83938c')
    d.line((3,28,10,28),fill='#64787a');d.line((12,25,12,26),fill=BRASS)
    return im


def painted_states():
    im=Image.open(HERE/'QuietPlates/shrine.png').convert('RGBA')
    solid=im.getchannel('A').point(lambda v:255 if v>30 else 0)
    im=im.crop(solid.getbbox())
    canvas=Image.new('RGBA',(120,150))
    fit=ImageOps.contain(im,(118,149),method=Image.Resampling.LANCZOS)
    canvas.alpha_composite(fit,((canvas.width-fit.width)//2,canvas.height-fit.height))
    # Remove emissive paint from the well and its immediate bounced reflection,
    # keeping the silhouette, gilding, outer brushwork and contact marks registered.
    a=np.array(canvas,dtype=float)
    y,x=np.indices(a.shape[:2])
    u=(x-59.5)/26
    v=(y-90.2)/31
    dist=np.sqrt(u*u+v*v)
    shade=np.clip((1.07-dist)/.36,0,1)
    ylight=a[:,:,:3]@np.array([.25,.58,.17])
    stone=np.stack([29+ylight*.19,43+ylight*.21,49+ylight*.22],axis=-1)
    r,g,b=a[:,:,:3].transpose(2,0,1)
    warmth=np.clip((r-b-16)/52,0,1)
    amount=shade*(.45+.55*warmth)
    cold=a.copy();cold[:,:,:3]=a[:,:,:3]*(1-amount[:,:,None])+stone*amount[:,:,None]
    return Image.fromarray(np.uint8(cold)),canvas


if __name__=='__main__':
    from hall_gallery import shrine_causeway
    from paint_scenery import packed
    causeway = shrine_causeway()
    packed(causeway, 'shrine_causeway')
    classic_floor = causeway.resize((320,32), Image.Resampling.BOX)
    classic_floor.save(ART/'shrine_causeway.png', optimize=True)
    unlit,lit=painted_states()
    for state,paint in [('unlit',unlit),('lit',lit)]:
        classic(state=='lit').save(ART/f'shrine_{state}.png',optimize=True)
        paint.save(ART/f'cel_shrine_{state}.png',optimize=True)
