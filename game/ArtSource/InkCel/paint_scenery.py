"""Pack the gouache masters into the game's native stage coordinates.

Invoke with Pillow and NumPy. The matte paths are in the logical canvas shared
with collision and the window journal. Only the resulting PNGs ship in the app.
"""
from pathlib import Path
from math import ceil, cos, floor, hypot, pi, sin
import json
import random

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageOps
from scenery_tracery import grove_glasshouse
from hall_gallery import nave_paint

HERE = Path(__file__).resolve().parent
ART = HERE.parents[1] / 'App' / 'Art' / 'RoomArt'
PLATES = HERE / 'Plates'
QUIET = HERE / 'QuietPlates'
AA = Image.Resampling.LANCZOS


def packed(im, name):
    """Index the broad painted washes but retain full alpha on the smaller cels."""
    dst = ART / ('cel_' + name + '.png')
    if im.mode == 'RGBA' and name.startswith('depth_'):
        # Do not encode RGB detail in transparent gaps. Architecture and cutouts
        # have binary hand-cut alpha and can share a compact indexed palette.
        alpha=im.getchannel('A')
        histogram=alpha.histogram()
        rgb=Image.new('RGB',im.size,(37,49,58))
        rgb.paste(im.convert('RGB'),mask=alpha.point(lambda n: 255 if n else 0))
        if not any(histogram[1:255]):
            indexed=rgb.quantize(255,method=Image.Quantize.MEDIANCUT)
            indexed.paste(255,mask=alpha.point(lambda n: 0 if n else 255))
            colors=indexed.getpalette()[:765]
            # Include the transparent entry in PLTE; a short palette makes
            # ImageIO interpret the cutout's unused index as an opaque texel.
            indexed.putpalette(colors+[0]*(765-len(colors))+[37,49,58])
            indexed.info['transparency']=255
            im=indexed
        else:
            im=rgb.convert('RGBA')
            im.putalpha(alpha)
    if im.mode == 'RGB':
        im = im.quantize(256, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.FLOYDSTEINBERG)
    im.save(dst, optimize=True)


def nearest_paint(image, valid):
    """Jump-flood neighbouring paint underneath the mattes. At neutral registration
    the original wash is recovered; moving a cel reveals real neighbouring colour."""
    a = np.array(image.convert('RGB'))
    h, w = valid.shape
    y, x = np.indices((h, w), dtype=np.int32)
    nx = np.where(valid, x, -2*w)
    ny = np.where(valid, y, -2*h)
    best = np.where(valid, 0, 99 * (h*h+w*w))
    step = 1 << ((max(h,w)-1).bit_length()-1)
    while step:
        for dx,dy in [(0,step),(step,0),(0,-step),(-step,0),(step,step),(step,-step),(-step,step),(-step,-step)]:
            xs = np.clip(x[0]+dx, 0, w-1)
            ys = np.clip(y[:,0]+dy, 0, h-1)
            cx = nx[ys[:,None], xs]
            cy = ny[ys[:,None], xs]
            ds = (cx-x)**2+(cy-y)**2
            take = (cx>=0) & (ds<best)
            best[take] = ds[take]
            nx[take] = cx[take]
            ny[take] = cy[take]
        step //= 2
    return Image.fromarray(a[ny,nx])


def mask(size, paths):
    m = Image.new('L', size)
    d = ImageDraw.Draw(m)
    for path in paths: d.polygon([(2*x, 2*y) for x,y in path],fill=255)
    return m


def leaf(d, base, angle, length, width, color, ink, midrib):
    # Curving tapered leaves with asymmetrical shoulders and a fine midrib.
    x,y = base
    def at(t,off):
        return (x+length*cos(angle)*t-sin(angle)*off, y+length*sin(angle)*t+cos(angle)*off)
    points = [at(i/14, width*sin(pi*i/14)**.85*(1-.25*i/14)) for i in range(15)]
    points += [at(i/14,-width*.76*sin(pi*i/14)**.85) for i in range(14,-1,-1)]
    d.polygon(points, fill=color)
    d.line(points+[points[0]],fill=ink,width=2,joint='curve')
    d.line([at(0,0),at(.52,.1*width),at(.86,0)],fill=midrib,width=1)


def soft_sprig(im, start, length, bend, seed, palette):
    rng = random.Random(seed)
    d = ImageDraw.Draw(im)
    points = []
    for i in range(50):
        t = i/49
        p = (start[0]+bend*t+sin(t*4)*length*.06,start[1]+length*t)
        points.append(p)
    d.line(points,fill=palette[0],width=max(2,round(length*.019)),joint='curve')
    for i in range(4,46,4):
        t=i/49; side = 1 if i%8 else -1
        a = (.43+rng.random()*.28) if side==1 else pi-.48-rng.random()*.3
        l = length*(.155+.095*rng.random())*(1-.4*t)
        leaf(d,points[i],a,l,l*.24,palette[1+i//4%2],palette[0],palette[3])


def near_decoration(scene, size):
    """One low-key edge accent crosses the nearest glass on the moving flats."""
    im=Image.new('RGBA',size)
    w,h=size
    if scene in ('grove','conservatory','nave'):
        palette=('#394858','#485962','#536568','#778279')
        # New canopy and petals are in the painting. Keep only a little upper
        # corner sprig; reserve the rest of the silhouette for actual actors.
        soft_sprig(im,(w*.017,-h*.025),h*.12,w*.018,31,palette)
    else:
        d=ImageDraw.Draw(im)
        points=[(w*(-.035+.18*i/45),h*(-.024+.048*sin(pi*i/45))) for i in range(46)]
        d.line(points,fill='#384151',width=3,joint='curve')
        d.line([(x,y-1) for x,y in points],fill='#625c5d',width=1)
    return im


def rose_window(size):
    """Reuse the registered twelve actual panes, hung on a delicate moon mount."""
    scale=size[0]/640
    im=Image.new('RGBA',size)
    d=ImageDraw.Draw(im)
    def line(points, color, width=1):
        d.line([(round(x*scale),round(y*scale)) for x,y in points],fill=color,
               width=max(1,round(width*scale)),joint='curve')
    # A short lead spine runs from the pointed arch to the window cap.
    line([(320,34),(320,75)],'#62666b',2.15)
    line([(319.6,35),(319.6,74)],'#838170',.7)
    line([(320,186),(320,192),(317.5,196),(320,201),(322.5,196),(320,192)],'#95836d',1)
    old=Image.open(PLATES/'nave.jpg').convert('RGB').resize(size,AA)
    # The bounding circle is in the first plate's exact coordinate system.
    # Keep its luminous glass pattern and reduce the metallic rim's highlights.
    y,x=np.indices((size[1],size[0]))
    dx=(x+.5)/scale-320;dy=(y+.5)/scale-131
    rad=np.sqrt(dx**2+dy**2)
    rgb=np.asarray(old,dtype=float)
    wash=np.array([44,64,72])
    outer=np.clip((rad-43)/12,0,1)
    opacity=(.14+.13*outer)[:,:,None]
    muted=rgb*(1-opacity)+wash*opacity
    disk=Image.fromarray(np.uint8(muted)).convert('RGBA')
    disk.putalpha(Image.fromarray(np.uint8(np.clip((57.1-rad)*scale,0,1)*255)))
    im.alpha_composite(disk)
    return im


def stage(name, sky_paths, horizon):
    hall = name in ('nave','conservatory')
    w,h = (640,320) if hall else (416,300)
    size = (w*2,h*2)
    master = Image.open(QUIET/(name+'.jpg')).convert('RGB').resize(size,AA)
    if name=='grove':
        master=grove_glasshouse(master)
    exterior = np.asarray(mask(size, sky_paths))!=0
    near=np.zeros((size[1],size[0]),dtype=bool)
    if name == 'nave':
        master, exterior, near = nave_paint(size)
    if name == 'grove':
        yy,xx=np.indices(near.shape)
        rgb=np.asarray(master,dtype=np.int16)
        r,g,b=rgb[:,:,0],rgb[:,:,1],rgb[:,:,2]
        near=(xx>65)&(xx<210)&(yy>105)&(yy<220)&(r>g+10)&(r>b+11)
        near=np.asarray(Image.fromarray(near.astype(np.uint8)*255)
                        .filter(ImageFilter.MaxFilter(3)).filter(ImageFilter.MinFilter(3)))>0
    # Extend genuine sky wash behind the edge masses. No per-frame color
    # grading or blur is needed; the action band is open in the paint itself.
    backdrop = nearest_paint(master, exterior & ~near)
    arch = (nearest_paint(master, ~near) if near.any() else master).convert('RGBA')
    arch.putalpha(Image.fromarray((~exterior).astype('uint8')*255))
    overlay=Image.new('RGBA',size) if name=='nave' else near_decoration(name,size)
    if near.any():
        cutout=master.convert('RGBA')
        cutout.putalpha(Image.fromarray(near.astype('uint8')*255))
        cutout.alpha_composite(overlay)
        overlay=cutout
    y=np.arange(h*2)[:,None]
    x=np.arange(w*2)[None,:]
    ridge=h*2*(horizon+.020*np.sin(x/(w*2)*8)+.011*np.cos(x/(w*2)*19))
    alpha=np.clip((y-ridge)/14,0,1)
    distant=backdrop.convert('RGBA')
    distant.putalpha(Image.fromarray((alpha*255).astype('uint8')))
    sky=nearest_paint(backdrop,y<ridge+15)
    table={}
    for role,im in [('sky',sky),('distance',distant),('structure',arch),('decoration',overlay)]:
        box=im.getbbox() if im.mode=='RGBA' else (0,0,*size)
        x0,y0,x1,y1=box
        x0,y0,x1,y1=floor(x0/2),floor(y0/2),ceil(x1/2),ceil(y1/2)
        table[role]=[x0,y0,x1-x0,y1-y0]
        packed(im.crop((2*x0,2*y0,2*x1,2*y1)), 'depth_'+name+'_'+role)
    if name!='bellkeeper':
        flat=sky.convert('RGBA')
        for layer in (distant,arch,overlay): flat.alpha_composite(layer)
        packed(flat.convert('RGB').resize((w*3//2,h*3//2),AA),
               'castle_'+name if hall else 'atrium-'+name)
    return table


def originals(name):
    with Image.open(ART/(name+'.png')) as orig: return orig.size


def size3(name):
    return tuple(n*3 for n in originals(name))


def flat(name, stem, w):
    source=QUIET if stem=='crypt' else PLATES
    master=Image.open(source/(stem+'.jpg')).convert('RGB')
    ow,oh=originals(name)
    packed(ImageOps.fit(master,(w,round(w*oh/ow)),method=AA),name)


def transparent_prop(source,name):
    w,h=size3(name)
    box=source.getbbox()
    if not box: raise ValueError(name+' is empty')
    sprite=ImageOps.contain(source.crop(box),(w-4,h-4),method=AA)
    cel=Image.new('RGBA',(w,h))
    cel.alpha_composite(sprite,((w-sprite.width)//2,h-sprite.height-1))
    packed(cel,name)


if __name__ == '__main__':
    from scenery_mattes import SCENES
    data={name:stage(name,**paths) for name,paths in SCENES.items()}
    for scene,roles in data.items():
        for role,rect in roles.items():
            with Image.open(ART/f'cel_depth_{scene}_{role}.png') as plane:
                if plane.size != (2*rect[2],2*rect[3]):
                    raise ValueError(f'Incorrect scale in {scene} {role}')
                expected=(255,255) if role=='sky' else (0,255)
                if plane.convert('RGBA').getchannel('A').getextrema()!=expected:
                    raise ValueError(f'Incorrect alpha in {scene} {role}')
    # Journey plates are registered by paint_journey.py in the same catalogue.
    manifest = ART/'cel_depth_plates.json'
    catalogue = json.loads(manifest.read_text()) if manifest.exists() else {}
    catalogue.update(data)
    manifest.write_text(json.dumps(catalogue,indent=2)+'\n')
    for name,stem,w in [('castle_crypt','crypt',1024),('castle_tarn','tarn',1536),('castle_dyer','dyer',960)]: flat(name,stem,w)
