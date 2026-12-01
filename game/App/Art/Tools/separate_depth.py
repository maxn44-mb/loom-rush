"""Rebuild Living Depth plates from the local masters with Pillow and NumPy.

The pixel districts retain the source painter's drawing order and seeded detail.
The two castle plates use hand-traced openings, with their leadwork over a
reconstructed sky. Coordinates use the top-left corner of each original canvas.
"""
import json
import pathlib

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

from paint_districts import winding_hall, dewglass, glass_kiln

ART = pathlib.Path(__file__).resolve().parents[1] / "RoomArt"
PLANES = ("sky", "distance", "structure", "decoration")


def polygon(mask, points, color=255):
    ImageDraw.Draw(mask).polygon(points, fill=color)


def window_masks(name, original):
    mask = Image.new("L", original.size)
    ornaments = Image.new("L", original.size)
    if name == "nave":
        for left, width in [(34, 22), (69, 45), (148, 48), (444, 46), (527, 42), (584, 22)]:
            right = left + width
            apex = 83 if width > 24 else 92
            polygon(mask, [(left,230), (left,130), (left+3,apex+25),
                           (left+width//2,apex), (right-4,apex+21),(right,130),(right,230)])
        polygon(mask, [(227,230),(227,134),(244,105),(258,70),(280,48),(294,53),
                       (310,33),(320,24),(333,39),(346,54),(355,46),(378,76),
                       (395,112),(412,130),(412,230)])
        ImageDraw.Draw(mask).ellipse((261,72,379,191), fill=0)
        for x, end in [(216,155),(422,156)]:
            polygon(ornaments, [(x-22,69),(x-1,66),(x+22,69),(x+22,73),(x+12,73),
                                (x+11,143),(x+6,end-6),(x+2,end-9),(x,end),
                                (x-5,141),(x-10,147),(x-12,74),(x-22,73)])
    else:
        polygon(mask, [(35,208),(35,93),(52,57),(80,48),(115,53),(135,81),
                       (136,143),(127,178),(119,194),(101,204)])
        polygon(mask, [(173,151),(185,132),(210,110),(233,95),(254,83),(269,70),
                       (290,66),(304,60),(320,56),(353,64),(374,83),(394,93),
                       (406,109),(423,124),(440,140),(445,152),(430,166),
                       (423,187),(411,202),(245,205),(221,192),(212,180),(200,168)])
        polygon(mask, [(502,202),(512,174),(516,123),(504,84),(521,57),(559,45),
                       (592,59),(606,88),(606,206)])
        # The three lanterns are one near plane. Their chains end within the canopy.
        for x,y,top,half,height in [(293,92,76,9,26),(321,105,72,12,33),(349,94,79,10,26)]:
            polygon(ornaments, [(x-2,top),(x+2,top),(x+2,y-8),(x+4,y-5),
                                (x+half,y),(x+half,y+3),(x+half-2,y+4),
                                (x+half-2,y+height*0.58),(x+half,y+height*0.62),
                                (x+half-1,y+height*0.74),(x+3,y+height*0.82),
                                (x+1,y+height),(x-2,y+height),(x-3,y+height*0.82),
                                (x-half+1,y+height*0.73),(x-half,y+height*0.61),
                                (x-half+2,y+height*0.57),(x-half+2,y+4),
                                (x-half,y+3),(x-half,y),(x-4,y-5),(x-2,y-8)])
    # Trace the individual clear panes. The apices and carved mullions keep
    # their original pixels while the ridge and trees pass behind each opening.
    panes = Image.new("L", original.size)
    if name == "nave":
        for left, right, top in [
            (36,53,143),(72,90,143),(94,112,143),(151,171,143),(175,193,143),
            (230,246,153),(252,272,178),(276,295,197),(299,318,205),
            (322,341,205),(345,364,197),(368,387,178),(394,410,153),
            (447,466,143),(470,488,143),(528,546,143),(550,567,143),(587,603,143)
        ]:
            polygon(panes, [(left,top),(right,top),(right,229),(left,229)])
        # Visible face of the moon above the rose. Keep the dark outer rim
        # and exclude the arch on the right.
        polygon(panes, [(325,65),(333,57),(348,58),(361,66),(369,80),
                        (370,91),(366,91),(358,84),(347,78),(337,74),(326,71)])
    else:
        for left, right, top, bottom in [
            (36,49,119,201),(53,70,103,205),(74,89,100,205),(93,108,108,203),
            (111,121,125,186),(236,259,142,182),(262,274,136,192),
            (279,297,119,198),(302,318,143,200),(328,351,131,200),
            (361,386,117,195),(389,400,136,189),(405,415,145,178),
            (521,528,118,197),(532,548,101,201),(552,566,104,204),
            (570,586,105,205),(591,602,117,195)
        ]:
            polygon(panes, [(left+2,top),(right-2,top),(right-2,bottom),(left+2,bottom)])
    rgb = np.asarray(original.convert("RGB"),dtype=int)
    r,g,b = rgb.transpose(2,0,1)
    yy,xx = np.indices(r.shape)
    inside = (np.asarray(panes) > 0) & (np.asarray(mask) > 0)
    # Only genuine scenery may become an extrapolation sample; a single
    # bronze edge row would otherwise repeat as a stripe behind an adjacent pane.
    if name == "nave":
        face = ((xx-348.5)**2+(yy-81.5)**2 < 18.5**2) & (r>147) & (g>148) & (b>90)
        inside &= ((g>r+6)&(b>r+9)) | face
    else:
        # The small crescent sits in an uninterrupted violet pane.
        inside |= ((xx-376)**2+(yy-130)**2 < 15**2)
        inside &= np.asarray(ornaments.filter(ImageFilter.MaxFilter(9))) == 0
        # Exclude every bronze and dark contact edge within the aperture margins.
        for x in (33,51,71,90,109,124,215,232,277,298,325,357,401,427,512,530,550,568,588,606):
            inside[:,x-3:x+3] = False
        # The crescent does not cross any bar in the master.
        inside |= (xx>=361)&(xx<=397)&(yy>=115)&(yy<=153)
    # Feather inside the clear opening only. The neighboring masonry cannot
    # leak into the sampled color, even for a partially transparent texel.
    safe = Image.fromarray(inside.astype(np.uint8)*255)
    feather = np.asarray(safe.filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(1.3)))/255
    return np.where(inside, feather, 0), np.asarray(ornaments) > 0


def extend(rgb, valid, rounds=44):
    """Fill concealed texels outwards from genuine adjacent scenery."""
    out = rgb.copy()
    valid = valid.copy()
    for _ in range(rounds):
        donors = np.zeros_like(out, dtype=np.uint16)
        counts = np.zeros_like(valid, dtype=np.uint8)
        for dy,dx in [(-1,0),(1,0),(0,-1),(0,1)]:
            moved = np.roll(valid, (dy,dx), axis=(0,1))
            if dy == -1: moved[-1] = False
            if dy == 1: moved[0] = False
            if dx == -1: moved[:,-1] = False
            if dx == 1: moved[:,0] = False
            donors += np.roll(out, (dy,dx), axis=(0,1)) * moved[:,:,None]
            counts += moved
        grow = ~valid & (counts > 0)
        if not np.any(grow):
            break
        out[grow] = donors[grow] // counts[grow,None]
        valid |= grow
    return out


def castle(name, original):
    rgb = np.asarray(original.convert("RGB"))
    windows, ornaments = window_masks(name, original)
    # At neutral all visible texels retain their original color. Beyond a pane's
    # boundary the newly revealed color comes from the nearest open sightline.
    clear = windows > 0.55
    rows, columns = np.indices(clear.shape)
    # Horizontal continuation follows cloud and mountain contours. Continue
    # upper/lower unobserved rows from the nearest observed sky line.
    empty = (clear.sum(1) == 0)
    panorama = np.zeros_like(rgb)
    for y in np.flatnonzero(~empty):
        for channel in range(3):
            panorama[y,:,channel] = np.round(np.interp(columns[y], columns[y,clear[y]], rgb[y,clear[y],channel]))
    occupied = np.flatnonzero(~empty)
    for y in np.flatnonzero(empty):
        near = occupied[np.argmin(abs(occupied-y))]
        panorama[y] = panorama[near]
    panorama[windows > 0] = rgb[windows > 0]

    if name == "nave":
        # Continue the circular moon behind the lead rose. Reflect its exposed
        # upper hemisphere into the concealed lower part of the disc.
        zone = (rows<100) & (rows>40)
        face = ((columns-348.5)**2 + (rows-81.5)**2 < 17.5**2)
        # Surround the reconstructed moon with the original clean celestial blue.
        for y in range(41,100):
            background = rgb[max(58, min(67,y)),337]
            panorama[y] = background
        for y,x in zip(*np.where(zone & face)):
            sy = min(y, max(65, 163-y))
            sx = min(363, max(334,x))
            color = rgb[sy,sx]
            if color[0] < 140 or color[1] < 145:
                color = rgb[71+((x+y)%5),345+((x+y)%7)]
            panorama[y,x] = color
        panorama[zone & (windows>0)] = rgb[zone & (windows>0)]

    y = np.indices(windows.shape)[0]
    horizon = 151 if name == "nave" else 145
    hills = np.clip((y-horizon)/11, 0, 1)
    sky = panorama.copy()
    sky[horizon+12:] = panorama[horizon+11:horizon+12]
    # Rebuild the wall behind each lifted textile/lantern from neighboring wall
    # or sky colors. Narrow silhouettes require only a small reveal band.
    structure = extend(rgb, ~ornaments, 18)
    if name == "conservatory":
        # A held lantern uncovers smooth purple sky. Continue the colors on
        # each side of its brasswork, and leave the underlying window lead.
        for y in np.flatnonzero(np.any(ornaments,axis=1)):
            for channel in range(3):
                row = ~ornaments[y]
                structure[y,~row,channel] = np.round(np.interp(columns[y,~row], columns[y,row], rgb[y,row,channel]))
        # The rim of the central window runs directly behind the second lamp.
        # Reconnect it along its original column so its lower end cannot float.
        for x in (324,325,326):
            for y in np.flatnonzero(ornaments[:,x]):
                if y > 93:
                    structure[y,x] = rgb[139+(y%4),x]
    else:
        # The banners hang in front of tall vertical piers. Restore their
        # fluted stone from directly beneath the cloth, in the same register.
        for left,right in [(203,230),(410,434)]:
            for x in range(left,right+1):
                ys = np.flatnonzero(ornaments[:,x] & (rows[:,x]>75))
                if len(ys):
                    donor = max(ys)+1
                    structure[ys,x] = rgb[donor+((donor-ys)%5),x]
    def rgba(color, alpha):
        return Image.fromarray(np.dstack((color, np.asarray(alpha*255, dtype=np.uint8))))
    return [Image.fromarray(sky).convert("RGBA"), rgba(panorama,hills),
            rgba(structure,1-windows), rgba(rgb,ornaments)]


def write_group(name, layers, original, manifest):
    neutral = Image.new('RGBA', original.size)
    frames = {}
    for role, image in zip(PLANES, layers, strict=True):
        neutral.alpha_composite(image)
        l,t,r,b = image.getchannel('A').getbbox()
        frames[role] = [l,t,r-l,b-t]
        cropped = np.array(image.crop((l,t,r,b)))
        cropped[cropped[:,:,3] == 0] = 0
        Image.fromarray(cropped).save(ART / f'depth_{name}_{role}.png', optimize=True)
    error = np.abs(np.asarray(neutral).astype(int)-np.asarray(original.convert('RGBA')).astype(int))
    assert error.max() <= 1, (name, error.max(), error.mean())
    manifest[name] = frames


if __name__ == "__main__":
    # The journey exporter owns the four chapters beyond the original works.
    path = ART / "depth_plates.json"
    manifest = json.loads(path.read_text()) if path.exists() else {}
    for name, painter in [('brass',winding_hall),('grove',dewglass),('kiln',glass_kiln)]:
        parts = []
        parts.append(painter(parts))
        layers = [Image.frombytes('RGBA',(p.w,p.h), b''.join(map(bytes,p.data))) for p in parts]
        write_group(name, layers, Image.open(ART / f'atrium-{name}.png'), manifest)
    for name in ['nave','conservatory']:
        original = Image.open(ART / f'castle_{name}.png')
        write_group(name, castle(name, original), original, manifest)
    (ART / "depth_plates.json").write_text(json.dumps(manifest, indent=2) + "\n")
