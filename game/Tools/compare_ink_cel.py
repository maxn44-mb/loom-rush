"""Assemble matched in-game captures. Also compare final Classic to its Git checkpoint."""
from pathlib import Path
import hashlib
import json
from PIL import Image, ImageChops, ImageDraw, ImageFont, ImageStat

ROOT = Path(__file__).resolve().parents[1]
PROOF = ROOT / "Evidence/InkCel"

# These are screen-pixel coordinates on the recorded Duo simulator framebuffer.
# The JPEG blocks touching the system gesture bar and the upper-right display
# corner can differ even when the underlying game and input pose are identical.
DUO_SIZE = (2853, 2007)
SYSTEM_BOUNDS = {
    "gestureBar": (1040, 1952, 1824, 2000),
    "upperRightCorner": (2816, 0, 2853, 32),
}
CHECKPOINT_SHA256 = {
    "hall": "dc86bc8390330e24816f6cc5ceacf17ea2e5b2ad1512696353b27286bc9e4e97",
    "grove": "8c09a8d7ec7dd9c651ba70c8e9c3d9e8691b9be25ceafb183358c2918db1f47b",
    "boss": "93882ec163ddeef81c6ca076256390218ab508e0be503dc1029381e40babe075",
}


def pixel_counts(delta, mask=None):
    # Count a pixel if any decoded colour channel differs.
    red, green, blue = delta.split()
    strongest = ImageChops.lighter(ImageChops.lighter(red, green), blue)
    histogram = strongest.histogram(mask)
    return {
        "pixelsCompared": sum(histogram),
        "changedPixels": sum(histogram[1:]),
        "maxAbsoluteChannelDifferenceOf255": max(i for i, count in enumerate(histogram) if count),
    }


def game_pixel_metrics(scene, checkpoint, delta):
    digest = hashlib.sha256(checkpoint.read_bytes()).hexdigest()
    if delta.size != DUO_SIZE or digest != CHECKPOINT_SHA256.get(scene):
        return {"systemMaskApplied": False, **pixel_counts(delta)}

    mask = Image.new("L", DUO_SIZE, 255)
    draw = ImageDraw.Draw(mask)
    for left, top, right, bottom in SYSTEM_BOUNDS.values():
        draw.rectangle((left, top, right - 1, bottom - 1), fill=0)
    return {
        "systemMaskApplied": True,
        "maskCoordinates": "Decoded screen pixels, top-left origin, right and bottom exclusive",
        "excludedSystemBounds": SYSTEM_BOUNDS,
        **pixel_counts(delta, mask),
    }


def main():
    width, gap, margin = 840, 16, 24
    names = {"hall": "Entrance hall", "grove": "The Grove", "boss": "The Bellkeeper"}
    first = Image.open(PROOF / "ink-hall.jpg")
    height = round(width * first.height / first.width)
    row = height + 48
    board = Image.new("RGB", (2*width + gap + 2*margin, 3*row + 68), "#efe1c5")
    draw = ImageDraw.Draw(board)
    font = ImageFont.truetype("/System/Library/Fonts/Supplemental/Baskerville.ttc", 29)
    small = ImageFont.truetype("/System/Library/Fonts/Supplemental/Baskerville.ttc", 23)
    metrics = {}
    for col, heading in enumerate(["Classic", "Ink & Cel"]):
        draw.text((margin + col*(width+gap), 10), heading, fill="#352e34", font=font)
    for y, (scene, caption) in enumerate(names.items()):
        top = 50 + row*y
        for col, edition in enumerate(["classic", "ink"]):
            image = Image.open(PROOF / f"{edition}-{scene}.jpg").convert("RGB")
            assert image.size == first.size, "Use the same screen and orientation for all captures"
            board.paste(image.resize((width, height), Image.Resampling.LANCZOS), (margin+col*(width+gap), top))
        draw.text((margin, top+height+5), caption, fill="#352e34", font=small)
        checkpoint = PROOF / f"checkpoint-{scene}.jpg"
        before = Image.open(checkpoint).convert("RGB")
        current = Image.open(PROOF / f"classic-{scene}.jpg").convert("RGB")
        assert before.size == current.size, "Checkpoint and final viewports must match"
        diff = ImageChops.difference(before, current)
        metrics[scene] = {
            "size": list(current.size),
            "meanAbsoluteRGBDifferenceOf255": [round(v, 5) for v in ImageStat.Stat(diff).mean],
            "changedBoundingBox": diff.getbbox(),
            "wholeFramebuffer": pixel_counts(diff),
            "gamePixels": game_pixel_metrics(scene, checkpoint, diff),
        }
    board.save(PROOF / "comparison.jpg", quality=90, optimize=True)
    (PROOF / "classic-comparison.json").write_text(json.dumps(metrics, indent=2) + "\n")

if __name__ == "__main__":
    main()
