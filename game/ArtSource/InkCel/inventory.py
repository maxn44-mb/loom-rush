"""Check coverage and write the packaged image index. Run after editing a cel atlas."""
import argparse
import json
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
ART = ROOT / "App/Art/RoomArt"

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true", help="Check the installed index without updating it.")
    options = parser.parse_args()
    originals = {p.stem for p in ART.glob("*.png") if not p.stem.startswith("cel_")}
    entries = {}
    for path in sorted(ART.glob("cel_*.png")):
        with Image.open(path) as image:
            image.verify()
        with Image.open(path) as image:
            if max(image.size) > 8192 or image.getbbox() is None:
                raise ValueError(f"Empty or oversize artwork: {path.name}")
            entries[path.stem] = list(image.size)
    missing = sorted(name for name in originals if "cel_" + name not in entries)
    if missing:
        raise SystemExit("Missing Ink & Cel artwork: " + ", ".join(missing))
    manifest = ART / "cel_inventory.json"
    encoded = json.dumps(entries, sort_keys=True, indent=1) + "\n"
    if options.check:
        if manifest.read_text() != encoded:
            raise SystemExit("Installed cel_inventory.json differs from the artwork on disk")
    else:
        manifest.write_text(encoded)
    print(f"{len(originals)} Classic IDs covered; {len(entries)} Ink & Cel images in total.")

if __name__ == "__main__":
    main()
