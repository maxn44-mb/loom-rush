# Verification

## App Store candidate · 1.0 (16)

All 109 portable Debug tests and 103 portable Release tests passed. On an iPhone 18 Pro simulator, the [release-only launch test](UITests/ReleaseLabSmokeTests.swift) passed with QA arguments supplied. It checked the absence of the test register in the hall and pause menu, entered the normal round, docked it and resumed the same room. The in-game [support and privacy booklets](AppStore/Privacy-and-support.md) match the publicly served pages.

Xcode archived the arm64 Release and exported an App Store distribution IPA for `games.lumenworks.roomrush`. Strict code-signature verification passed on the unpacked IPA, its signed `get-task-allow` entitlement is false and its profile is app-specific. The executable passed a scan for ten test register, overlay and launch argument strings. The package contains no XCTest bundle. Both player information and privacy manifest bytes match the reviewed sources. The IPA SHA-256 is `30296234b01a7466b6c312a64dda06be254b3a97421c4360102306624b403095`.

Apple accepted the archive upload on 30 November 2026, processed build 16 and made it available to internal TestFlight. The version draft shows build 16 and the Fam group shows one invited tester. All 27 EU storefront rows were verified as Not Available, and the United Kingdom was verified as Available on App Release.

The private product-page draft contains 22 landscape feature screenshots. Media Manager showed four on the medium iPhone, six on the large iPhone, eight in the combined Duo gallery and four on the 13-inch iPad. The compositor preserves native screen proportions, including upright folded-cover images within a landscape canvas. Each export passed RGB, profile, dimension and pixel-rebuild checks. [Screenshot record](AppStore/Screenshots/README.md)

The physical Duo and conventional iPhone simulator each cleared Pendulum Yard with normal inputs. The game advanced into The Winding Hall and awarded one firefly. The physical Duo viewing copy preserves 10.27 seconds of continuous play. Each App Store cut includes a continuous 6.50-second passage through its own room change. Media Manager listed one uploaded preview in the medium iPhone gallery, inherited by the large iPhone gallery, and one in the shared Duo gallery. Both files have 897 progressive H.264 frames at 1920 × 886, 30 fps, and stereo 48 kHz AAC. [Preview record](AppStore/Preview/README.md)

The [header](AppStore/Header/Loom-Rush-Header.png) is an opaque 3840 × 1646 sRGB PNG. The wordmark and both flanking guardians fit within Apple’s central 1646 × 661 safe area. App Store Connect showed **1 of 1 Header Asset** in the English (UK) draft, and its iPhone and iPhone Duo previews rendered the centered title over the lake.

## World windows and the last firefly · build 15

A Release simulator run launched the public app, selected **One firefly short**, cleared the hunt, lit the third shrine, entered the Royal Castle and started room 7. The Dungeons rehearsal played the final dedication. Exiting and cold launching recovered the real wardrobe, spark balance and parked room. [Practice verification](Evidence/WorldGlass/last-firefly.md)

The five world menus were compared on the compact and unfolded viewports. Three fireflies landed on successive Royal panes during normal-speed playback. Each new wardrobe article was purchased, equipped and retained after relaunch. The compact test compared hall and round control geometry, and the movement checks exercised Active, Subtle, Off and Reduce Motion. [World fixtures](Evidence/WorldWindows/README.md) · [Wardrobe](Evidence/WorldGlass/wardrobe.md) · [Scenery and controls](Evidence/WorldGlass/controls-and-scenery.md)

CoreDevice confirmed the signed update from build 14 to 15 and launched it. Before first launch, both installed save files matched their pre-update copies. All 247 packaged Ink & Cel images matched the source pixels when decoded on the host. [Device verification](Evidence/WorldGlass/duo-update.json)

The final package suites passed 109 tests in Debug and 105 in Release. Art validation passed all 30 reviewed wardrobe and window exports, the 247-image catalogue and the 21 frozen reference fingerprints. All 60 distinct enabled UI cases passed across the simulator runs, including the 23-case compact and 18-case unfolded Duo regression groups. The four final display-setting and parallax checks passed. The fixed-platform check measures each landing in the room before applying the independent camera translation from a hit.

## Castle arrivals and shrine travel · build 14

CoreDevice confirmed the in-place update from 13 to 14 on the physical Duo and launched the signed Release app. Private before-and-after copies of both journals matched byte for byte before launch. [Device verification](Evidence/CastleRework/duo-update.json)

With one firefly left to earn, clearing the ordinary hunt in room 1 took Loom through the third dedication to the Royal Castle. A cold launch reopened the landing and its first round began at room 7. The same crossing passed after defeating the Bellkeeper. The equivalent Dungeons test completed the final dedication and reopened room 25. A separate guardian kill without enough lights returned to the Works. Ending a round settles sparks once. The portable tests cover all five guardian boundaries, all fifteen shrines, restored journals at a pending passage, and the empty window of a newly opened world. [Native progression tests](UITests/JourneyFlowTests.swift) · [Journal tests](Tests/RushSaveTests/FireflyJournalTests.swift)

The compact and unfolded captures show the new watergate, first-flight wordmark, three shrine footings and paired boot pulse. Native checks exercised the five menus, a practice purchase, cold restoration, and a real shop purchase. The art validator checked all 221 Ink & Cel images and 21 frozen visual references, including the three reviewed watergate and shoreline exports. All 221 images in the signed Release matched the source pixels under native decoding. [Arrival review](Evidence/CastleRework/arrival-review.md) · [Hall and boots](Evidence/CastleRework/hall-review.md) · [Practice menus](Evidence/CastleRework/world-menus.md) · [Fitting room and passage](Evidence/CastleRework/counter-and-passage.md)

The local packages passed all 107 Debug tests and all 103 Release tests. This includes save recovery, deferred firefly delivery and starting the next round in the world reached through its shrines. The Release simulator build also opened the rooftop main menu through the testing register, played room 13 and returned home. [Release smoke test](UITests/ReleaseLabSmokeTests.swift)

All 54 distinct enabled native UI cases passed across the simulator runs. The repeats wait for the room card to yield to the movement lesson, give the running simulation time to publish Rush readiness, and let XCTest scroll to a display setting before tapping it. The 18 Pro verified the saved depth and frame-rate selections after a cold launch. The unfolded Duo regression group passed all 13 of its cases. [Movement lesson](UITests/PhysicalControlTests.swift) · [Rush readiness](UITests/InkCelMovementTests.swift) · [Display persistence](UITests/LivingDepthTests.swift)

## Rounds, world path and encounters · 30 November 2026

CoreDevice confirmed the in-place update from build 12 to build 13 on Max’s physical Duo. The primary and backup journals matched byte for byte before first launch. CoreDevice then launched the signed Release app.

The Debug package passed all 72 mechanics and 34 save tests. The Release package passed 68 mechanics and 34 save tests. The Debug run validated 3,072 generated rooms. In 45 minutes of simulated player input the bot cleared 252 rooms, defeated 33 guardians and completed all five worlds four times. Targeted tests cover carrying a rider through a full cycle, jumping off, shutter loss and return, shelf placement, all three new rivals, Ash Bloom chain kills, Rush knockouts and a single charge for a five-spark redraw. Older shelves decode as fixed platforms.

All 52 distinct enabled native UI cases passed across the simulator runs. The initial 17e suite found two tests racing the shorter opening and one fixture still expecting the old redraw amount. All three passed again on the 17e and Studio Duo cover after the checks were updated. On the unfolded Duo, the title check passed after it measured the presenting window. A separate run of the Release build opened the castle, played room 13 and returned home through the practice register. [Opening and path checks](UITests/CastleTests.swift) · [Layout checks](UITests/AdaptiveLabelTests.swift) · [Rush knockout](UITests/InkCelMovementTests.swift) · [Release smoke test](UITests/ReleaseLabSmokeTests.swift)

The art-direction validator passed the 218-image catalogue and all 21 pinned reference fingerprints. The changes use existing paint. The AVFoundation audit decoded all 70 bundled audio files, including the 185 ms Rush-ready chime. [Castle and wardrobe](Evidence/RoundPolish/castle-review.md) · [Opening, title and platforms](Evidence/RoundPolish/arrival-and-platforms.md) · [Enemies and Ash Bloom](Evidence/RoundPolish/foes-and-embers.md) · [Combat feedback](Evidence/RoundPolish/combat-review.md)

## Gameplay and save repairs · build 12

- **Restart and rewards.** A native test reproduced losing the receipt when the first bank attempt failed during Restart. With the fix, the room-four receipt showed 12 pollen waiting, Play Again settled it and opened room one, and the wardrobe still held exactly 12 after terminating and relaunching. [Regression test](UITests/FarewellTests.swift)
- **Journal access.** A queued write hit a temporarily unreadable backup in a private test directory. Restoring access allowed a new checkpoint to survive reopening. A second writer’s newer save survived an older writer’s retry. Earlier build 3 and build 5 journals still opened. The file-permission test ran locally. [Save regressions](Tests/RushSaveTests/CabinetTests.swift)
- **Enemy cues and timing.** Four deterministic regressions cover the locked sentry shot, a Rooftop Hopper’s marked landing, the feet of summoned Royal Heralds and held movement as a guardian entrance ends at 30, 60 and 120 Hz. The room-16 comparison follows the same ordinary encounter at seed 54 on the unfolded Duo simulator. [Tests](Tests/RushCoreTests/CombatContinuityTests.swift) · [Same shelf before and after](Evidence/BugHunt/rooftop-warning.jpg) · [Game-speed recording](Evidence/BugHunt/rooftop-warning.mp4)
- **Portable coverage.** All 96 Debug tests and all 92 Release tests passed, including 3,072 generated rooms.
- **Castle and scenery.** In a short landscape hall the moth-window target started 27.8 points above the screen. The corrected view keeps the carved crown, lit leaves and touch target together. Tapping it at Accessibility Large opens the correct five-leaf progress entry. In the Works, matched game views show the hard rectangular edges beneath the bridges gone in portrait and landscape, with all three shrines still grounded. [Castle window](Evidence/BugHunt/hall-rose-framing.jpg) · [Bridge review and game-speed recording](Evidence/UndercroftEdges/README.md)
- **Native regression.** All 50 distinct enabled UI cases passed across the simulator runs. One 17 Pro run missed a large-text wardrobe tap. Both an isolated repeat on that simulator and the original three-test rotation sequence passed. A separate run lost the simulator accessibility service during the five-world listening test. The complete listening test passed on the 17e. [Case counts](Evidence/BugHunt/verification.json)
- **Duo installation.** CoreDevice confirmed an in-place update from build 10 to build 12. Both device journals matched their pre-install copies byte for byte. The signature verified and all 218 Ink & Cel images plus the changed Classic Grove image matched the source pixels after native decoding. All six named Ink & Cel exports passed visual review and the artwork validator. [Installation record](Evidence/BugHunt/duo-update.json)

## One-tap power-up picker · build 11

- **Reading the choices.** Matched captures compare the previous picker and the vellum sheet in room four at the same seed and progress on compact and unfolded simulators. The last accessibility-size retake puts the object beside its name, leaving a full-width line for the effect. At the largest size a player can scroll to the third fitting and equip it. [Compact portrait](Evidence/FittingPicker/portrait.jpg) · [Landscape and unfolded](Evidence/FittingPicker/wide.jpg) · [Largest text](Evidence/FittingPicker/accessibility.jpg)
- **Choosing under input.** A drag starting outside an offer left the room and its three choices untouched. Backgrounding and terminating the app, then reopening the shift, restored the same offers. After rotation, one tap on Shell Ward equipped rank one and opened room five. Instrumentation showed zero movement, jump or Rush inputs from that tap. Additional native cases covered reduced motion, the practice bench and the first guardian’s handoff to the Royal Castle. [Workbench interaction](UITests/WorkbenchInteractionTests.swift) · [Chapter progression](UITests/JourneyFlowTests.swift)
- **Native regression.** All 48 distinct enabled RoomRush UI cases passed across the simulators. An additional repeat on the unfolded Duo verified that a tap 4% below the top edge of the 44-point practice return target goes to the room register. [Suite results](Evidence/FittingPicker/verification.json) · [Actual selection at game speed](Evidence/FittingPicker/one-tap.mp4)
- **Core and packaging.** All 91 Debug and 87 Release package tests passed. The artist’s catalogue checks passed for 218 Ink & Cel runtime images and 21 frozen references. The final development-signed iOS Release is version 1.0 (11). Its existing vellum and specimen sheets in both editions matched the source pixels in native decoding.

## Testing lab, shrine foundations and firefly windows · build 10

- **Practice travel.** All thirty starting rooms were checked against their regular encounter and selected pilot. On compact and unfolded Duo simulators, the lab went directly to the Cloud Sea in room 19 and to the Sluice Keeper in room 30. A cold relaunch after the boss visit reopened the original parked room-three shift. [Register in the running game](Evidence/TestingLab/room-register.jpg) · [Navigation test](UITests/TestingLabTests.swift)
- **Shrine staging.** Matched early and restored hall captures, compact and unfolded layouts, and the room 25 dungeon show all three foundations meeting the floor. The recorded first offering crosses from the rose to the left well and lights it on arrival. [Still comparisons and review](Evidence/TestingLab/shrine-gallery.md) · [Flight at game speed](Evidence/TestingLab/shrine-offering.mp4)
- **Firefly audio.** The native test followed three individual arrivals with standard and reduced motion and opened each world's listening glass. AVFoundation decoded all 69 bundled clips. The mix rendered 51,200 stereo frames with a 0.449 peak. [Window test](UITests/FireflyWindowTests.swift) · [Audio audit](ArtSource/check_audio.swift)
- **Package tests.** All 91 Debug tests passed (59 mechanics, 32 save). All 87 Release tests passed (55 mechanics, 32 save). The extra Debug cases exercise test fixtures.
- **Artwork.** All thirteen named Ink & Cel exports passed the exact-file review gate. The catalogue contains 218 Ink & Cel images. The validator checked all ten glass strips and 21 frozen reference files, and all four negative validation probes passed. All 218 Ink & Cel PNGs in the signed app matched their source pixels after native decoding, and all 69 audio files matched byte for byte. [Glass review and motion](Evidence/ChapterGlass/README.md) · [Art review procedure](ArtDirection/QualityChecks/README.md)
- **Physical installation.** CoreDevice reported version 1.0 build 9 before installation and build 10 afterward. The primary and fallback device journals both opened with the new reader and matched byte for byte before the first launch attempt. The Duo was locked during that attempt. The signed follow-up moves the Cloud Sea ring one bay left of its lantern. The physical device disconnected before that separate placement adjustment could install. The verified app bundle is available locally at `Builds/TestingLabDuo/RoomRush.app`. [On-device results](Evidence/TestingLab/duo-update.json)
- **Native flow.** All 45 enabled Debug UI cases passed together on the compact simulator. The separate public Release test brought the total to 46 distinct passing cases. A normal Release launch with no test arguments opened the castle register, played the Rooftops in room 13, accepted a jump and returned through Pause to the register and hall. On the unfolded Duo, XCTest missed a synthetic keyboard press and could not inject its two-finger gesture. Both tests passed on the 18 Pro. [Per-case results](Evidence/TestingLab/native-tests.json) · [Public Release test and rooftop capture](Evidence/TestingLab/release-smoke.md)

## Five-world journey · 30 November 2026

The complete route runs from the Lamp Works through the royal galleries, rooftops and clouds to the dungeon guardian in room 30. [Ten gameplay captures](Evidence/Journey/five-worlds.jpg) · [Cast and set review](Evidence/Journey/README.md) · [Victory receipt](Evidence/Journey/final-receipt.jpg)

- **Simulation and journals.** All 88 Debug package tests passed, including save recovery before and after a boss release, preserving a legacy room, and banking the final receipt once. The 45-minute simulated input cohort cleared 255 rooms, defeated 26 guardians and completed three journeys through ordinary movement and attacks. The reachability sweep checked 3,072 rooms. [Journey tests](Tests/RushCoreTests/JourneyTests.swift)
- **Sound.** The local AVFoundation audit decoded all 64 sound files, including sixteen new chapter arrangements. Every loop met the seam and dynamics checks. Each of the eight new guardian arrangements left at least 1.27 dB between the quietest warning and loudest comparable music window at the ducked battle mix. Offline mixer peak was 0.449. [Audit](ArtSource/check_audio.swift)
- **Native flow.** All 43 RoomRush scheme UI tests passed on an iPhone 17e simulator running iOS 26.4. The three journey UI tests also passed on the iPhone 18 Pro simulator after the final artwork and farewell-facing corrections. They enter combat in each later arena, win the opening guardian, dock in the royal chapter, restore that chamber after relaunch, bank a dungeon victory and replay from room one. [Flow tests](UITests/JourneyFlowTests.swift)
- **Packaging.** The production iOS Release build succeeded with signing disabled. The catalogue includes 212 cel PNGs. Native Core Graphics decoding of both Debug simulator and Release device builds matched the 80 new packaged stage and actor PNGs against their source exports in premultiplied sRGB, including the retaken under-deck paintings. All sixteen new music files and three manifests matched byte for byte. Actor masters, studio movies and screenshots live outside the app target.

## The Bellkeeper and the shrine lights · build 9

The Debug package suite passed 81 tests and the Release suite passed 79. They cover saved art choices, player-driven scenery offsets, the Bellkeeper's entrance and fatal hit, a single reward after the farewell, and the timing and left-to-right order of shrine arrivals. The three-part boss score was decoded from the shipped files. Its overture lasts 2.60 seconds, the battle loop 31.20 seconds and the release 1.95 seconds. [Audio verification](Evidence/InkCel/Bellkeeper/audio-check.txt)

On the unfolded Duo simulator, a lethal hit released the keeper’s bell and the workbench credited one bell and nine pollen. The encounter film uses frames recorded in the game with the game’s music synchronized to the observed transitions. A separate continuous capture follows the twelfth firefly from the moth window to the first shrine. [Bellkeeper encounter](Evidence/InkCel/Bellkeeper/encounter.mp4) · [First shrine lighting](Evidence/InkCel/Release9/shrine-flight.mp4) · [Three rooms before and after the repaint](Evidence/InkCel/Release9/in-game-comparison.jpg)

Five unfolded Duo UI tests passed. They covered the skippable boss entrance across pause and cold resume, a lethal hit through to the workbench, the seven sampled stages of three shrine dedications, an Ink–Classic–Ink switch around a docked shift, and scenery registration after backgrounding an idle player. The tests used a separate QA app identity. [Encounter tests](Evidence/InkCel/Bellkeeper/duo-tests.json) · [Shrine and settings tests](Evidence/InkCel/Release9/shrine-and-settings-tests.json)

In eight-second samples on the unfolded 60 Hz simulator, the app's 95th-percentile update cost was 0.38 ms in the hall and 3.88 ms in the crowded Kiln. These samples measure SpriteKit callback and update work on a shared host. The physical Duo measurements later in this document belong to earlier builds. [Hall sample](Evidence/InkCel/Release9/ink-hall.json) · [Crowded Kiln sample](Evidence/InkCel/Release9/ink-stress.json)

The Duo simulator's folded outer display measured 466 × 678 points in portrait and 678 × 466 in landscape. The landscape cutout takes 84 points on one side. The title moved exactly 42 points to centre over the Bellkeeper, while the pause and skip controls stayed inside the usable glass. The narrower portrait title measured 241 points across and centred at x=233.17 on the 466-point display. The landscape title centred at x=339.17 on the 678-point display. [Before](Evidence/InkCel/Fold/landscape-boss-before.jpg) · [After](Evidence/InkCel/Fold/landscape-boss-after.jpg) · [Title registration](Evidence/InkCel/Fold/caption-shift.json) · [Portrait](Evidence/InkCel/Fold/portrait-boss-caption.jpg)

All three final folded-landscape tests and four final folded-portrait tests passed. They exercised HUD and station buttons, Accessibility Large text, the summary, boss-title placement, and real player movement. A held right pad shifted the distant painting while landing endpoints and touch regions stayed fixed. The same press left all five scenery planes still with Reduce Motion or background movement Off. At the early 0.90-second shrine bookmark, Reduce Motion showed the first shrine already lit and zero travelling lights. [Landscape bounds](Evidence/InkCel/Fold/landscape-geometry.json) · [Portrait bounds](Evidence/InkCel/Fold/portrait-geometry.json) · [Reduced-motion shrine](Evidence/InkCel/Release9/reduced-shrine.jpg) · [Captured state](Evidence/InkCel/Release9/reduced-shrine.json)

The RoomRush simulator test build and the arm64 device Release both built successfully. The uncompressed device app occupies about 47 MiB. On 30 November 2026, the signed Release from this verified snapshot updated Loom Rush in place on Max’s physical Duo. CoreDevice reported version 1.0 build 8 before installation and version 1.0 build 9 afterward. The primary and fallback save files each matched their pre-install copies byte for byte before launch. Gameplay and timing results above were measured on simulators.

The studio review includes the subdued hall tracery and Grove glasshouse, six matched paintings, the shrine silhouette on light and dark backgrounds and the recorded first offering. All 39 new or changed scenery exports passed the exact-file review check and the asset validator verified 21 reference fingerprints. [Scenery review and provenance](Evidence/InkCel/Release9/scenery-review.md)

On the original iPhone 17e Simulator runtime, the XCTest runner's accessibility initialization stalled before it launched a test. A clean 17e running iOS 27.0 completed the real lethal-hit sequence and five UI regressions covering the workbench, physical thumb input, Classic fallback, subtle scenery and rotation. [Initial runner result](Evidence/InkCel/Release9/compact-initial.json) · [In-game events](Evidence/InkCel/Release9/compact-engine.json) · [Compact regression results](Evidence/InkCel/Release9/compact-regression.json)

All **40 distinct default RoomRush UI tests in the build 9 release snapshot** passed across the folded Duo, unfolded Duo and clean 17e simulator runs. The compact runner missed two opening/sanctuary snapshots under load. Both unchanged tests passed on the folded display. XCTest's synthesized P and two-finger gestures missed their targets on the Duo and both passed on the 17e. The firefly cold-resume test now selects the actual room label by identifier, value and spoken text. It passed through a kill, cold launch and a second docking. The log index records each completed attempt. Later five-world development in the shared checkout has its own verification. [All 40 cases and retries](Evidence/InkCel/Release9/verified-ui.json) · [Opening and sanctuary repeats](Evidence/InkCel/Fold/castle-repeats.json) · [Firefly cold resume](Evidence/InkCel/Release9/firefly-cold-resume.json)

## Art direction foundation · 30 November 2026

The complete RoomRush scheme passed all 39 UI tests with zero failures on an iPhone 17e simulator running iOS 26.4. This was a fresh build with the concurrent shrine resources included. An earlier in-progress bundle omitted those resources and was superseded by the complete rebuild. Live coverage included actor registration, the playable castle, gesture-driven movement and depth, the fitting spread, enlarged labels, settings, farewell and retry. [XCTest result](Evidence/ArtDirection/compact-suite.json) · [Current compact gameplay and tutorial](Evidence/ArtDirection/compact-review.jpg) · [Current Ink & Cel settings](Evidence/ArtDirection/compact-settings.jpg)

The founding visual review used the clean turnaround, registered character and creature strips, sampled pigments, live-size scene compositions, and normal-speed simulator footage of tarn flight, a directional reversal and Rush, the Bellkeeper, and the last spark. The contact sheets distinguish source drawings, studio proofs and actual gameplay. The simulator app bundle was inspected for the studio reference files. It contained the runtime catalogue and no development reference sheets. [Reference library](ArtDirection/README.md) · [Review record and comparison command](ArtDirection/QualityChecks/Review.md)

Run `python3 Tools/validate_art_direction.py` in the art-authoring Python environment. Use `--require-reviewed` with the affected resource IDs before acceptance. Run `python3 -B ArtDirection/QualityChecks/test_validator.py` for the failure probes. The frozen reference library and its evidence have their own digests. A repaint can be tested in a candidate build without redefining those references. [Validation scope and registry](ArtDirection/QualityChecks/README.md)

At adoption, `swift test` passed 52 RushCore and 29 RushSave tests. The art audit passed all nine checks for the 172-image working catalogue and 21 frozen reference files, including named acceptance of Wick's breath reel. The four negative tests rejected an upscaled legacy sprite, a one-pixel registration shift, an altered reference and an established export with a stale or missing digest. During the separate scenery work, 37 changed exports and two new shrine images were identified for review. Individual acceptance checks rejected the changed nave and pending shrine. The comparison tool preserved source pixels in a paired screen proof and could pair a selected animation cell on two mattes.

## Ink & Cel

The portable suites passed **83 Debug tests and 82 Release tests**. The edition tests open old and unfamiliar settings, change styles around a docked daily journal, round-trip a purchased scarf, and advance both recovered worlds with identical jump, Rush and movement inputs. The asset audit checks every original PNG identifier and the dimensions of all 170 alternate images. The local audio audit decoded 44 files, rendered 51,200 stereo frames, and measured a mix peak of 0.391. [Save checks](Tests/RushSaveTests/ArtStyleTests.swift) · [Asset audit](ArtSource/InkCel/inventory.py) · [Audio audit](ArtSource/check_audio.swift)

### Physical Duo

CoreDevice confirmed that Release 1.0 (8) replaced build 7 in place under `games.lumenworks.roomrush`. The signed bundle contained all 170 Ink & Cel PNGs, each matching the tested release. Both on-device journals were backed up before installation and matched the read-back copies byte for byte. The new release’s save reader also verified the decoded profiles were equal.

These eight-second measurements follow one second of warm-up in a separately identified development-signed build with Swift optimizations and DEBUG instrumentation. The physical inner display measured 951 × 669 points and reported 120 Hz. Standard Living Depth received approximately 100 sensor samples per second. Callback intervals measure the monotonic arrival of SpriteKit updates. The update column excludes SpriteKit rendering, GPU execution and display presentation.

| Captured scene | Callbacks/s | p95 callback, ms | p95 update, ms | Peak footprint, MiB |
| --- | ---: | ---: | ---: | ---: |
| [Classic, restored hall](Evidence/InkCel/physical-hall-classic.json) | 116.68 | 8.57 | 0.154 | 278.5 |
| [Ink & Cel, Brass room 2](Evidence/InkCel/physical-room2-inkAndCel.json) | 118.99 | 8.38 | 0.129 | 262.2 |
| [Classic, room 23 stress](Evidence/InkCel/physical-stress-classic.json) | 119.99 | 8.38 | 0.486 | 205.5 |
| [Ink & Cel, room 23 stress](Evidence/InkCel/physical-stress-inkAndCel.json) | 119.99 | 8.52 | 0.641 | 219.6 |

Both stress runs reached 14 enemies, 96 shots and 64 pickups. The longest Ink & Cel stress interval was 11.24 ms. The second capture had already entered room 2 and includes a 75.02 ms interval. Only the stress rows form a matched A/B comparison. The samples preceded the final cosmetic pass on platforms and HUD. The profiling script checks room, style and fixture identity before accepting new samples. [Hardware measurement tool](Tools/measure_ink_cel_device.py)

The device locked before Instruments could launch its Display trace. The Ink & Cel measurements establish short-run callback cadence and app update cost. Sustained performance and actual frame presentations on the physical display remain unmeasured for this edition. [Display trace status](Evidence/InkCel/physical-display-status.json)

### Simulator and package

Four unfolded Duo UI tests passed. They switched art around a docked shift, cold-launched both settings, checked the missing-catalogue fallback, compared the coordinates of Loom, landings, controls and depth planes in three scenes, and exercised the castle, opening replay, fitting draft and retry. A separate touch test moved right, reversed, jumped and spent a Rush charge in a live relay room. [Duo test report](Evidence/InkCel/duo-flow.json) · [Touch input and world coordinates](Evidence/InkCel/duo-touch-motion.json)

The 60 Hz simulator recorded 49.65 callbacks/s in the painted hall and 28.20 in the stress room while other simulator jobs were running. Those samples describe the host under load. The first 6.51 seconds of the exported flight excerpt show Loom changing wing drawings as he crosses the tarn. The longer recording contains a gap and was excluded from motion assessment. [Simulator hall](Evidence/InkCel/ink-hall.json) · [Simulator stress](Evidence/InkCel/ink-stress.json) · [Flight and exposure notes](Evidence/InkCel/motion-review.md)

The arm64 Debug simulator bundle grew from 26.0 MiB at the checkpoint to 48.5 MiB with both art libraries. The device Release build succeeded and occupies about 47 MiB before distribution compression. Both editions are available offline. Production source sheets, model references and verification videos are outside the app bundle.

The 2,853 × 2,007 screenshots pair identical frozen gameplay fixtures. The comparison caught and corrected a draw-order change at the Classic sanctuary wicket. All 5,687,155 compared game pixels in each final Classic shot match the pre-experiment checkpoint. Only the operating system’s gesture bar and rounded corner were excluded. On the 11-inch iPad simulator, the wardrobe, journal, daily route, workbench and summary were inspected and the gallery test passed. Its daily route page received a second layout pass. [Three matched scenes](Evidence/InkCel/comparison.jpg) · [Pixel counts and masks](Evidence/InkCel/classic-comparison.json) · [iPad verification](Evidence/InkCel/iPad/stations.json) · [Daily layout comparison](Evidence/InkCel/iPad/daily-layout-review.jpg)

On the iPhone 17e simulator, 32 of the 33 existing scheme UI tests passed together. XCTest timed out taking an accessibility snapshot in the interrupted-arrival test. That test passed in 52.8 seconds when repeated on the same simulator with the final build. Together with the four edition tests and the dedicated movement test on the Duo, all 38 distinct scheme UI tests passed across these runs. [Full compact run](Evidence/InkCel/compact-suite.json) · [Interrupted-arrival repeat](Evidence/InkCel/compact-retry.json)

## The moth window · build 7

The local starting checkpoint is `a96205c`, the Living Depth build installed on the Duo. Build 7 keeps the same app identity and opens the previous journal. New firefly progress begins with the next room clear. A saved room, whether empty-handed or carrying upgrades, keeps its existing gameplay checkpoint.

### Tilt and touch controls

The native adapter reads the device axes from Core Motion’s rotation matrix. The response uses a 0.6° dead band and reaches full travel at 17°. Its two damping stages take 38 and 30 ms. Ground, actors and controls retain their gameplay coordinates. The nine-viewport art audit checked 6,480 combinations of tilt, camera position and layer depth. [Travel audit](Evidence/FireflyDepth/tilt-bounds.json)

At six degrees of simulated pitch on an 11-inch iPad, the moon behind the window moved 15 pixels vertically (previously 6). In the Grove the crescent moved 17–18 pixels while the hanging leaf moved 8 pixels in the opposite direction. The same hall captures place Loom at the same screen position throughout. [Window comparison](Evidence/FireflyDepth/tilt-ipad-window.jpg) · [Measured pixel travel](Evidence/FireflyDepth/tilt-ipad-pixels.json)

### Castle and workbench

In the hall, tap the painted moth window or inspect it from the ledger ledge. The glass records twelve fireflies per ring. On the first three rings the new light reveals a different inscription. In the sanctuary, inspect the nest or strike the recovered bell twice to hear a reply. The audio audit decoded all 32 local WAVs and rendered the six-voice mix at a peak of 0.391.

On the Duo simulator, holding the left thumb region brought up **Enter sanctuary** at the lower centre. The test visited the quilt, rang the bell twice and read its reply, returned to the window, and opened Settings. A second test walked through the entrance with a held thumb and confirmed the new shift started with no carried input. [Castle controls](Evidence/FireflyDepth/lower-hall-action.jpg) · [Answering bell](Evidence/FireflyDepth/sanctuary-bell.jpg) · [Window inscription](Evidence/FireflyDepth/window-inscription.jpg) · [Duo test results](Evidence/FireflyDepth/castle-controls.json)

On iPhone 18 Pro, one ordinary needle hit killed the last sentry and advanced Room 1 to Room 2. After termination and cold launch, the stained glass held one leaf. Resuming Room 2 and docking again preserved that count. [Firefly test results](Evidence/FireflyDepth/firefly-results.json)

A separate iPhone 18 Pro probe followed the departing sprite through two non-bench clears. On both the first and twelfth fireflies, the sprite was fully opaque halfway and travelled about 40 horizontal and 64 vertical world units before leaving the scene. At twelve, the first underbridge lamp came on during the flight. [Departure measurements](Evidence/FireflyDepth/courier-departures.json)

The iPhone 18 Pro simulator captures follow one courier from the doorway into the last leaf. When the next ring begins, the reservoir stays lit. On the compact iPhone 17e, the workbench checks covered selection, redraw and confirmation. [Six leaves](Evidence/FireflyDepth/partial-window.jpg) · [Incoming courier](Evidence/FireflyDepth/courier-approach.jpg) · [Twelfth leaf](Evidence/FireflyDepth/twelfth-leaf.jpg) · [Next ring](Evidence/FireflyDepth/undercroft-lit.jpg) · [Portrait bench](Evidence/FireflyDepth/bench-portrait.jpg)

The compact suite passed 32 of 33 UI tests, including room rewards, the workbench, five-way tilt, the stained-glass touch target and the sanctuary bell. The opening-cinematic test missed its 24-second screenshot during a host stall. On a separate run XCTest reached the flight bookmark and then failed to acquire the next screenshot. After that run, the simulator’s checksum-verified primary journal recorded the introduction as complete and the fallback contained its 18-second bookmark. The opening interruption and resume test passed. [Compact suite results](Evidence/FireflyDepth/compact-full.json)

### Installation on the physical Duo

Xcode signed the arm64 Release build with the original app identity. CoreDevice reported Loom Rush 1.0 (7) after an in-place update from build 6. Before and after installation, both the primary and fallback journal matched byte for byte. The production save reader also decoded the current Room 8 shift with Enhanced Living Depth. The comparison used the on-device journals before first launch. The isolated source used for the signed binary passed 81 Debug and 80 Release package tests.

## Living Depth and ProMotion

These measurements and tuning values describe build 6, starting at checkpoint `c4f65e2`. Settings → Living Depth controls the scenery travel. Standard uses 70% of the travel reserved in the artwork. Off, the in-game Reduce motion switch and the system Reduce Motion setting each suppress the motion input. Settings → Frame rate defaults to Automatic. The renderer reads the presenting window's screen limit and reduces its request for inactive scenes, Low Power Mode and elevated thermal conditions.

### Physical measurements

An isolated, development-signed build with Swift optimizations and Debug instrumentation ran on an unfolded physical Duo. The active window measured 951 × 669 points, the display reported a 120 Hz maximum, thermal state was nominal and Low Power Mode was off. Each row spans eight seconds of active rendering after one second of warmup. Standard used real Core Motion deliveries. The seeded stress fixture reached 14 enemies, 96 projectiles and 64 pickups.

| Run | Measured callbacks/s | p95 callback interval | Longest interval | p95 app update | Sensor deliveries/s |
| --- | ---: | ---: | ---: | ---: | ---: |
| [Stress · Off, first](Evidence/LivingDepth/physical-1-stress-off.json) | 118.99 | 8.377 ms | 74.062 ms | 0.520 ms | 0 |
| [Stress · Standard, first](Evidence/LivingDepth/physical-2-stress-standard.json) | 119.99 | 8.375 ms | 8.430 ms | 0.545 ms | 99.85 |
| [Stress · Standard, second](Evidence/LivingDepth/physical-3-stress-standard.json) | 119.99 | 8.383 ms | 8.442 ms | 0.541 ms | 99.85 |
| [Stress · Off, second](Evidence/LivingDepth/physical-4-stress-off.json) | 119.86 | 8.547 ms | 16.902 ms | 0.494 ms | 0 |
| [Restored hall · Standard](Evidence/LivingDepth/physical-5-hall-standard.json) | 119.99 | 8.391 ms | 12.629 ms | 0.115 ms | 99.86 |
| [Opening threshold · Standard, first](Evidence/LivingDepth/physical-threshold-refinement.json) | 119.99 | 8.381 ms | 8.438 ms | 0.054 ms | 99.87 |
| [Opening threshold · Standard, second](Evidence/LivingDepth/physical-threshold-refinement.json) | 119.74 | 8.379 ms | 24.975 ms | 0.054 ms | 99.87 |

Instruments recorded **116.30 displayed frames/s** with Standard and **116.01** with Off in matched one-minute stress captures. Discarding the first two seconds gave 116.45 and 116.41 respectively. Standard used live fused motion. The table summarizes game-attributed presentations on the physical inner display. [Standard trace measurements](Evidence/LivingDepth/physical-minute-stress.json) · [Off trace measurements](Evidence/LivingDepth/physical-minute-stress-off.json)

| Living Depth | Presented frames | Retained span | p95 interval | p99 interval | Longest interval |
| --- | ---: | ---: | ---: | ---: | ---: |
| Standard | 6,961 | 59.846 s | 8.339 ms | 16.668 ms | 50.004 ms |
| Off | 6,940 | 59.813 s | 8.338 ms | 16.668 ms | 66.672 ms |

The shorter Time Profiler and Display captures measured 119.99 displayed frames/s over 4.734 seconds with Standard and 117.55 displayed frames/s over 3.684 seconds with Off. A separate Game Performance trace measured p95 app-attributed GPU execution of 2.079 ms over 191 frames. The CPU update column above covers simulation, scene updates and tick handling. [Paired Display, GPU and Time Profiler measurements](Evidence/LivingDepth/physical-instruments.json)

The first opening-threshold profile recorded one 74.93 ms interval. Two repeats reproduced the high memory use of the expanding arch. A new viewport-sized mask draws the same two curves, bringing the end-of-crossing footprint from 320 MiB to 178 MiB in two matched runs. Three frozen physical display captures verified the pointed arch against the original transition. The earlier 74.93 ms hitch did not recur in either pair of repeats. [Initial threshold measurement](Evidence/LivingDepth/physical-6-arrival-standard.json) · [Before-and-after measurements and image comparison](Evidence/LivingDepth/physical-threshold-refinement.json)

The physical QA app used its own bundle and journal and was removed after profiling. A final device query confirmed the original game was still installed. Comfort at different holding angles, battery cost and performance after thermal soak still require longer hands-on sessions.

On the unfolded Duo simulator the display reported a 60 Hz limit. Two Standard runs with continuously varying simulated input each delivered 60.00 callbacks/s. The two Off runs delivered 60.00 and 59.25. The p95 callback interval was 16.72–16.73 ms across the four runs. These use monotonic callback arrival times. The earlier checkpoint sample used SpriteKit's supplied scene clock. [Off 1](Evidence/LivingDepth/stress-1-off.json) · [Standard 1](Evidence/LivingDepth/stress-2-standard.json) · [Standard 2](Evidence/LivingDepth/stress-3-standard.json) · [Off 2](Evidence/LivingDepth/stress-4-off.json)

### Registration, artwork and simulation

The native Duo simulator captured the same restored hall at [neutral](Evidence/LivingDepth/hall-neutral.jpg), [left](Evidence/LivingDepth/hall-left.jpg), [right](Evidence/LivingDepth/hall-right.jpg), [up](Evidence/LivingDepth/hall-up.jpg) and [down](Evidence/LivingDepth/hall-down.jpg). At full rightward input on Enhanced, the sky shifted 16.68 points right and the architectural plane shifted 6.21 points right. The nearest atmosphere shifted 8.92 points left. Across all five views Loom, landing endpoints, touch targets and control faces held the same coordinates. [Per-angle measurements](Evidence/LivingDepth/five-angles.json)

The same live simulator process continued through the 2853 × 2007 inner framebuffer, 1398 × 2034 cover, and reopened inner framebuffer. The viewport, arch, Loom and controls were visible in all three poses. The average absolute per-channel pixel difference between the initial and reopened inner captures was 0.00023 on a 0–255 scale with the same fixed tilt. [Cover](Evidence/LivingDepth/pose-cover.jpg) · [Reopened](Evidence/LivingDepth/pose-reopened.jpg) · [Continuous simulated tilt](Evidence/LivingDepth/hall-sweep.mp4)

The full RoomRush UI suite passed all 29 tests in one run on the iPhone 17e simulator, with zero failures or skips. It covered the original 23 scenarios plus the lab, saved selections, camera registration, sensor absence and foreground recovery. An earlier missed settings-menu tap led to direct selectable choices. On the Duo, switching to Settings and back verified release and reacquisition of motion ownership. The iPad passed all seven targeted checks, including changing the actual system Reduce Motion switch and restoring it. [Full compact run](Evidence/LivingDepth/compact-full-final.json) · [Duo checks](Evidence/LivingDepth/duo-checks.json) · [Duo app-switch check](Evidence/LivingDepth/duo-lifecycle.json) · [iPad checks](Evidence/LivingDepth/iPad/results.json)

After the cinematic mask, turnover calibration and tutorial timing refinements, the Duo passed another four checks covering the full first arrival and landing, the tutorial and ledger, the depth lab and all five viewing angles. [Final Duo checks](Evidence/LivingDepth/duo-final.json)

The compact-phone gallery shows [Brass](Evidence/LivingDepth/compact-brass.jpg), [Grove](Evidence/LivingDepth/compact-grove.jpg), [Kiln](Evidence/LivingDepth/compact-kiln.jpg), [Bellkeeper](Evidence/LivingDepth/compact-bellkeeper.jpg) and the [opening flight](Evidence/LivingDepth/compact-arrival.jpg) with the same maximum rightward input. [Capture conditions](Evidence/LivingDepth/compact-gallery.json)

The offline audit recomposed all five layered paintings and compared every RGBA channel with its original. All five matched exactly at neutral. Bounds checks covered nine viewport shapes and 6,480 combinations of travel, camera and inspection settings. [Artwork audit](Evidence/LivingDepth/artwork-check.json)

The portable suite passed 75 Debug tests and 74 Release tests. The additional Debug test verifies the seeded stress fixture. Tests cover calibration while reclining, noise and dead zones, sustained tilt, sensor gaps, a gradual 180° turnover, interface orientation, 60 Hz sensor input driving 120 Hz rendering, legacy settings and equivalent combat outcomes at fixed and varying display cadences.

The CPU stack sample of the loaded simulator room showed projectile simulation and actor sprite updates in the main-thread callback. The renderer now retains projectile and pickup animation cells, skips identical texture and size writes, and marks visible actors without rebuilding a set of their IDs each frame. Simulation keeps its 1/120-second step and authored animation timings. An unsigned arm64 Release device build succeeded, with the ProMotion opt-in in its built Info.plist and the lab, stress and sampler launch flags excluded.

### Reproduce the views and measurements

Open the RoomRush scheme. In the Debug Run action, add each launch argument as a separate entry. The `-qa` arguments use a separate journal. These combinations use the regular SpriteKit renderer.

| Purpose | Arguments |
| --- | --- |
| Interactive tuning in the restored hall | `-qa -fresh -living-castle -depth-lab` |
| Repeatable viewing angle | `-qa -fresh -living-castle -depth-still -depth-mode enhanced -depth-x -1 -depth-y 0` |
| Scripted arrival at a fixed time | `-qa -fresh -opening-at 12 -depth-still -depth-x 0.75` |
| Live callback timing during play | `-qa -fresh -room 23 -stress-room -frame-overlay` |
| Eight-second stress sample | `-qa -fresh -room 23 -stress-room -frame-sample -depth-mode standard -depth-sweep` |

The lab can switch between physical motion and two simulated axes, reset the neutral pose, change response and damping in seconds, isolate painted planes, adjust their travel and show the travel bounds. The performance overlay reports measured callbacks, mean and p95 interval, update work, estimated missed callback opportunities, measured sensor frequency, enemies, projectiles and effects. Simulated input has zero hardware deliveries. The normal game and the sampler both use SpriteKit's display loop. The Duo simulator verified the reset control and live frame timing. [Depth lab UI test](Evidence/LivingDepth/debug-lab.json)

The sensor adapter interpolates timestamped fused attitudes and retains a settled neutral during a held tilt. Turning the screen more than 105° away from that pose starts a new neutral acquisition. This keeps the travel direction stable through a full turnover. The angular dead band is 0.7°, full travel begins at 19°, and the filter defaults are 45 ms and 34 ms. This historical response model is available with `git show c3ba5db:Sources/RushCore/DepthResponse.swift`. Build 9 uses player position. [Movement response](Sources/RushCore/MovementParallax.swift) · [Scene compositions](App/Play/SceneryDepth.swift) · [Apple’s device-motion reference](https://developer.apple.com/documentation/coremotion/getting-processed-device-motion-data)

To repeat the paired benchmark, install the Debug app on a booted simulator, then run `python3 Tools/measure_depth.py <simulator-UDID> <output-directory>`. It runs Off, Standard, Standard, Off against the same seed and bounded stress encounter. Let each sample finish in the foreground. The raw JSON includes viewport, requested and reported display limit, actual callback intervals, memory samples, actor counts and scene-update wall time. The estimate of missed callbacks uses the requested cadence as a reference. The compositor can choose a lower cadence.

### Verify on the physical Duo

1. Select the connected Duo in Xcode and run RoomRush. Compare the same hall window at Off, Standard and Enhanced while seated and reclining. Hold a tilted pose for at least 30 seconds, roll the phone around its screen normal, and change orientation. Check for creeping, reversed travel, jitter and visible seams. With the device motionless, walk past the window and jump at the sanctuary arch.
2. Background and foreground the game at a new holding angle. Repeat on the cover and inner screen, including folding while the same room is active. Enable system Reduce Motion during play, then disable it. A fresh neutral should feel comfortable after each interruption. Inspect the active sensor cadence with `-qa -frame-overlay` in Debug.
3. For reproducible peak-load diagnostics, use the Debug stress and sample arguments above on the physical device. Compare Off and Standard with the same seed, then verify normal Release gameplay using **Product → Profile**. In Instruments, record **Time Profiler** with **Display**. On the built-in display track, select a steady interval of game-attributed presentations. Divide the number of intervals between those presentations by the seconds from the first to the last. **Game Performance** also exposes GPU work and compositor hitches. The **Stage update** Points of Interest interval identifies the app’s CPU update. Use the same route and viewport for each comparison.
4. On a display reporting 120 Hz, compare frame intervals with the **8.33 ms** budget and inspect the worst frames. Repeat after the device has warmed up and with Low Power Mode enabled. Record the active screen, thermal state and power setting. Pair a long run with an Energy or Power Profiler capture to evaluate battery cost. Apple's system controls the final presentation rate. [Apple’s ProMotion guide](https://developer.apple.com/documentation/quartzcore/optimizing-iphone-and-ipad-apps-to-support-promotion-displays)

For the minute-long comparison, use an optimized development build with the Debug fixtures. Start an empty Instruments template, add **Display** and **Core Animation FPS**, choose full deferred recording and record 60 seconds. Launch with `-qa -fresh -room 23 -stress-room -depth-mode standard`, then repeat with `off`. The Display track gives the intervals between game-attributed presentations for the full run.

## A spark remains · build 6

The starting checkpoint is `84bace7`. Verification used Xcode 27.2, the RoomRush scheme and the local Swift package.

### Test results

All 64 portable tests passed in both Debug and Release, including 3,072 generated room layouts. The full RoomRush UI suite passed all 23 scenarios on iPhone 18 Pro. On iPhone 17e, 18 regression scenarios passed, followed by three wardrobe, field guide and interface checks. Seven targeted scenarios passed on the unfolded Duo, and the field guide passed a further check after its final page-height adjustment. [iPhone 18 Pro](Evidence/Spark/iphone-tests.json) · [iPhone 17e regression](Evidence/Spark/compact-phone-tests.json) · [iPhone 17e shop and guide](Evidence/Spark/compact-shop-and-guide.json) · [Duo scenarios](Evidence/Spark/duo-tests.json) · [Duo field guide](Evidence/Spark/duo-field-guide.json)

### Final hit, replay and journal

The test fixture leaves Loom at one heart with a hostile shot crossing the room. Normal collision triggers the farewell. UI tests waited for its natural end, replayed directly into room one with four hearts, skipped a second farewell, terminated the app during another and checked the reopened purse. Unit tests exercised both journal generations, repeated settlement and competing writers. The version-four envelope reads earlier saves. A room-two relay written by the previous simulator executable reopened with the same run identifier, room and earned kill. [Build 5 journal fixture](Tests/RushSaveTests/Fixtures/build5-ongoing-relay.json)

The Duo movie shows the simulator frames from the incoming shot to the results. The exported clip adds the shipped farewell cue at the hit and holds the last frame for two seconds so the result can be read. AVFoundation decoded all 30 WAV files. Offline mixing of the existing boss track with six simultaneous effects peaked at 0.391. [Farewell recording](Evidence/Spark/returning-spark.mp4)

A simulated out-of-space error kept the pollen pending at the receipt. Double-tapping Play Again retried the write and started one run. After termination, the doorway resumed that run and the purse contained exactly the twelve pollen earned. [Run summary](Evidence/Spark/result.jpg)

### Wardrobe economy and castle

The existing public-input test player ran seeds 0–63 to the first workbench with Loom and no redraws. It collected six pollen in the opening hunt on all 64 seeds. At the first bench, 16 runs had 17 pollen and 48 had 19. The 3-pollen scarf is affordable after two ordinary foes’ drops. The most expensive furnishing costs 30 pollen. These are scripted earnings, and player results depend on which grains they collect and spend.

Tests cover insufficient funds, repeated purchases, free equip and removal, retained balances from older saves and a purchase with a docked daily run. Milestone tests exercise the first sanctuary latch, four- and eight-fitting restorations and the three-bell canopy. The practice world has its own health, pollen and fittings. The ledger can replay practice while a real run is docked.

Simulator tests walked, jumped and rushed through the paper target exercise, gathered its grains, rang the chime and selected a fitting. Relaunching partway through the lesson resumed the last instruction. Replaying and skipping the lesson from the ledger preserved the docked shift. [First-time foldout](Evidence/Spark/first-lesson.jpg) · [Practice target](Evidence/Spark/practice.jpg) · [Field guide](Evidence/Spark/field-guide.jpg)

The wardrobe test purchased the scarf and terrarium, changed equipment, relaunched, and visited the restored sanctuary before starting a run. The gallery shows the actual equipped pieces in all three locations. [Wardrobe](Evidence/Spark/wardrobe.jpg) · [Restored entrance hall](Evidence/Spark/restored-hall.jpg) · [Furnished nest](Evidence/Spark/sanctuary.jpg) · [Scarf in gameplay](Evidence/Spark/equipped.jpg)

### Unfolded Duo viewport

The presenting window measured 951 × 669 points. Comparing the 2853 × 2007 framebuffers from builds 5 and 6, the first solid heart pixel moved from x = 48 to x = 90, increasing the left margin from 16 to 30 points. The pause glyph occupied the same pixel bounding box. Viewport tests also check the safe bounds, full-window playfield, four independently reachable controls and visible landings. [Pixel measurements](Evidence/Spark/duo-hud.json) · [Gameplay capture](Evidence/Spark/duo-gameplay.jpg)

The restored hall delivered 480 SpriteKit callbacks over eight seconds at the requested 60 Hz in the Duo simulator. The 95th-percentile callback interval was 16.67 ms, with 0.42 ms of measured scene update work. [Frame sample](Evidence/Spark/restored-hall-timing.json)

### Physical-device checks

Build 6 compiled against the iOS device SDK with signing disabled. Haptic feel, speaker balance, 120 Hz presentation, hands-on VoiceOver, hardware controller responses and comfort at the unfolded hinge remain physical-device checks for this build.

## The Last Window · build 5

The checkpoint tag `castle-expansion-base-20261130` points to `699befe`. Xcode 27.2 compiled the simulator app and UI runner, and built the unsigned Release app for the iOS device SDK. All 52 portable tests passed. These include the v1 and build-3 journal migrations, checkpoint recovery, stale-writer protection, first-view bookmarking, five permanent restorations, and safe travel between both castle rooms. The arcade suite also exercised 3,072 generated rooms and the long combat simulation.

### Arrival and saved games

The UI cases run a fresh installation through the full cinematic and into live controls. They also exercise skipping, backgrounding and terminating during the first viewing, resuming from the saved time, and abandoning a replay while a shift is docked. A separate installation check copied the original build-3 cabinet fixture to the Duo simulator’s isolated QA directory. Loom appeared directly in the restored hall with “Resume · Room 1 · Pendulum Yard”. [Migrated journal on Duo](Evidence/Castle/Duo/legacy-return.jpg)

The sanctuary test first examines its locked arch, records a real run, returns to see its lantern, visits the nest, exits, cold-launches, and enters again. The fully restored fixture allows direct inspection of the bronze Bellkeeper memorial. The held-thumb regression enters a run by walking and checks that the new shift inherits no input.

### Sound and footage

AVFoundation decoded the 28 shipped WAV files. Each castle arrangement is a 30-second stereo loop at 22,050 Hz. The largest measured loop-edge discontinuity was below 0.0018. An offline mix of the existing boss music and six simultaneous cues peaked at 0.391.

The [opening recording](Evidence/Castle/arrival.mp4) contains 32.5 seconds from the first rendered valley frame to live controls on the unfolded Duo. The simulator recorded picture. The shipped music and environmental cues were aligned to the scene timeline in the export. [Tarn](Evidence/Castle/01-tarn.jpg) · [Flight](Evidence/Castle/02-flight.jpg) · [Castle reveal](Evidence/Castle/03-castle.jpg) · [Threshold](Evidence/Castle/04-threshold.jpg) · [Landing](Evidence/Castle/05-landing.jpg) · [Playable hall](Evidence/Castle/06-entrance-hall.jpg)

### Simulator coverage

The complete build-5 UI suite passed all 18 scenarios on iPhone 17e, including the Reduce Motion and Reduce Flashes replay check. Its hall filled 390 × 844 and 844 × 390 points. The iPhone 18 Pro integration run passed all 17 scenarios then in the scheme. The final iPad checks passed at 834 × 1210 and 1210 × 834 points. The inner Duo presented at 951 × 669 points for both orientation requests. All four native touch zones passed hit testing, and every landing remained onscreen at those sizes. [iPhone 17e results and captures](Evidence/Castle/iPhone) · [iPhone 18 Pro results](Evidence/Castle/iPhone-18-Pro-results.json) · [Duo results and captures](Evidence/Castle/Duo) · [iPad evidence](Evidence/Castle/iPad)

Folding the live restored hall onto the 1398 × 2034 cover and reopening it onto the 2853 × 2007 inner framebuffer kept the same app process, castle state and four control glyphs. [Pose check](Evidence/Castle/Duo/cover-check.json) · [Cover capture](Evidence/Castle/Duo/restored-hall-cover.jpg)

### Frame timing

With the other test simulators shut down, the unfolded Duo delivered 479 SpriteKit callbacks in eight seconds across the gate transition and 480 in the restored hall. Both 95th-percentile callback intervals were 16.67 ms at a requested 60 Hz. The longest transition interval was 33.33 ms. While other simulator tests were running, a separate transition sample recorded one 147 ms interval. These samples measure app callbacks and scene update work. [Doorway sample](Evidence/Castle/threshold-timing.json) · [Restored hall sample](Evidence/Castle/hall-timing.json) · [Concurrent sample](Evidence/Castle/threshold-concurrent.json)

Xcode signed the Release app with the same development team as build 4 and installed it in place on the paired physical iPhone Duo running iOS 27.3. The phone reported version 1.0 build 5, and CoreDevice confirmed a successful launch.

Physical Duo refresh, sustained power and thermal behavior, haptic response, speaker balance and hands-on VoiceOver remain device checks for build 5. Physical measurements below describe the earlier builds.

## Loom Rush build 4

The pre-redesign checkpoint is `bcf49db`. A clean checkout of it produced the comparison gallery and the legacy QA journal. Both versions used the same unfolded Duo simulator. [Screenshot comparison](Evidence/Loom/comparison.jpg)

### Physical Duo

An instrumented development build ran the room 23 Kiln encounter through the physical Duo’s active inner display at 951 × 669 points. After one second of warm-up, SpriteKit recorded 960 callbacks over 8.001 seconds at a requested 120 Hz. The 95th percentile callback interval was 8.334 ms, update work was 0.325 ms, and no interval exceeded 33.4 ms. The native hit test reached each of the four zones. Their common depth was 190.5 points and the emblems were 51 points square. The highest emblem began 29.9 points below the floor. These are application callback and update measurements. [Raw device sample](Evidence/Loom/physical-frame-sample.json)

The signed 1.0 build 4 was installed in place and launched with the existing application identifier and team. Its home displayed a resumable room-two shift, Lantern Gallery, on the 2853 × 2007 inner display. Hardware XCTest stopped at the system’s authentication prompt. Automated gestures reported below were exercised on simulators. [Physical release capture](Evidence/Loom/physical-duo.jpg)

### Save continuity and mechanics

All 37 optimized core tests and 10 optimized save tests passed. The room validator checked 3,072 generated rooms with 2,579 distinct layouts. Input tests covered three simultaneous fingers, opposing directions, movement slides, quick taps between simulation ticks, action rollover, cancellation and reuse of a completed touch’s identity before the next frame. The home tests used the normal game simulation to reach its doorway.

Build 3 created a completed room-six record, an unlocked Fern, disabled Music and a second active shift. Build 4 reopened the same on-disk journal, showed the old keeper as Loom and resumed that exact shift. Its clock advanced from 0.908 to 1.517 seconds. The room geometry, seed, run ID, preferences and complete history matched after saving again. The portable regression retains a copy of that QA fixture. [Native upgrade result](Evidence/Loom/legacy-save.json)

### Simulator display changes

During a single live relay the Duo simulator moved between its 466 × 678-point cover and its 951 × 669-point inner display. The player retained four hearts and the relay objective. The host P key paused and resumed the game on the inner display. The final closed-screen capture sees the same room at a later time. [Fold and keyboard observations](Evidence/Loom/Fold/geometry.json) · [Phone captures and hit-test geometry](Evidence/Loom/iPhone) · [iPad gallery](Evidence/Loom/iPad)

### Touches, rooms and overlays

The unfolded simulator’s gallery visited 14 screens. Holding the movement region away from its glyph carried Loom into the doorway. The new shift received zero held fingers, movement samples, Jump requests or Rush requests from that gesture. The live Rush test measured the spent charge and its return to ready, then played through the opening hunt into the relay. On iPad, a long press outside the rack left the room pixels unchanged and choosing one part advanced exactly one room. [Duo gallery](Evidence/Loom/Duo) · [iPad interaction results](Evidence/Loom/iPad/ui-results.json)

On the unfolded Duo the standard XCTest two-finger convenience gesture misaddressed the cover display. A separate simulator check delivered two overlapping native touch paths to the active inner panel. It observed two simultaneous fingers, 16 movement samples, one Jump and zero fingers left on release. XCTest’s synthetic P key also missed the inner panel. A focused host keyboard paused and resumed the actual game there. Conventional iPhone and iPad tests exercised the native two-finger gesture through XCTest’s standard interface. All twelve current iPhone scenarios passed across the full run and focused reruns. [Results by scenario](Evidence/Loom/verification.json) · [Two native contacts on the unfolded Duo](Evidence/Loom/Fold/multitouch.json)

A cold-start phone capture exposed an unpainted room behind the rack. Frozen scenes now redraw at 10 Hz while simulation stays paused. The final conventional iPhone and unfolded Duo regressions confirmed visible scenery at the outer margins, saved the three offered fittings, cold-launched the app, restored the same offers, rotated, and verified that choosing one fitting advanced to room five.

In the eight-second simulator sample, the 60 Hz inner display averaged 57.75 callbacks per second with five intervals over 33.4 ms. It shared the host with other running simulators. [Simulator capture](Evidence/Loom/simulator-frame-sample.json)

## Earlier signal gantry edition

- The original build and the redesigned build both ran on the same unfolded Duo simulator. Each gallery visited the title, pilot register, daily, journal, settings, a live relay, pause, the end confirmation, the parts bench and the post-defeat result. The new gallery also visited the tutorial, boss introduction, catalogue and populated records. [Original screens](Evidence/Interface/Before) · [Redesigned screens](Evidence/Interface/After)

- The production-signed app installed in place as version 1.0 build 3. Xcode confirmed its process launch. The physical Duo’s 2853 × 2007 inner display showed the title with Resume shift, Room 05, Ash Exchange. [Physical Duo](Evidence/Interface/physical-duo.jpg)

- A separate two-build test created a run with the previous executable, disabled Music, walked, saved and quit. The redesigned executable opened that same QA journal, showed Resume, retained the setting, continued the room, and saved it again. The simulation clock advanced from 1.475 to 2.833 seconds, with the same identifier, seed, room geometry, pilot, preferences and journal totals. All 39 portable tests passed, including the room validator’s 3,072 generated rooms. `Sources/RushCore` and `Sources/RushSave` match the pre-redesign checkpoint. [Journal verification](Evidence/Interface/upgrade-continuity.json)

### Screen geometry and input

The unfolded Duo's SpriteKit view matched the hosting window at 951 × 669 points, recovering 89 vertical points. The active stage uses a single points-per-world-unit scale. Native hit tests and rendered platform endpoints were checked on the phone and iPad in both orientations. All ten room-two landings fit. The four default touch targets measured 72 × 72 points on the tested sizes.

| Simulator | Portrait scene | Landscape scene | Interaction checks |
| --- | ---: | ---: | --- |
| iPhone 18 Pro | 402 × 874 | 874 × 402 | All eight UI tests passed, including input, saving, menus and the workbench. |
| iPad Pro 11-inch | 834 × 1210 | 1210 × 834 | The full gallery, portrait menus and both geometry checks passed. |
| Unfolded Duo | — | 951 × 669 | Seven of eight scheme tests passed. XCTest’s synthesized P key failed to pause on the inner screen. |

[Phone verification](Evidence/Interface/iPhone) · [iPad verification](Evidence/Interface/iPad) · [Duo test results](Evidence/Interface/duo-ui-results.json) · [Five screen comparisons](Evidence/Interface/comparison.jpg)

Host P on the focused Device Hub window paused and resumed the relay on the inner screen. The game was already paused before folding. Resuming on the cover and reopening the Duo retained the run ID, room, health, enemy and lamp counts. The simulation clock advanced throughout active play. The automated inner-screen P injection remains the one failing test. [Pose and host keyboard record](Evidence/Interface/DuoContinuity/continuity.json)

The simulator launch recording shows the printed lamp mark. Starting the app with a damaged primary file and a valid backup in the isolated QA directory displayed the journal recovery notice over the actual title. [Launch frame](Evidence/Interface/After/launch.png) · [Recovered journal](Evidence/Interface/After/journal-notice.png)

### Comparable room timing

Both measurements use the same room 23 Kiln fixture and seed, with one second of warm-up followed by eight seconds of SpriteKit callbacks on the unfolded Duo simulator. The in-app timer measures main-thread update work. GPU presentation latency, physical-device thermals and battery draw require separate hardware instrumentation.

| Measurement | Original | Redesigned |
| --- | ---: | ---: |
| Scene in points | 951 × 580 | 951 × 669 |
| Mean callbacks per second | 60.0 | 60.0 |
| Callbacks over 33.4 ms | 0 | 0 |
| 95th-percentile update time | 0.76 ms | 0.64 ms |
| Peak sampled memory | 22.8 MiB | 21.7 MiB |

[Original measurements](Evidence/Interface/Before/frame-sample.json) · [Redesigned measurements](Evidence/Interface/After/frame-sample.json)

## Arcade revision

Built with Xcode 27.2 for iOS 17 and later. The optimized simulator build launched on the 11-inch iPad Pro. The unsigned device archive contains an arm64 executable, its symbols, the new art and audio, and the privacy manifest. [Local device archive](Builds/RoomRush-Arcade.xcarchive)

### Gameplay and save checks

| Check | Result |
| --- | --- |
| Original opening against the revision | With identical idle input for 12 seconds on seeds 0–127, the original scored 173 kills and cleared eight rooms. The revision scored 60 kills and cleared zero rooms. The revised iPhone touch test cleared seed 0 by moving, rushing and jumping to the sentry and hopper. |
| Deterministic game and journal | All 39 XCTest cases passed in Debug and Release, including 30 simulation/input cases and nine journal cases. The suite covers Rush direction, recharge and cancellation, projectile ownership, stomp priority, safe room completion, exact boss telegraphs, and the workbench wallet and redraw. |
| Generation and progression | The validator played routes through 3,072 rooms with 2,579 distinct layouts. A 45-minute simulated session cleared 276 rooms, won 22 boss fights and restarted 32 times. Seed 0 cleared 11 rooms and defeated one Bellkeeper in 136 simulated seconds. |
| Earlier saves | A program built from the original commit `96ec575` wrote five checkpoints. The revision reopened the first room, a partially lit relay, a warden, a room-five draft and a boss already winding up a sweep. The old draft still offered its choices and advanced once. A hostile shot from the old save could be returned. |
| Art and audio | A clean rerun of the two local art scripts reproduced all 43 shipped stage images byte-for-byte. AVFoundation decoded 24 WAVs. The offline score and six-cue mix rendered 51,200 stereo frames, peaking at 0.391 full scale. |

### Simulator play

[Watch the 8.5-second first hunt](Evidence/arcade-hunt.mp4). The recording starts in a normal seeded room launched from the title. The player crosses the floor, uses Rush, jumps between ledges, and clears the hunt into a relay. The clip is a continuous simulator capture with no audio track. The [Bellkeeper](Evidence/arcade-bellkeeper.png) and [workbench](Evidence/arcade-workbench.png) captures use Debug encounter selection with the same renderer and interface as Release.

The workbench test verifies that spending once replaces all three displayed cards, disables the redraw and permits equipping a replacement. A first pass caught a stale SwiftUI view after the wallet had already been charged. The corrected flow passed in the simulator. The first room also now credits an early Rush observed before its tutorial prompt.

All six UI scenarios passed on iPhone 18 Pro. On the unfolded iPhone Duo, five passed, including physical touch coordinates, Rush recharge, the playable first-room clear, cold resume and workbench selection. The synthesized P-key pause test failed. An isolated diagnostic verified that the inner-display playfield had first-responder and key-window focus. XCTest addressed the correct display and process, but neither a native key command nor the raw UIKit handler received the key. The same synthetic check passed on iPhone. [Xcode test summaries](Evidence/arcade-ui-results.json)

An earlier iPhone run failed while checking the background state during a slow Settings launch. The system log confirmed that the game moved to the background. The final test verifies that Settings took the foreground and that returning to the game showed the pause menu. This passed alongside the cold save-and-resume check.

### Frame delivery

Each sample used an unfolded Duo, seed 54, room 23, one second of warm-up, eight seconds of SpriteKit callbacks and no player input. The simulator requested 60 Hz. The stage showed up to nine enemies. [Raw measurements](Evidence/arcade-frame-samples.json)

| Build | Callbacks/s | p95 interval | p99 interval | Longest interval | p95 stage update | Peak footprint |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Original | 60.00 | 16.67 ms | 16.67 ms | 16.67 ms | 0.74 ms | 22.05 MiB |
| Revised, first run | 58.13 | 16.67 ms | 22.06 ms | 127.94 ms | 0.38 ms | 26.27 MiB |
| Revised, repeat | 59.88 | 16.67 ms | 16.67 ms | 34.73 ms | 0.54 ms | 25.97 MiB |

The revised median callback interval was 16.67 ms in both runs. The isolated long interval and the roughly 4 MiB increase in sampled footprint remain relevant for device testing. These measurements cover simulator callbacks and CPU-side frame work. Hardware display timing, thermals, haptic feel and sustained power use still need a physical device.

### Reproduce

~~~sh
swift test
swift test -c release
swift ArtSource/check_audio.swift
xcodebuild -project RoomRush.xcodeproj -scheme RoomRush -showdestinations
xcodebuild -project RoomRush.xcodeproj -scheme RoomRush -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -parallel-testing-enabled NO test
~~~

Use an installed destination. To reproduce the frame sample, launch the Debug app with `-qa -fresh -room 23 -frame-sample`, leave it active for at least ten seconds, and read `Documents/FrameSample.json` from the app data container. The signed-device and distribution checks require the owner's signing identity.

<details>
<summary>Earlier build results and historical evidence</summary>

## Build

The project was built with Xcode 27.2 (27B52), Swift 6.4.2, and the iOS 27.2 simulator and device SDKs on an arm64 Mac. The deployment target is iOS 17. Both Debug and Release launched on the unfolded Duo simulator. The device Release configuration passed static analysis and archived with signing disabled. A local Xcode team and provisioning profile are needed for installation on a physical device.

## Deterministic simulation and persistence

Run `swift test -c release` from the repository root. The complete package suite contains 26 XCTest cases, with 17 covering the game and input, and nine covering the journal. All passed twice in Release. A Debug and a Release run with Address Sanitizer also passed. [Release output](Evidence/core-release.txt)

| Check | Observed result |
| --- | --- |
| Physical jump reachability | 3,072 seeded rooms, 2,579 distinct platform layouts, zero validation failures. The validator plays jumps using the movement integrator and checks spawn safety, overlap, lamp supports and target access. |
| Extended play | A bot drove normal gameplay input for 45 simulated minutes. It cleared 500 rooms, defeated 81 Bellkeepers and restarted three times. Repeating the run reproduced the counts. |
| Continuous seeded shift | Seed 15 reached 15 clears, 80 kills and two boss defeats before death in 107 simulated seconds. |
| Movement | Full and cut jumps, coyote time, buffered landing input, air jump limits, high-speed one-way collisions, bounds, reversals, and equivalent state at 30/60/120 Hz presentation. |
| Input | Independent finger ownership, duplicate contacts, direction changes, interrupted controls, and a tap released before the next simulation tick. |
| Combat | Stomp, shockwave/arc synergy, shields, death finalization, three-choice drafts, stacking caps, boss reinforcements, relay completion and warden escort retreat. |
| Journal | Save/resume round trip, atomic generation replacement, backup recovery, ordered asynchronous writes, stale writers, unknown-version preservation, legacy migration and duplicate finalization. |
| Stress | 2,500 60 Hz model advances continuously loaded with 14 enemies, 96 projectiles and 64 grains. Across two optimized host runs the mean was 0.010–0.014 ms and the 99th percentile was 0.045–0.086 ms per advance. These measurements exclude SpriteKit, audio and the display. |
| Sound | All 16 WAVs decoded. An offline AVAudioEngine render mixed six overlapping cues with the boss score for 51,200 stereo frames. Measured peak was 0.391 full scale. The workshop score loops in 36.23 s, the boss score in 27.43 s. |

## Reproduce

```sh
swift test -c release
swift test -c release --sanitize address
xcodebuild -project RoomRush.xcodeproj -scheme RoomRush -showdestinations
xcodebuild -project RoomRush.xcodeproj -scheme RoomRush -destination 'platform=iOS Simulator,name=iPhone Duo,OS=27.2' -parallel-testing-enabled NO test
xcodebuild -project RoomRush.xcodeproj -scheme RoomRush -configuration Release -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO build
swift ArtSource/check_audio.swift
```

Select an installed destination listed by Xcode if the example runtime is unavailable. For the Duo simulator use Device Hub’s Open pose below the bezel. To capture its framebuffer, use `xcrun simctl io <udid> enumerate` to identify the active display, followed by `xcrun simctl io <udid> screenshot --display=<id> output.png`. This installation used display 3 for the open pose. The app itself uses view dimensions and safe areas.

## Physical-device acceptance

Device signing, distribution installation, long-session thermal behaviour, battery cost, hardware frame pacing, physical thumb ergonomics, Bluetooth gamepad reconnects, tactile strength, silent mode and real audio interruptions need hardware verification. This build ships local records and daily seeds. Online leaderboards and cloud sync are outside this edition.

## Simulator interaction and visual evidence

On the unfolded iPhone Duo simulator the presenting window measured 951 × 669 points. The active capture was 2853 × 2007 pixels. Four of five UI tests passed. These four exercised coordinate-based movement and jumping, pause, save and cold resume, background and foreground transitions, pilot selection, settings persistence, daily play, journal navigation, debrief, three-choice upgrade selection, Bellkeeper entry and rotation. [Duo test result](Evidence/duo-ui-tests.json)

The fifth test, `testKeyboardPausesAndResumesAnActiveRoom`, failed when XCTest synthesized P on the unfolded Duo. A repeat in a live relay room with Device Hub keyboard capture enabled also failed to open pause. In a separate manual check on that same inner display, pressing P on the Mac keyboard opened pause and pressing P again resumed the same room. A synthetic P pause/resume check also passed on the iPhone 18 Pro simulator. The cause of the Duo XCTest failure is unresolved.

The iPhone 18 Pro and 11-inch iPad Pro simulators each passed the coordinate-based touch and cold-resume tests. Portable input tests exercised simultaneous contacts and cancellation. The UI tests used individual synthesized touches. [Alternate-device test results](Evidence/alternate-ui-tests.json)

The following images are captures from the native app. The first-shift image came from ordinary touch-driven play. The boss and upgrade captures use deterministic Debug encounter selection and the same renderer used by Release.

- [Unfolded Duo title](Evidence/duo-title.png)
- [Unfolded Duo gameplay](Evidence/duo-gameplay.png)
- [Unfolded Duo upgrade bench](Evidence/duo-upgrades.png)
- [Unfolded Duo Bellkeeper](Evidence/duo-bellkeeper.png)
- [iPhone grove encounter](Evidence/iphone-grove.png) and [iPad bell chamber](Evidence/ipad-bellkeeper.png)
- [7.88-second iPhone gameplay recording](Evidence/roomrush-gameplay.mp4). The continuous simulator recording follows actual touch input. The original Clockglass score was added during export because the simulator recording had no audio track.

The local unsigned device archive is `Builds/RoomRush.xcarchive`. Its arm64 executable, symbols, bundled art, audio and privacy manifest are present. Team and signing identity are empty. Xcode’s Release Analyze action also succeeded.

## Rendering measurements

In a populated kiln chamber on the open Duo simulator, the Debug app delivered 480 SpriteKit update callbacks in eight seconds at its requested 60 Hz. The p95 callback interval was 16.67 ms and the sampled peak footprint was 22.39 MiB. The room peaked at nine enemies, seven shots and eleven effect nodes. This is a short simulator measurement. [Duo sample](Evidence/duo-render-sample.json)

A stack sample found controller discovery in the per-frame input path. The renderer now tracks connection and selection changes and prewarms small combat textures outside the frame update. Three final eight-second Debug samples on an 11-inch iPad Pro simulator delivered 57.37–59.62 SpriteKit callbacks/s at a requested 60 Hz. Their p95 interval was 16.67 ms, p99 ranged from 16.67 to 37.09 ms, and the longest interval was 169.47 ms. Peak sampled process footprint ranged from 23.77 to 26.25 MiB. The longer gaps warrant follow-up on hardware. [Full samples and profiling conditions](Evidence/ipad-render-samples.json)

To reproduce the sampler in Debug, launch with `-qa -fresh -room 23 -frame-sample` (or room 6 for the boss). Allow at least nine seconds of unpaused play and read `Documents/FrameSample.json` in the app’s data container. Sampling measures callback intervals, application update time and sampled memory. It excludes GPU presentation timing. [Release archive verification](Evidence/release-build.txt)

## Live Duo resizing

A running Pendulum Yard shift crossed from the open display to the cover and back through Device Hub’s pose controls. The saved run identifier stayed the same. The room, two remaining foes, four hearts and zero pollen persisted, the elapsed simulation time advanced from 20.02 to 40.05 seconds, and all three buttons repositioned. The app remained active during these pose changes. Separate background/foreground UI testing verified pause on deactivation. [Cover capture](Evidence/duo-folded.png) · [Reopened inner capture](Evidence/duo-reopened.png)

</details>
