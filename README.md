# BingPaper

Use the Bing image of the day as your macOS wallpaper. It lives in the menu bar.

This is a fork of [pengsrc/BingPaper](https://github.com/pengsrc/BingPaper), rewritten in SwiftUI so it runs natively on Apple Silicon and current macOS. The original was last updated in 2020 and only shipped an Intel build.

## Features

- Downloads the Bing image of the day in 4K (falls back to 1920×1080), checking every hour and after the Mac wakes up
- Sets each new image as the wallpaper on every screen (can be turned off)
- Shows the image with its title and description, with a link to it on Bing
- Optionally writes what the photo shows, small, in the wallpaper's bottom-right corner, laid out for your screen (on a copy; the original photo stays clean)
- Steps back and forth through earlier images; Bing lists the last 8 days, and the history grows from there
- Bing region of your choice, or automatic by location
- Image folder of your choice (default `~/Pictures/BingPaper`)
- Launch at login

## Requirements

- macOS 14 Sonoma or later, Apple Silicon
- Xcode or the Xcode Command Line Tools, to build it

## Build and install

```bash
scripts/build-app.sh --install
```

This builds `build.noindex/BingPaper.app` (the `.noindex` folder keeps it out of Spotlight), signs it for this Mac and copies it to `/Applications`. Without `--install` it only builds. If `/Applications/BingPaper.app` is the old Intel version, move it to the Trash first; the script will not overwrite another app.

Then open BingPaper from `/Applications`. Its icon appears in the menu bar.

## Run the tests

```bash
swift test
```

The tests cover the Bing archive API, the image folder, the history, the downloads, the caption drawing and the menu's behaviour, using a stubbed network. The desktop glue (setting the wallpaper, login item, the menu bar UI itself) is checked by hand.

## How it stores images

Each image is saved as `<yyyy-MM-dd>_<region>.jpg` next to a `.json` file with its title and links, e.g. `2026-12-10_en-US.jpg`. With the caption on, the wallpaper is a `.caption-<layout>.jpg` copy, drawn once per screen size; copies for other screens or older versions are removed. Images are never deleted automatically.

## Project layout

- `Sources/BingPaperCore`: Bing API, storage, history, settings and the app's state (tested)
- `Sources/BingPaper`: the SwiftUI menu bar app and macOS glue
- `Tests/BingPaperCoreTests`: tests, one per acceptance criterion
- `Support`: `Info.plist`, the app icon and the menu bar icon (both from the original BingPaper)
- `scripts/build-app.sh`: builds the `.app` bundle

## License

GPLv3, as the original. See [LICENSE](LICENSE). Original BingPaper by Jingwen Peng.
