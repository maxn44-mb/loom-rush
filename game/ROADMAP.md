# Release path

The local edition is an endless, offline arcade game. Its release candidate includes three lamplighters, three districts, hybrid authored/seeded chambers, a six-room boss cycle, a daily seed and a persistent field journal.

1. Play on the inner display of physical hardware. Check jump release timing, simultaneous thumb input and pad placement with several hand sizes. Use the centralized movement parameters in `Sources/RushCore/Models.swift` for tuning.
2. Run extended device energy, thermal, memory and frame-pacing tests at supported display refresh rates. Check Bluetooth controller pairing, interruptions, audio routes and haptics on device.
3. Use observed player behaviour to tune the tutorial, damage timings, allegiance colours and late-run synergies. Test VoiceOver navigation, Larger Text and Switch Control with players.
4. Choose the release bundle identifier and signing team, archive the Release configuration, and verify install/upgrade behaviour on distribution-signed hardware. Prepare the store listing and platform declarations before submission.

The app’s privacy manifest declares the local elapsed-time use in the audio mixer. Review it against the final distribution binary if integrations change. [Apple required-reason API reference](https://developer.apple.com/documentation/bundleresources/app-privacy-configuration/nsprivacyaccessedapitypes/nsprivacyaccessedapitype)
