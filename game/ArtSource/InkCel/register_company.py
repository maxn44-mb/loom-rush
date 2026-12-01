"""Register the painted retakes of the company against the original blocking cels."""
from statistics import median
from PIL import Image
from cel_drawing import strip
from register_exposures import pieces, ROOT, ART

def register(kind, raw):
    boss = kind=='bellkeeper'
    w,h=(192,181) if boss else (120,97)
    # The median of the first four poses fixes the camera. A tucked head lowers
    # the silhouette; normalizing each frame to a common height would undo it.
    scale=(w*(.86 if boss else .83))/median([f.width for f in raw[:4]])
    scale=min(scale,(h*(.89 if boss else .79))/median([f.height for f in raw[:4]]))
    scale=min(scale,min((w-3)/f.width for f in raw),min((h-5)/f.height for f in raw))
    frames=[]
    for i,src in enumerate(raw):
        width,height=round(src.width*scale),round(src.height*scale)
        cel=Image.new('RGBA',(w,h))
        feet=round(h*(.94 if boss else .88))
        if kind=='moth':
            feet=round(h*.73)
        elif kind=='hopper' and i in (2,3,5):
            feet-=4
        x=(w-width)//2;y=feet-height
        cel.alpha_composite(src.resize((width,height),Image.Resampling.LANCZOS),(x,max(1,y)))
        frames.append(cel)
    return frames

if __name__=='__main__':
    for kind in ('bellkeeper','crawler','charger','sentry','moth','hopper'):
        big=kind=='bellkeeper'
        all_frames=pieces(Image.open(ROOT/'Exposures'/f'{kind}.png'),4,3 if big else 2)
        frames=register(kind,all_frames)
        positions=([0,1,2,3,4,5,6,7,5,8,9,10,4,7,4,11] if big else
                   [0,1,2,3,4,5,1,6,0,4,4,4,0,6,7,7])
        exposure=[frames[i] for i in positions]
        strip(exposure).save(ART/f'cel_beast_{kind}.png',optimize=True)
        strip(exposure[:6]).save(ART/f'cel_foe_{kind}.png',optimize=True)
