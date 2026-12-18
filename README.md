# Lähiapteekki · SwiftUI

[Kokeile iPhone-simulaattorissa · Download and installation](TESTING.md)

Find the closest recorded Finnish pharmacy using Core Location or a manually chosen point. The map uses MapKit and routing opens Apple Maps. No API keys, package managers or account are required for simulator use.

## Run

1. Open Lahella.xcodeproj in Xcode 16 or newer on a Mac.
2. Select Lahella and an iOS 17+ simulator. Press Cmd-R. For a device, select your signing team and a unique bundle ID first.
3. The Helsinki example works without permission. Set a custom location in Simulator → Features → Location and tap **Käytä sijaintiani** to test a real fix.

The GitHub workflow builds and launches the simulator app on macOS. Run locally with
```sh
xcodebuild -project Lahella.xcodeproj -target Lahella -configuration Debug -sdk iphonesimulator CODE_SIGNING_ALLOWED=NO build
```

## Acceptance checks

- At 60.16952, 24.93545 the first result should be Yliopiston apteekki, about 226 m away.
- Deny location access. Search for Oulu, then tap a different map point. Both must update the origin and results.
- Select an alternative result and check that Apple Maps gets the chosen starting point and pharmacy.
- With networking disabled, place search and the ordered list still work. Map tiles and directions may not load.

The app requests a single foreground fix on demand. No analytics, location history or backend. Apple handles map and routing requests.

## Data and limits

- Pharmacy database © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright), [ODbL 1.0](https://opendatacommons.org/licenses/odbl/1-0/), via [Geofabrik Finland](https://download.geofabrik.de/europe/finland.html), 2026-12-17. This derived pharmacy database is distributed under ODbL 1.0. Filtered pharmacy POIs, used bounding-box centres for areas and merged nearby likely duplicates. 786 entries.
- Place index © [GeoNames](https://download.geonames.org/export/dump/), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). 930 populated places and administrative centres in Finland, selected by population or administrative status and ordered by population.
- The two arrays contain pharmacies and places respectively. Each record contains name, latitude and longitude in decimal degrees.
- This is a snapshot, not an official directory. It can include closed or missing locations, service points and approximate coordinates. Distances are straight-line estimates, not travel times. The fourth field of pharmacy records contains regular Monday–Sunday hours from OSM opening_hours (613 of 786 records), or an empty array. Holiday exceptions, seasonal schedules and live status are not provided. The day follows Europe/Helsinki. Check directly before travelling.

**Auki nyt** filters the entire directory before ranking. It checks regular weekly intervals in Helsinki time, including split shifts and overnight hours. Closing times are exclusive. Unknown schedules are omitted. Results are estimates, especially on holidays.
