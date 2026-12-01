# Privacy and support for Loom Rush 1.0

## App Store Connect

For the current game, answer **No, we do not collect data from this app**. The resulting label is **Data Not Collected**. Tracking is off. Set **Privacy Policy URL** and **Support URL** to the live addresses below. The Privacy Choices URL is optional.

The game stores the journal, checkpoint, unlocks, local records and control settings in its Application Support directory. `CabinetVault` writes a primary and a recovery copy. The Swift package has no remote dependencies. The release game contains no networking client, accounts, analytics service, advertising SDK or third-party tracking code. Automatic device backups are controlled by the player and Apple. Opening a link in the player’s browser or sending an email is a separate, voluntary action. Apple describes data processed entirely on the device as outside the collection label. [App privacy details](https://developer.apple.com/app-store/app-privacy-details/)

The existing `App/PrivacyInfo.xcprivacy` declares no tracking, no collected data types, and `NSPrivacyAccessedAPICategorySystemBootTime` with reason `35F9.1`. Audio scheduling uses the local monotonic clock to time effects and drop stale requests. The app target includes the manifest in Copy Bundle Resources. Reassess the answers when third-party code, networking or data practices change. [Apple’s required-reason API list](https://developer.apple.com/documentation/bundleresources/app-privacy-configuration/nsprivacyaccessedapitypes/nsprivacyaccessedapitype)

## Website and in-game access

| App Store field | Live destination |
| --- | --- |
| Support URL | [Loom Rush player support](https://maxn44-mb.github.io/loom-rush/index.html) |
| Privacy Policy URL | [Loom Rush privacy policy](https://maxn44-mb.github.io/loom-rush/privacy.html) |
| Public support contact | max.nichols44@gmail.com |

Both pages and both offline booklets use `App/Interface/PlayerInformation.json` as their source. `python3 AppStore/build_pages.py` refreshes `docs/index.html` and `docs/privacy.html` after an edit. Rebuild the app to include that edit offline. The player can open **Settings → Privacy policy** or **Settings → Player support** from the castle or from a paused round. The email and web links use the system’s configured apps.

GitHub Pages published the support site on 30 November 2026. Both public HTML pages and their stylesheet returned HTTP 200, and the served bytes matched the files in `docs`. For updates, publish the contents of `docs`, including `style.css` and `.nojekyll`, to the same repository and recheck both public links. [GitHub Pages publishing sources](https://docs.github.com/en/pages/getting-started-with-github-pages/configuring-a-publishing-source-for-your-github-pages-site)

Apple requires a privacy policy in the app and in its listing. The support URL must lead to actual contact information. GitHub Pages logs visitors’ IP addresses for security, which the policy describes separately from gameplay. [App Review Guidelines 1.5 and 5.1.1](https://developer.apple.com/app-store/review/guidelines/) · [App Store Connect fields](https://developer.apple.com/help/app-store-connect/reference/app-information/platform-version-information/) · [GitHub Pages data collection](https://docs.github.com/en/pages/getting-started-with-github-pages/what-is-github-pages#data-collection)

## Verification

The rendered support page fits a 390 × 844 CSS-pixel mobile viewport. The privacy page fits a 1100 × 850 desktop viewport. Each displayed the confirmed email above the first subsection. Its `mailto` target matched the displayed address. Both navigation links resolve under a project-site path. The generated headings and section order match the bundled data, and the two pages load their stylesheet locally.

On the iPhone 17e simulator (iOS 27.2), the focused XCTest opened both booklets from Settings and returned to the castle, passing with zero failures. The Debug build 15 proof uses the final email and policy text. The compact portrait pages retain the reference’s dark bookcloth, readable cream type, gilt headings and Back action. The email fits on a single line and both entry actions are visible together at the bottom of Settings. Below the fold, text continues in the station’s scroll view. The earlier reference shows a different hall restoration state. [Settings and booklet comparison](../Evidence/AppStore/player-information.jpg)
