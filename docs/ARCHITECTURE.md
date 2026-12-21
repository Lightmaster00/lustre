# How Lustre is built

Lustre is one Swift package (`Package.swift`): an executable target in `Sources/Lustre`
and its tests in `Tests/LustreTests`. `build.sh` turns the executable into a signed
`Lustre.app` with `Resources/Info.plist`.

## Source files

| File | Lines | Role |
|------|------:|------|
| `App.swift` | 16 | Entry point. |
| `AppDelegate.swift` | 183 | Creates the ✦ item and the two separators, owns the controllers. |
| `Appearance.swift` | 245 | Draws the mood behind the menu bar (full bar or split pills). |
| `FloatingBar.swift` | 126 | The bar that opens below the menu bar with the Floating Bar icons. |
| `HotKeys.swift` | 67 | Global shortcuts through the Carbon hot-key API (needs no Accessibility permission). |
| `Localization+Updates.swift` | 22 | Strings of the update prompts. |
| `Localization.swift` | 208 | Interface strings in English, French, Spanish, German and Japanese, picked from the system language. |
| `MenuBarItems.swift` | 473 | Reads the menu bar items through Accessibility and moves them between the three sections. |
| `Moods.swift` | 174 | Moods: tint, gradient, Liquid Glass, corners, border, shadow; day and night. |
| `Prefs.swift` | 79 | Settings and the day/night schedule. |
| `Search.swift` | 175 | "Find any menu bar item by name" field; Return opens the item's menu. |
| `Sections.swift` | 284 | Shows and hides the Hidden section (click, scroll, timer). |
| `Settings.swift` | 383 | Settings window. |
| `Updater.swift` | 313 | In-app updates: reads the latest GitHub release, downloads the `.zip`, checks that the new app satisfies the running app's code-signing requirement, then swaps it in and relaunches. |
| `Util.swift` | 163 | Screens and coordinates helpers. |

## Tests

`swift test` runs `LustreTests.swift`. They cover the logic that runs without the
interface; screens are checked by hand.

## Continuous integration

- `.github/workflows/ci.yml`: on every push and pull request, builds the app and runs the tests on a Mac.
- `.github/workflows/release.yml`: on a push to `main` whose `CFBundleShortVersionString` has no
  release yet, tests, builds, signs and publishes `Lustre.dmg` (downloads) and `Lustre.zip`
  (in-app updates). Without the signing secrets it stops with a notice.

## Updates

`Updater.swift` reads the latest release of this repository, downloads the `.zip`, checks with
`codesign` that the new app satisfies the running app's designated requirement (same certificate),
then replaces the app and relaunches it.
