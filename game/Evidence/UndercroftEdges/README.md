# Painted edges beneath the Works bridges

**Pass · 30 November 2026.** Two layered paintings form the Brass, Grove and Kiln undercrofts. The rear service wash projects 110 world units beyond either end of the playable floor. Previously its opaque 540 × 160 world-unit rectangle cut straight across the scene below the reservoir in portrait and left two vertical edges in landscape. The nearer arcade also had abruptly cropped ends. In the corrected views, the distant landscape remains visible around the bridge, the three altar steps stand on their stone course and the walking lip still marks the true end of the stage. [Matched Grove views](comparison.jpg)

The correction uses the same painted pigments and the existing two textured sprites. The close arcade dissolves over its outer 24 world units and retains full opacity behind the three altar bases. The 810 × 240 texel service wash dissolves on all four exposed edges. In Classic Grove the exposed ends of the soil bank now follow two hand-drawn pixel contours. The roots remain attached beneath the walkway. Brass and Kiln use their own source paint. The dungeon uses separate registered masonry. [District and Classic comparisons](districts.jpg) · [Painted set recipe](../../ArtSource/InkCel/paint_set_dressing.py) · [Classic root drawing](../../App/Art/Tools/draw_room_art.py)

## Evidence in play

The matched simulator captures show the same room 4 fixture, seed 54, 36 returned lights, camera and device orientation. The portrait screen measures 402 × 874 points and the landscape screen 874 × 402. The dark outer line moved with the fixed service rectangle before the retake. Across the former bottom cut, the median of the largest per-channel 8-bit change fell from 39 to 2. Across the former left cut it fell from 25 to 1.5. Both comparisons use samples three framebuffer pixels either side of the registered edge, avoiding the character and touch controls.

The 4.04-second film plays the live corrected Grove at 1×. Loom runs right and jumps, the hills shift with him and the shrine course stays registered to the floor. The district screenshots show both glowing and unlit altar cores from the same 36-light fixture. The existing viewport test verified collision-to-paint registration and the touch bounds after rotation. [Crossing the Grove at gameplay speed](crossing.mp4)

## Review record

Codex compared the running rooms against the environment plates and the previously reviewed shrine bays. The warm ground lip, motif on the ring and three altar silhouettes stay readable. The new edges reveal the scene below where the opaque rectangle previously covered it. Those edges sit outside the opaque structural core. The square ends of the drawn stone walkway still serve as visible construction. [Frozen environment references](../../ArtDirection/References/Environments/stages.jpg) · [Earlier shrine placement review](../TestingLab/shrine-gallery.md)

The affected Ink & Cel IDs are `cel_bridge_brass`, `cel_bridge_grove`, `cel_bridge_kiln`, `cel_service_works_brass`, `cel_service_works_grove` and `cel_service_works_kiln`. The Classic export is `service_works_grove`. The art validator checks the exposed alpha boundaries, opacity at each grounded shrine and the Classic soil profile beyond the ends of the playable ground. The previous exports fail this check. The updated images pass the per-asset review gate.
