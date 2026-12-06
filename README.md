# Lustre

**A tidy, stylish menu bar.**
Hide the icons you don't need, keep some in a Floating Bar, find any of them by name,
and give your menu bar a new look for the day and the night. For macOS 14+.
A native app (Swift, AppKit + SwiftUI), **free and open source** (MIT).

**[Download Lustre](https://github.com/Lightmaster00/lustre/releases/latest/download/Lustre.dmg)** · [All releases](https://github.com/Lightmaster00/lustre/releases)

![Icon](Branding/icon-256.png)

## Install

1. Download `Lustre.dmg`, open it and drag **Lustre** into *Applications*.
2. On first launch, macOS may say the app comes from an unidentified developer:
   open *System Settings › Privacy & Security* and click **Open Anyway**.
3. Allow *Accessibility*, so Lustre can find, open and arrange menu bar icons.
   *Screen Recording* is optional: it only shows the real icons in the Floating Bar and in search.

Later updates install from inside the app, in one click.

## How it works

Lustre adds its ✦ icon and two separators to the menu bar. Hold ⌘ and drag icons to sort them:

```
[ Floating Bar icons ]  ⋮  [ hidden icons ]  |  ✦  [ always visible icons ]  [ clock… ]
```

| Section | Behaviour |
|---------|-----------|
| **Always Visible** | Right of ✦: never hidden. |
| **Hidden** | Between `⋮` and `|`: shown when you click ✦ (or an empty area of the menu bar, or scroll over it), then hidden again after a few seconds. |
| **Floating Bar** | Left of `⋮`: they wait in a bar that opens below the menu bar (⌥-click ✦). |

You can also sort icons in **Settings › Menu Bar Items** by dragging them between sections.

| Shortcut | Action |
|----------|--------|
| ⌃⌥⌘H | Show / hide the hidden icons |
| ⌃⌥⌘B | Open the Floating Bar |
| ⌃⌥⌘F | Find any menu bar item by name, Return opens it |

Right-click ✦ for the menu (moods, settings, updates).

### Moods

A mood is a look for the menu bar: **Tint**, **Gradient** or **Liquid Glass**, as a full bar or
**Split** in two pills (app menus on the left, icons on the right), with corners, margin, border and shadow.
Pick one mood for the day and one for the night: Lustre switches with the light/dark appearance or on a schedule.

Lustre draws *behind* the menu bar, so it can never cover a menu or an icon. Keep
*Reduce transparency* off in *Accessibility › Display* for the best effect.

The interface follows the system language (English, French, Spanish, German, Japanese; English otherwise).

## Development

```bash
./build.sh install   # build, install /Applications/Lustre.app and relaunch
./build.sh test      # automated tests
./build.sh run       # launch the build/ copy without installing it
./build.sh dmg       # build/Lustre.dmg
./build.sh setup-signing   # once: lets GitHub sign and publish releases by itself
```

- **Permissions are kept**: builds are signed with the "Lustre Signing" certificate from your
  keychain (created on the first build), so *Accessibility* isn't asked again after each build.
- **Continuous integration**: every push builds the app, runs the tests and produces a DMG on a Mac.
- **Releases**: change `CFBundleShortVersionString` in `Resources/Info.plist` and push: GitHub builds,
  signs and publishes `Lustre.dmg` and the in-app update by itself.

## License

MIT
