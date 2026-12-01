"""Dye the registered wardrobe layers and draw the dyer's four-loop aster knot."""
from pathlib import Path
import json

import numpy as np
from PIL import Image

from cel_drawing import Cel, INK, strip
from register_exposures import ROOT, SCARF, dye, pieces, register

ART = Path(__file__).resolve().parents[2] / "App/Art/RoomArt"


def dye_layer(source, rose):
    rgba = np.array(source.convert("RGBA"))
    rgb = rgba[:, :, :3].astype(float)
    r, g, b = rgb.transpose(2, 0, 1)
    # These colour separations include the weave. They leave the warm wooden
    # bobbins and ink alone. Bright stitches and eyespot centres have another dye.
    if rose:
        field = np.clip((np.minimum(g, b) - r - 2) / 18, 0, 1)
        value = g
        shadow, light, glint = (40, 24, 37), (185, 85, 105), (250, 205, 169)
    else:
        field = np.clip((np.minimum(r, b) - g - 2) / 17, 0, 1)
        value = np.maximum(r, b)
        shadow, light, glint = (23, 51, 56), (68, 134, 113), (183, 221, 180)
        eye = np.clip((np.minimum(g, b) - r - 6) / 20, 0, 1)
        amber = np.stack((g * 1.10 + 9, g * 0.83 + 11, g * 0.53 + 6), axis=2)
        rgb = rgb + eye[:, :, None] * (amber - rgb)
    stops = (0, 165 if rose else 181, 255)
    paint = np.stack([np.interp(value, stops, colors)
                      for colors in zip(shadow, light, glint)], axis=2)
    rgba[:, :, :3] = np.clip(rgb + field[:, :, None] * (paint - rgb), 0, 255)
    return Image.fromarray(rgba)


def aster():
    c = Cel(51, 39, (51, 39))
    for angle, length in [(0, 1), (83, .74), (172, .90), (252, .77)]:
        petal = c.at(x=25, y=20, angle=angle, sx=1, sy=length)
        path = 'M0 0 C-6 -4 -6 -12 -3 -15 C1 -18 5 -9 0 0'
        petal.path(path, None, INK, 4.1)
        petal.path(path, None, '#c99fbe', 2.2)
        petal.path('M-4 -12 Q-4 -17 -2.5 -15', None, '#f4dfce', 1.0)
    c.ellipse(25, 20, 2.4, 2.1, '#e5b678', INK, 1)
    return c.done()


if __name__ == "__main__":
    # Re-sample the original full-size paintings onto a 288 × 296 counter cel.
    # Each pose has precisely the same landmark and contact as the stage strip.
    polygons = json.loads((ROOT / 'wing-registration.json').read_text())
    detail = {}
    for reel, poses in [('breath', [0, 1, 2, 3, 4, 7]), ('acting', [5]), ('flight', [0, 6, 10, 11])]:
        master = Image.open(ROOT / 'Exposures' / (reel + '.png'))
        registered = register(reel, pieces(master, 4, 2 if reel == 'breath' else 3, reel == 'acting'), density=2)
        for i in poses:
            for name, layer in dye(registered[i], polygons[reel][i], SCARF[reel][i]).items():
                detail.setdefault(name, []).append(layer)
    for name, poses in detail.items():
        strip(poses).save(ART / ('cel_fitting_' + name + '.png'))
    for old, new in [('tarnSilk', 'rosehipSilk'), ('foxglove', 'verdigris')]:
        for source in sorted(ART.glob('*.png')):
            if old in source.stem:
                dye_layer(Image.open(source), old == 'tarnSilk').save(source.with_name(source.name.replace(old, new)))
    knot = aster()
    knot.save(ART / 'cel_atelier_starLace.png')
    # The Classic edition has a deliberately low-resolution bobbin.
    classic = knot.resize((17, 13), Image.Resampling.LANCZOS)
    classic.putalpha(classic.getchannel('A').point(lambda a: 255 if a >= 88 else 0))
    classic.save(ART / 'atelier_starLace.png')
