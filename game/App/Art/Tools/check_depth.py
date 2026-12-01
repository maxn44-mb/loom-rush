"""Verify neutral RGBA registration and the travel envelope. Run after separate_depth.py.

Uses Pillow and NumPy. Prints JSON; redirect the output to save the audit.
"""
import itertools
import json
import pathlib

import numpy as np
from PIL import Image

ART = pathlib.Path(__file__).resolve().parents[1] / "RoomArt"
VIEWPORTS = [(375,667),(667,375),(402,874),(874,402),(669,951),(951,669),(820,1180),(1180,820),(640,640)]


def check_registration():
    errors = {}
    manifest = json.loads((ART / "depth_plates.json").read_text())
    for group, frames in manifest.items():
        prefix = "castle_" if group in ("nave", "conservatory") else "atrium-"
        source = Image.open(ART / f"{prefix}{group}.png").convert("RGBA")
        neutral = Image.new("RGBA", source.size)
        for role, (x, y, w, h) in frames.items():
            with Image.open(ART / f"depth_{group}_{role}.png") as layer:
                assert layer.size == (w, h)
                neutral.alpha_composite(layer, (x, y))
        error = np.abs(np.asarray(source).astype(int)-np.asarray(neutral).astype(int))
        errors[group] = int(error.max())
        assert errors[group] <= 1, (group, errors[group])
    return errors


def check_bounds():
    count = 0
    worst = {"district": 100, "castle": 100, "arrival": 100}

    def check(label, w, h, left, bottom, right, top, floor=0):
        nonlocal count
        margin = min(-left, right-w, floor-bottom, top-h)
        assert margin >= -1e-8, (label, w, h, margin)
        worst[label] = min(worst[label], margin)
        count += 1

    for w, h in VIEWPORTS:
        reach = min(26, min(w,h)*0.030)
        rise = min(34, min(w,h)*0.045)
        # Each per-plane gain (including DEBUG 2x) is bounded to [-1, 1].
        for dx, dy, depth in itertools.product((-1,0,1), (-1,0,1), (-1,1)):
            x, y = dx*reach*depth, dy*rise*depth
            scale = max((w+2*reach+2)/416, (h+2*rise+2)/300)
            left, bottom = (w-416*scale)/2+x, (h-300*scale)/2+y
            check("district", w, h, left, bottom, left+416*scale, bottom+300*scale)

            for deck, player in itertools.product((0.18,0.31,0.42), (0,160,320)):
                floor = h*deck
                unit = max(0.01, min(w/326,(h-floor)/188))
                camera = (160-player)*0.014*unit
                scale = max((w+2*(reach+4*unit))/640, (h-floor+2*(rise+unit))/320)
                for camera_factor in (0.42,0.68,1,1.1):
                    left = (w-640*scale)/2+x+camera*camera_factor
                    bottom = floor-(rise+unit)+y
                    check("castle", w, h, left, bottom, left+640*scale, bottom+320*scale, floor)

            for pan in (0,0.5,1):
                horizon = h*0.28
                height = max((h-horizon+rise+1)/0.726, (horizon+rise+1)/0.274)
                width = max(w*1.28+2*reach, 3*height)
                left = (w-width)/2 + (0.5-pan)*min(w*0.22,(width-w)/2) + x
                bottom = horizon-0.274*width/3+y
                check("arrival", w, h, left, bottom, left+width, bottom+width/3)
    return count, {key: round(value, 5) for key, value in worst.items()}


if __name__ == "__main__":
    checks, margins = check_bounds()
    print(json.dumps({
        "method": "Offline source-pixel composites and SpriteKit projection bounds, independent of simulator capture.",
        "neutralMaximumRGBAErrorOf255": check_registration(),
        "viewportPoints": VIEWPORTS, "sourceBoundsChecks": checks,
        "inputs": "Nine tilt combinations and both signed envelope extremes (including the 2x DEBUG multiplier clamp). "
                  "Castle adds three deck heights, three player positions and four camera contributions. "
                  "Arrival adds three scripted pans.",
        "minimumCoverageMarginPoints": margins, "exposedCanvasEdges": 0
    }, indent=2))
