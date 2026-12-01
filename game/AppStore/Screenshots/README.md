# Loom Rush App Store screenshots

The set contains 22 landscape PNGs for the English (U.K.) listing. Upload the medium and large iPhone sets through their matching display options, the iPad set through its own option and the eight Duo images through the shared Duo gallery. The displayed gameplay comes from Loom Rush 1.0 build 16 in Ink & Cel. The headlines, supporting copy and illustrations sit on the surrounding bookcloth.

| Folder | App Store Connect display | Landscape pixels | Plates |
| --- | --- | ---: | ---: |
| `iPhone-Dynamic-Island-Medium` | iPhone with Dynamic Island, medium | 2622 × 1206 | 4 |
| `iPhone-Dynamic-Island-Large` | iPhone with Dynamic Island, large | 2868 × 1320 | 6 |
| `Duo-Inner` | iPhone Duo inner display | 2853 × 2007 | 4 |
| `Duo-Outer` | iPhone Duo outer display | 2034 × 1398 | 4 |
| `iPad-13-inch` | 13-inch iPad | 2752 × 2064 | 4 |

Preserve the numbered order for each standard iPhone display size and the iPad. Use the running order below for the shared Duo gallery. Apple permits explanatory overlays on images of the app in use. [Apple screenshot specifications](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications) · [Uploading and arranging screenshots](https://developer.apple.com/help/app-store-connect/manage-app-information/upload-app-previews-and-screenshots/) · [App Review Guidelines, section 2.3.3](https://developer.apple.com/app-store/review/guidelines/#accurate-metadata)

## Duo gallery order

| Position | Folder and filename | On the plate |
| ---: | --- | --- |
| 1 | `Duo-Inner/01-grove-hunt.png` | Jump, stomp and Rush on the expanded physical screen |
| 2 | `Duo-Inner/02-bellkeeper.png` | Deflect the Bellkeeper’s shots |
| 3 | `Duo-Outer/04-choose-a-power-up.png` | Select a fitting on the cover screen |
| 4 | `Duo-Outer/03-castle-landing.png` | Enter the watergate and explore the castle |
| 5 | `Duo-Outer/02-cloud-sea.png` | Compare the Lamp Works and Cloud Sea |
| 6 | `Duo-Inner/04-castle-landing.png` | Bring fireflies back to the castle window |
| 7 | `Duo-Outer/01-grove-hunt.png` | Jump through the Cloud Sea on the cover screen |
| 8 | `Duo-Inner/03-cloud-sea.png` | Cross the Cloud Sea on the expanded screen |

## Capture record

The game ran in the Release configuration on 30 November 2026 with Xcode 27.2. The capture installation used a separate bundle identifier and save data. An ordinary saved round was opened through the castle door. The capture driver used the player's buttons and checked for the absence of the Testing lab control. All native play views retain their full image, HUD and proportions.

- **iPhone medium.** The iPhone 17 simulator provided the native Grove jump and Bellkeeper. The Cloud Sea and returning fireflies are full-resolution stills from its retail recordings. The golden rose on the fourth plate was captured during the actual homecoming animation.
- **iPhone large.** The iPhone 18 Pro Max simulator provided the Grove, Vane Warden, Dye Room, Daily Round and Cloud Sea views. The full power-up rack is a still from this simulator’s gameplay recording.
- **Duo inner.** The Grove and Bellkeeper are direct captures of the illuminated inner display of a physical iPhone Duo. The expanded Duo simulator supplied the Cloud Sea and castle views.
- **Duo outer.** The folded Duo simulator presented the actual game upright in portrait on its active 1398 × 2034 cover. The landscape marketing plates present that native layout. The first plate gives one whole screen the available height. The remaining plates pair two whole screens. The watergate is a still from the same cover's opening sequence.
- **iPad.** The iPad Pro 13-inch (M5) simulator supplied the Bellkeeper and castle screenshots. The Cloud Sea and power-up views are full-resolution stills from the same simulator’s gameplay recordings.

## Rebuild

The [source captures](../../ArtSource/AppStoreScreenshots) retain the original native pictures, including the plain screenshots from the first set. The [composition script](../../Tools/build_store_screenshots.py) maps each output to its source capture, caption and illustrated specimen. Run the command below from the repository root on macOS with Pillow and LittleCMS installed.

```sh
python3 Tools/build_store_screenshots.py
```

The compositor uses the project's bookbinding, registered character exposures, cast models, castle and fittings. It sets Apple's New York typefaces in the captions. The screenshots are scaled uniformly, and color-managed source frames are converted to sRGB. The final PNGs have opaque RGB pixels and an embedded sRGB profile. The artwork and gameplay references are recorded in the [art direction](../../ARTWORK.md) and [asset provenance](../../ASSET_LICENSES.md).

## Visual and export checks

Reviewed the five galleries at full resolution and at listing thumbnail size. The figures use the project’s registered poses, fitted parts and scenery. The caption copy was checked against the movement, world, fitting, daily-round and homecoming rules. All 22 deliverables were decoded as landscape RGB PNGs, checked for the requested pixel dimensions and sRGB profile, and rebuilt against the saved source frames to compare visible pixels.
