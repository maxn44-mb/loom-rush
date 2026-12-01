"""Compose the English-language App Store plates from full retail captures.

Requires Pillow with LittleCMS and the macOS New York typefaces.
Run from any working directory.
"""
import argparse
import io
from pathlib import Path
from functools import lru_cache

from PIL import Image, ImageCms, ImageDraw, ImageFilter, ImageFont, ImageOps

ROOT = Path(__file__).resolve().parents[1]
MASTERS = ROOT / "ArtSource/InkCel"
INPUT = ROOT / "ArtSource/AppStoreScreenshots"
OUTPUT = ROOT / "AppStore/Screenshots"
PAPER = "#F3E2BB"
HONEY = "#F0BD72"
INK = "#171B29"
GILT = "#9F8155"
SRGB = ImageCms.ImageCmsProfile(ImageCms.createProfile("sRGB"))
SIZES = {
    "iPhone-Dynamic-Island-Medium": (2622, 1206),
    "iPhone-Dynamic-Island-Large": (2868, 1320),
    "Duo-Inner": (2853, 2007),
    "Duo-Outer": (2034, 1398),
    "iPad-13-inch": (2752, 2064),
}

# The colored phrase is part of the title, not an additional caption.
FEATURES = {
    "jump": ("Jump, stomp", "and Rush", ["Bounce off a rival", "to refill your dash."], ("flight", 2)),
    "bell": ("Take on", "the Bellkeeper", ["Rush into a shot", "to send it back."], ("bellkeeper", 1)),
    "cloud": ("Cross five", "painted worlds", ["Climb from the", "Lamp Works to", "the Cloud Sea."], ("clouds_guardian", 1)),
    "castle": ("Bring the", "fireflies home", ["Light the castle", "window one pane", "at a time."], ("castle", 0)),
    "wardrobe": ("Dress your", "lamplighter", ["Trade sparks for", "new scarves and", "wing silks."], ("joinery", 3)),
    "daily": ("Take the", "daily route", ["One new route", "each day. Play", "it offline."], ("joinery", 5)),
    "roofs": ("Duel the", "Vane Warden", ["Change ledges", "to escape the", "crosswind."], ("rooftops_keeper", 3)),
    "hall": ("Explore your", "castle home", ["Step through", "the lit door to", "start a round."], ("castle", 0)),
    "fitting": ("Choose your", "next power-up", ["Spend sparks", "to redraw your", "three choices."], ("fitting", 1)),
}

@lru_cache(maxsize=100)
def font(size, italic=False, weight=710):
    name = "NewYorkItalic.ttf" if italic else "NewYork.ttf"
    face = ImageFont.truetype(str(Path("/System/Library/Fonts") / name), size)
    face.set_variation_by_axes([max(12, min(size, 256)), weight, 0])
    return face

def srgb_image(path):
    with Image.open(path) as source:
        im = ImageOps.exif_transpose(source).convert("RGB")
        if profile := source.info.get("icc_profile"):
            im = ImageCms.profileToProfile(im, ImageCms.ImageCmsProfile(io.BytesIO(profile)), SRGB, outputMode="RGB")
        return im

def cell(path, columns, rows, index):
    sheet = Image.open(path).convert("RGBA")
    x, y = index % columns, index // columns
    width, height = sheet.size
    return sheet.crop((round(width * x / columns), round(height * y / rows),
                       round(width * (x + 1) / columns), round(height * (y + 1) / rows)))

def art(kind, index):
    if kind == "castle":
        obj = Image.open(MASTERS / "Plates/island.png").convert("RGBA")
    elif kind.endswith(("_guardian", "_keeper")):
        obj = cell(MASTERS / "JourneyCast" / f"{kind}.png", 4, 2, index)
    elif kind == "joinery":
        obj = cell(MASTERS / "Plates/joinery.png", 3, 3, index)
    elif kind == "fitting":
        obj = cell(MASTERS / "PrintMasters/fittings.webp", 5, 3, index)
    else:
        obj = cell(MASTERS / "Exposures" / f"{kind}.png", 4, 3, index)
    return obj.crop(obj.getchannel("A").getbbox())

def fit_inside(image, box):
    width, height = box
    scale = min(width / image.width, height / image.height)
    return image.resize((round(image.width * scale), round(image.height * scale)), Image.Resampling.LANCZOS)

def bookcloth(w, h):
    master = Image.open(MASTERS / "PrintMasters/binding.webp").convert("RGB")
    board = master.resize((w, h), Image.Resampling.LANCZOS)
    # Reuse the undecorated cloth between the corner blocks to leave ink clear.
    quiet = master.crop((430, 275, 1070, 700)).resize((w, h), Image.Resampling.LANCZOS)
    mask = Image.new("L", (w, h))
    pen = ImageDraw.Draw(mask)
    pen.rounded_rectangle((w*.115, h*.036, w*.91, h*.16), radius=h*.045, fill=220)
    pen.rounded_rectangle((w*.054, h*.625, w*.271, h*.858), radius=h*.036, fill=255)
    pen.rounded_rectangle((w*.736, h*.625, w*.956, h*.858), radius=h*.036, fill=255)
    return Image.composite(quiet, board, mask.filter(ImageFilter.GaussianBlur(h*.021)))

def draw_title(draw, w, h, title, emphasis):
    size = round(h * .126)
    while size > 12:
        roman, sloped = font(size, weight=740), font(size, True, 720)
        first_width = draw.textlength(title + " ", font=roman)
        title_width = first_width + draw.textlength(emphasis, font=sloped)
        if title_width <= w * .856:
            break
        size -= 2
    x = round(w * .512 - title_width / 2)
    baseline = round(h*.143)
    stroke = max(1, round(h*.001))
    draw.text((x, baseline), title, font=roman, fill=PAPER, anchor="ls",
              stroke_width=stroke, stroke_fill=INK)
    draw.text((x + first_width, baseline), emphasis, font=sloped, fill=HONEY, anchor="ls",
              stroke_width=stroke, stroke_fill=INK)

def draw_specimen(board, bounds, h, detail, specimen):
    draw = ImageDraw.Draw(board)
    left, right = bounds
    center = (left + right) // 2
    width = right - left
    pose = fit_inside(art(*specimen), (width*.95, h*.34))
    bottom = round(h*.575)
    board.paste(pose, (center - pose.width // 2, bottom - pose.height), pose)
    unit = max(2, round(h*.002))
    y = round(h*.604)
    dx = round(width*.23)
    draw.line((center-dx, y, center+dx, y), fill=GILT, width=unit)
    draw.polygon([(center,y-unit*3), (center+unit*3,y), (center,y+unit*3), (center-unit*3,y)], fill=HONEY)
    size = round(h*.046)
    while size > 12 and max(draw.textlength(line, font=font(size, weight=630)) for line in detail) > width:
        size -= 1
    body = font(size, weight=630)
    for i, line in enumerate(detail):
        draw.text((center, round(h*.647 + size*1.16*i)), line, font=body, anchor="mt", fill=PAPER)

def frame(board, screen, x, y):
    draw = ImageDraw.Draw(board)
    h = board.height
    inset = max(3, round(h*.004))
    draw.rectangle((x-inset, y-inset, x+screen.width+inset-1, y+screen.height+inset-1),
                   fill=INK, outline=GILT, width=max(2, round(h*.0015)))
    board.paste(screen, (x,y))

def cover_opener(board, source, title, emphasis, detail, specimen):
    w, h = board.size
    draw = ImageDraw.Draw(board)
    screen = fit_inside(srgb_image(source), (w*.48, h*.878))
    sx = round(w*.948) - screen.width
    frame(board, screen, sx, (h-screen.height)//2)
    x = round(w*.081)
    width = sx-x-round(w*.045)
    size = round(h*.143)
    while max(draw.textlength(title, font=font(size,weight=740)),
              draw.textlength(emphasis, font=font(size,True,720))) > width:
        size -= 1
    draw.text((x,h*.131), title, font=font(size,weight=740), fill=PAPER, anchor="lt")
    draw.text((x,h*.145+size), emphasis, font=font(size,True,720), fill=HONEY, anchor="lt")
    pose = fit_inside(art(*specimen), (width*.69, h*.30))
    board.paste(pose, (x+round(width*.37), round(h*.421)), pose)
    small = round(h*.045)
    for index, line in enumerate(detail):
        draw.text((x,h*.747 + index*small*1.15),line,font=font(small,weight=630),fill=PAPER,anchor="lt")

def make_plate(family, feature, source, destination, paired=None):
    w, h = SIZES[family]
    board = bookcloth(w,h)
    title, emphasis, detail, specimen = FEATURES[feature]
    if family == "Duo-Outer" and feature == "jump":
        cover_opener(board, source, title, emphasis, detail, specimen)
        destination.parent.mkdir(parents=True, exist_ok=True)
        board.save(destination, icc_profile=SRGB.tobytes(), compress_level=6)
        return
    draw_title(ImageDraw.Draw(board), w, h, title, emphasis)
    left, right = round(w*.056), round(w*.957)
    top, bottom = round(h*.190), round(h*.931)
    sources = [source, paired] if paired else [source]
    gap = round(w*.014)
    available = round(w*.755)
    screen_width = (available-gap)//2 if paired else available
    screens = [fit_inside(srgb_image(path), (screen_width, bottom-top)) for path in sources]
    spread_width = sum(screen.width for screen in screens) + gap*(len(screens)-1)
    right_figure = feature in {"bell", "castle", "daily", "hall"}
    pos = left if right_figure else right - spread_width
    gutter = (left + spread_width + gap, right) if right_figure else (left, pos - gap)
    for screen in screens:
        frame(board,screen,pos,top+(bottom-top-screen.height)//2)
        pos += screen.width + gap
    draw_specimen(board, gutter, h, detail, specimen)
    destination.parent.mkdir(parents=True, exist_ok=True)
    board.save(destination, icc_profile=SRGB.tobytes(), compress_level=6)

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--family", choices=SIZES, help="Build one display family")
    parser.add_argument("--feature", choices=FEATURES, help="Build one feature within the selected display(s)")
    parser.add_argument("--output", type=Path, default=OUTPUT)
    args = parser.parse_args()
    for family, entries in PLATES.items():
        if args.family and family != args.family:
            continue
        for output_name, feature, *input_names in entries:
            if args.feature and feature != args.feature:
                continue
            paths = [INPUT / family / name for name in input_names]
            destination = args.output / family / output_name
            make_plate(family, feature, paths[0], destination, paths[1] if len(paths) == 2 else None)


PLATES = {
    "iPhone-Dynamic-Island-Medium": [
        ("01-grove-jump.png", "jump", "01-grove-jump.png"),
        ("02-bellkeeper.png", "bell", "02-bellkeeper.png"),
        ("03-cloud-sea.png", "cloud", "03-cloud-sea.png"),
        ("04-castle-landing.png", "castle", "firefly-homecoming.png"),
    ],
    "Duo-Inner": [
        ("01-grove-hunt.png", "jump", "01-grove-hunt.png"),
        ("02-bellkeeper.png", "bell", "02-bellkeeper.png"),
        ("03-cloud-sea.png", "cloud", "03-cloud-sea.png"),
        ("04-castle-landing.png", "castle", "04-castle-landing.png"),
    ],
    "Duo-Outer": [
        ("01-grove-hunt.png", "jump", "clouds-jump.png"),
        ("02-cloud-sea.png", "cloud", "01-grove-hunt.png", "02-cloud-sea.png"),
        ("03-castle-landing.png", "hall", "watergate.png", "03-castle-landing.png"),
        ("04-choose-a-power-up.png", "fitting", "04-choose-a-power-up.png", "grove-landings.png"),
    ],
    "iPhone-Dynamic-Island-Large": [
        ("01-grove-jump.png", "jump", "01-grove-jump.png"),
        ("02-vane-warden.png", "roofs", "02-vane-warden.png"),
        ("03-choose-a-power-up.png", "fitting", "03-choose-a-power-up.png"),
        ("04-dye-room.png", "wardrobe", "04-dye-room.png"),
        ("05-daily-round.png", "daily", "05-daily-round.png"),
        ("06-cloud-sea.png", "cloud", "06-cloud-sea.png"),
    ],
    "iPad-13-inch": [
        ("01-bellkeeper.png", "bell", "01-bellkeeper.png"),
        ("02-cloud-sea.png", "cloud", "02-cloud-sea.png"),
        ("03-castle-landing.png", "castle", "03-castle-landing.png"),
        ("04-choose-a-power-up.png", "fitting", "04-choose-a-power-up.png"),
    ],
}

if __name__ == "__main__":
    main()
