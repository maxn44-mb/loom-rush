# Checking artwork before acceptance

Read [ARTWORK.md](../../ARTWORK.md) before starting. Use [the visual review](Review.md) to judge the candidate alongside the closest approved drawing, in motion if applicable, and in the game. Run these checks from the project root with the studio Python environment (Python 3.9+ with Pillow 9.1+ and NumPy).

```sh
python3 Tools/validate_art_direction.py
```

This command reads source and packaged assets and exits nonzero on a failed contract. It invokes `inventory.py --check` and `register_exposures.py --check`. Running either authoring tool *without* `--check` writes resources. Keep proposed comparison captures outside `ArtDirection/References`, `ArtDirection/Palettes` and the named evidence baselines until accepted.

| Check | What a failure means |
| --- | --- |
| Catalogue and registry | A cel PNG is missing, empty, oversize or corrupt, differs in size from `cel_inventory.json`, lacks a review family, or has multiple assignments. A family reference or source path is missing. The installed inventory already checks that shared unprefixed PNG IDs resolve in Ink & Cel. New Ink & Cel IDs can stand alone. |
| Edition and name lookup | A fixed resource name passed directly to `WorksSprite`, `WorksArt.cell`, or a `RoomSprites.shared` / `art` image or frame call does not resolve in the cel catalogue. A cel PNG contains the same RGBA pixels as the corresponding legacy PNG, including nearest-neighbour enlargement. Indirect Swift expressions and stylistic imitations still need rendered review. |
| Actor strips | A body or dye reel lost its cell count, 144 × 148 registration field, transparent gutter, or distinct painted exposures. Coat pigments must share Wick’s alpha. Wing and scarf alpha must stay within the figure. The bounds of every planted breath end at y=143, exclusive, measured from the top with alpha >32. |
| Creature, UI and effect strips | An enemy sheet lost a drawing or its dimensions. The eight journey cast strips each need sixteen registered cells, clear background, opaque ink and distinct action drawings. Established creatures’ six menu exposures must match the start of its stage strip. Check geometry, transparent background and opaque marks for the control faces, UI marks, fifteen fitting specimens, Rush strokes and landing dust. The reviewer still verifies frame order, meaning and pacing. |
| Depth registration | The ten runtime settings need all four mounted painter planes at two texels per world unit. Registered crops fit the world canvas. The sky covers it fully and opaquely. Every nearer cutout includes both transparent and opaque pixels. Geometry alone cannot detect a broken arch or paint exposed behind a moving flower. Inspect the travel extremes on screen. |
| Frozen reference files | Missing, replaced or unregistered reference media fail the gate. The named full-size evidence captures and motion clips are pinned in place. Production painting pixels can evolve while these reference points remain available for side-by-side review. |
| Chapter glass | Each of the five printed windows in both editions needs thirteen different, registered drawings, with a clear one-pixel gutter around every cell. All thirteen must retain the same alpha silhouette as the empty window. Each cell measures 168 × 180 pixels in Ink & Cel and 42 × 45 in Classic. The four later landings have an additional 336 × 360 Ink & Cel strip. Each lighting step must visibly fill just the corresponding clockwise pane. |

## Asset register

[asset-families.json](asset-families.json) joins the existing [dimension inventory](../../App/Art/RoomArt/cel_inventory.json) by exact, case-sensitive image ID. Each ID belongs to one family with a purpose, visual reference, palette, source, method, motion notes and limitations. The initial status records what was established in the shipped edition. The constitution and each sheet’s annotations define which aspects serve as artistic references. A set can guide perspective and staging while its existing background busyness is being corrected.

For new or substantially changed artwork, record the review decision and evidence using the visual review form. Move the affected IDs into a family marked `pending` during review. Give the accepted group `review_status: reviewed` and add `review_record` with the repository-relative path to its dated review. Reserve `established` for the original survey. A family can hold one asset where its method, palette or limitations differ. Record creation and rights in [ASSET_LICENSES.md](../../ASSET_LICENSES.md). Update the installed inventory only when the actual image IDs or dimensions change. Preserve case in IDs such as `tarnSilk`. New cel PNGs use `cel_` followed by a descriptive lower-case family, then the subject where needed.

The general check tests the technical contracts and reports pending IDs and exports whose bytes have changed since their recorded review. This lets artists iterate on the live game while keeping the reviewed state distinguishable. For acceptance, name the changed IDs explicitly. This additional check fails on an unknown or pending ID, a missing review digest, or a PNG whose bytes differ from its reviewed export, even when its ID and dimensions match. A repack with identical pixels also changes the byte digest.

```sh
python3 Tools/validate_art_direction.py --require-reviewed cel_motion_wick_breath
```

[reviewed-exports-sha256.json](reviewed-exports-sha256.json) starts with the 170 PNGs from the founding survey. After a dated visual review, enter the digest of each accepted PNG from `shasum -a 256 App/Art/RoomArt/<ID>.png` and link its review record in the family register. Review hashes track the current accepted exports separately from the frozen visual baselines below.

## Baseline maintenance

[baseline-sha256.json](baseline-sha256.json) fixes the bytes of the reference media and named external evidence within this repository. A changed file fails even if it keeps the same name or dimensions. For a new accepted reference, retain the previous reference, use a distinct filename, record the reason and decision, and add the SHA-256 of that specific file by hand. A fundamental change needs the owner’s explicit approval and a constitution changelog entry. Use `shasum -a 256 path/to/file` to obtain the digest for an individually reviewed file. The validator has no update or blessing mode.

The failure probes run entirely in temporary directories. They substitute a nearest-upscaled legacy sprite, shift a coat by one texel, replace a frozen model sheet with an image of the same dimensions, and repaint an established PNG while retaining its ID and dimensions. The last probe checks both a stale and a missing review digest. Each case must be rejected.

```sh
python3 -B ArtDirection/QualityChecks/test_validator.py
```
