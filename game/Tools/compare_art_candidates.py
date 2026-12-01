"""Pair two matching, unscaled screenshots or registered atlas cells for visual review."""
import argparse
from io import BytesIO
import json
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[1]


def candidate_frame(path, count, frame):
    with Image.open(path) as image:
        if getattr(image, "is_animated", False):
            raise ValueError(f"Use an exported still or strip here and review {path.name} in motion separately")
        if image.width % count:
            raise ValueError(f"{path.name}: width {image.width} does not divide into {count} cells")
        width = image.width // count
        return image.crop((frame * width, 0, (frame + 1) * width, image.height)).convert("RGBA")


def sheet(left, right, cell):
    if left.size != right.size:
        raise ValueError(f"Mismatched registered sizes {left.size} and {right.size}. Register both inputs before comparison.")
    w, h = left.size
    size = max(16, min(42, w // 36))
    try:
        font = ImageFont.truetype("/System/Library/Fonts/Supplemental/Georgia.ttf", size)
    except OSError:
        font = ImageFont.load_default()
    margin = size
    label_height = 2 * size
    panel = max(w, 230)
    mattes = [(None, "#FAF4E7")]
    if min(left.getchannel("A").getextrema()[0], right.getchannel("A").getextrema()[0]) < 255:
        mattes = [("parchment", "#EFDEB5"), ("bookcloth", "#243C48")]
    row = h + label_height + margin
    board = Image.new("RGB", (2 * panel + 3 * margin, len(mattes) * row + margin), "#FAF4E7")
    draw = ImageDraw.Draw(board)
    for index, (matte, color) in enumerate(mattes):
        top = margin + index * row
        for column, (name, image) in enumerate((("Reference", left), ("Candidate", right))):
            x = margin + (panel + margin) * column
            label = " / ".join(part for part in (name, cell, matte) if part)
            draw.text((x, top), label, font=font, fill="#302837")
            proof = Image.new("RGBA", image.size, color)
            proof.alpha_composite(image)
            board.paste(proof.convert("RGB"), (x + (panel - w) // 2, top + label_height))
    return board


def write_new(board, path):
    target = path.resolve()
    protected = {ROOT / p for p in ("App", "ArtSource", "ArtDirection/References", "ArtDirection/Palettes", "Evidence/InkCel")}
    pins = ROOT / "ArtDirection/QualityChecks/baseline-sha256.json"
    if pins.is_file():
        protected.update((ROOT / name).parent for name in json.loads(pins.read_text()))
    if any(p in protected or p.suffix == ".app" for p in (target, *target.parents)):
        raise ValueError("Choose a review destination outside production assets, app bundles and reference directories")
    if path.suffix.lower() != ".png":
        raise ValueError("Choose a .png output path for the lossless comparison")
    if path.exists() or path.is_symlink():
        raise ValueError(f"Output already exists: {path}")
    # Encode first. The exclusive create protects both inputs and previous proofs.
    encoded = BytesIO()
    board.save(encoded, format="PNG")
    path.parent.mkdir(parents=True, exist_ok=True)
    with path.open("xb") as output:
        output.write(encoded.getbuffer())


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    for argument in ("reference", "candidate", "output"):
        parser.add_argument(argument, type=Path)
    parser.add_argument("--cells", type=int, help="Cell count for both horizontal strips")
    parser.add_argument("--frame", type=int, help="Zero-based cell index in both strips")
    args = parser.parse_args()
    if (args.cells is None) != (args.frame is None):
        parser.error("Use --cells and --frame together, or omit both for complete images")
    count = 1 if args.cells is None else args.cells
    frame = 0 if args.frame is None else args.frame
    if not 0 <= frame < count:
        parser.error("Frame must be a zero-based index within a positive cell count")
    left = candidate_frame(args.reference, count, frame)
    right = candidate_frame(args.candidate, count, frame)
    board = sheet(left, right, f"cell {frame}" if args.frame is not None else None)
    write_new(board, args.output)
    print(f"Wrote {args.output} at one output pixel per input pixel")


if __name__ == "__main__":
    try:
        main()
    except (OSError, ValueError) as error:
        raise SystemExit(f"Comparison failed: {error}")
