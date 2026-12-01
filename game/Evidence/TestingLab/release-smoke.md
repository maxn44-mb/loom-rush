# Public Testing lab · Release smoke

Loom Rush 1.0 (10) passed the native Release UI test on the 390-point compact iOS 27.0 simulator on 30 November 2026. XCTest launched the app with its ordinary launch arguments and a regular local journal. The test tapped the introduction’s visible **Skip** button, opened **Testing lab** from the Entrance Hall and selected **The Castle Rooftops**. The HUD reported room 13. The test tapped Jump, paused, chose **Return to testing lab**, verified the rooftop room register opened, and tapped **Back** to reach the Entrance Hall again.

One test passed in 84.349 seconds, with zero failures. The test target and app compiled with the Release configuration. The screenshot is the XCUIApplication attachment captured during the rooftop visit. [Native test](../../UITests/ReleaseLabSmokeTests.swift) · [Release gameplay screenshot](release-rooftops.jpg)
