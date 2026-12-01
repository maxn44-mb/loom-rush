# Build 9 scenery and shrine review

Codex, environment art review, 30 November 2026. Ink & Cel.

## Reference and comparison

The reference is the pinned rendered-stages sheet and its full-size build 8 originals. In the hall, the high rose, warm wicket and stone contact line establish the scale. In Grove, the outsized flower and river establish the district. In the foundry, the suspended house bell establishes the weight and scale of the live Bellkeeper. The relevant constitution sections are *Ink, colour and finish*, *Sets, depth and the journey*, *Effects* and *Anti-AI-slop rejection policy*. The pressure of the existing wooden and stone fittings and the palette library’s petrol, celadon, parchment and honey were the shrine references. [Pinned stage references](../../../ArtDirection/References/Environments/README.md) · [Pigments](../../../ArtDirection/Palettes/README.md) · [Constitution](../../../ARTWORK.md)

The comparison sheet places each pinned full game frame left and the final candidate right. Both are unfolded Duo landscape captures, 2853 × 2007, reduced at their original aspect ratio. The restored hall places Wick by the wardrobe, Grove uses the same platform and enemy layout, and the foundry uses the same boss shelves. The bell’s instantaneous pose and flame, small insects and operating-system clock vary. [Matched game views](scenery-matched-views.jpg)

## Findings

- **Entrance hall.** The first quiet retake left its rose hanging on three thin lines above an empty opening. It looked suspended too lightly for the glass’s weight. Two split mullions now seat on the sill, cradle the outer rose and rise to a pointed crown. Warm lead and a cooler shaded side separate the stone from the still brighter glass. The wardrobe, wicket, lamp, equipped moth and floor edge stay legible in the same view. The window is still the brightest feature when full, an intentional brief state before the transfer.
- **Grove.** The subdued first pass preserved the nasturtium and river but reduced the greenhouse to one small dome. The final far shore has a palm house with a lantern, structural ribs, a long low gallery and the first dome at its eastern end. The nearby hoppers, crawler shells and ledge lips retain sharper edges. The weakest view is the narrow portrait crop, where the far-right building may lie outside the frame. The oversized flower and broad leaf remain the primary district cues.
- **Sanctuary and the industrial rooms.** A broad folded canopy surrounds a quiet opening in the sanctuary. The winding house’s patinated wheel remains peripheral. The narrow pour touches its receiver in Kiln. The fixed foundry bell retreats into cool shadow at upper right, leaving room for the live skirt and clapper to lift against an open blue field. The older stills and current exposures were compared as neutral composites. [Six paintings](background-retakes.jpg)
- **Undercrofts and bridge.** Brass uses cold blank bays and a drum, Grove a dark botanical opening, Kiln a violet furnace bay. In the hall, the shrine row occupies the flooded arcade across from the controls. The integral stone steps, dark wing buttresses, crescent finial and amber well remain recognisable beside the move and Rush controls at cabinet size. The lit cup gains warm reflected colour locally. Inspection on pale and dark mattes showed identical alpha at the feet and wing extremities, with a continuous coloured edge. The tiny gold finial is the first ornament to disappear at small size. [Shrines and undercrofts](shrine-and-sill-review.jpg)
- **Transfer.** In the unbroken 2852 × 2006 build 9 game recording, eleven panes start lit. The final top-left pane is amber by 1.14 seconds. The full ring holds until approximately 1.74 seconds. The spark travels from its centre, crosses below the floor and reaches the left well by 3.75 seconds. The warm well holds by 3.91 seconds while the centre and right wells stay cool through the final frame. The 4.605-second file retains the original timing. Its 142 encoded intervals from release to steady well have a median of 16.7 ms and a maximum of 38.3 ms. The largest interval anywhere in the file is 158.3 ms, during the opening hold. Successive decoded frames, the actual last pane, all three receiving wells and their recorded timing were checked. The first provisional take had 208 ms gaps during transfer and was replaced. The movie is silent. [Continuous capture](shrine-flight.mp4) · [Four sampled frames](shrine-flight-stills.jpg)

With Reduce Motion enabled, the same hall shows the left well already warm at the early 0.90-second fixture time. The window has returned to its cool panes. In the matching frame report, room 0 has one credited shrine and one ring, zero flying couriers, no travelling shrine target and zero x/y offset on all five planes. This supplies the settled alternative for the two-state shrine artwork. [Reduced Motion capture](reduced-shrine.jpg) · [Recorded scene state](reduced-shrine.json)

## Scope of inspection

The integrated observations come from the unfolded Duo restored hall, Grove room 3, Bellkeeper frame and first-ring transfer. I also inspected the compact portrait hall, compact Grove, first lesson and the narrow landscape boss capture. Those compact hall and Grove images show the quiet paintings before the finishing pass on the mullions and palm house. The final sanctuary, Brass and Kiln were checked as exported stage composites. For each of the six sets I also inspected the registered layers at centre and at opposing test offsets of ±2 × ±1 logical units, weighted by the production depth coefficients. The protected rectangle remained fully opaque, with continuous horizons, the Grove petal attached, and the molten pour connected. This is an offline layer check. The recorded movement fixture and settled shrine are separate in-game checks. [Compact reference](../../ArtDirection/compact-review.jpg) · [Narrow boss](../Fold/landscape-boss-after.jpg) · [Opposing offsets](scenery-travel.jpg)

## Exports and construction

The accepted change set contains 39 runtime PNGs. The six scenes are nave, conservatory, Brass, Grove, Kiln and Bellkeeper. Their four roles are sky, distance, structure and decoration, each mounted at two texels per world unit. The castle source field is 1280 × 640, district fields are 832 × 600. The six flat exports cover the hall, sanctuary, crypt and three district atria. Three service paintings and three bridge surfaces supply the lower band. The remaining sheet contains the twelve individually registered window panes in cold and bright states. Both 120 × 150 shrine cels share a foot contact and well centre. The registered source owners, prompts, palette choices, geometry, detail measurements and current 8.59 MiB scenery footprint are recorded in the production notes. [Scenery provenance](../../../ArtSource/InkCel/Scenery.md) · [Registered dimensions](../../../App/Art/RoomArt/cel_inventory.json)

The 37 changed PNGs and two new shrine PNGs are enumerated below. Their accepted bytes are recorded separately from frozen reference fingerprints. The prior footage, establishing frames and founding model sheets remain available for comparison. [Review registry](../../../ArtDirection/QualityChecks/asset-families.json) · [Accepted export hashes](../../../ArtDirection/QualityChecks/reviewed-exports-sha256.json)

## Acceptance

All 39 listed Ink & Cel exports passed artistic review. The first quiet hall and Grove were revised after the in-game comparison. The corrected window supports, far greenhouse, two shrine states, undercrofts, and final first-ring sequence satisfy the construction and playfield hierarchy in the pinned references. The wider recording establishes timing for the first offering. The compact footage establishes the earlier crop and framing.

The art-authoring Python ran the following acceptance command successfully. It verified all 39 current digests, 172 catalogue entries, six registered depth sets, exposure and edition contracts, and 21 frozen references.

```sh
python3 Tools/validate_art_direction.py --require-reviewed cel_atrium-brass \
  cel_atrium-grove \
  cel_atrium-kiln \
  cel_bridge_brass \
  cel_bridge_grove \
  cel_bridge_kiln \
  cel_castle_conservatory \
  cel_castle_crypt \
  cel_castle_nave \
  cel_depth_bellkeeper_decoration \
  cel_depth_bellkeeper_distance \
  cel_depth_bellkeeper_sky \
  cel_depth_bellkeeper_structure \
  cel_depth_brass_decoration \
  cel_depth_brass_distance \
  cel_depth_brass_sky \
  cel_depth_brass_structure \
  cel_depth_conservatory_decoration \
  cel_depth_conservatory_distance \
  cel_depth_conservatory_sky \
  cel_depth_conservatory_structure \
  cel_depth_grove_decoration \
  cel_depth_grove_distance \
  cel_depth_grove_sky \
  cel_depth_grove_structure \
  cel_depth_kiln_decoration \
  cel_depth_kiln_distance \
  cel_depth_kiln_sky \
  cel_depth_kiln_structure \
  cel_depth_nave_decoration \
  cel_depth_nave_distance \
  cel_depth_nave_sky \
  cel_depth_nave_structure \
  cel_firefly_leaves \
  cel_service_works_brass \
  cel_service_works_grove \
  cel_service_works_kiln \
  cel_shrine_lit \
  cel_shrine_unlit
```
