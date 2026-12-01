# Simulator motion review

## Flight across the tarn

[tarn-flight.mp4](tarn-flight.mp4) contains 6.51 seconds of the rendered opening on an iPhone 18 Pro simulator running iOS 27.0. The silent H.264 excerpt starts over the water as Loom enters the frame and ends as the island appears at the right. The simulator recorded the app's display. The clip has 396 video samples and occupies 2.54 MiB.

[Eight timed frames](flight-exposures.jpg) sample the exported movie from 4.000 through 4.583 seconds at 1/12-second intervals. The high wings hold for two samples, pass the body, cup below the coat and recover. Loom continues moving upwards and to the right across these holds. The scarf, torso, wings and antennae change together. His hand remains with the lantern. The small head and scarf read more clearly than the fine wing veins at this portrait scale.

The untrimmed simulator recording contained a 22.05-second interval between consecutive captured samples midway through the castle approach. The host was running simultaneous test jobs. This excerpt ends before that interval. It verifies this portion of the flight and supplies no device refresh-rate measurement.

## Inside display and touch controls

[The relay recording](duo-relay.mp4) contains 5.95 seconds of silent H.264 video and shows real XCTest finger events on the unfolded iPhone Duo simulator running iOS 27.2. A finger held the right movement region, slid across to the left region, then released. A second hold triggered Jump. A final tap triggered Rush. The run used the production control paths and the normal room 2 simulation with the debug fixture supplying its starting position.

[The filmed poses](duo-relay-exposures.jpg) show the feet reverse along the same sill, the knees tuck as Loom rises, the wings cup at the apex, and the character elongate with a drawn streak during the leftward Rush. Loom settles with his boots on the upper platform. The gold sill stays registered and the control symbols remain in place through the sequence.

[The input receipt](duo-touch-motion.json) reports Ink & Cel, a 951 × 669-point scene, 38 right-input samples and 20 left-input samples. It records one jump, one Rush and zero contacts remaining after release. Rush charge reached 0.00725 of its ready value. The movement test passed in 21.66 seconds, including launch and UI automation. The earlier iOS 27.0 phone attempt timed out obtaining the focused-app list before launch. The recording verifies the simulation input, pose selection and registration on the inside display. The exported clip includes a roughly 0.40-second sample gap before the direction change. Separate device timing reports cover render performance.

## The bell and the last spark

[The Bellkeeper encounter](bellkeeper.mp4) shows 8.4 seconds of the live room 6 encounter on the Duo simulator. The moving brass body lifts and tips before the projectiles cross the lower shelves. The large, hanging foundry bell behind it stays in the painted distance. Loom and the touch controls remain visible along the bottom. The silent recording begins after the room has loaded.

[The last spark](last-spark.mp4) follows the final heart in the Grove. The last light lifts from Loom’s folded body, the room dims, and the cloth summary settles with Play Again and Return Home visible. Eight sampled frames from the export cover the playable room, spark, fade and summary. The simulator held the last summary frame through the end of the excerpt.
