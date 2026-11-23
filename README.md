# Overload

Free iPhone workout log (Turkish UI). SwiftUI + SwiftData, iOS 18+, Swift 6. No account, no network, no iCloud: all data stays on the phone.

## Features

- Programs made of days and planned exercises (sets × rep range), with two starter templates (full body, push/pull/legs).
- Workout logging: sets prefilled from the last session, ticks, rest timer, "last time" line.
- History by month, per-exercise progress chart (estimated 1RM, Epley).
- Exercise library: 66 built-in exercises (free weights, machines, cables) with a two-frame animation, how-to and caution text; custom exercises.
- Own photo per exercise (camera or library), shown instead of the drawing, e.g. the machine at your gym.
- Favorites: star exercises; the picker opens on favorites, shows each drawing and adds several at once. Template and custom exercises become favorites.
- Body weight: Xiaomi Mi Smart Scale 2 / Mi Body Composition Scale 2 read passively over Bluetooth (advertisement service data 0x181D / 0x181B, no connection), manual entry, import from and optional write to Apple Health.
- Weekly summary on the Today tab: workouts, sets, volume, new records, weight change.
- Theme "Defter": cream paper, ink, red ticks; dim notebook in dark mode.

## Exercise drawings

From [Everkinetic](https://github.com/everkinetic/data) by Greg Priday, CC BY-SA 4.0.
`Tools/import_everkinetic.py` removes the white background group and sets the line colour so the
drawings can be tinted; the changed files in `Overload/Assets.xcassets/Exercises` stay CC BY-SA 4.0.
Attribution is shown in Settings > Hakkında.

## Build

```
xcodebuild -project Overload.xcodeproj -scheme Overload -destination 'generic/platform=iOS Simulator' build
```

## Release

Store texts, privacy answers and review notes: `Docs/AppStore.md`. Privacy and support page:
https://batuhanyslyrt0.github.io/overload-privacy/ (repo `batuhanyslyrt0/overload-privacy`, source in `Docs/Site`).
Screenshots: `Tools/screenshots.sh` (sample data via `-OverloadDemo <screen>`, debug builds only).
