# Coffee

A tiny macOS menu bar app that keeps your display awake. One click toggles `caffeinate -d` on and off.

![icon](Coffee/Assets.xcassets/AppIcon.appiconset/icon_128x128@2x.png)

## Features

- Lives only in the menu bar (no Dock icon)
- Outline cup when off, filled cup with steam when on
- Live counter next to the icon while active (`12m`, `1h 23m`)
- Shows how long the last session lasted after you deactivate

## Requirements

- macOS 14 or later
- Xcode (to build)

## Build

```sh
./build-dmg.sh
```

This builds the app in Release and creates `Coffee.dmg`. Open it and drag **Coffee** to **Applications**.

Or build and install directly:

```sh
./build-dmg.sh && ditto build/Release/Coffee.app /Applications/Coffee.app
```

## First launch

The app is not notarized, so macOS blocks it the first time. Allow it in
**System Settings → Privacy & Security → Open Anyway**, or run:

```sh
xattr -dr com.apple.quarantine /Applications/Coffee.app
```

## How it works

Activating runs `/usr/bin/caffeinate -d -w <app pid>`:

- `-d` prevents the display (and therefore the system) from idle sleeping
- `-w` makes `caffeinate` exit when the app exits, so it never keeps running on its own

Closing the lid still puts the Mac to sleep.

## App icon

The icon is drawn in code. To regenerate it:

```sh
swift scripts/make-icon.swift Coffee/Assets.xcassets/AppIcon.appiconset
```

## License

[MIT](LICENSE)
