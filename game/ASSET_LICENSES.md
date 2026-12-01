# Asset origins and distribution notes

All game-specific visual assets and audio were created for Loom Rush. The project has no external sprite packs, music samples, downloaded fonts or third-party runtime dependencies.

The [App Store header](AppStore/Header/Loom-Rush-Header.png) combines the original Loom Rush wordmark with the five chapter guardians. The moonlit lake, castle island and willow foliage come from the game’s arrival paintings. [Wordmark](ArtSource/InkCel/PrintMasters/wordmark.webp) · [Bellkeeper](ArtSource/InkCel/Exposures/bellkeeper.png) · [Later guardians](ArtSource/InkCel/JourneyCast/) · [Scenery masters](ArtSource/InkCel/Plates/)

The watergate and waterlilies are original, locally bundled illustrations made for the castle arrival with OpenAI image generation. The studio island and threshold guided the pointed arch, the two lanterns and the moth keystone. The existing lake plants guided the waterlily study. The rear gallery and foreground jambs come from the same painting, with a hand-registered opening for independent motion. [Gate master](ArtSource/InkCel/Plates/watergate.png) · [Lily master](ArtSource/InkCel/Plates/waterlily.png) · [Registration](ArtSource/InkCel/register_watergate.py)

The main lobby reuses its original studio nave painting. Local registration masks separate the clear forest panes and hanging cloth. The shrine causeway samples slate from the same painted floor and stone from the existing crypt master. Both editions have registered exports. [Gallery art source](ArtSource/InkCel/hall_gallery.py) · [Production notes](ArtSource/InkCel/Scenery.md)

The five chapter windows use original leaded-glass drawings of a moth, crown, weather vane, cloud and sluice gate. Each drawing has thirteen illumination states in each edition. Five original struck-glass sounds were synthesized locally with a separate pitch and overtone for each window. [Glass drawings](ArtSource/InkCel/paint_chapter_glass.py) · [Chime score and synthesis](ArtSource/compose_glass.py)

The four later landings use original OpenAI-assisted architectural window paintings made for Loom Rush. Their twelve pane masks, thirteen illumination states, printed specimens and Classic reductions were registered locally against the project’s nave and earlier seals. The Lamp Works retains its painted moth rose. [Master paintings and registration](ArtSource/InkCel/ChapterWindows/README.md)

## The five-world journey

The six Lamp Works undercroft exports reuse the original Brass, Grove and Kiln district studies. Locally drawn alpha mattes carry their outer paint into the room behind the bridge. [Studio source and registration](ArtSource/InkCel/paint_set_dressing.py) · [Rendered comparisons](Evidence/UndercroftEdges/README.md)

The royal castle, roofs, clouds and dungeons use four original, reference-conditioned ImageGen paintings and a new sill atlas. The studio traced independent moving planes, extended the paint under cutouts and registered the walkable materials. Eight original enemy and guardian pose masters used the established cast as their visual reference. Registered strips supply Ink & Cel and reduced-palette Classic versions. All chapter masters and recipes live outside the application bundle. [Set sources](ArtSource/InkCel/JourneyPlates/README.md) · [Cast briefs and masters](ArtSource/InkCel/JourneyCast/)

The four later worlds each have an original eight-bar chamber theme and guardian variation, also arranged for the standard ensemble. The sixteen stereo AAC loops were synthesized locally from the project's instruments and authored note events. The Lamp Works retains its Clockglass and Bellkeeper scores. [Chapter score source](ArtSource/compose_journey.py) · [Original voices](ArtSource/compose.py)

## Ink & Cel

For build 9 the studio retook the six scenery paintings, designed a stone shrine with matched cold and lit states for both editions, and painted a new lamplighter portrait. The iOS app icon and its small circular launch-screen version use the same original reference-conditioned ImageGen portrait. The Bellkeeper’s entrance, battle and farewell use a new locally synthesized composition in two arrangements. [Scenery masters and registration](ArtSource/InkCel/Scenery.md) · [Portrait master](ArtSource/InkCel/PrintMasters/Loom-lantern-portrait.png) · [Icon and launch packaging](ArtSource/InkCel/package_portrait.py) · [Bellkeeper suite](ArtSource/InkCel/Bellkeeper-music.md)


The [development reference library](ArtDirection/README.md) uses the project's existing turnaround, registered cels, plate exports, local colour samples and real simulator captures. Its contact sheets, explanatory crops, swatches and timed reference are local editorial derivatives of the sources credited below. Individual reference notes identify each source and any resampling. The studio keeps this material outside the app bundle.

The alternate edition uses original AI-generated ink-and-gouache masters and locally authored drawings, mattes, registration, exposure sheets and audio synthesis. The model reference was the project's own moth, the castle and its existing gameplay objects. Neither a third-party game asset nor a sampled recording was used as a source.

| Material | Source |
| --- | --- |
| Rosehip silk, Verdigris wings and Aster lace | Local palette studies on the project's registered scarf and wing shapes, with an original four-loop thread knot. [Wardrobe drawings and recipe](ArtSource/InkCel/paint_wardrobe_dyes.py) |
| Loom, his three pilot palettes, wearable overlays, enemies, Bellkeeper, sparks and Rush drawings | Built-in image generation, locally registered master sheets and authored path drawings. The character model, reference exposures, prompt set and registration scripts are in [the studio directory](ArtSource/InkCel/). |
| Castle, restoration, districts, arena, tarn, undercrofts and scenery cutouts | Original generated paintings and isolated object sheets, depth mattes, inpainted underlayers and local set dressing. [Painting masters](ArtSource/InkCel/Plates/) |
| Printed title, fittings, illustrated journal, controls and overlays | Original generated print masters, project-authored symbols and paper treatments. [Interface source and prompts](ArtSource/InkCel/Interface.md) |
| Boss intertitle portrait | The built-in image generator used the project's newly drawn Bellkeeper as the reference for a transparent three-quarter portrait. The runtime cutout is registered and reduced to 320 pixels. [Portrait art](App/Art/RoomArt/cel_bell_portrait.png) |
| Optical finish | A stationary plum falloff with very fine seeded variation. [Finish generator](ArtSource/InkCel/finish.py) |
| Five chamber cues and seven alternative sound effects | Original note sequences, arrangements and synthesized voices. The local score generator reuses the project's additive instrument code. Music is encoded locally as AAC and short effects as PCM. [Score generator](ArtSource/InkCel/score.py) |

The app ships display-sized resources. The separate production masters, prompts and [art direction](ArtSource/InkCel/Direction.md) remain in the repository.

| Material | Origin and source |
| --- | --- |
| Original glasshouse illustration, `ArtSource/title-glasshouse.imageset/title-glasshouse.png` | Created for this project with the built-in OpenAI image generator. |
| Archived signal gantry posters in `ArtSource/SignalEdition` | Original landscape and portrait compositions created for Loom Rush with the built-in OpenAI image generator. The upright edition uses the landscape print as its reference. The JPEG masters are retained locally. |
| Archived lantern catalogue illustration, `ArtSource/SignalEdition/manual-lantern.imageset` | Original artwork generated for the Loom Rush manual, converted to a 660-pixel JPEG. |
| Archived upgrade engravings, launch mark and printed title | Original vector artwork drawn for this edition. The preceding edition used this sheet of fifteen fittings. |
| District ironwork, moorings and hand control symbols | Original local raster drawings for the expanded stage. |
| App icon, `App/Assets.xcassets/AppIcon.appiconset` | Opaque close crop of the archived signal gantry print. The first edition’s icon remains in `ArtSource/AppIcon.png`. |
| Brass, Grove and Kiln background plates, `App/Art/RoomArt/atrium-*.png` | Original pixel compositions drawn at 416 × 300 by `App/Art/Tools/paint_districts.py`. The same source draws the separate flywheel, contact shadow, dust and deflection artwork. |
| Pilots, enemies, boss, pickups, projectiles, vents, platforms, fixtures and additional room art in `App/Art/RoomArt` | Original pixel drawings generated by the project's raster authoring script at `App/Art/Tools/draw_room_art.py`. |
| Home gateway, winder, handloom, beacon, navigation signs and Loom Rush wordmark | Original project pixel drawings in `App/Art/Tools/paint_home.py`. The transparent 146 × 72 wordmark has an 1168 × 576 marketing export in `ArtSource/LoomRush-wordmark.png`. |
| Fitting illustrations, enamel hardware and workshop windows | Original local raster drawings in `App/Art/Tools/draw_fittings.py`. The rack and field journal share the same catalogue. |
| Brass, Grove and Kiln undercrofts | Original raster artwork from `App/Art/Tools/draw_room_art.py`, composed beneath the original district plates. The Classic Grove's projecting soil banks are cropped to hand-drawn root contours. |
| Recording lamp in the launch screen and journal notice | Generated for this project with the built-in OpenAI image generator, then cropped and indexed locally. The 49 × 57 transparent pixel master and nearest-neighbour renditions are in `App/Assets.xcassets/RecordLamp.imageset`. |
| Interface alphabet, glyphs, touch controls, effects and animations | Original pixel masks and drawing/animation code in `App/Interface` and `App/Play`. |
| “Clockglass” and “The Last Bell” | Original compositions and synthesized instruments rendered locally from `ArtSource/compose.py`. The two stereo loops ship in `App/Media/Audio`. |
| Castle exterior and night landscape, `castle_island.png` and `castle_tarn.png` | Original image-generator artwork commissioned for this sequence. The isolated castle and tarn sky/water plate were prepared as separate local game textures. |
| Willow, reeds and crescent moon | Original raster sprites drawn by `App/Art/Tools/paint_arrival.py`. The moving moth uses the existing pilot sheet. |
| Entrance hall, sanctuary and reservoir plates | Original built-in OpenAI image-generator artwork. The three separate studies from `App/Art/Tools/paint_castle.py` supplied the compositions. The nave uses the project’s exterior as an additional reference. The conservatory and reservoir use the nave. Production notes are in `ArtSource/MediaOrigins.md`. |
| Arcade threshold, wardrobe, armillary, ledger and side doors | The built-in OpenAI image generator produced the arcade threshold from the local threshold study, exterior and nave. A four-object sheet used the nave as a reference for the wardrobe, brass armillary, open ledger on its stand and barred oak wicket. The open wicket used the barred wicket and conservatory as references. Each local sprite preserves the generated transparency. |
| Castle lanterns, nest, memorial and flowers | Original raster drawings in `App/Art/Tools/paint_castle.py`. SpriteKit supplies the living lights, particles and restoration effects. |
| Firefly and twelve rose-window leaves | [paint_fireflies.py](App/Art/Tools/paint_fireflies.py) draws the two wing cels and traces each pane of the project's original nave painting. Dark and illuminated panes retain the original glass texture. |
| Tailor’s alcove, `castle_dyer.png` | Original background generated with the built-in OpenAI image generator using the project’s entrance hall as reference. [Generation prompt](ArtSource/MediaOrigins.md#the-tailors-alcove). |
| Wardrobe articles, wing and scarf animation sheets, swatches, velvet moth, flowering wall, lantern crown and woven bower | Original pixel art from [paint_atelier.py](App/Art/Tools/paint_atelier.py). Wearable sheets share the pilots’ animation registration. |
| Illustrated foldout, `guide_home_lights.png` | Original three-stage illumination generated with the built-in OpenAI image generator using the game’s nave as reference. [Generation prompt](ArtSource/MediaOrigins.md#the-three-illuminations). |
| Practice moth, guiding wisp, ribbon and ledger vellum | Original pixel drawings from [paint_field_guide.py](App/Art/Tools/paint_field_guide.py). |
| Farewell seed, wick, cloth and blazon | Original pixel drawings from [paint_farewell.py](App/Art/Tools/paint_farewell.py). SpriteKit animates their flight around the last light. |
| Living Depth district planes | Four registered layers per district exported in the original drawing order from [paint_districts.py](App/Art/Tools/paint_districts.py). The open sky, distant roofline, machine or glasshouse, and nearest ironwork or vegetation use the existing original artwork. |
| Living Depth castle windows, glass, banners and lanterns | Local derivatives of the original nave and conservatory plates. [separate_depth.py](App/Art/Tools/separate_depth.py) records the hand-traced window openings, extrapolates hidden scenery and verifies the neutral composite against each original painting. The opening sequence uses the existing separate castle, tarn, moon, willow and reed textures. |
| Returning spark and dyer’s bell | Original locally synthesized music and sound effects from [compose_farewell.py](ArtSource/compose_farewell.py) and [compose_dyer.py](ArtSource/compose_dyer.py). |
| Sanctuary shift bell and downstairs reply | Two original struck-metal tones synthesized by [compose_roost.py](ArtSource/compose_roost.py). The quieter bell has a longer room reflection. |
| Firefly courier and moth-window leaves | The two courier wing poses are original local pixel drawings. The twelve pane masks follow the leadwork on the existing nave painting and preserve its glass grain. [Firefly art source](App/Art/Tools/paint_fireflies.py) |
| “The Last Window” and “The Last Window in Bloom” | Original 30-second compositions synthesized locally from `ArtSource/compose_castle.py`. The arrangements share a phrase and loop point. The same script synthesizes the tarn drop and answering window chime. |
| Short gameplay and interface sounds | Original synthesized mono cues generated by `ArtSource/compose.py`. The Rush-ready cue pairs a short pluck and a glass note. All percussion uses seeded noise or oscillators. |

The app uses SwiftUI system fonts and requests built-in Apple interface symbols at runtime. Apple supplies those resources with the operating system. The developer tools, frameworks and platform resources remain subject to Apple's applicable terms. No font or symbol files are redistributed in the source tree.

The project includes no separate third-party content license or attribution obligation for these locally authored assets. Distribution remains the project owner's decision.
