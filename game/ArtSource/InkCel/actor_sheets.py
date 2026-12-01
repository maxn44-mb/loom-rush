"""Compose the model, expression and timing sheets from the same production drawings."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
from register_exposures import ROOT, ART, pieces

FONTS=Path('/System/Library/Fonts/Supplemental')
def font(size,bold=False):
    try:return ImageFont.truetype(str(FONTS/('Georgia Bold.ttf' if bold else 'Georgia.ttf')),size)
    except OSError:return ImageFont.load_default(size=size)

PAPER='#f6e8c9';DARK='#342c36';RULE='#ab8b61';LIGHT='#ecdbb6'
def page(title,width,height):
    p=Image.new('RGB',(width,height),PAPER)
    d=ImageDraw.Draw(p)
    d.text((36,24),title,font=font(30),fill=DARK)
    d.text((width-38,36),'LOOM RUSH   /   INK & CEL',font=font(13,True),fill='#5d645e',anchor='ra')
    d.line((36,71,width-36,71),fill=RULE,width=2)
    return p

def fit(p,im,rect):
    x,y,w,h=rect
    mask=im.getchannel('A');bbox=mask.point(lambda a:255 if a>80 else 0).getbbox()
    if bbox:im=im.crop(bbox)
    scale=min(w/im.width,h/im.height)
    im=im.resize((round(im.width*scale),round(im.height*scale)),Image.Resampling.LANCZOS)
    p.paste(im,(int(x+(w-im.width)/2),int(y+h-im.height)),im)

def gallery(title,name,labels,frames):
    w,h=1200,830;p=page(title,w,h);d=ImageDraw.Draw(p)
    for i,(label,im) in enumerate(zip(labels,frames)):
        x=30+285*(i%4);y=90+238*(i//4)
        fit(p,im,(x+10,y+3,263,185))
        d.line((x+13,y+195,x+263,y+195),fill=RULE,width=1)
        d.text((x+18,y+200),f'{i+1:02d}',font=font(13),fill='#987043')
        d.text((x+48,y+197),label,font=font(19),fill=DARK)
    p.save(ROOT/name,optimize=True)

def main():
    p=page('Loom   ·   Turnaround',1440,570);d=ImageDraw.Draw(p)
    model=Image.open(ROOT/'Loom-model.png').convert('RGB')
    # The generated sheet has a stray key in its upper corner. Crop the four
    # clean registered views below it for the studio-facing model reference.
    model=model.crop((0,182,model.width,714)).resize((1376,417),Image.Resampling.LANCZOS)
    p.paste(model,(32,88))
    for i,label in enumerate(('Front','Three-quarter','Profile','Back')):
        d.text((204+i*345,522),label,font=font(19),fill=DARK,anchor='ma')
    p.save(ROOT/'Loom-turnaround.jpg',quality=90,optimize=True)
    expressions=pieces(Image.open(ROOT/'Exposures/acting.png'),4,3,True)
    gallery('Loom   ·   Acting', 'Loom-expressions.png',
            ['Listening','Worry','Blink','Discovery','Anticipation','Double take','Skid','Concentration',
             'Sting','Composure','Celebration','Wonder'],expressions)
    flight=pieces(Image.open(ROOT/'Exposures/flight.png'),4,3)
    gallery('Loom   ·   Air and impact', 'Loom-flight.png',
            ['Coil','Toe-off','Ascent','Apex','Descent','Deep landing','Settle','High wing',
             'Downstroke','Passing wing','Rush','Brake'],flight)

if __name__=='__main__':main()
