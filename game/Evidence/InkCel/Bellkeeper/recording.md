# Bellkeeper encounter

[Watch the scored encounter](encounter.mp4) or [inspect five held poses](encounter-poses.jpg).

The 11.38-second movie comes from the unfolded iPhone Duo simulator on iOS 27.2. The scene begins in room 6 with four hearts. The debug fixture leaves the entrance and first attack running through their ordinary simulation paths. At 3.2 combat seconds it places a travelling needle for the final hit. That hit registers at world coordinates (245.59, 167.90) after 4.017 combat seconds. The shift earns one boss victory and nine pollen before the workbench.

| Time in movie | Frame |
| ---: | --- |
| 0.00 s | The keeper wakes above the arena. The combat clock reads zero. |
| 2.69 s | The thumb controls appear and combat begins. |
| 7.61 s | The needle connects. The controls withdraw and the keeper bows. |
| 9.61 s | The shift bell and fireflies have faded. The controls return for the pollen sweep. |

The picture is a continuous simulator recording. The system recorder supplies video only. The soundtrack uses the shipped Ink & Cel overture, battle loop and release cue. Each starts at its visible framebuffer transition, cross-checked against the game's event trace. It is an edited score mix. The movie carries one video track and one audio track.

[The Duo UI run](duo-tests.json) passed both the cold-resume/skip check and the lethal-hit/workbench check using the isolated QA app identity. The first run with the production bundle identifier stopped on XCTest critical-process notifications. Its crash attachment reported that system crash logs were rate-limited.
