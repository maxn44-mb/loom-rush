"""Fit the world-window paintings and expose their twelve registered lights.

Run with the studio Pillow/NumPy Python. The printed strips follow the existing
168 × 180 contract. The hall uses the same drawings at double the resolution.
"""
from math import pi, sin, cos
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

HERE = Path(__file__).resolve().parent
ART = HERE.parents[2] / 'App/Art/RoomArt'
# Measurements on the full-size master. The last two numbers bound the band of glazing.
WINDOWS = {
    'royal': (626, 635, 180, 487),
    'rooftops': (626, 630, 191, 458),
    'clouds': (626, 631, 154, 466),
    'dungeons': (627, 657, 197, 488),
}


def prepare(world):
    image = Image.open(HERE / (world + '.png')).convert('RGBA')
    cx, cy, inner, outer = WINDOWS[world]
    yy, xx = np.indices((image.height, image.width))
    radius = np.hypot(xx-cx, yy-cy)
    angle = np.degrees(np.arctan2(xx-cx, cy-yy))
    if world == 'rooftops':
        # The first copper study had one additional pane below the spindle.
        # Glaze the lower half from the six northern panes. The existing vane,
        # spindle, rim, suspension eye and case remain registered on their seat.
        flipped = image.transform(image.size, Image.Transform.AFFINE, (1, 0, 0, 0, -0.982, cy*1.982), Image.Resampling.BICUBIC)
        weight = np.clip((yy-cy) / 22, 0, 1) * np.clip((radius-209)/8, 0, 1) * np.clip((451-radius)/9, 0, 1)
        image = Image.composite(flipped, image, Image.fromarray(np.uint8(weight*255)))
    rgb = np.asarray(image, dtype=float)[:, :, :3]
    alpha = np.asarray(image.getchannel('A')).copy()
    alpha[alpha < 20] = 0
    image.putalpha(Image.fromarray(alpha))
    red, green, blue = rgb.transpose(2, 0, 1)
    # Separate the cold glass from its warm lead. Seed-filling each cut piece
    # and filling its enclosed brush marks preserves irregular, rounded lips.
    glass = (blue - green > 1) & (blue - red > -28) if world == 'royal' else (green-red > 0) & (blue-red > -9)
    ring = (radius > inner) & (radius < outer)
    masks = []
    for i in range(12):
        offset = (angle - 30*i + 180) % 360 - 180
        sector = Image.fromarray(np.uint8(ring & (np.abs(offset) < 20)) * 255)
        x0, y0, x1, y1 = sector.getbbox()
        bounds = (x0-2, y0-2, x1+2, y1+2)
        candidate = Image.fromarray(np.uint8(ring & glass & (np.abs(offset) < 20))*255)
        candidate = candidate.crop(bounds).filter(ImageFilter.MedianFilter(3))
        mid = (inner + outer) * 0.5
        seed = (round(cx+mid*sin(i*pi/6))-bounds[0], round(cy-mid*cos(i*pi/6))-bounds[1])
        # A brush accent can cross the middle of the cloud pane. Try nearby
        # samples until the flood finds the pane's continuous cold pigment.
        for dx, dy in ((0, 0), (14, 13), (-19, 6), (7, -17), (-10, -9)):
            sample = (seed[0]+dx, seed[1]+dy)
            if candidate.getpixel(sample) == 255:
                ImageDraw.floodfill(candidate, sample, 130)
                if candidate.histogram()[130] >= 24000:
                    break
        islands = candidate.point(lambda a: 255 if a == 130 else 0)
        # Repair small gaps at the highlights, then flood the exterior. The
        # opaque mask covers the interior glass engraving, not the brass lips.
        islands = islands.filter(ImageFilter.MaxFilter(3)).filter(ImageFilter.MinFilter(3))
        ImageDraw.floodfill(islands, (0, 0), 100)
        mask = Image.new('L', image.size)
        mask.paste(islands.point(lambda a: 0 if a == 100 else 255), bounds)
        if mask.histogram()[255] < 24000:
            raise ValueError(f'{world} pane {i+1} did not reach its leadwork')
        masks.append(mask)
    return image, rgb, masks


def expose(world):
    image, rgb, masks = prepare(world)
    cx, cy, _, _ = WINDOWS[world]
    # Preserve the marbling and lamplight direction in every illuminated pane.
    luminance = np.dot(rgb, [0.26, 0.61, 0.13])
    shadows = {'royal': (132, 74, 39), 'rooftops': (147, 83, 40), 'clouds': (153, 111, 66), 'dungeons': (136, 77, 37)}
    highlights = {'royal': (253, 221, 153), 'rooftops': (254, 216, 142), 'clouds': (255, 235, 178), 'dungeons': (250, 204, 120)}
    levels = np.percentile(luminance[np.asarray(masks[0]) > 127], [3, 97])
    levels[1] = max(levels[0]+65, levels[1])
    t = np.clip(0.29+0.74*(luminance-levels[0])/(levels[1]-levels[0]), 0.13, 1)[:, :, None]
    warm = np.array(shadows[world]) * (1-t) + np.array(highlights[world]) * t
    lit = Image.fromarray(np.uint8(warm)).convert('RGBA')
    lit.putalpha(image.getchannel('A'))
    # Matched pivot (168,186) and scale are shared by the color field and masks.
    scale = 0.261
    transform = (1/scale, 0, cx-168/scale, 0, 1/scale, cy-186/scale)
    def register(frame):
        # Supersample the clean transparent surround and the very fine lead lip.
        large = frame.transform((672, 720), Image.Transform.AFFINE,
            (transform[0]/2, 0, transform[2], 0, transform[4]/2, transform[5]), Image.Resampling.BICUBIC)
        return large.resize((336, 360), Image.Resampling.LANCZOS)
    exposures = [register(image)]
    for mask in masks:
        image.paste(lit, (0, 0), mask)
        exposures.append(register(image))
    # All Classic exposures share the same paint box so unlit panes cannot
    # change colour when the next one warms.
    swatches = Image.new('RGB', (84, 45))
    for x, frame in [(0, exposures[0]), (42, exposures[-1])]:
        swatches.paste(frame.resize((42, 45), Image.Resampling.LANCZOS).convert('RGB'), (x, 0))
    palette = swatches.quantize(48, dither=Image.Dither.NONE)
    for prefix, size in [('cel_landing_glass_', (336, 360)), ('cel_chapter_glass_', (168, 180)), ('chapter_glass_', (42, 45))]:
        atlas = Image.new('RGBA', (size[0]*13, size[1]))
        for index, frame in enumerate(exposures):
            cell = frame.resize(size, Image.Resampling.LANCZOS)
            if prefix == 'chapter_glass_':
                coverage = cell.getchannel('A').point(lambda a: 255 if a>=104 else 0)
                cell = cell.convert('RGB').quantize(palette=palette, dither=Image.Dither.NONE).convert('RGBA')
                cell.putalpha(coverage)
            ImageDraw.Draw(cell).rectangle((0, 0, size[0]-1, size[1]-1), outline=(0, 0, 0, 0))
            atlas.paste(cell, (size[0]*index, 0))
        atlas.save(ART / (prefix + world + '.png'), optimize=True)


if __name__ == '__main__':
    for chapter in WINDOWS:
        expose(chapter)
