# The castle and the lamp works

Moonlight touches the stone from the upper left. In the entrance hall, the twelve-petal rose hangs among stone lancets, brass tracery and two cloth banners. Its twelve panes belong to the firefly journal. The live room supplies the wicket, furnishings, moth and earned lights. A long stretch of slate behind them gives those silhouettes room.

## The entrance hall and shrine gallery

The principal lobby returns to the original forest-facing nave in `Plates/nave.jpg`. The staircases support the side galleries and the two banners hang on their own rods. The rose stays registered at (320, 131) in the 640 × 320 plate. The exporter grades the peripheral moonlight and rear wall, cuts clear distance panes between their lead joints and lifts the banner cloth onto its moving flat. The quiet paintings continue behind the playable rooms. [Registration source](hall_gallery.py)

Three shrines occupy the natural bay centers in each edition of the hall crypt. Their stepped bases sit just behind the front arris of a stone causeway. The top uses actual slate from the nave floor, with a vertical apron from the reservoir masonry and a contact shadow at each base. Narrow viewports fit all three bays above an extended water plane. The water reaches the bottom of the window behind the floating castle action. Playable rooms show the Works foundations, royal and dungeon arcades, cantilevered roof brackets or suspended cloud cradles beneath the deck. Shrine dedications take place in the hall.

## Build 9 background paintings

The nine original masters in `QuietPlates` were generated with built-in ImageGen for Loom Rush. The six stage paintings use reference compositions from the first production and share broad gouache marks, blue-green distance and an aubergine shadow family. Each composition was painted for its neutral view. Pigment and local value change by subject and depth.

| Master in QuietPlates | Paint direction and gameplay cue |
| --- | --- |
| nave.jpg | An immense plain stone opening, a low blue mountain horizon, quiet sill and shadowed sides. Carve the central lancet, fork both stone mullions into the sides of the registered firefly window, and seat the feet on the sill. |
| conservatory.jpg | Overlap large violet and willow-green leaves overhead. Let the glasshouse open onto a soft garden. Reserve one drooping seedpod at the far right. |
| brass.jpg | Stage one patinated wheel up close on the right, one rope at the upper edge, broad turquoise window light and a shadowed machine base. |
| grove.jpg | Frame a meandering river with a few broad leaves to the left. A single muted salmon nasturtium faces a distant palm house. Its faceted glass roof and long low galleries adjoin the eastern lodge. |
| kiln.jpg | Keep one narrow copper pour at the far left, soft violet smoke and a few distant furnace silhouettes in the action band. |
| bellkeeper.jpg | Hang a flower-shaped bell in deep shadow in the upper right. Light the room with one cool high window. Leave the central floor open for the live performer. |
| crypt.jpg | Paint a single cool stone arcade above flooded foundations. Leave a continuous subdued band for the procession to the three shrines. |
| undercrofts.jpg | Three under-floor paintings, one each for Brass, Grove and Kiln. Use a few course joints and quiet water or smoke. Keep the lit wells legible in all three districts. |
| shrine.png | Isolate a small moth chapel on a stepped stone plinth. Give it wing buttresses, a crescent finial and a honey-glass well, with a strong silhouette at cabinet size. Retain alpha. |

The original arrival still crosses a blue tarn beneath an independent moon, reeds and willow. The dyer and the castle furniture keep their richer close-up brushwork. The three transparent prop sheets supply twenty-seven individual cutouts. The richer material detail stays on tangible objects such as clothing, ledge brackets and lamps. A surviving miniature is enlarged only when its original runtime role requires it.

## Measured detail through the crossing area

These build 9 measurements compare the first and quieter Ink paintings with their four deployed PNGs layered at neutral registration, downsampled to the logical 640 × 320 or 416 × 300 plate. The sample spans 16–84% of width and 23–81% of height. Fine detail is the RMS difference between 8-bit luminance and a 3-pixel Gaussian of that luminance. Value span is the 90th percentile minus the 10th. The window falls inside the hall sample.

| Room | Fine detail, first → build 9 | Value span, first → build 9 |
| --- | ---: | ---: |
| Hall | 19.2 → 9.2 | 78 → 46 |
| Sanctuary | 20.0 → 4.0 | 79 → 34 |
| Brass | 13.1 → 5.0 | 74 → 66 |
| Grove | 14.6 → 4.4 | 82 → 32 |
| Kiln | 12.2 → 1.5 | 59 → 31 |
| Bellkeeper | 13.7 → 2.0 | 58 → 25 |

## Registration and export

Run `paint_scenery.py`, `paint_set_dressing.py`, `paint_shrines.py` and then `inventory.py` with Python, Pillow and NumPy. The scenery exporters read the local masters, pen surface and original canvas dimensions. They write the environment resources in `App/Art/RoomArt`. The generated JPEGs, alpha masters and Python tools stay outside the app target.

The castle stages occupy 1280 × 640 texels each. District stages occupy 832 × 600. The manifest gives the cropped rectangles in shared world coordinates, with two texels per unit. The 24 planes include a full opaque sky in every set. Polygon mattes follow the new architecture and a pigment key isolates the Grove flower. The exporter extends neighbouring paint beneath the plane edges and feathers the far-hill horizon. It checks the crop dimensions and alpha range of every written PNG. `DepthPlates.celAvailable` validates all six sets before the app selects this edition. The delicate corner sprigs and cables stay near the edges of the view.

The hand-drawn tracery in `scenery_tracery.py` takes its colour and surface variation from the hall gouache. The Grove galleries are grounded in the distant valley plane. The hall window returns to (320, 131) in top-down world coordinates. The twelve overlays sample that same pane painting at 3× resolution and preserve the leadwork. The island doorway is at (0.500, 0.175) in bottom-up sprite coordinates. The portal mask and approaching moth register to that point. Furniture stands on its lower edge. The ledge exporter fits its painted end caps and keystone to each 264 × 45 surface, with the upper rim on the collision plane. A mirrored section of the face supplies the continuous ground tile.

The shrine has two registered states in each edition. Classic uses a 24 × 30 hand-pixelled moth chapel drawn in `paint_shrines.py`. The 120 × 150 Ink chapel preserves the wing buttresses and finial of the generated master. The unlit version confines its cooler stone colour to the well and reflected light around it. Both states have identical silhouettes and share their footing and ember point, approximately (0.50, 0.40) in bottom-up sprite coordinates.

The continuous simulator clip in `Evidence/InkCel/Release9/shrine-flight.mp4` shows the first offering in the finished carved hall. Eleven panes begin lit. The final upper-left pane glows amber by 1.14 seconds. The full ring holds for about 0.60 seconds, then its panes return to teal and a spark leaves the centre. The light crosses the play floor, reaches the left well by 3.75 seconds, and leaves a steady amber core by 3.91 seconds. Both neighbouring wells remain dark through the 4.605-second clip. Frame sampling and the export’s encoded presentation intervals show a longest gap of 38.3 ms during the moving transfer. The recording has no audio track.

The 96 Ink environment PNGs occupy 8.59 MiB before bundle processing. These include ninety original environment roles, four extra boss planes and the two new shrine states. Expanded to four bytes per texel, one depth set takes approximately 7.60 MiB in the hall, 7.75 MiB in the sanctuary, 4.80 MiB in Brass, 5.22 MiB in Grove, 4.72 MiB in Kiln or 4.57 MiB in the boss room. Framebuffers, actors, furniture and framework allocations add to those figures.

## First production studies

The sixteen paintings in `Plates` were generated with built-in ImageGen. The first used the original local nave as its layout reference. Subsequent paintings used that nave as a palette reference. The first-stage environments remain here as studies. Original cutout sheets, island, tarn, dyer and the detailed window still supply current artwork.

| Local master in Plates | Generation direction |
| --- | --- |
| nave.jpg | Repaint the medieval nave from its reference in dry-brushed slate and celadon. Use a 2:1 side elevation with spiral stairs at the edges and an airy rose centered at 50% across, 41% down. Leave the lower third clear for furniture. |
| grove.jpg | Stage a great nasturtium to the upper left over tiny glasshouse domes, an illuminated valley and a serpentine river. Use a 7:5 view from inside the greenhouse with ochre petals and a distant blue dawn. |
| bellkeeper.jpg | Suspend an immense inverted flower-bell from a crane in a moonlit foundry. Leave the lower stage open and cast the crane and chains against the sky. Use honey-metal highlights against blue and coral chimneys. |
| conservatory.jpg | Paint a 2:1 greenhouse roost beneath broad violet leaves with a glass dome beyond, blue pools, slender iron and small hanging pod lamps. |
| brass.jpg | Compose a winding-house side elevation with a rough upper capstan, large flywheel to the right, hemp line to the left and factory roofs through the windows. |
| kiln.jpg | Paint a scorched brick glass-casting hall with a hanging ladle pouring a single molten thread at the left. Use lavender smoke and coral hearths with the middle bay in shadow. |
| tarn.jpg | Across a wide, quiet fir-lined tarn, lay in distant blue-green ranges, mist and broken clouds. Set the waterline three quarters down. Leave the sky open for the separate moon. |
| island.png | Isolate an entire small crooked castle on a rock island. Give it three spires, a moth rose, amber upper windows and a warm doorway low in the middle. Preserve alpha. |
| arrivalfronds.png | Draw a horizontal drooping willow, a separate fringe of reed and lily shapes, and a pale round moon as three isolated transparent cels. |
| crypt.jpg | Paint a 3:1 side elevation of a flooded three-arch undercroft beneath the top edge. Let water and piers catch little blue reflections. Continue dark slate through the edges. |
| dyer.jpg | Set a tailor’s lamp beside a cabinet of yarn, folded silk, brass bobbins and a bare counter for independently placed objects. |
| undercrofts.jpg | Produce three stacked side-on paintings beneath the playable floor. Brass gets drums and pulley wheels, Grove gets roots and a glasshouse over water, and Kiln gets coal and old iron grates. |
| joinery.png | Nine cutouts in three rows. Open threshold, open wicket, closed wicket. Wardrobe, ledger, armillary. Bracket lantern, daybed, memorial bell. |
| garden.png | Nine cutouts in three rows. Bluebells, trailing wall vine, five-lamp crown. Woven sleeping bower, rolled fabric, spinning table. Dew jar, moon standard, small handloom. |
| hardware.png | Nine cutouts in three rows. Mooring, empty lamp socket, lit lamp socket. Valve, open-spoked flywheel, nasturtium. Waypost, beacon, blue gateway. |
| sills.png | Paint three separate side-on ledges on alpha. Leave the upper contact edge continuous and level. Brass has etched wings, warm rivets and oxidized braces. Grove has limestone voussoirs, gold scroll brackets and trailing ivy. Kiln has a violet brick arch, a dark forged lip and copper rivets. |

