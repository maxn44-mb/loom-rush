"""Extract, register and dye Loom's original generated exposure sheets.

Source masters preserve the initial returns, including paper left between acting
poses. The bundle contains sole-registered RGBA strips only. Requires Pillow and
numpy. Run beside the source masters; no external service participates at runtime.
"""
from collections import deque
from pathlib import Path
import argparse
import hashlib
import json
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from cel_drawing import strip

ROOT=Path(__file__).resolve().parent
ART=ROOT.parents[1]/'App/Art/RoomArt'
SIZE=(144,148)
REELS=('parade','flight','acting','evening','breath')
def pieces(src,cols,rows,remove_paper=False):
    a=np.array(src.convert('RGBA'))
    if remove_paper:
        # Neutral whites belong to the generated sheet backing, cream to Loom.
        c=a[:,:,:3].astype(float)
        chroma=c.max(2)-c.min(2)
        matte=np.clip(np.maximum((chroma-8)/13,(207-c.mean(2))/22),0,1)
        backing=np.clip((a[:,:,3].astype(float)-222)/17,0,1)
        a[:,:,3]=(255*backing*matte).astype('uint8')
    a[:,:,3]=np.where(a[:,:,3]<20,0,np.where(a[:,:,3]>234,255,a[:,:,3]))
    im=Image.fromarray(a)
    small=im.getchannel('A').resize((im.width//3,im.height//3),Image.Resampling.BOX)
    field=np.array(small.filter(ImageFilter.MaxFilter(3)))>115
    H,W=field.shape
    def component(x,y):
        todo=deque([(x,y)]);field[y,x]=False;left=right=x;top=bottom=y;count=0
        while todo:
            x,y=todo.popleft();count+=1
            left=min(x,left);right=max(x,right);top=min(y,top);bottom=max(y,bottom)
            for u,v in ((x-1,y),(x+1,y),(x,y-1),(x,y+1)):
                if 0<=u<W and 0<=v<H and field[v,u]:
                    field[v,u]=False;todo.append((u,v))
        return count,(max(0,left*3-2),max(0,top*3-2),min(im.width,(right+1)*3+2),min(im.height,(bottom+1)*3+2))
    found={}
    for y,x in zip(*np.nonzero(field)):
        if not field[y,x]:continue
        pixels,rect=component(x,y)
        cx=(rect[0]+rect[2])/2;cy=(rect[1]+rect[3])/2
        key=int(cy/im.height*rows)*cols+int(cx/im.width*cols)
        if key not in found or pixels>found[key][0]:found[key]=(pixels,rect)
    frames=[]
    for i in range(cols*rows):
        if i not in found or found[i][0]<200:raise ValueError(f'No usable drawing in cell {i}')
        rect=found[i][1]
        element=im.crop(rect)
        # Keep the dense figure, clear any airy residual paper at the perimeter.
        mask=element.getchannel('A')
        bounds=mask.point(lambda v:255 if v>150 else 0).getbbox()
        frames.append(element.crop(bounds))
    return frames

# Indices are the twelve cells in reading order. The stand/walk sole falls on
# y=143; compressions stay low, and air poses tuck toward the pelvic pivot.
HEIGHT={
    'breath':[130,131,132,133,132,131,130,131],
    'parade':[130,127,130,128,119,120,122,125,112,119,123,125],
    'flight':[98,125,123,107,124,94,120,127,117,95,82,122],
    'acting':[132,125,130,132,122,126,120,128,122,129,132,130],
    'evening':[111,85,78,86,131,130,128,90,128,106,102,72]}
FLOOR={'parade':[143,143,143,140,139,143,143,140,135,143,143,140],
       'flight':[143,139,132,128,140,143,143,132,132,132,123,142]}
# Pelvis registration in the raw drawing. The front edge includes the lantern.
PIVOT={'breath':[.53]*8,'parade':[.47,.48,.46,.50,.49,.48,.47,.48,.49,.46,.45,.46],
       'flight':[.48,.49,.52,.45,.47,.47,.48,.52,.47,.51,.53,.48],
       'acting':[.48,.48,.48,.49,.49,.47,.52,.43,.52,.49,.49,.50],
       'evening':[.48,.47,.53,.48,.48,.50,.54,.51,.48,.48,.52,.50]}

def register(name,frames,density=1):
    registered=[]
    for i,src in enumerate(frames):
        scale=min(HEIGHT[name][i]/src.height,135/src.width)
        w,h=round(src.width*scale),round(src.height*scale)
        x=round(72-PIVOT[name][i]*w)
        if name=='breath':
            # Averaging both boot soles instead of the trailing scarf keeps the
            # standing moth on the same floor pin throughout its breathing cycle.
            soles=np.asarray(src.getchannel('A'))[int(src.height*.975):,:]
            xs=np.nonzero(soles>180)[1]
            if len(xs): x=round(73-xs.mean()*scale)
        x=max(2,min(SIZE[0]-2-w,x))
        y=FLOOR.get(name,[143]*12)[i]-h
        image=Image.new('RGBA',(SIZE[0]*density,SIZE[1]*density))
        image.alpha_composite(src.resize((w*density,h*density),Image.Resampling.LANCZOS),(x*density,y*density))
        registered.append(image)
    return registered

# End heights of the two scarf tails and the knot in each exposure. Thread dye
# stays in this sloping cloth band, away from the warm cap, boots and lantern.
SCARF={
 'breath':[(52,56)]*8,
 'parade':[(46,54),(47,54),(49,55),(42,49),(43,56),(46,59),(48,59),(40,48),(48,56),(47,55),(51,59),(42,48)],
 'flight':[(50,68),(45,51),(48,50),(62,59),(42,54),(54,71),(43,53),(49,54),(44,49),(45,55),(41,55),(45,53)],
 'acting':[(48,54),(46,60),(48,55),(53,55),(48,58),(47,53),(52,58),(54,54),(49,58),(52,58),(55,54),(56,56)],
 'evening':[(56,62),(70,76),(69,72),(72,73),(52,46),(47,47),(53,48),(59,67),(54,56),(65,69),(70,74),(78,84)]}

def paint_masks(frame, wing_polygon, endpoints):
    rgb=np.array(frame)[:,:,:3].astype(float)
    h,s,v=np.moveaxis(np.array(frame.convert('RGB').convert('HSV')).astype(float)/255,-1,0)
    yy,xx=np.indices(v.shape)
    width,height=frame.size
    # The warm rust cap and boots have a different hue from the red silk.
    scarf=np.clip((.071-h)/.015,0,1)*np.clip((s-.24)/.11,0,1)*(h<.12)
    tail,knot=endpoints
    horizontal=np.clip((xx/width-.18)/.42,0,1)
    center_y=tail+(knot-tail)*horizontal
    distance=np.abs(yy*100/height-center_y)
    scarf*=np.clip((9.2-distance)/1.9,0,1)*np.clip((.74-xx/width)/.10,0,1)
    coat=np.maximum(np.clip((h-.112)/.07,0,1)*np.clip((.68-h)/.09,0,1),np.clip((.22-s)/.12,0,1))
    coat*=np.clip((.57-v)/.15,0,1)*np.clip((yy/height-.43)/.12,0,1)*np.clip((.89-yy/height)/.1,0,1)
    zone=Image.new('L',frame.size)
    for polygon in wing_polygon:
        ImageDraw.Draw(zone).polygon([(round(x*width/100),round(y*height/100)) for x,y in polygon],fill=255)
    wing=np.array(zone.filter(ImageFilter.GaussianBlur(.65*width/SIZE[0])))/255
    wing*=np.clip((v-.26)/.16,0,1)*np.clip((h-.042)/.026,0,1)*np.clip((.18-h)/.04,0,1)
    return rgb,coat,scarf,wing

def glaze(rgb,weights,color):
    gray=.30*rgb[:,:,0]+.54*rgb[:,:,1]+.16*rgb[:,:,2]
    color=np.array(color)
    chroma=color/(.30*color[0]+.54*color[1]+.16*color[2])
    pigment=np.clip(gray[:,:,None]*chroma,0,255)
    weights=weights[:,:,None]
    return np.clip(rgb*(1-weights)+pigment*weights,0,255)

def dye(frame,polygon,scarf_band):
    rgb,coat,scarf,wing=paint_masks(frame,polygon,scarf_band)
    alpha=np.array(frame)[:,:,3]
    def rgba(colors,mask=1):
        opacity=(alpha*mask).astype('uint8')
        colors=np.where(opacity[:,:,None]>0, colors, 0)
        return Image.fromarray(np.dstack((colors,opacity)).astype('uint8'))
    # The old eyespot's interior becomes a silvery mark in foxglove silk.
    silk=glaze(rgb,np.ones_like(wing),(177,127,172))
    warmth=rgb[:,:,0]-rgb[:,:,2]
    dapple=np.clip((warmth-71)/25,0,1)*np.clip((204-rgb[:,:,1])/52,0,1)
    silk=glaze(silk,dapple*.90,(132,192,167))
    return {
      'wick':frame,
      'fern':rgba(glaze(glaze(rgb,coat,(85,125,85)),scarf,(220,151,73))),
      'cinder':rgba(glaze(glaze(rgb,coat,(144,80,95)),scarf,(113,180,173))),
      'tarnSilk':rgba(glaze(rgb,1.0*np.ones_like(scarf),(85,171,174)),scarf),
      'foxglove':rgba(silk,wing)
    }

def main():
    masters={name:register(name,pieces(Image.open(ROOT/'Exposures'/f'{name}.png'),4,2 if name=='breath' else 3,name=='acting')) for name in REELS}
    polygons=json.loads((ROOT/'wing-registration.json').read_text())
    pilots={name:{} for name in ('wick','fern','cinder','foxglove','tarnSilk')}
    for reel,frames in masters.items():
        dyes=[dye(f,poly,band) for f,poly,band in zip(frames,polygons[reel],SCARF[reel])]
        for actor,library in pilots.items():
            seq=[d[actor] for d in dyes]
            library[reel]=seq
            strip(seq).save(ART/f'cel_motion_{actor}_{reel}.png', optimize=True)
    compatibility=[('acting',0),('parade',0),('parade',1),('parade',2),('parade',3),('flight',2),('flight',4),('flight',5)]
    for actor,sheets in pilots.items():
        prefix='pilot' if actor in ('wick','fern','cinder') else 'wear'
        strip([sheets[r][i] for r,i in compatibility]).save(ART/f'cel_{prefix}_{actor}.png',optimize=True)

def audit():
    def check(name,count,unique,minimum_pixels):
        with Image.open(ART/(name+'.png')) as image:
            image.load()
            if image.mode!='RGBA' or image.width%count:
                raise ValueError(f'{name} has invalid strip geometry')
            w=image.width//count
            distinct=set()
            for i in range(count):
                data=np.array(image.crop((i*w,0,(i+1)*w,image.height)))
                mask=data[:,:,3]>32
                if np.count_nonzero(mask)<minimum_pixels or mask[:,0].any() or mask[:,-1].any():
                    raise ValueError(f'{name} cel {i} has a missing silhouette or gutter')
                distinct.add(hashlib.sha256(data.tobytes()).digest())
            if len(distinct)!=unique: raise ValueError(f'{name} has {len(distinct)} distinct cels, expected {unique}')
    for actor in ('wick','fern','cinder','tarnSilk','foxglove'):
        for reel in REELS:
            count=8 if reel=='breath' else 12
            check(f'cel_motion_{actor}_{reel}',count,count,20)
    for actor in ('bellkeeper','moth','crawler','charger','sentry','hopper'):
        check('cel_beast_'+actor,16,12 if actor=='bellkeeper' else 8,400)
    print('Verified 25 hero and dye reels, six creature reels, transparency and distinct drawings.')

if __name__=='__main__':
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--check',action='store_true',help='Check the installed actor sheets.')
    if parser.parse_args().check: audit()
    else: main()
