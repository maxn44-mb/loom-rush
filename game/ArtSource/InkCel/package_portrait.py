"""Package the original painted master as an opaque app icon and a launch medallion."""
from pathlib import Path
import json
from PIL import Image, ImageDraw

studio = Path(__file__).resolve().parent
assets = studio.parents[1] / "App/Assets.xcassets"
portrait = Image.open(studio / "PrintMasters/Loom-lantern-portrait.png").convert("RGB")
portrait.resize((1024, 1024), Image.Resampling.LANCZOS).save(assets / "AppIcon.appiconset/AppIcon.png", optimize=True)
size = 600
cameo = Image.new("RGBA", (size, size))
mask = Image.new("L", cameo.size)
ImageDraw.Draw(mask).ellipse((13, 13, size - 14, size - 14), fill=255)
cameo.paste(portrait.resize(cameo.size, Image.Resampling.LANCZOS), mask=mask)
border = ImageDraw.Draw(cameo)
border.ellipse((11, 11, size - 12, size - 12), outline="#BEA36F", width=5)
border.ellipse((2, 2, size - 3, size - 3), outline="#81775B", width=2)
package = assets / "LanternPortrait.imageset"
entries = []
for scale in (1, 2, 3):
    name = f"lantern-{scale}.png"
    cameo.resize((88 * scale, 88 * scale), Image.Resampling.LANCZOS).save(package / name, optimize=True)
    entries.append({"idiom": "universal", "scale": f"{scale}x", "filename": name})
(package / "Contents.json").write_text(json.dumps({"images": entries, "info": {"author": "xcode", "version": 1}}, indent=2) + "\n")
