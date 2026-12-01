"""Read-only checks for the registered Ink & Cel catalogue and its reference media."""
from collections import Counter
import argparse
import hashlib
import json
from pathlib import Path
import re
import subprocess
import sys

try:
    import numpy as np
    from PIL import Image
except ImportError as error:
    raise SystemExit(f"{error}. Use the art-authoring Python with Pillow and NumPy installed.")

ROOT = Path(__file__).resolve().parents[1]
ART = ROOT / "App/Art/RoomArt"
CHECKS = ROOT / "ArtDirection/QualityChecks"
STUDIO = ROOT / "ArtSource/InkCel"
MEDIA_TYPES = {".png", ".jpg", ".jpeg", ".webp", ".gif", ".apng", ".mp4", ".mov", ".svg", ".avif"}


def check_reviewed_exports(art, completed, digests, accepting):
    changed = []
    for key in sorted(completed):
        actual = hashlib.sha256((art / (key + ".png")).read_bytes()).hexdigest()
        if actual != digests.get(key):
            changed.append(key)
    if changed:
        print("Export differs from its recorded review or lacks a digest: " + ", ".join(changed))
    outdated = set(changed).intersection(accepting)
    if outdated:
        raise ValueError(f"Acceptance requires review of the current export: {sorted(outdated)}")


def check_registry(entries, accepting):
    registry = json.loads((CHECKS / "asset-families.json").read_text())
    if registry["mode"] != "inkAndCel" or not (ROOT / registry["palette_reference"]).is_file():
        raise ValueError("Check the registry's edition and palette reference")
    assigned = Counter()
    pending = set()
    for family in registry["families"]:
        status = family["review_status"]
        if status not in {"established", "reviewed", "pending"}:
            raise ValueError(f"{family['name']}: unknown review status {status}")
        if status == "reviewed" and not (ROOT / family["review_record"]).is_file():
            raise ValueError(f"{family['name']}: missing review record")
        if status == "pending":
            pending.update(family["ids"])
        for reference in family["references"] + family["sources"]:
            if not (ROOT / reference).is_file():
                raise ValueError(f"{family['name']}: missing reference {reference}")
        assigned.update(family["ids"])
    duplicates = sorted(key for key, count in assigned.items() if count != 1)
    if duplicates:
        raise ValueError(f"Multiple family assignments: {duplicates}")
    difference = sorted(set(entries).symmetric_difference(assigned))
    if difference:
        raise ValueError(f"Catalogue and review registry disagree: {difference}")
    for key in entries:
        if not re.fullmatch(r"cel_[a-z][A-Za-z0-9_-]*", key):
            raise ValueError(f"Invalid Ink & Cel resource name: {key}")
    if pending:
        print("Visual review pending: " + ", ".join(sorted(pending)))
    unknown = set(accepting).difference(assigned)
    if unknown:
        raise ValueError(f"Unknown acceptance IDs: {sorted(unknown)}")
    if pending.intersection(accepting):
        raise ValueError(f"Acceptance requires visual review: {sorted(pending.intersection(accepting))}")
    export_digests = json.loads((CHECKS / "reviewed-exports-sha256.json").read_text())
    unknown_digests = set(export_digests).difference(assigned)
    if unknown_digests:
        raise ValueError(f"Reviewed export IDs outside the registry: {sorted(unknown_digests)}")
    check_reviewed_exports(ART, set(assigned).difference(pending), export_digests, accepting)


def check_edition(art, entries):
    """Catch the existing or nearest-upscaled legacy image in the cel slot."""
    for key in entries:
        legacy = art / (key.removeprefix("cel_") + ".png")
        if not legacy.exists():
            continue
        with Image.open(legacy) as old, Image.open(art / (key + ".png")) as cel:
            original = old.convert("RGBA").resize(cel.size, Image.Resampling.NEAREST)
            # Ignore unrelated RGB in fully transparent pixels when PNGs have
            # been repacked. Premultiplication keeps the displayed differences.
            if original.convert("RGBa").tobytes() == cel.convert("RGBA").convert("RGBa").tobytes():
                raise ValueError(f"{key} repeats the legacy {legacy.name} pixel art")


def check_literal_lookups(entries):
    # At these call sites a bare name is prefixed by RoomSprites.uiImage in cel mode.
    lookup = re.compile(r'\b(?:WorksArt\.cell|WorksSprite|(?:RoomSprites\.shared|art)\.(?:image|frame))'
                        r'\(\s*"([\w-]+)"\s*[,)]')
    for file in (ROOT / "App").rglob("*.swift"):
        for name in lookup.findall(file.read_text()):
            key = name if name.startswith("cel_") else "cel_" + name
            if key not in entries:
                raise ValueError(f"{file.relative_to(ROOT)} refers to missing texture {key}")


def alpha(art, key):
    with Image.open(art / (key + ".png")) as image:
        return image.convert("RGBA").getchannel("A")


def check_works_undercrofts(art):
    for biome in ("brass", "grove", "kiln"):
        for layer in ("bridge", "service_works"):
            key = f"cel_{layer}_{biome}"
            matte = np.asarray(alpha(art, key))
            if matte[:, 0].any() or matte[:, -1].any() or matte[-1].any():
                raise ValueError(f"{key} exposes a vertical or lower canvas edge")
            if layer == "service_works" and matte[0].any():
                raise ValueError(f"{key} exposes its upper edge beside the deck")
            # The distant layer starts 110 units left of the 320-unit arcade.
            width_in_world = 320 if layer == "bridge" else 540
            shrine_y = round(41 * matte.shape[1] / width_in_world)
            for center in (0.16, 0.50, 0.834):
                x = center if layer == "bridge" else (110 + center * 320) / 540
                if matte[shrine_y, round(x * (matte.shape[1] - 1))] != 255:
                    raise ValueError(f"{key} has lost the supporting paint at {center:.0%}")
    grove = np.asarray(alpha(art, "service_works_grove"))
    if grove[0, :110].any() or grove[0, 430:].any():
        raise ValueError("Classic Grove root banks extend the flat sill beyond the playable deck")


def check_pilot_registration(art):
    detail = alpha(art, "cel_fitting_wick")
    if detail.size != (288 * 11, 296):
        raise ValueError("The fitting portrait needs eleven registered 288 × 296 cells")
    for name in ("fern", "cinder", "foxglove", "tarnSilk", "rosehipSilk", "verdigris"):
        layer = alpha(art, "cel_fitting_" + name)
        if layer.size != detail.size or np.any(np.asarray(layer) > np.asarray(detail)):
            raise ValueError(f"{name}: fitting portrait disagrees with Loom's mask")
        if name in ("fern", "cinder") and layer.tobytes() != detail.tobytes():
            raise ValueError(f"{name}: fitting portrait changes Loom's outline")
    for reel in ("breath", "parade", "flight", "acting", "evening"):
        count = 8 if reel == "breath" else 12
        base = alpha(art, "cel_motion_wick_" + reel)
        if base.size != (144 * count, 148):
            raise ValueError(f"Wick {reel}: expected {count} cells of 144 × 148")
        for pilot in ("fern", "cinder", "foxglove", "tarnSilk", "rosehipSilk", "verdigris"):
            mask = alpha(art, f"cel_motion_{pilot}_{reel}")
            if mask.size != base.size:
                raise ValueError(f"{pilot} {reel}: cell size differs from Wick")
            if pilot in ("fern", "cinder"):
                if mask.tobytes() != base.tobytes():
                    raise ValueError(f"{pilot} {reel}: dye changes the registered outline")
            elif np.any(np.asarray(mask) > np.asarray(base)):
                raise ValueError(f"{pilot} {reel}: dye extends outside the registered figure")
            original = {"rosehipSilk": "tarnSilk", "verdigris": "foxglove"}.get(pilot)
            if original and mask.tobytes() != alpha(art, f"cel_motion_{original}_{reel}").tobytes():
                raise ValueError(f"{pilot} {reel}: dyed cloth moved outside its source garment")
        if reel == "breath":
            visible = base.point(lambda a: 255 if a > 32 else 0)
            for i in range(count):
                cell = visible.crop((144 * i, 0, 144 * (i + 1), 148)).getbbox()
                if cell is None or cell[3] != 143:
                    raise ValueError(f"Wick breath {i}: standing sole lost its y=143 lower bound")


def check_strips(art):
    for path in art.glob("cel_beast_*.png"):
        cell = (192, 181) if path.stem == "cel_beast_bellkeeper" else (120, 97)
        gallery = art / path.name.replace("cel_beast_", "cel_foe_", 1)
        with Image.open(path) as actor, Image.open(gallery) as menu:
            if actor.size != (16 * cell[0], cell[1]) or menu.size != (6 * cell[0], cell[1]):
                raise ValueError(f"{path.stem}: unexpected stage or menu strip dimensions")
            first_six = actor.crop((0, 0, menu.width, menu.height))
            if first_six.convert("RGBA").tobytes() != menu.convert("RGBA").tobytes():
                raise ValueError(f"{gallery.stem}: menu and stage refer to different drawings")

    for world in ("royal", "rooftops", "clouds", "dungeons"):
        for role, width, height in (("guardian", 120, 97), ("keeper", 192, 181)):
            key = f"cel_cast_{world}_{role}"
            with Image.open(art / (key + ".png")) as strip:
                if strip.size != (16 * width, height):
                    raise ValueError(f"{key}: expected 16 registered {width} × {height} cells")
                poses = set()
                for i in range(16):
                    cell = strip.crop((i * width, 0, (i + 1) * width, height)).convert("RGBA")
                    mask = cell.getchannel("A")
                    if mask.getextrema() != (0, 255):
                        raise ValueError(f"{key} cell {i}: missing clear background or solid ink")
                    poses.add(cell.convert("RGBa").tobytes())
                if len(poses) < 6:
                    raise ValueError(f"{key}: missing distinct action drawings")

    # Published strip geometry at the UI and VFX call sites; alpha decoding
    # also supports palette PNGs that store transparency in a tRNS chunk.
    for name, count, width, height in (
        ("cel_ui_marks", 27, 64, 64), ("cel_control_glyphs", 4, 128, 128),
        ("cel_works_fittings", 15, 116, 116), ("cel_rush_lines", 4, 168, 64),
        ("cel_foot_dust", 4, 96, 64),
    ):
        sheet = alpha(art, name)
        if sheet.size != (count * width, height):
            raise ValueError(f"{name}: expected {count} cells of {width} × {height}")
        for index in range(count):
            cell = sheet.crop((width * index, 0, width * (index + 1), height))
            if cell.getextrema() != (0, 255):
                raise ValueError(f"{name} cell {index}: missing clear background or opaque drawing")


def check_depth(art):
    sets = json.loads((art / "cel_depth_plates.json").read_text())
    required = {"nave", "conservatory", "brass", "grove", "kiln", "bellkeeper",
                "royal", "rooftops", "clouds", "dungeons"}
    if not required.issubset(sets):
        raise ValueError(f"Missing registered sets: {sorted(required.difference(sets))}")
    roles = {"sky", "distance", "structure", "decoration"}
    plane_ids = set()
    for setting, planes in sets.items():
        if set(planes) != roles:
            raise ValueError(f"{setting}: expected sky, distance, structure and decoration")
        w, h = (640, 320) if setting in ("nave", "conservatory") else (416, 300)
        for role, (x, y, width, height) in planes.items():
            key = f"cel_depth_{setting}_{role}"
            plane_ids.add(key)
            if min(x, y) < 0 or min(width, height) < 1 or x + width > w or y + height > h:
                raise ValueError(f"{key}: crop outside the {w} × {h} world canvas")
            plane = alpha(art, key)
            if plane.size != (2 * width, 2 * height):
                raise ValueError(f"{key}: PNG size disagrees with its 2× world crop")
            if role == "sky":
                if (x, y, width, height) != (0, 0, w, h) or plane.getextrema() != (255, 255):
                    raise ValueError(f"{key}: sky must cover the entire canvas at full opacity")
            elif plane.getextrema() != (0, 255):
                raise ValueError(f"{key}: expected a cutout with both clear and opaque pixels")
    on_disk = {file.stem for file in art.glob("cel_depth_*.png")}
    if plane_ids != on_disk:
        raise ValueError(f"Unregistered or missing depth textures: {sorted(plane_ids ^ on_disk)}")


def check_chapter_glass(art):
    for chapter in ("works", "royal", "rooftops", "clouds", "dungeons"):
        series = [("cel_chapter_glass_", 168, 180), ("chapter_glass_", 42, 45)]
        if chapter != "works":
            series.append(("cel_landing_glass_", 336, 360))
        for prefix, width, height in series:
            key = prefix + chapter
            with Image.open(art / (key + ".png")) as sheet:
                if sheet.size != (13 * width, height):
                    raise ValueError(f"{key}: expected empty glass and twelve lit states")
                pixels = sheet.convert("RGBA")
                first_alpha = pixels.crop((0, 0, width, height)).getchannel("A")
                bounds = first_alpha.getbbox()
                if not bounds or min(bounds[:2]) < 1 or bounds[2] >= width or bounds[3] >= height:
                    raise ValueError(f"{key}: leave a transparent gutter on all four sides")
                states = set()
                for i in range(13):
                    cell = pixels.crop((i * width, 0, (i + 1) * width, height))
                    if cell.getchannel("A").tobytes() != first_alpha.tobytes():
                        raise ValueError(f"{key} state {i}: glazing moved off its mount")
                    states.add(cell.convert("RGBa").tobytes())
                if len(states) != 13:
                    raise ValueError(f"{key}: a lighting step repeats another state")
                if prefix == "cel_landing_glass_":
                    yy, xx = np.indices((height, width))
                    angle = np.degrees(np.arctan2(xx - 168, 186 - yy))
                    before = np.asarray(pixels.crop((0, 0, width, height)), dtype=int)
                    for step in range(12):
                        after = np.asarray(pixels.crop(((step+1)*width, 0, (step+2)*width, height)), dtype=int)
                        changed = (np.abs(after[:, :, :3] - before[:, :, :3]).max(axis=2) > 12) & (after[:, :, 3] > 127)
                        offset = (angle - 30*step + 180) % 360 - 180
                        if changed.sum() < 1400 or np.max(np.abs(offset[changed])) > 21:
                            raise ValueError(f"{key}: light {step+1} must fill only its own clockwise pane")
                        before = after


def check_baselines(root, pins):
    media = {file.relative_to(root).as_posix()
             for folder in ("References", "Palettes")
             for file in (root / "ArtDirection" / folder).rglob("*")
             if file.is_file() and file.suffix.lower() in MEDIA_TYPES}
    if not media:
        raise ValueError("Canonical reference media are missing")
    for name in sorted(media.difference(pins)):
        raise ValueError(f"Reference media missing a baseline digest: {name}")
    for name, expected in pins.items():
        file = root / name
        if not file.is_file() or hashlib.sha256(file.read_bytes()).hexdigest() != expected:
            raise ValueError(f"Missing or changed baseline: {name}")
    return len(pins)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--require-reviewed", nargs="+", default=[], metavar="ID",
                        help="Also require completed visual review of the exact exports named")
    options = parser.parse_args()
    entries = json.loads((ART / "cel_inventory.json").read_text())
    pins = json.loads((CHECKS / "baseline-sha256.json").read_text())
    # The authoring tools normally write resources. Only run their audit paths.
    def studio_audit(tool):
        subprocess.run([sys.executable, "-B", str(STUDIO / tool), "--check"], check=True)

    checks = [
        ("installed catalogue", studio_audit, ("inventory.py",)),
        ("distinct exposures and gutters", studio_audit, ("register_exposures.py",)),
        (f"{len(entries)} registry entries", check_registry, (entries, options.require_reviewed)),
        ("literal Swift texture lookups", check_literal_lookups, (entries,)),
        ("Ink & Cel edition separation", check_edition, (ART, entries)),
        ("Loom and dye registration", check_pilot_registration, (ART,)),
        ("Works undercroft edges and supports", check_works_undercrofts, (ART,)),
        ("creature, UI and FX strips", check_strips, (ART,)),
        ("registered chapter glass and twelve lighting steps", check_chapter_glass, (ART,)),
        ("multiplane registration", check_depth, (ART,)),
        (f"{len(pins)} frozen references", check_baselines, (ROOT, pins)),
    ]
    failures = []
    for label, check, args in checks:
        try:
            check(*args)
        except (OSError, ValueError, KeyError, subprocess.CalledProcessError) as error:
            failures.append(f"{label}: {error}")
        else:
            print(f"PASS {label}", flush=True)
    if failures:
        raise ValueError("\n" + "\n".join(failures))


if __name__ == "__main__":
    try:
        main()
    except (OSError, ValueError, KeyError, subprocess.CalledProcessError) as error:
        raise SystemExit(f"Art direction check failed: {error}")
