"""Register the waterside gate and lily paintings for the castle approach."""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter


STUDIO = Path(__file__).resolve().parent
ART = STUDIO.parents[1] / "App/Art/RoomArt"


def watergate():
    master = Image.open(STUDIO / "Plates/watergate.png").convert("RGBA")
    # Manual trace inside the chamfer, measured on the 768 x 512 study.
    edge = [(440, 348), (439, 216), (440, 200), (443, 181), (450, 164),
            (461, 147), (475, 133), (494, 120), (517, 106), (538, 117),
            (553, 129), (569, 145), (580, 161), (588, 183), (592, 204),
            (593, 319), (590, 326), (590, 348)]
    mask = Image.new("L", master.size, 255)
    ImageDraw.Draw(mask).polygon([(x * 2, y * 2) for x, y in edge], fill=0)
    # The overscan includes stone outside the aperture. The jamb always covers
    # this part of the rear plate, even at the furthest camera displacement.
    room = master.crop(tuple(value * 2 for value in (422, 94, 608, 363)))
    room.convert("RGB").save(ART / "cel_arrival_gallery.png", optimize=True)
    master.putalpha(mask.filter(ImageFilter.GaussianBlur(0.65)))
    master.save(ART / "cel_arrival_watergate.png", optimize=True)


def lily():
    master = Image.open(STUDIO / "Plates/waterlily.png").convert("RGBA")
    # Remove stray subvisible alpha in the large empty margins, retaining all
    # petal tips, the bud stem and the low reflection immediately below the pads.
    flower = master.crop((65, 393, 1420, 729))
    flower.thumbnail((820, 204), Image.Resampling.LANCZOS)
    flower.save(ART / "cel_arrival_waterlily.png", optimize=True)


if __name__ == "__main__":
    watergate()
    lily()
