"""Register the four journey paintings and their walkable sills for both catalogues.

Run from any directory with the studio Python (Pillow and NumPy). Painting mattes
are traced in the common 572 × 409 proof view, then placed at 2× district scale.
Only these four sets are updated. The original mill and castle keep their plates.
"""
from pathlib import Path
import json

import numpy as np
from PIL import Image, ImageDraw, ImageOps

from cel_drawing import Cel, contour
from paint_scenery import AA, ART, nearest_paint, packed

HERE = Path(__file__).resolve().parent
MASTERS = HERE / "JourneyPlates"
WORLDS = ("royal", "rooftops", "clouds", "dungeons")
CANVAS = (832, 600)
ROLES = ("distance", "structure", "decoration")

# Performers move in front of this scenery. The cut follows a physical joint or
# silhouette. Each upper layer's pigment is extended beneath it before the next
# is cut so moving the piece never opens a black seam or a second copy of it.
MATTES = {
    "royal": (
        ("M 80 171 C 112 148 133 80 160 51 C 186 29 221 24 259 21 Q 327 23 355 59 "
         "Q 377 101 395 160 L 398 170 Z",),
        ("M 0 0 L 572 0 L 572 409 L 500 409 L 501 341 L 510 310 L 512 121 "
         "Q 487 107 501 82 Q 491 49 460 40 Q 439 23 422 22 L 106 22 "
         "Q 78 33 53 77 Q 69 94 51 121 L 53 306 L 68 340 L 64 409 L 0 409 Z",),
        ("M 387 79 L 401 78 L 409 69 L 405 58 L 417 62 L 424 59 L 445 61 "
         "L 445 47 L 456 43 L 458 105 L 449 117 L 447 86 L 436 87 L 436 207 "
         "Q 424 207 420 231 Q 415 212 401 204 L 400 88 L 386 86 Z",)
    ),
    "rooftops": (
        ("M 0 211 Q 21 205 49 212 L 56 201 L 78 192 L 92 160 L 102 122 "
         "L 103 96 L 107 94 L 108 127 Q 111 183 143 198 L 167 209 L 207 217 "
         "L 211 191 L 213 184 L 219 209 L 229 219 L 251 231 "
         "Q 288 227 310 215 Q 353 234 389 218 Q 437 234 489 219 L 572 206 L 572 409 L 0 409 Z",),
        ("M 145 409 L 161 396 L 237 349 L 202 354 L 200 336 L 166 328 L 157 321 "
         "Q 197 311 235 286 L 258 262 L 261 250 L 273 246 Q 295 233 309 203 "
         "L 314 185 L 318 179 L 316 175 L 317 166 L 320 164 L 319 145 "
         "L 315 140 L 318 136 L 318 123 L 325 121 L 325 136 Q 335 121 350 116 "
         "Q 372 109 373 126 Q 379 139 338 143 L 387 137 L 402 141 L 388 147 L 326 145 "
         "L 326 166 L 328 174 L 325 180 L 328 194 Q 343 235 378 249 "
         "Q 428 266 487 258 L 572 196 L 572 409 Z",),
        ("M 215 409 Q 233 382 257 373 Q 294 359 335 348 Q 370 338 395 326 "
         "L 402 314 L 410 313 L 412 317 Q 452 292 471 254 Q 496 216 519 174 "
         "Q 546 125 572 77 L 572 409 Z",)
    ),
    "clouds": (
        ("M 0 223 C 51 193 87 207 132 225 Q 168 239 202 228 L 229 228 L 230 219 "
         "L 232 217 L 235 229 Q 253 234 290 223 Q 323 206 353 209 Q 390 192 417 192 "
         "Q 443 170 473 177 Q 505 160 533 158 Q 551 149 572 140 L 572 409 L 0 409 Z",),
        ("M 0 267 Q 23 240 55 245 Q 80 245 101 251 Q 136 247 151 266 "
         "Q 177 261 211 279 Q 235 267 259 271 Q 279 278 301 278 Q 334 273 352 264 "
         "Q 378 257 393 259 Q 429 240 449 246 Q 471 240 495 239 Q 542 226 572 224 L 572 409 L 0 409 Z",),
        ("M 351 0 L 360 0 L 360 53 L 367 62 Q 387 60 405 71 L 403 84 L 395 80 "
         "Q 395 96 389 102 Q 379 108 374 94 L 375 80 L 368 80 L 366 75 L 361 79 "
         "L 361 88 Q 380 111 365 133 L 359 140 Q 360 215 333 258 "
         "Q 360 188 354 144 Q 344 137 341 122 Q 338 105 346 96 L 349 85 L 347 78 L 350 67 Z",)
    ),
    "dungeons": (
        ("M 110 284 L 109 247 L 145 243 Q 148 204 177 189 Q 211 169 251 187 "
         "Q 283 201 286 238 L 312 238 L 310 285 Q 206 294 110 284 Z",),
        ("M 78 291 Q 72 282 71 266 Q 51 252 55 208 Q 52 195 48 189 "
         "Q 61 130 127 93 Q 197 49 278 54 Q 361 46 410 97 Q 440 139 441 192 "
         "L 438 291 Q 346 301 243 305 Q 149 309 78 291 Z",),
        ("M 462 75 L 476 74 L 479 78 L 529 78 L 531 71 L 536 74 L 536 103 L 531 105 "
         "Q 522 87 492 87 L 491 100 Q 502 119 489 132 L 484 139 L 484 309 "
         "L 490 317 L 481 319 L 476 316 L 479 135 Q 467 126 473 111 Q 473 102 481 98 L 481 87 L 462 84 Z",
         "M 491 155 Q 497 144 504 145 L 514 145 L 519 138 L 522 143 L 520 153 L 513 154 "
         "L 514 163 L 518 167 L 516 175 L 511 184 L 508 190 L 504 190 L 504 184 "
         "L 497 182 L 495 166 L 492 164 Z")
    )
}

def matte(paths):
    mask = Image.new("L", CANVAS)
    draw = ImageDraw.Draw(mask)
    for path in paths:
        for polygon in contour(path):
            draw.polygon([(x * CANVAS[0] / 572, y * CANVAS[1] / 409) for x, y in polygon], fill=255)
    return mask


def canvas_box(mask):
    left, top, right, bottom = mask.getbbox()
    return (left // 2 * 2, top // 2 * 2, (right + 1) // 2 * 2, (bottom + 1) // 2 * 2)


def legacy_paint(image):
    """Quantize each native-sized flat; keep an exact silhouette in the old catalogue."""
    small = image.resize((image.width // 2, image.height // 2), Image.Resampling.BOX)
    rgb = small.convert("RGB").quantize(48, method=Image.Quantize.MEDIANCUT,
                                        dither=Image.Dither.NONE).convert("RGBA")
    rgb.putalpha(small.getchannel("A").point(lambda a: 255 if a >= 128 else 0))
    return rgb


def register_world(name):
    full = Image.open(MASTERS / f"{name}.jpg").convert("RGB").resize(CANVAS, AA)
    paint = full
    layers = {}
    for role, paths in reversed(tuple(zip(ROLES, MATTES[name]))):
        mask = matte(paths)
        if name == "dungeons" and role == "structure":
            # The front vault is the masonry outside the traced opening.
            mask = ImageOps.invert(mask)
        sheet = paint.convert("RGBA")
        sheet.putalpha(mask)
        box = canvas_box(mask)
        layers[role] = (sheet.crop(box), box)
        paint = nearest_paint(paint, np.asarray(mask) == 0)
    layers["sky"] = (paint.convert("RGBA"), (0, 0, *CANVAS))

    frames = {}
    classic = Image.new("RGBA", (416, 300))
    for role in ("sky", *ROLES):
        image, (x, y, right, bottom) = layers[role]
        frames[role] = [x // 2, y // 2, (right - x) // 2, (bottom - y) // 2]
        key = f"depth_{name}_{role}"
        packed(image.convert("RGB") if role == "sky" else image, key)
        lower = legacy_paint(image)
        classic.alpha_composite(lower, (x // 2, y // 2))
        lower.save(ART / f"{key}.png", optimize=True)
    classic.convert("RGB").save(ART / f"atrium-{name}.png", optimize=True)
    packed(full.resize((624, 450), AA), "atrium-" + name)
    return frames


def store_trim(name, cel, legacy_size):
    packed(cel, name)
    reduced = cel.resize(legacy_size, Image.Resampling.BOX)
    rgb = reduced.convert("RGB").quantize(36, dither=Image.Dither.NONE).convert("RGBA")
    alpha = reduced.getchannel("A")
    if name in ("bridge_royal", "bridge_rooftops", "bridge_dungeons"):
        # Keep broad washes under the landing readable on the nearest-filtered
        # Classic deck. A binary cut here would expose both texture shoulders.
        alpha = alpha.point(lambda a: round(a / 17) * 17)
    else:
        alpha = alpha.point(lambda a: 255 if a >= 128 else 0)
    rgb.putalpha(alpha)
    rgb.save(ART / f"{name}.png", optimize=True)


def update_depth_manifest(path, frames):
    original = json.loads(path.read_text())
    original.update(frames)
    path.write_text(json.dumps(original, indent=2) + "\n")


def underbridge(world):
    # Roof brackets and cloud slings retain their matching three service cradles.
    # Masonry worlds mount a continuous causeway against the arcade in the stage.
    chapels = (71, 160, 249)
    resolution = (640, 512)
    canvas = Cel(320, 256, resolution)
    stone = world in ("royal", "dungeons")

    if stone:
        # Use the studio's masonry brushwork for the piers. A second, close
        # band of arches belongs to the collision deck and remains stationary.
        source = Image.open(HERE / "QuietPlates/crypt.jpg").convert("RGB")
        wall = source.resize((640, 128), AA)
        pigment = "#51454c" if world == "royal" else "#263c47"
        wall = Image.blend(wall, Image.new("RGB", wall.size, pigment), .30).convert("RGBA")
        alpha = np.clip((128 - np.arange(128)) / 20, 0, 1)[:, None]
        wall.putalpha(Image.fromarray(np.uint8(alpha * np.full((128, 640), 255))))
        back = Image.new("RGBA", resolution)
        back.alpha_composite(wall)
        canvas.path("M 0 1 L 320 1 L 320 4 L 0 4 Z", "#3f4149")
        canvas.path("M 0 1 L 320 1",None,"#887869" if world == "royal" else "#616c69", .6)
    elif world == "rooftops":
        # This lower slate roof is just below the playable copper gutter.
        source = Image.open(MASTERS / "rooftops.jpg").convert("RGB")
        w, h = source.size
        slates = source.crop((int(w*.78), int(h*.77), int(w*.987), int(h*.965)))
        back = Image.new("RGBA", resolution)
        course = ImageOps.fit(slates, (640, 102), method=AA)
        course = Image.blend(course, Image.new("RGB", course.size, "#273545"), .51)
        bottom = course.transpose(Image.Transpose.FLIP_TOP_BOTTOM).resize((640, 93), AA).convert("RGBA")
        bottom.putalpha(Image.fromarray(np.uint8(np.clip((93-np.arange(93))/65,0,1)[:,None] * np.full((93,640),255))))
        back.alpha_composite(course.convert("RGBA"))
        back.alpha_composite(bottom, (0, 102))
        canvas.path("M 0 2 L 320 2 L 320 5 Q 219 10 161 9 Q 82 8 0 10 Z", "#3b4349", "#283343", .8)
        canvas.path("M 0 4 Q 80 5 160 4 Q 225 3 320 4",None,"#7d7768", .7)
        for x in chapels:
            p = canvas.at(x=x)
            p.path("M -12 39 L 13 39 L 13 42 L 5 43 L 1 48 L -3 47 L -5 43 L -12 42 Z",
                   "#464c4f", "#293541", .6)
            p.path("M -10 40 Q -1 39 11 40",None,"#8a8170", .7)
    else:
        # On an exposed buoy gantry the carrier deck, its hangers and three
        # service cradles are all that interrupt the view into the lower sky.
        back = Image.new("RGBA", resolution)
        canvas.path("M 0 0 L 320 0 L 318 3 Q 166 8 2 3 Z","#635e54","#384148",.9)
        canvas.path("M 1 4 Q 157 17 319 4",None,"#525651",1)
        for x in chapels:
            p = canvas.at(x=x)
            for sign in (-1,1):
                side=p.at(sx=sign)
                side.path("M 19 2 Q 17 20 12 40",None,"#444f51",1.3)
                side.path("M 18.5 2 Q 16.5 19.8 11.5 39",None,"#9a8e75",.5)
                side.ellipse(19,3,1.3,1.6,"#70756a","#455356",.55)
            p.path("M -13 40 Q 0 41 13 40 L 11 43 Q 0 45 -11 43 Z", "#6f6e60", "#435054", .7)
            p.path("M -12 40 Q 0 41 12 40",None,"#b0a087",.65)
    if world != "clouds":
        # Wide views show both ends of the playable floor. Resolve the wash
        # into the deeper paint before its rectangular source runs out. Keep
        # the load-bearing sill and any exposed roof brackets inked edge to edge.
        index = np.arange(back.width)
        edge = np.clip(np.minimum(index, index[::-1]) / 95.0, 0, 1)
        edge = edge * edge * (3 - 2 * edge)
        pigment = np.asarray(back.getchannel("A")) * edge[None, :]
        back.putalpha(Image.fromarray(np.rint(pigment).astype(np.uint8)))
    back.alpha_composite(canvas.done())
    return back


def sill_frames():
    source = Image.open(MASTERS / "sills.png").convert("RGBA")
    w, h = source.size
    # Locate the four bands by the continuous contact surface and use all
    # sufficiently substantial ink below each rim, including the cloud sling.
    alpha = np.asarray(source.getchannel("A"))
    mass = (alpha > 80).sum(axis=1)
    rows = np.flatnonzero(mass > w*.12)
    bands = np.split(rows, np.where(np.diff(rows) > max(12, h//55))[0]+1)
    if len(bands) != 4:
        raise ValueError(f"Expected four separated journey sills, got {len(bands)}")
    results = []
    for band in bands:
        start = max(0, band[0]-3)
        end = min(h, band[-1]+5)
        part = source.crop((0, start, w, end))
        filled = np.asarray(part.getchannel("A")) > 100
        cols = np.where(filled.sum(axis=0) > 2)[0]
        rim = np.where(filled.mean(axis=1) > .65)[0]
        if not len(rim) or not len(cols):
            raise ValueError("Journey sill has no continuous standing edge")
        part = part.crop((int(cols[0]), int(rim[0]), int(cols[-1])+1, part.height))
        results.append(part)
    return results


def walkable_trim(world, source):
    # Keep both original end stops and the mark or wrap at the centre. The
    # upper contact rows are flattened where the brush leaves a pinhole.
    ledge = source.resize((264, 45), AA)
    row = np.array(ledge)
    for x in range(264):
        solid = np.where(row[:12, x, 3] > 120)[0]
        if len(solid):
            row[0:solid[0]+1, x] = row[solid[0], x]
    ledge = Image.fromarray(row)
    store_trim("ledge_" + world, ledge, (88, 15))
    width, height = source.size
    crop = source.crop((round(width*.15), 0, round(width*.37), max(1,round(height*.55))))
    ground = Image.new("RGBA", (144, 78))
    half = crop.resize((72, 21), AA)
    ground.alpha_composite(half)
    ground.alpha_composite(ImageOps.mirror(half), (72, 0))
    ground.alpha_composite(crop.resize((144,57), AA), (0,21))
    store_trim("ground_" + world, ground, (48,26))
    store_trim("bridge_" + world, underbridge(world), (320,256))


def main():
    frames = {}
    for name, sill in zip(WORLDS, sill_frames()):
        frames[name] = register_world(name)
        walkable_trim(name, sill)
    for filename in ("depth_plates.json", "cel_depth_plates.json"):
        update_depth_manifest(ART / filename, frames)


if __name__ == "__main__":
    main()
