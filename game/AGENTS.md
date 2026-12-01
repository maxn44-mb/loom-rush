# Loom Rush development

## Permanent visual direction

In every development session and context window, **read and follow [ARTWORK.md](ARTWORK.md) before creating, modifying, generating, reviewing or integrating any player-facing visual asset, animation, interface, environment or effect**. This includes visual changes made entirely in SwiftUI, SpriteKit, shaders, layout, camera, timing or export code. Open the linked canonical references for the subject at hand.

ARTWORK.md governs Ink & Cel and takes precedence over agent aesthetic preferences, generic design conventions, earlier studio notes and individual prompts. If a task conflicts with it, identify the exact conflict and obtain the project owner's explicit approval before making a fundamental change. Never relax a rule or replace a baseline to admit a candidate. Record intentional changes in the constitution's changelog. Apply its artistic review and technical checks before accepting work. Keep any additional instruction files aligned with this requirement.

For a new or changed runtime image, record the visual review and run `python3 Tools/validate_art_direction.py --require-reviewed <affected IDs>` in the art-authoring environment. For layout, performance or rendering-code changes, use matched game views and 1× playback as applicable. See the [acceptance procedure](ArtDirection/QualityChecks/Review.md).

## Build and verification

Open `RoomRush.xcodeproj` and run the RoomRush scheme on an iOS simulator or device. The app uses SwiftUI, SpriteKit and a local Swift package with no remote dependencies. Run `swift test` for portable coverage and the RoomRush scheme’s UI tests on an installed simulator.

Keep deterministic mechanics in `Sources/RushCore`, save handling in `Sources/RushSave`, native presentation in `App`, and test-only launch fixtures behind `#if DEBUG`. Query the runtime’s view geometry and display refresh rate. Avoid device-name branches. Keep assets local and record their provenance in `ASSET_LICENSES.md`. Refresh `TESTING.md` and `PROGRESS.md` after verified changes. No remote publication, credentials or service dependencies are required.
