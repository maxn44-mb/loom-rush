# Loom Rush app previews

Both landscape films run **29.9 seconds**. Set each poster frame to **00:00.800**, with Loom flying toward the firefly. Both use the 1920 × 886 canvas accepted for the conventional iPhone and iPhone Duo previews. [Apple’s preview specifications](https://developer.apple.com/help/app-store-connect/reference/app-information/app-preview-specifications/)

| App Store Connect placement | Upload | Review |
| --- | --- | --- |
| Conventional iPhone | [Loom-Rush-iPhone.mp4](Loom-Rush-iPhone.mp4) | [Cut sheet](../../Evidence/AppStore/Preview/iPhone-contact.jpg) · [Poster](../../Evidence/AppStore/Preview/iPhone-poster.jpg) |
| iPhone Duo | [Loom-Rush-Duo.mp4](Loom-Rush-Duo.mp4) | [Cut sheet](../../Evidence/AppStore/Preview/Duo-contact.jpg) · [Poster](../../Evidence/AppStore/Preview/Duo-poster.jpg) |

## Playing the opening hunt

At **00:17.567**, Loom enters the final stretch of Pendulum Yard. The next **6.5 seconds** play continuously at game speed. Loom crosses the floor, rushes into range, jumps onto successive perches and clears the hunt. The game then introduces Room 2, The Winding Hall, and displays “A firefly flew home.”

We played the hunt independently on a physical open Duo and an iPhone 18 Pro Max simulator, with regular movement, jump and Rush inputs. Each started at the stock seed-zero room entrance with four hearts, three enemies, zero fittings and zero clears. Each save recorded three enemies defeated, six coins collected, one room cleared and one firefly earned. The hunt footage begins at 14.100 seconds in the Duo recording and 19.620 seconds in the conventional iPhone recording. The later castle scene shows a window reaching twelve earned lights. [Capture sources, edit decisions and results](../../Evidence/AppStore/Preview/capture-receipt.json)

## Edit

| Time | On screen |
| --- | --- |
| 00:00.000–00:02.000 | Loom follows a firefly toward the castle over the lake. |
| 00:02.000–00:06.500 | A running approach through Fern Ladder leads into a jump and a Rush. |
| 00:06.500–00:10.400 | A Cloud Sea jump cuts to the lamp workbench and its three real fittings. |
| 00:10.400–00:14.300 | A return to the Cloud Sea opens into a wider crossing. The Duo cut moves to the Royal Rooftops. |
| 00:14.300–00:17.567 | Loom evades the Vane Warden. The Bellkeeper opens and releases a volley. |
| 00:17.567–00:24.067 | The uninterrupted opening hunt advances into The Winding Hall. |
| 00:24.067–00:27.900 | The hall’s moth window lights and releases its glow toward the shrine. |
| 00:27.900–00:29.900 | The game’s illustrated title appears over Loom’s flight. |

All pictures come from version 1.0, retail build 16, in Ink & Cel. The conventional edit uses iPhone 17, 18 Pro and 18 Pro Max simulators. The Duo edit combines physical inner-display footage with native Duo inner-display simulator captures. The opening hunt, rooftop fight, Cloud Sea, Bellkeeper and title in the Duo film were recorded on hardware. Static editorial crops, alternating wide views and short captions guide attention through the action. The capture installation used a separate bundle identifier and save. [Apple’s preview guidance](https://developer.apple.com/app-store/app-previews/) · [App Review Guidelines, 2.3.4](https://developer.apple.com/app-store/review/guidelines/#accurate-metadata)

The soundtrack uses the game’s original chamber arrangement of *The Crooked Peal*. Its opening call, battle phrases and resolving bell cadence accompany cuts timed to its 6/8 bars. The game’s own jump, Rush, fitting, room and window cues are mixed against the score. [Composer’s notes](../../ArtSource/InkCel/Bellkeeper-music.md) · [Asset provenance](../../ASSET_LICENSES.md)

## Delivery verification

| Film | Video bitrate | Bytes | SHA-256 |
| --- | ---: | ---: | --- |
| Conventional iPhone | 10.83 Mb/s | 41,454,937 | `3351dfab0de31d7f182584c1a61ef08ff6f5e2b3d2ce23ab97aa8dcb622c2ae0` |
| iPhone Duo | 10.87 Mb/s | 41,610,514 | `77617f9a806afc50aca272ebfa1ea2d51fdd978bad3740748acdaaa60a9ca957` |

Each MP4 contains 897 progressive frames at constant 30 fps, H.264 High Profile Level 4.0, square pixels, an identity display transform and Rec. 709 color. Each has enabled stereo AAC at 48 kHz with a 256 kb/s encoding target. The final mix measures −16.6 LUFS integrated and −4.2 dBTP. Apple’s AVFoundation decoder verified upright frames and matching 29.900-second presentation durations for audio and video. FFmpeg decoded each full export at playback speed.
