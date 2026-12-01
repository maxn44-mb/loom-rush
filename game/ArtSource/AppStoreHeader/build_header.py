"""Compose the App Store product page header from Loom Rush's original art."""

import argparse
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageEnhance, ImageFilter, ImageOps


ROOT = Path(__file__).resolve().parents[2]
ART = ROOT / "ArtSource/InkCel"
WIDTH, HEIGHT = 3840, 1646
SAFE_AREA = (1097, 493, 2743, 1154)
RESAMPLE = Image.Resampling.LANCZOS


def master(name):
    return Image.open(ART / name).convert("RGBA")


def trim(image, threshold=6):
    alpha = image.getchannel("A")
    return image.crop(alpha.point(lambda a: 255 if a > threshold else 0).getbbox())


def resize_to_width(image, width):
    return image.resize((round(width), round(width * image.height / image.width)), RESAMPLE)


def coords(x, y):
    return round(x * WIDTH), round(y * HEIGHT)


def glaze(image, colour, amount, saturation=1):
    foreground = ImageEnhance.Color(image.convert("RGB")).enhance(saturation)
    tinted = Image.blend(foreground, Image.new("RGB", image.size, colour), amount)
    tinted.putalpha(image.getchannel("A"))
    return tinted


def stamp(board, image, x, y, width, flip=False):
    image = resize_to_width(image, width * WIDTH)
    if flip:
        image = ImageOps.mirror(image)
    cx, cy = coords(x, y)
    board.alpha_composite(image, (round(cx - image.width / 2), round(cy - image.height / 2)))


def lake_reflection(board, image, x, y, width):
    figure = resize_to_width(image, WIDTH * width)
    reflection = ImageOps.flip(figure).resize((figure.width, round(figure.height * .45)), RESAMPLE)
    pixels = np.asarray(reflection).copy()
    for row in range(reflection.height):
        offset = round(3.6 * math.sin(row / 4.6) + 2.3 * math.sin(row / 2.8))
        pixels[row] = np.roll(pixels[row], offset, axis=0)
    rows = np.arange(reflection.height)[:, None]
    fade = np.exp(-rows / (reflection.height * .39))
    ripple = .33 + .67 * (.5 + .5 * np.cos(rows / 4.6)) ** 2
    pixels[:, :, 3] = (pixels[:, :, 3] * fade * ripple * .46).astype("uint8")
    reflection = Image.fromarray(pixels).filter(ImageFilter.GaussianBlur(1.5))
    cx, cy = coords(x, y)
    board.alpha_composite(reflection, (round(cx - figure.width / 2), round(cy + figure.height / 2 + HEIGHT * .013)))


def guardian(board, name, grid, pose, x, y, width, mist, saturation, reflected=False):
    sheet = master(name)
    cell_width, cell_height = sheet.width / grid[0], sheet.height / grid[1]
    col, row = pose % grid[0], pose // grid[0]
    bounds = (round(col * cell_width), round(row * cell_height),
              round((col + 1) * cell_width), round((row + 1) * cell_height))
    figure = glaze(trim(sheet.crop(bounds)), (65, 81, 97), mist, saturation)
    if reflected:
        lake_reflection(board, figure, x, y, width)
    stamp(board, figure, x, y, width)


def compose():
    sky = ImageOps.fit(master("Plates/tarn.jpg"), (WIDTH, HEIGHT), method=RESAMPLE, centering=(.48, .5))
    sky = ImageEnhance.Color(sky).enhance(.90)
    board = Image.blend(sky, Image.new("RGBA", sky.size, "#223647"), .075)
    y, x = np.ogrid[-1:1:complex(HEIGHT), -1:1:complex(WIDTH)]
    centre = np.exp(-((x / .35) ** 2 + ((y + .035) / .49) ** 2)) * .25
    edges = np.clip(x * x * .43 + y * y * .37 - .27, 0, 1) * .46
    mask = Image.fromarray((np.clip(centre + edges, 0, .55) * 255).astype("uint8"))
    board = Image.composite(Image.new("RGBA", sky.size, "#162737"), board, mask)

    plants = master("Plates/arrivalfronds.png")
    w, h = plants.size
    moon = trim(plants.crop((round(w * .38), round(h * .649), round(w * .62), h)), 30)
    stamp(board, glaze(moon, (147, 169, 173), .31, .7), .166, .218, .029)

    island = resize_to_width(glaze(trim(master("Plates/island.png")), (67, 84, 98), .22, .85), WIDTH * .215)
    island_x, waterline = coords(.737, .770)
    island_origin = round(island_x - island.width / 2), round(waterline - island.height)
    reflection = ImageOps.flip(island).resize((island.width, round(island.height * .39)), RESAMPLE)
    alpha = np.asarray(reflection.getchannel("A"), dtype=float)
    attenuation = np.exp(-np.arange(reflection.height)[:, None] / (reflection.height * .32)) * .26
    reflection.putalpha(Image.fromarray(np.uint8(alpha * attenuation)))
    board.alpha_composite(reflection.filter(ImageFilter.GaussianBlur(WIDTH * .00065)), (island_origin[0], waterline))
    board.alpha_composite(island, island_origin)

    guardian(board, "JourneyCast/rooftops_keeper.png", (4, 2), 2, .235, .277, .090, .225, .83)
    guardian(board, "JourneyCast/clouds_keeper.png", (4, 2), 1, .642, .443, .093, .145, .85)
    guardian(board, "Exposures/bellkeeper.png", (4, 3), 9, .346, .565, .103, .115, .89)
    guardian(board, "JourneyCast/royal_keeper.png", (4, 2), 4, .130, .710, .134, .085, .93, reflected=True)
    guardian(board, "JourneyCast/dungeons_keeper.png", (4, 2), 5, .875, .732, .130, .10, .88, reflected=True)

    willow = glaze(trim(plants.crop((0, 0, w, round(h * .439))), 45), (17, 37, 44), .46, .65)
    stamp(board, willow, .040, -.004, .425)
    stamp(board, willow, .989, -.025, .332, flip=True)
    reeds = glaze(trim(plants.crop((0, round(h * .439), w, round(h * .64))), 45), (13, 34, 38), .28, .72)
    stamp(board, reeds, .058, .970, .588)
    stamp(board, reeds, .978, .961, .536, flip=True)
    stamp(board, trim(master("PrintMasters/wordmark.webp")), .5, .5, .184)
    return board.convert("RGB")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", type=Path, default=ROOT / "AppStore/Header/Loom-Rush-Header.png")
    parser.add_argument("--proof-dir", type=Path, help="Also save small landscape and art-safe JPEG proofs here.")
    args = parser.parse_args()
    artwork = compose()
    args.output.parent.mkdir(parents=True, exist_ok=True)
    profile = (Path(__file__).parent / "sRGB.icc").read_bytes()
    artwork.save(args.output, format="PNG", compress_level=9, icc_profile=profile)
    if args.proof_dir:
        args.proof_dir.mkdir(parents=True, exist_ok=True)
        for name, proof, bounds in [("landscape", artwork.copy(), (1300, 650)),
                                    ("art-safe", artwork.crop(SAFE_AREA), (850, 500))]:
            proof.thumbnail(bounds, RESAMPLE)
            proof.save(args.proof_dir / (name + ".jpg"), quality=94, icc_profile=profile)


if __name__ == "__main__":
    main()
