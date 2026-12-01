"""Place the journey's eight painted performances on the live actor pivots."""
from pathlib import Path
import json

from PIL import Image

from cel_drawing import strip
from register_exposures import ART, pieces


MASTERS = Path(__file__).resolve().parent / "JourneyCast"

# Horizontal pelvis/case pins, expressed inside the trimmed painting. Vertical
# pins on grounded cels are the contact row. Flying cels are pinned through the
# thorax so a lifted wing or a bowed head cannot shift the whole performer.
PIVOTS = {
    "royal_guardian":   ([.45, .45, .45, .45, .45, .45, .50, .48], None),
    "rooftops_guardian":([.44, .43, .42, .44, .53, .43, .43, .43], None),
    "clouds_guardian":  ([.55, .55, .57, .50, .49, .55, .55, .50],
                         [.76, .77, .67, .75, .61, .75, .78, .68]),
    "dungeons_guardian":([.47, .47, .46, .44, .47, .46, .48, .47], None),
    "royal_keeper":     ([.50, .50, .49, .48, .50, .50, .49, .49],
                         [.52, .52, .52, .51, .52, .56, .51, .61]),
    "rooftops_keeper":  ([.55, .55, .54, .54, .55, .54, .54, .55],
                         [.57, .57, .57, .60, .55, .61, .57, .57]),
    "clouds_keeper":    ([.50, .50, .43, .50, .50, .47, .50, .50],
                         [.47, .49, .46, .47, .46, .48, .48, .51]),
    "dungeons_keeper":  ([.50, .50, .50, .50, .50, .50, .50, .50],
                         [.57, .57, .57, .57, .57, .57, .57, .57]),
}

# Slot meanings match BeastPerformance. Numbered entries select the eight
# drawings in pose-orders.json. Slots 9, 10 and 11 show aim, lane and ray tells.
GUARDIAN = [0, 1, 0, 2, 3, 4, 1, 6, 4, 3, 3, 3, 5, 6, 7, 7]
KEEPERS = {
    "royal_keeper":    [0, 1, 2, 1, 3, 4, 1, 6, 5, 3, 3, 4, 2, 6, 7, 7],
    "rooftops_keeper": [0, 1, 2, 1, 3, 4, 1, 6, 4, 3, 3, 5, 2, 6, 7, 7],
    "clouds_keeper":   [0, 1, 2, 1, 3, 4, 1, 6, 5, 5, 3, 4, 2, 6, 7, 7],
    "dungeons_keeper": [0, 1, 2, 1, 3, 4, 1, 6, 5, 5, 3, 4, 2, 6, 7, 7],
}


def register(name, drawings, cell):
    px, py = PIVOTS[name]
    w, h = cell
    target_x = w * .5
    target_y = h * (.88 if py is None else .52)
    scale = float("inf")
    for i, drawing in enumerate(drawings):
        x = px[i] * drawing.width
        y = drawing.height if py is None else py[i] * drawing.height
        # One common camera for all eight exposures. Preserve the crown's
        # opened fan and the cricket's extended leap without shrinking poses.
        scale = min(scale, (target_x - 3) / x, (w - target_x - 3) / (drawing.width - x),
                    (target_y - 3) / y)
        if py is not None:
            scale = min(scale, (h - target_y - 3) / (drawing.height - y))
    registered = []
    for i, drawing in enumerate(drawings):
        width, height = round(drawing.width * scale), round(drawing.height * scale)
        x = round(target_x - px[i] * width)
        y = round(target_y - (height if py is None else py[i] * height))
        frame = Image.new("RGBA", cell)
        frame.alpha_composite(drawing.resize((width, height), Image.Resampling.LANCZOS), (x, y))
        registered.append(frame)
    return registered


def pixel_palette(frames):
    # One small shared palette per character keeps hue steady through the loop.
    cutouts = [f.resize((51, 48) if f.width == 192 else (31, 25),
                         Image.Resampling.BOX) for f in frames]
    swatch = strip(cutouts).convert("RGB").quantize(colors=20, method=Image.Quantize.MEDIANCUT)
    result = []
    for frame in cutouts:
        reduced = frame.convert("RGB").quantize(palette=swatch, dither=Image.Dither.NONE).convert("RGBA")
        reduced.putalpha(frame.getchannel("A").point(lambda a: 255 if a >= 105 else 0))
        result.append(reduced)
    return result


def main():
    for actor in json.loads((MASTERS / "pose-orders.json").read_text())["cast"]:
        name = actor["id"]
        with Image.open(MASTERS / (name + ".png")) as master:
            drawings = pieces(master, 4, 2)
        frames = register(name, drawings, (192, 181) if name in KEEPERS else (120, 97))
        for prefix, paints in [("cel_", frames), ("", pixel_palette(frames))]:
            atlas = strip([paints[i] for i in KEEPERS.get(name, GUARDIAN)])
            atlas.save(ART / f"{prefix}cast_{name}.png", optimize=True)


if __name__ == "__main__":
    main()
