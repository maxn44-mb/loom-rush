"""Trace the twelve leaves on the original nave. Keep each pane's painted grain.

The registration points below also place the cells in FireflyWindowScenery.
Each pair is the existing glass dimmed, followed by its backlit rendition.
"""
from pathlib import Path
from PIL import Image, ImageDraw


ART = Path(__file__).resolve().parents[1] / "RoomArt"
LEAVES = [
    [(320,83),(323,88),(325,94),(325,101),(323,107),(320,110),(317,106),(315,99),(315,92),(317,86)],
    [(341,89),(342,93),(342,98),(340,104),(336,108),(331,111),(330,107),(331,100),(333,95),(336,91)],
    [(363,107),(362,111),(359,116),(354,119),(347,120),(340,119),(341,115),(346,111),(353,108),(358,107)],
    [(342,130),(345,129),(352,128),(359,129),(365,132),(368,135),(364,138),(357,139),(351,138),(344,135)],
    [(339,142),(345,143),(352,147),(358,153),(361,157),(357,158),(350,157),(345,153),(341,148)],
    [(330,151),(335,154),(341,160),(344,165),(343,173),(339,172),(335,168),(332,161)],
    [(320,153),(323,160),(326,169),(325,176),(321,181),(317,178),(314,172),(315,164)],
    [(309,151),(310,156),(308,163),(305,169),(299,174),(297,172),(297,166),(300,160),(305,154)],
    [(300,142),(299,148),(293,154),(286,158),(278,158),(279,154),(283,148),(290,145)],
    [(298,130),(297,134),(291,138),(284,139),(277,138),(272,135),(275,132),(282,129),(290,129)],
    [(275,107),(281,107),(288,110),(294,114),(299,119),(292,120),(284,119),(280,116),(276,112)],
    [(298,90),(304,93),(308,99),(311,106),(310,111),(305,109),(300,104),(297,98),(297,93)],
]


def glass():
    original = Image.open(ART / "castle_nave.png").convert("RGB")
    strip = Image.new("RGBA", (40 * len(LEAVES) * 2, 40))
    for index, pane in enumerate(LEAVES):
        xs, ys = zip(*pane)
        center = ((min(xs) + max(xs)) // 2, (min(ys) + max(ys)) // 2)
        x0, y0 = center[0] - 20, center[1] - 20
        mask = Image.new("L", (160, 160))
        ImageDraw.Draw(mask).polygon([((x-x0)*4,(y-y0)*4) for x,y in pane], fill=255)
        mask = mask.resize((40, 40), Image.Resampling.LANCZOS)
        for lit in (0, 1):
            tile = Image.new("RGBA", (40, 40))
            for y in range(40):
                for x in range(40):
                    alpha = mask.getpixel((x, y))
                    if not alpha:
                        continue
                    r,g,b = original.getpixel((x+x0,y+y0))
                    k = 0.25*r + 0.6*g + 0.15*b
                    if lit:
                        color = (min(255, 100+k*0.92), min(250, 66+k*0.78), min(211, 23+k*0.57))
                    else:
                        color = (r*0.64, g*0.77, b*0.86)
                    tile.putpixel((x,y), (*map(int,color),alpha))
            strip.paste(tile, ((2*index+lit)*40,0))
    strip.save(ART / "firefly_leaves.png", optimize=True)


def courier():
    strip = Image.new("RGBA", (36, 16))
    for i in range(2):
        fly = Image.new("RGBA",(18,16))
        d = ImageDraw.Draw(fly)
        if i == 0:
            d.polygon([(8,8),(3,6),(1,2),(4,2),(8,5)],fill="#a7dacc")
            d.polygon([(8,7),(8,4),(11,1),(13,1),(12,4)],fill="#d6eee0")
        else:
            d.polygon([(8,8),(3,10),(0,9),(2,7),(6,6)],fill="#a7dacc")
            d.polygon([(8,6),(11,4),(15,4),(14,6),(10,8)],fill="#d6eee0")
        d.line([(10,7),(12,5),(13,5)],fill="#e7c887")
        d.polygon([(6,7),(10,5),(12,7),(10,10),(7,12),(4,11),(4,9)],fill="#5e4b41")
        d.polygon([(5,8),(8,8),(9,10),(6,12),(3,11),(3,9)],fill="#eda94f")
        d.rectangle((4,9,6,11),fill="#fff5a2")
        d.point((10,6),fill="#f6eabd")
        strip.paste(fly,(18*i,0))
    strip.save(ART / "firefly_courier.png", optimize=True)


if __name__ == "__main__":
    glass()
    courier()
