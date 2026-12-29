# YogiFace

A watch face for Garmin fēnix watches. Version 1.0.0.

Copyright © 2026 Aviamitech (aviamitech.com). All rights reserved.

## Supported watches

| Watch | Tested |
|---|---|
| fēnix 8 Solar 51 mm | On the watch and simulator |
| fēnix 7, 7S, 7X, 7 Pro, 7S Pro, 7X Pro (including no Wi-Fi editions) | Builds; fēnix 7 and 7S previewed in simulator |
| fēnix 6 Pro, 6S Pro, 6X Pro | 6 Pro on the watch; 6S Pro and 6X Pro previewed in simulator |

The fēnix 6 Pro models use the watch's built-in fonts.

## What it shows

- Three light background bands: top, middle and bottom (shades of blue by default)
- Today's day, date, month and year on a coloured band. When the second city is
  India, the Hindu lunar month and day replace the month and year
  (for example `MON 28, PAUSHA K6`)
- Large time, with an outlined information spot to its left (altitude by default)
- Forecast for the next 3 days: weather picture and high/low temperature
- Up to 10 information spots, each with its own outline

Spots can show battery, steps, calories, heart rate, altitude, sunrise, sunset,
temperature, wind speed, second city time, floors, distance, Body Battery or
notifications. Battery is labelled with a battery picture and temperature with
today's weather picture.

## Settings on the watch

Hold the middle-left button, choose **Watch Face**, highlight **YogiFace**,
then open **Customize** or **Settings**.

- Content and colour of each spot
- Top, middle and bottom background colours
- Theme, time and date band colours
- Second city (London, New York, India, Tokyo, UTC)
- Seconds, on or off

Units and 12/24-hour time follow the watch's own settings.

## Install on the watch

1. Connect the watch to the PC with its USB cable.
2. Copy `bin/YogiFace.prg` to `Internal Storage/GARMIN/Apps` on the watch.
3. Unplug the watch and select **YogiFace** as the watch face.

`bin/YogiFace.prg` is for the fēnix 8 Solar 51 mm only. Other watches need
their own build.

## For developers

Written in Monkey C with the Garmin Connect IQ SDK (built with 9.3.1).
Java is required.

```
monkeyc -f monkey.jungle -d fenix8solar51mm -o bin/YogiFace.prg -y <developer_key.der> -w
```

To preview, start the Connect IQ simulator, then run:

```
monkeydo bin/YogiFace.prg fenix8solar51mm
```

| File | Purpose |
|---|---|
| `source/YogiFaceApp.mc` | App start-up |
| `source/YogiFaceView.mc` | Screen layout and drawing |
| `source/Data.mc` | Values shown in the spots |
| `source/Panchang.mc` | Hindu lunar date (North Indian month names, lunar day at local sunrise) |
| `source/Settings.mc` | Choices, defaults and the settings menu |
| `manifest.xml` | App ID, supported watch and permissions |

The developer key is private and is not part of this folder. Keep a backup:
updates to a published app must be signed with the same key.

## Publishing to the Connect IQ Store

Raise `version` in `manifest.xml` for each release, then build the store package:

```
monkeyc -e -r -f monkey.jungle -o bin/YogiFace-1.0.0.iq -y <developer_key.der> -w
```

Upload the `.iq` file at https://apps.garmin.com/en-US/developer/upload.

- Keep the app ID in `manifest.xml` the same for every update.
- Settings are on the watch only; there are none in the phone app.
- Test on the watch for several days, including battery use.
- Prepare a description and screenshots.
