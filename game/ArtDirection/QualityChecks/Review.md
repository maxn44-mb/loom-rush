# Artistic acceptance

Use one record per asset or coherent change set. Keep it in the change description or beside candidate evidence. Start the candidate locally. Accepted reference media stay in the reference library, separate from working captures. An automated success establishes objective properties only. The person or agent who inspected the comparisons must name what they actually saw.

## Compare like with like

1. Choose the closest pinned image or reel and state what it establishes. For character work compare the same view, occupied height, clothing, light direction and pivot. Keep the full transparent field visible. Look at both life size and a magnified detail. For a screen, match viewport, game state, equipped items, text size, finish, motion settings and orientation. For a room, match camera position and restoration state.
2. Make a contact sheet with the canonical reference on the left and the candidate on the right. Use equivalent camera and scale. For different-size *source* images, first register them on the same canvas at their intended **in-game** scale. Never silently stretch either side to fit. For a transparent cel, use light and dark mattes to find fringes and broken contours. Exact screenshots can be paired with the same tool. Keep the full source frames for inspection.
3. Play the actual animation at 1× in a test build. Inspect several repeats, transition into and out of the action, both facings, interruption on input, and the reduced-motion pose. Then step the suspect frame. Check the ground pin, eye spacing, grip, wing roots and wearables. Record timestamps. A static atlas does not pass this gate.
4. Run the integrated game for a UI, environment or effect. Inspect a compact and a materially different wide or tall viewport, enlarged text for reading surfaces, and reduced settings for animated or flashing cues. Move, jump and Rush through the shot lane, pause, reverse and inspect extreme parallax and screen edges. For a changed restoration, view the before, intermediate and earned state. Capture the actual normal-speed interaction or settled screen. Record the simulator/device and any limits of the evidence.
5. Run the [catalogue and reference checks](README.md). Resolve any failure affecting the change. Record unrelated in-flight failures explicitly. For new resources record the creation method, source, exposure or layer definitions and rights in the registry/provenance.

### Make a comparison sheet

Run with Python and Pillow. This example uses two identically sized registered flight strips and selects the same zero-based cell from both. Replace the candidate path with a local export. Omit the last two flags for a screenshot. Write the sheet under your review/evidence directory.

```sh
python3 Tools/compare_art_candidates.py \
  App/Art/RoomArt/cel_motion_wick_flight.png path/to/candidate-flight.png \
  /tmp/loom-flight-review.png --cells 12 --frame 7
```

### Decide

| Question | Evidence that answers it |
| --- | --- |
| Would this pass as work from the same studio? Is this still the character? | Match the four-view model and nearest exposure. Identify the defining mass, face, attachments, proportions, outline and acting choice in the candidate. |
| Do colour, line and light belong here? | Name the matched swatches, outer/interior pen weights, key light and any local source. Inspect dark and light edges after export. |
| Does the image work in play and at its true size? | Identify the first-read actor, threat, action or verb during actual movement and against the busiest state. Check the item in a scene and on a shelf if it appears in both. |
| Is anything incoherent or recognisably generated? | Look at joint counts, grip, repeated shapes, lettering, physical attachments, architecture, highlights, texture changes and seams. Review the weakest cell or corner. |
| Does the asset earn its detail and serve the game? | State the information, performance or feeling lost if it were removed. For any competing decorative mark, try a simpler version beside it. |
| Would the art director accept it in the final game? | State an evidence-backed artistic judgement, the disposition and any specific limitation. Effort spent and generator quality scores have no bearing. |

**Review record**

```text
Asset IDs / artistic mode / purpose
Reference filenames and landmarks / applicable constitution sections
Candidate master or recipe / runtime export and sampling size
Comparison sheet / rendered still or 1× sequence with timestamps
Build, fixture, viewport, settings and limitations
Technical validation command and result
Artistic observations, including the weakest view
Decision (pass / revise / reject), reviewer and date
Retake action and follow-up evidence if applicable
```

A failure on identity, gameplay readability, construction, timing, generated artefacts or technical registration requires a retake or rejection. A visual change gets accepted only after the corrected version passes the same comparison. Record the dated decision and reviewed export digest using the [registry procedure](README.md). Run `python3 Tools/validate_art_direction.py --require-reviewed ID` with the actual affected IDs before acceptance. A routine catalogue pass permits work in progress and reports outstanding candidates.

An ordinary acceptance does not advance the canonical baseline. For a baseline change, retain the prior version, obtain explicit owner approval, record what changed and why in [ARTWORK.md](../../ARTWORK.md), then review the specific new reference digest. Never regenerate the reference set as part of an ordinary test or export.
