"""Register the nave's surviving painted glass and the shrine gallery floor."""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

HERE = Path(__file__).resolve().parent
AA = Image.Resampling.LANCZOS


def nave_paint(size):
    source = Image.open(HERE / 'Plates/nave.jpg').convert('RGB').resize(size, AA)
    paint = np.asarray(source, dtype=float)
    # Keep the original stained glass pigments inside the journal's registered
    # circle. Lower the value contrast of the stairs, moon and rear walkway.
    y, x = np.indices(paint.shape[:2])
    sx, sy = size[0] / 640, size[1] / 320
    xx, yy = (x + .5) / sx, (y + .5) / sy
    radius = np.hypot(xx - 320, yy - 131)
    peripheral = np.clip((radius - 50) / 38, 0, 1)
    lower = np.clip((yy - 196) / 53, 0, 1)
    amount = (.13 + .09 * peripheral + .09 * lower)[:, :, None]
    graded = paint * (1 - amount) + np.array([37, 54, 63]) * amount
    master = Image.fromarray(np.rint(graded).astype(np.uint8))
    # The clear lower panes open onto moving trees and hills. Each lancet
    # terminates at its own lead joint. The mullions and rose stay on the wall.
    apertures = Image.new('L', size)
    d = ImageDraw.Draw(apertures)
    spans = [(65,86,130),(90,112,131), (145,169,132),(174,198,133),
             (232,249,137),(253,272,171),(278,296,192),(301,318,201),
             (323,340,200),(344,362,192),(367,385,163),(391,409,137),
             (444,468,133),(473,494,131),(525,545,134),(551,565,132)]
    for left, right, spring in spans:
        mid = (left + right) / 2
        poly = [(left,spring+10),(mid,spring-8),(right,spring+10),(right,226),(left,226)]
        d.polygon([(sx*x,sy*y) for x,y in poly],fill=255)
    # Lift the actual two banners from the castle painting. Their suspension
    # rods stay affixed to the wall behind the cloth.
    dress = Image.new('L', size)
    d = ImageDraw.Draw(dress)
    for points in [[(208,73),(229,73),(229,131),(224,146),(221,138),(218,151),(214,140),(209,143)],
                   [(412,73),(434,73),(431,134),(428,140),(425,150),(422,137),(418,156),(415,141),(411,135)]]:
        d.polygon([(sx*x,sy*y) for x,y in points],fill=255)
    return master, np.asarray(apertures) != 0, np.asarray(dress) != 0


def shrine_causeway():
    """One stone landing with a tiled upper face and a partly submerged footing."""
    base = Image.open(HERE / 'Plates/nave.jpg').convert('RGB')
    w,h = base.size
    floor = base.crop((round(w*.13),round(h*.914),round(w*.88),round(h*.985))).resize((640,22),AA)
    vault = Image.open(HERE / 'Plates/crypt.jpg').convert('RGB')
    w,h = vault.size
    face = vault.crop((round(w*.10),round(h*.010),round(w*.90),round(h*.082))).resize((640,42), AA)
    top = np.asarray(floor, dtype=float)
    top = .53 * top + .47 * np.array([56,69,74])
    blocks = np.asarray(face, dtype=float)
    blocks = blocks*.49 + np.array([40,53,60])*.51
    # The coping picks up cool light along its top arris. Its vertical joints
    # continue down the face; the courses dissolve into water below the apron.
    a = np.concatenate((top, blocks),axis=0)
    a[20:22] *= .85
    a[22:24] += [16,15,11]
    a[24:27] *= .70
    y,x = np.indices(a.shape[:2])
    for start in (26,109,186,263,341,416,492,569,634):
        seam = np.abs(x-start-(y-23)*.09) < 1.05
        a[seam & (y>24) & (y<54)] *= .71
    a *= (1-.23*np.clip((y-27)/36,0,1))[:,:,None]
    alpha = np.clip((64-y)/20,0,1)*np.clip(y/2.5,0,1)
    result = Image.fromarray(np.uint8(np.clip(a,0,255))).convert('RGBA')
    result.putalpha(Image.fromarray(np.rint(alpha*255).astype(np.uint8)))
    return result
