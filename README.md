# photo-places

A small iPhone app that lists when and where your photos were taken, without opening a single photo.

[한국어](README.ko.md)

<img src="docs/screen.png" width="280" alt="The app after a test run: 3 of 4 photos and videos have a place">

I wanted to put the places I'd been on a map. My photos already knew the answer, but most of them were in iCloud. Downloading all of them, or giving another tool my Apple password, felt like too much just to get a time and a place.

iOS keeps that information separately from the picture. This app reads only that part and writes it to one file.

## What you get

```csv
taken_at,lat,lon,file
2025-03-14T12:00:00Z,51.5055,-0.0754,photo-1
2025-03-20T18:30:00Z,51.5194,-0.127,photo-2
```

Times are in UTC. `file` is a label made by the app, not the real file name. (These two lines are made up.)

## What it does and doesn't do

- **It never opens a photo.** It reads the time, the place, and whether each item is a photo or a video.
- **It sends nothing.** There is no networking code. You can use it in airplane mode.
- **It doesn't change your library.** iOS has no read-only photo permission, so it has to ask for full access. You can also pick only some photos. There is no code that edits or deletes.
- **The list stays on the iPhone.** It is kept out of backups, and can't be read while the phone is locked.
- **It skips what it can't use.** Photos with no place are only counted. Hidden photos and albums shared by other people aren't read.

The code is one file, [`App/PhotoPlacesApp.swift`](App/PhotoPlacesApp.swift), so you can check all of this yourself.

## Install it

You need a Mac with Xcode and an iPhone on iOS 26 or later. It isn't on the App Store.

1. Open `PhotoPlaces.xcodeproj`.
2. Under Signing & Capabilities, choose your team and change `com.example.photoplaces` to a name of your own.
3. Connect your iPhone and press Run.
4. Pick the dates and tap **Make the list**.

To copy the list to your Mac:

```bash
xcrun devicectl device copy from --device "<your iPhone>" \
  --domain-type appDataContainer --domain-identifier <your bundle identifier> \
  --source Documents/list/places.csv --destination places.csv
```

The file shows where you live. Think twice before you share it, and delete the app when you're done.

## Test it

```bash
./test.sh
```

This makes a temporary simulator, adds six made-up photos, and checks the list. It needs `exiftool`.

## Limits

- I've used it on one iPhone, my own, where it listed several thousand photos and videos. The automatic test only runs in the simulator.
- I haven't checked whether a place is always there when the original is only in iCloud.
- I haven't measured how long a library of tens of thousands of photos takes.
- The test covers photos only. Videos, hidden photos and shared albums aren't in it yet.
- An extra day is read on each side of the dates you pick, so photos taken in another time zone aren't lost.

## How it was made

I set the goal and the rules and checked the results. The code was written by an AI coding agent (Claude Code).

## Related projects

- [day-map](https://github.com/detyrim/day-map) shows one day on a map, on your own computer.
- [subway-gps-fix](https://github.com/detyrim/subway-gps-fix) redraws subway journeys along the rail line.
- [daylog-widget](https://github.com/detyrim/daylog-widget) puts your own numbers on the iPhone home screen.

## Thanks

The idea came from reading [ClayGlobe](https://github.com/haplollc/ClayGlobe) (MIT), which colours in the countries you've visited using the same information.

## Licence

MIT, see [LICENSE](LICENSE).
