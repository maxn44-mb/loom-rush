"""Run the failure probes without modifying production or reference files."""
import hashlib
from pathlib import Path
import runpy
from tempfile import TemporaryDirectory
import unittest

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
validator = runpy.run_path(str(ROOT / "Tools/validate_art_direction.py"))


class ArtGateTests(unittest.TestCase):
    def test_same_size_repaint_requires_fresh_review(self):
        with TemporaryDirectory() as folder:
            art = Path(folder)
            name = "cel_example"
            export = art / (name + ".png")
            Image.new("RGBA", (8, 8), "navy").save(export)
            digests = {name: hashlib.sha256(export.read_bytes()).hexdigest()}
            validator["check_reviewed_exports"](art, [name], digests, [name])
            Image.new("RGBA", (8, 8), "teal").save(export)
            for recorded in (digests, {}):
                with self.subTest(digests=recorded), self.assertRaisesRegex(ValueError, "current export"):
                    validator["check_reviewed_exports"](art, [name], recorded, [name])

    def test_replaced_reference(self):
        with TemporaryDirectory() as folder:
            root = Path(folder)
            name = "ArtDirection/References/Characters/model.png"
            model = root / name
            model.parent.mkdir(parents=True)
            Image.new("RGB", (2, 2), "navy").save(model)
            pins = {name: hashlib.sha256(model.read_bytes()).hexdigest()}
            self.assertEqual(validator["check_baselines"](root, pins), 1)
            Image.new("RGB", (2, 2), "ivory").save(model)
            with self.assertRaisesRegex(ValueError, "changed baseline"):
                validator["check_baselines"](root, pins)

    def test_upscaled_legacy_substitution(self):
        with TemporaryDirectory() as folder:
            art = Path(folder)
            old = Image.new("RGBA", (5, 5))
            old.putpixel((2, 1), (182, 203, 168, 255))
            old.save(art / "example.png")
            old.resize((15, 15), Image.Resampling.NEAREST).save(art / "cel_example.png")
            with self.assertRaisesRegex(ValueError, "repeats the legacy"):
                validator["check_edition"](art, ["cel_example"])

    def test_shifted_coat(self):
        with TemporaryDirectory() as folder:
            art = Path(folder)
            studio = ROOT / "App/Art/RoomArt"
            wick = "cel_motion_wick_breath.png"
            (art / wick).symlink_to(studio / wick)
            fern = "cel_motion_fern_breath.png"
            with Image.open(studio / fern) as source:
                slipped = Image.new("RGBA", source.size)
                slipped.paste(source, (1, 0))
                slipped.save(art / fern)
            with self.assertRaisesRegex(ValueError, "changes the registered outline"):
                validator["check_pilot_registration"](art)


if __name__ == "__main__":
    unittest.main()
