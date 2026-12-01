# Ink & Cel · The lamp company

## Model and master drawings

The production reference is the existing eight-cell Wick strip. Loom wears a cap lamp and a separate hand lantern, a short work coat, a forked red scarf and small russet boots. His ivory face, paired feather antennae and the ring markings on his cream wings survive the change of medium. The front, three-quarter, profile and rear drawings appear together in [the turnaround](Loom-turnaround.jpg). [The acting sheet](Loom-expressions.png) and [air and impact sheet](Loom-flight.png) hold drawings from the actual runtime masters.

The original figure and its felt equipment informed a reference-conditioned ImageGen model sheet. Subsequent ImageGen passes used that model, including the generated sidelong gaze, brass cage and cap silhouette. The six factory creatures began as original Bézier blocking studies keyed to their Classic shapes. Painted retakes received their individual model studies and the shared Loom finish reference. The Bellkeeper uses the painted portrait reference shared with the journal. See [the full prompt set](Actor-prompts.json) and the original sheets in [Exposures](Exposures).

A neutral backing survived the first acting pass. The registration script uses the source alpha and neutral-paper chroma to remove it, retaining dark contour and cream fur. Cel registration separates whole connected figures and pins their soles or air pivots to a common transparent field. Individual wing regions and the neckerchief band follow each pose. Fern and Cinder use different coat and scarf pigments. Foxglove and Tarn Silk have independent transparent overlays, so both can be worn together. The upper-left key and values remain in the drawings when dyed.

## Exposure sheet

| Reel | Painted drawings | Use |
| --- | ---: | --- |
| Breath | 8 | Planted idle, intake, trailing wing and scarf, blink and reopening. Reduced Motion holds the alert drawing. |
| Parade | 12 | Four walk poses and eight sprint poses. Travel distance advances stride. |
| Flight | 12 | Crouch, toe-off, rise, apex, descent, two landings, cinematic wing cycle, Rush and braking. |
| Acting | 12 | Looking about, discovery, acceleration, turn, skid, fire, hurt, recovery, pollen inspection and celebration. |
| Evening | 12 | Sitting, sleep, waking, crossing the wicket, cinematic flight and the four-drawing farewell. |

The renderer samples position every display tick. A change of drawing has no authority over acceleration, collision, duration of a Rush or damage. Drawings for fire, recoil, collection, landing and recovery take their times from simulation events. The previous falling velocity distinguishes soft and hard landings. Long castle rests unfold into sitting and sleep. During the arrival, the wing cycle uses an uneven six-exposure beat at twelve exposures per second. During the existing farewell, the figure folds, kneels and settles while seed sprites leave the wick. The stage uses the normal retry and settlement paths.

| Creature | Paint master | Read |
| --- | ---: | --- |
| Crawler | 8 | Coral coiled carapace, planted feet and opposing rivet jaws. |
| Charger | 8 | Segmented copper armor, ivory nose horn, paw, charge and tuck. |
| Hopper | 8 | Articulated grasshopper legs distinguish coil from launch. |
| Sentry | 8 | Patinated tripod braces as its brass barrel extends. |
| Moth | 8 | Purple eyespot wings cup and sweep over the smaller teal body. |
| Bellkeeper | 12 | Heated clapper opposes the weight of its skirt. Closed eye, raised knuckles and an opening mouth distinguish aim, sweep and ring. A broad blink, wake, damage recoil and collapsed bell complete the performance. |

The sixteen-exposure creature strips contain holds and reuse attack or recovery drawings. The six-exposure menu strips share those drawings. Actual locked targets and lanes still draw from the simulation during wind-up.

## The Bellkeeper’s entrance and release

Each new sixth room opens with a 2.60-second held tableau. Loom looks up while the keeper wakes, lifts its arms and lowers them onto the first playable beat. Two incomplete gilt arcs echo the bell’s note. The shelves and actors keep their arena positions. Players can skip the entrance or pause and save the remaining time.

At a lethal hit, the keeper’s final position anchors a 1.95-second departure. The first drawing catches the recoil. The bell dips, crumples and gives up a little bronze shift bell on a willow loop. Seven small fireflies rise as the bronze fades. The shift bell is an original SpriteKit Bézier drawing in `BellkeeperCurtain.swift`. The game awards the kill at impact, then releases the existing pollen sweep before opening the workbench. Reduced Motion holds the figures and keeps the light close to the bell. Reduced Flashes softens the gold rim.

## Assets and regeneration

The actor family supplies every Classic pilot, creature, wearable, projectile, sign, glow, shadow and farewell image ID. It adds five performance strips per pilot and per dye, a sixteen-exposure strip per creature, plus four-exposure Rush strokes and landing puffs. The model sheets and full-size generated masters stay outside the application bundle.

With Python, Pillow and numpy available, run these authoring scripts in order from this directory.

1. `register_exposures.py` extracts and registers five Loom reels, applies coat and silk pigments, and exports the eight-frame workshop poses.
2. `register_company.py` registers the painted enemies and boss into the gameplay and menu strips.
3. `paint_sparks.py` inks projectile effects, warning signs, pollen turns, Rush marks, landing dust, seeds and the farewell cloth.
4. `actor_sheets.py` typesets the turnaround and reference cards from the same drawings. `paint_company.py` can regenerate the earlier blocking studies separately.
5. `register_exposures.py --check` verifies the placed hero and dye cells, transparent gutters, and the expected count of distinct painted drawings in each actor strip. `inventory.py` audits the full installed catalogue.

An unpacked five-reel 144 × 148 character set occupies 4.55 MiB at four bytes per pixel. Equipped scarf and wing sets each add the same decoded upper bound. The artist PNGs for those two overlay sets are each under 0.25 MiB. Stage setup prepares the active pilot, equipped silk and the kinds listed in the room's spawn table. Additional reinforcement art can load when first seen. Held poses reuse existing subtextures. The 63 runtime actor/effect PNGs together occupy about 6.9 MiB before Xcode's resource processing.

Generated artwork and authored animation timing produced these cels. Fine brush grain, a moving scarf and some limb details vary between generated drawings. The sole registers, known costume regions, cadence and shot timing have explicit correction data. The model sheet includes an extraneous ornamental key at its margin; the production turnaround crops it out.
