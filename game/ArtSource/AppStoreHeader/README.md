# Loom Rush product page header

The [upload PNG](../../AppStore/Header/Loom-Rush-Header.png) places the game's illustrated title over the tarn at night. Five chapter guardians surround the moonlit island. The [compositor](build_header.py) builds this fixed illustration from existing studio masters.

## Production brief and review

| Studio brief field | Decision |
| --- | --- |
| Purpose | Introduce the five-guardian journey with a small, centered Loom Rush title. |
| Place | The App Store product page header. The setting is the tarn from the game's opening, with the castle, a single moon, willow and shoreline reeds. |
| Visual evidence | The guardian pose indices and all original image inputs appear below. The [canonical company](../../ArtDirection/References/Characters/README.md), [staged environments](../../ArtDirection/References/Environments/README.md) and [printed title direction](../../ArtDirection/References/Interface/README.md) establish the shapes and colours. |
| Applicable rules | Follow the character models, upper-left light, depth separation, printed title and acceptance sections of the [Ink & Cel constitution](../../ARTWORK.md). |
| Invariants | Preserve the title master’s ivory and honey lettering, open counters and antennal leaves. Each boss uses one whole registered exposure. The mountain, island roof, reflection and reeds follow the waterline. |
| Scale | A 3840 × 1646 landscape PNG. The title spans 18.4% of the canvas width and is centered on (1920, 823). Apple's art-safe rectangle begins at (1097, 493) and measures 1646 × 661. [Apple creative asset specifications](https://developer.apple.com/help/app-store-connect/reference/app-information/creative-assets-specifications/) |
| Behaviour | A single static image. The degree of haze and the scale of each whole guardian establish its depth. The castle and the two foreground guardians cast broken reflections in the lake. |
| Readability | The wordmark reads first. The Bellkeeper is to its lower left and Nimbus Weaver to its upper right. Their entire silhouettes and the two title lines fit within the central safe rectangle. The Gilt Regent, Vane Warden and Sluice Keeper fill the wider view. |
| Technical contract | Opaque, 8-bit-per-channel RGB PNG with the included sRGB profile. Compose sky and lake, moon, island and reflection, five guardians, foreground plants, then the wordmark. The source is outside the app target. |
| Acceptance | Passed on 1 December 2026 after checking the landscape thumbnail, the exact central safe crop and a narrower central portrait crop. The complete mark stays readable in all three. The staged header was also checked in App Store Connect’s iPhone and Duo previews. The revised island meets the lake and the two central guardians stay clear of the lettering. The exported PNG decoded at its target dimensions, and a separate build reproduced it byte for byte. |

## Source register

Cell numbers are zero-based, read across each row from the top left. The four later bosses use the studio’s [chapter cast definitions](../InkCel/JourneyCast/pose-orders.json).

| Subject | Source | Exposure |
| --- | --- | ---: |
| Bellkeeper | [Bellkeeper sheet](../InkCel/Exposures/bellkeeper.png), four columns and three rows | 9 |
| Gilt Regent | [Royal keeper sheet](../InkCel/JourneyCast/royal_keeper.png), four columns and two rows | 4 |
| Vane Warden | [Rooftops keeper sheet](../InkCel/JourneyCast/rooftops_keeper.png), four columns and two rows | 2 |
| Nimbus Weaver | [Cloud keeper sheet](../InkCel/JourneyCast/clouds_keeper.png), four columns and two rows | 1 |
| Sluice Keeper | [Dungeon keeper sheet](../InkCel/JourneyCast/dungeons_keeper.png), four columns and two rows | 5 |
| Sky, mountains and water | [Tarn painting](../InkCel/Plates/tarn.jpg) | Whole plate |
| Castle | [Island cutout](../InkCel/Plates/island.png) | Whole silhouette |
| Willow, reeds and moon | [Arrival foliage sheet](../InkCel/Plates/arrivalfronds.png) | Studio's three original objects |
| Title | [Two-line wordmark](../InkCel/PrintMasters/wordmark.webp) | Whole mark |

## Build

Run from the repository root with Python, Pillow and NumPy. The verified authoring environment used Pillow 13.0.0 and NumPy 2.3.5. Use an alternate output when checking the approved export.

```sh
python3 ArtSource/AppStoreHeader/build_header.py --output /tmp/Loom-Rush-Header-check.png --proof-dir /tmp/loom-header-proofs
shasum -a 256 AppStore/Header/Loom-Rush-Header.png /tmp/Loom-Rush-Header-check.png
```

The verified upload is 6,667,712 bytes. Its SHA-256 is `b45920fd7aa8271d65a1f33bed72ba8f51719657fb3991266119c53dfe8be9ab`.
