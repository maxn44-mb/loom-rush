# Entrance hall and shrine foundations

The previous build clustered three shrines to the right of the rose. The left shrine occupied the right half of the middle bay, and the lowest step of each shrine hung above the water. The revised hall has one lit well beneath each of the three central arches. Its two lowest steps overlap the new slate walkway. The thin lip passes in front of the piers, with a dark masonry face continuing below it. [Matched simulator views](shrine-gallery.jpg)

The original studio painting supplies the stair galleries, tall windows and two hanging pennants. Their paint is quieter around the active doorway and feet. The glass leaves still meet the original leadwork when they light. The dark central doorway and amber figure remain legible against the busier wall. In the new-castle state, the first pane and unlit shrines distinguish earned progress from the ambient gold in the painting. The full and partial restoration captures use the same doorway, floor and glass registration. [Frozen environment references](../../ArtDirection/References/Environments/stages.jpg) · [Original castle rendering](../InkCel/ink-hall.jpg)

## In-game checks

| View | Observation |
| --- | --- |
| Unfolded Duo, 2853 × 2007 | In the fully restored hall the three ember centres are approximately 25%, 50% and 74% across the display. Each sits on the centreline of its own painted arch. The side bays remain empty. The steps and the contact shadow touch the causeway in all three niches. |
| Compact landscape, 2622 × 1206 | The three bases remain visible between the thumb controls. The upper rose is partially cropped on this wide, short screen, as it was in the previous build. The reservoir retains the arch height and the open water below its path. Classic uses its own painted pier spacing. |
| Side-view dungeon, room 25 | The whole chamber keeps its large stone arch, single warm lantern and clear platform approaches. The former three suspended brackets under the deck give way to a single stone court. The same floor registration supports the Royal Gallery in room 7. The standing fixture in that room lights only the first shrine when the run has earned three rings. |

The comparison uses Debug Ink & Cel gameplay with the settled camera and matching progress. The full lobby uses 36 lights at 16 seconds in the restoration sequence. The early lobby uses one light at six seconds. The dungeon uses the room 25 fixture with 36 lights. New captures supplement the frozen baseline.

In the 5.8-second native recording, eleven leaves are already lit when the keeper returns. The last leaf completes the rose. The spark travels down and left. At 3.25 seconds it reaches the left well, which holds a steady amber core from 3.50 seconds. Its stone steps remain fixed. The other two wells stay cold through the end of the clip. The 1× playback review covers the centre, both ends of the transfer and the held result. [Shrine offering at gameplay speed](shrine-offering.mp4)

## Reviewed exports

The Ink & Cel family contains `cel_castle_nave`, `cel_depth_nave_sky`, `cel_depth_nave_distance`, `cel_depth_nave_structure`, `cel_depth_nave_decoration`, `cel_bridge_royal`, `cel_bridge_dungeons` and `cel_shrine_causeway`. The structure is registered against a 640 × 320 stage. The floor is a 640 × 64 transparent export shaded from the original slate and reservoir paintings. Both existing shrine states retain their shared pivot, outline and 120 × 150 canvas. [Local paint recipe](../../ArtSource/InkCel/hall_gallery.py) · [Stage registration](../../ArtSource/InkCel/Scenery.md)

**Pass, 30 November 2026.** Codex reviewed the rendered changes. `Tools/validate_art_direction.py --require-reviewed` passed for all eight IDs. The catalogue contained 218 Ink & Cel images at review, with valid multiplane registrations and 21 frozen reference signatures. [Registered family and review digests](../../ArtDirection/QualityChecks/asset-families.json)
