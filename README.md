# Postcard Hunt

**A photo-trail app for Hong Kong, built with SwiftUI + MapKit.**

Pick up a curated walking trail. At each stop you get a real place, a tiny story, a clue and a postcard to recreate with your camera. Add your shot, claim the stamp, and keep a local stamp book — then share a postcard sheet when you're done.

> Status: **v1.0 (build 3)** is prepared for App Store submission (not yet submitted). Build 2 (uploaded to TestFlight) introduced the redesigned quest-board Home and Hong Kong country theme; **build 3** pins the HK background and top bar while scrolling and removes the Home onboarding strip (the How it works page covers it). See [APPSTORE.md](APPSTORE.md) for the submission checklist, store copy and TestFlight device test plan.

Trail copy, stops, photo credits and reference photos are **served from GitHub Pages**, so new stops, copy fixes and photo swaps can go live without rebuilding or resubmitting the app. The app still ships a bundled snapshot as its offline fallback.

## The trails — 4 trails, 31 stops

| # | Trail | Stops | Distance | Time | Terrain |
|---|---|---:|---:|---|---|
| 001 | Sham Shui Po | 8 | 2.3 km | 2–3 hrs | Easy |
| 002 | Central & Sheung Wan | 8 | 2.1 km | 2–3 hrs | Steps |
| 003 | Yau Ma Tei & Jordan | 8 | 1.9 km | 2–3 hrs | Flat |
| 004 | Kowloon City | 7 | 2.8 km | 2–3 hrs | Flat |

**001 · Sham Shui Po** — Apliu Street · Pei Ho Street Market · Yu Chau Street · Tai Nan Street · Nam Cheong Street · JCCAC · Mei Ho House · Garden Hill

**002 · Central & Sheung Wan** — Central Market · Pottinger Street · Tai Kwun · PMQ · Graham Street Market · Cat Street · Man Mo Temple · Western Market

**003 · Yau Ma Tei & Jordan** — Yau Ma Tei Theatre · Yau Ma Tei Fruit Market · Tin Hau Temple · Mido Café · Temple Street · Shanghai Street · Jade Market · Broadway Cinematheque

**004 · Kowloon City** — Hau Wong Temple · Stone Houses Family Garden · Kowloon Walled City Park · Kowloon City Market · Little Thailand · Sung Wong Toi Garden · Hoi Sham Park

Every stop has a real location, a paragraph of context, a photo prompt and a credited reference photo. The UI adapts to each trail's stop count (Trail 004 has seven stops).

> **Venue note:** the Jade Market has been at a temporary home at 251 Shanghai Street since November 2020 while the Central Kowloon Route works finish; it is planned to move back to Kansu Street afterwards. Hoi Sham Park is open daily and free. Opening hours change — check before you travel.

## What’s in this build

- **Home — quest board** — a themed **Your next hunt** card shows the current trail, the next stop, a visual stamp track and the one primary action (**Continue hunt**, which jumps straight into the next uncompleted stop; a completed hunt opens the recap). Below it, **Choose your hunt** is a 2-column grid of every trail in the selected country with stamp mini-tracks and CURRENT / DONE / NEW chips, followed by a collection card showing total stamps, hunts complete and your rank. The HK background artwork and the top bar (brand, stamp counter, info) stay pinned while the page scrolls; a soft scrim fades in behind the top bar once cards slide underneath. The how-it-works steps live in the footer’s **How it works** sheet, not on the Home scroll.
- **Hong Kong theme + country theming** — Home follows the selected country: the HK theme adds a golden-hour harbour scene (skyline, Peak ridge, junk boat, Star Ferry), a subtle HK motif pattern, a warm palette and HK rank names (*Curious Wanderer → Hong Kong Chronicler*). Each trail carries a `countryCode`; the manifest's `themes` list supplies colours, artwork, tagline and rank names. When more than one country has trails, a country switcher appears under the title. Other tabs keep their existing palette in this pass; themes are Home-first.
- **Trail switching** — choose a trail from the Home **Choose your hunt** grid, the Map title menu, or the Stamp Book menu. The selected trail and country persist between launches.
- **Trail detail** — route map preview, stop list with photos, start/continue state, tips.
- **Hunt flow** — one stop at a time: reference postcard, clue, story, photo prompt, live distance, add photo, claim stamp.
- **Photo capture** — camera (device) or photo library, with a translucent **ghost reference overlay** on the camera; a "Use sample photo" option for simulator testing.
- **Location** — live distance to the current stop and a "You're here" signal. It is a hint, not a hard gate, for this MVP.
- **Map tab** — numbered pins, route line, user location, route pills and progress for the selected trail; trail-menu in the header.
- **Stamp book** — one card per stop (collected photos or dashed empty frames), progress ring and trail menu.
- **Recap + share** — “<Trail>, collected.” grid for the current trail; a generated **1080 × 1350 share poster** via `ImageRenderer` and the system share sheet.
- **Remote trail content** — loads `trails.json`, its photos and country theme artwork from GitHub Pages at launch, caches them, and falls back to the bundled snapshot offline. New trails, countries, copy fixes and photo swaps need no app release.
- **Credits** — all 32 photo sources and licences, map data, safety note, plus the current content source/date and a **Check for updates** button.
- **Persistence** — stamps and photos survive relaunch in the app's Documents folder. Reset all trails from the stamp book.

### Screens

| | |
|---|---|
| ![Home](docs/screenshots/01-home.png) **Home · Your next hunt (HK quest board)** | ![Choose your hunt](docs/screenshots/19-more-trails.png) **Home · Choose your hunt** |
| ![Home CTA](docs/screenshots/36-home-quest-board.png) **Home quest board** | ![Direct hunt start](docs/screenshots/37-hunt-direct-from-home.png) **Continue hunt → next stop** |
| ![Trail detail](docs/screenshots/20-central-detail.png) **Trail 002 detail** | ![Central hunt](docs/screenshots/21-central-hunt.png) **Hunt · Central Market** |
| ![Central map](docs/screenshots/22-central-map.png) **Trail 002 map** | ![Yau map](docs/screenshots/23-yau-map.png) **Trail 003 map** |
| ![Kowloon City map](docs/screenshots/26-kowloon-city-map.png) **Trail 004 map** | ![Kowloon City hunt](docs/screenshots/28-kowloon-city-hunt.png) **Hunt · Hau Wong Temple** |
| ![Jade Market stop](docs/screenshots/29-jade-market-stop.png) **Trail 003 · Jade Market** | ![Jade Market hunt](docs/screenshots/30-jade-market-hunt.png) **Hunt · Jade Market** |
| ![Hoi Sham Park stop](docs/screenshots/31-hoi-sham-park-stop.png) **Trail 004 · Hoi Sham Park** | ![Hoi Sham Park hunt](docs/screenshots/32-hoi-sham-park-hunt.png) **Hunt · Hoi Sham Park** |
| ![Credits content source](docs/screenshots/33-credits-content.png) **Credits · content source** | ![Photo credits](docs/screenshots/34-credits-photos.png) **Credits · photo licences** |
| ![Credits privacy & support](docs/screenshots/35-credits-privacy.png) **Credits · privacy & support** | ![Share poster](docs/screenshots/11-share-card.png) **Share poster (1080 × 1350)** |
| ![Recap](docs/screenshots/06-recap.png) **Recap** | ![Stamp book](docs/screenshots/09-stamp-book.png) **Stamp book** |

More: `docs/screenshots/` — including the full Sham Shui Po hunt, empty states, lower hunt sections and the generated [share poster](docs/screenshots/11-share-card.png).

## Updating content without an app release

Trail content lives in [`docs/content/`](docs/content/README.md): one `trails.json` plus the reference photos under `images/`. The full authoring guide is in [`docs/content/README.md`](docs/content/README.md).

**One-time setup (GitHub Pages):**

1. Push this project to a GitHub repository (for example `postcard-hunt`).
2. In the repository: **Settings → Pages → Deploy from a branch → `main` / `/docs`**.
3. `productionManifestURL` in [`PostcardHunt/Services/ContentConfig.swift`](PostcardHunt/Services/ContentConfig.swift) is pre-set to `https://ianchoi319.github.io/postcard-hunt/content/trails.json`. If your GitHub account or repository name differs, edit that one line (or name the repo `postcard-hunt`).
4. Build and release the app once. After that, content never needs a release.

**Every content update:**

```bash
# 1. Edit docs/content/trails.json and/or swap/add files in docs/content/images/
# 2. Validate, bump updatedAt, sync the bundled fallback, regenerate CREDITS.md
python3 scripts/publish_content.py
# 3. Commit and push docs/content/ (and the synced files)
```

Reopen or foreground the app and it picks up the new manifest; **Credits → Check for updates** forces a check. Binary releases are still needed for code, UI, camera/map logic and other native features. Apple's rules allow remote data/images; executable code must not be downloaded — this pipeline only fetches JSON and JPEGs.

Try it locally before pushing:

```bash
python3 -m http.server 8765 --directory docs
xcrun simctl launch booted com.ianchoi.postcardhunt \
  --content-url http://127.0.0.1:8765/content/trails.json
```

## App Store release

Code-side submission prep is complete (30 December 2026): privacy manifest, export-compliance declaration, Debug-only sample photo, release copy, privacy/support pages, signing team and an unsigned Release archive check. The app is **not uploaded or submitted yet**.

- **Submission checklist, store copy, App Privacy answers and device test plan:** [APPSTORE.md](APPSTORE.md)
- Privacy policy: [ianchoi319.github.io/postcard-hunt/privacy.html](https://ianchoi319.github.io/postcard-hunt/privacy.html)
- Support: [ianchoi319.github.io/postcard-hunt/support.html](https://ianchoi319.github.io/postcard-hunt/support.html)

Still manual: create the App Store Connect record, run the physical-device/TestFlight camera test, archive/upload from Xcode, and submit for review.

## Run it in Xcode

Requirements: Xcode 27.3 (or any Xcode with the iOS 17 SDK), iOS 17+ deployment target. No third-party packages. Python 3 is only needed for the content publishing script.

```bash
open PostcardHunt.xcodeproj
```

Choose the **PostcardHunt** scheme and an iPhone simulator, then Run.

Command line:

```bash
xcodebuild -project PostcardHunt.xcodeproj -scheme PostcardHunt \
  -destination 'platform=iOS Simulator,name=iPhone 17' build

xcodebuild -project PostcardHunt.xcodeproj -scheme PostcardHunt \
  -destination 'platform=iOS Simulator,name=iPhone 17' test
```

The `.xcodeproj` is generated from `project.yml` ([XcodeGen](https://github.com/yonaskolb/XcodeGen)). If you edit `project.yml` or add files:

```bash
brew install xcodegen   # once
xcodegen generate
```

### Simulator tips

- **Camera** is unavailable in the simulator. Open the `…` menu in the top bar → **Use sample photo**, or choose a photo from the library. On a device, the camera path uses `UIImagePickerController` with the translucent reference overlay (`GhostCameraOverlay`).
- **Location**: grant permission when asked, or use Features → Location → Custom Location. In command line:
  ```bash
  xcrun simctl privacy booted grant location com.ianchoi.postcardhunt
  xcrun simctl location booted set 22.3309428,114.1610268
  ```
- Launch with `--reset-progress` to clear saved stamps and reset the selected trail to Sham Shui Po.
- **Content source**: `--content-url <manifest URL>` points the app at a local/staging manifest; `--content-offline` forces bundled/cached content. A plain `http://` manifest is accepted only on `localhost` / `127.0.0.1`. UI tests launch with `--content-offline` so they never depend on the live manifest.
- **Content checks**: `python3 scripts/publish_content.py --check` validates the manifest, image files, credits and sync state.
- UI tests:
  - `PostcardHuntUITests/testCompleteHuntThenMapAndStamps`
  - `PostcardHuntUITests/testEmptyStampBookAndHuntLowerSections`
  - `PostcardHuntUITests/testTrailDetailLowerSections`
  - `PostcardHuntUITests/testMoreTrailsAndCentralTrail`
  - `PostcardHuntUITests/testYauMaTeiAndKowloonCityTrailsFromMap`
  - `PostcardHuntUITests/testSwappedStopsJadeMarketAndHoiShamPark`
  - `PostcardHuntUITests/testCreditsShowsContentSourceAndPhotoCredits`
  - `PostcardHuntUITests/testHomeQuestBoardAndDirectHuntStart`

## Tests

- **27 unit tests** — trail metadata, 4-trail catalogue and unique stop IDs, all 31 images present, credits covering every image, bundled manifest matching the published `docs/content/trails.json`, progress persistence, duplicate completion, reset, first-uncompleted logic, share-poster rendering at 1080 × 1350; content-store tests for remote refresh, versioned image URLs, disk/memory caching, bundled image fallback when offline, rejecting malformed or duplicate-ID manifests and server errors without losing current content, and URL safety; App Store readiness tests for the bundled `PrivacyInfo.xcprivacy` (UserDefaults reason CA92.1, no tracking, no collected data), permission strings and `ITSAppUsesNonExemptEncryption`; and **7 theme tests** — rank thresholds, custom country rank names, the bundled HK theme and its artwork, validation rejecting an unknown `countryCode` or bad palette colour, legacy manifests without `themes` falling back to Hong Kong, remote theme-art loading/caching/fallback with versioned URLs, and selecting a second country (a stubbed Tokyo manifest) with persistence across launches.
- **8 UI tests** — full Sham Shui Po hunt → recap → map → stamp book; empty state and lower hunt; lower trail detail; Home trail card → Trail 002 detail → hunt → map; Map trail menu → Trail 003 → detail/hunt → Trail 004 → detail/hunt; the two swapped stops — Trail 003 Jade Market (`STOP 07 / 08`) and Trail 004 Hoi Sham Park (`STOP 07 / 07`) opened from their stop rows; Credits showing the content source, photo licences and the privacy & support links; and Home quest board → **Continue hunt** opening the hunt directly at the next stop (`STOP 01 / 08`, Apliu Street), including checks that the top bar stays pinned/tappable while scrolling and that the Home onboarding strip is gone.

## Project shape

```
PostcardHunt.xcodeproj       Generated Xcode project (open this)
project.yml                  XcodeGen source for the project
PostcardHunt/
  App/                       App entry point
  Models/                    Trail / TrailStop, PhotoCredit, CountryTheme (palette, ranks, theme art), ContentPayload (Codable, validation, bundled loader)
  State/                     ContentStore (remote fetch/cache/images/themes), TrailStore, AppState (selected trail + country)
  Services/                  ContentConfig (manifest URL), LocationManager, camera/library image picker
  Theme/Palette.swift        Colours, fonts, paper background, buttons
  Views/                     Home (quest board), TrailDetail, HuntFlow, MapTab, StampBook, Recap, Credits
  Components/                TrailMapView, StampMark, FillPhoto, HomeThemeBackground (gradient/pattern/scene), StampToken
  Resources/trails.json      Offline fallback snapshot, synced from docs/content (includes themes + countryCode)
  Resources/PrivacyInfo.xcprivacy  Privacy manifest (UserDefaults CA92.1; no tracking/collection)
  Resources/Assets.xcassets  App icon, accent, 31 stop photos + Sham hero, bundled HK theme scene/pattern (offline fallback)
PostcardHuntTests/           27 unit tests (incl. HomeThemeTests)
PostcardHuntUITests/         8 UI tests (with screenshot attachments)
docs/content/                Published manifest + images + themes/ (GitHub Pages serves /docs)
design/home-redesign/        Approved Home design: DESIGN.md, HK mockups, SVG theme artwork
docs/privacy.html            Privacy policy (linked from Credits & App Store Connect)
docs/support.html            Support & FAQ page
docs/screenshots/            Screens from the simulator
scripts/publish_content.py   Validate, version, sync fallback, regenerate CREDITS.md
APPSTORE.md                  Submission checklist, store copy, privacy answers, device test plan
CREDITS.md                   Generated photo licences and map data
```

## Implementation notes

- **Architecture:** `ContentStore` (catalogue + images + themes), `AppState` (selected trail + country), `TrailStore` (stamps/photos) and `LocationManager` are injected as environment objects from the app root. There is no compiled trail copy: all trail data comes from `trails.json`.
- **Home quest board + country themes (Home scope):** `HomeView` is driven by the selected trail's `countryCode` → `CountryTheme` (palette, scene/pattern art, tagline, rank names). `HomeThemeBackground.swift` paints the gradient, tiled pattern and 300 pt scene; `StampToken.swift` draws the stamp track. The theme background + 300 pt scene stay fixed behind the scroll content, and the top bar (brand, stamp counter, info) is pinned with `.safeAreaInset`; a theme-coloured scrim fades in once content scrolls underneath (detected from the content's global `minY` vs the header's bottom). The onboarding strip was removed — the footer's **How it works** sheet covers the steps. The manifest's `themes` array is optional and `countryCode` is optional, so older cached manifests still decode and fall back to the built-in Hong Kong theme; a remote-only country theme loads its scene/pattern from `<manifest folder>/themes/<file>?v=<token>` (cached by content version; HK ships bundled as an offline fallback). Countries with trails get a switcher when there are two or more; choosing one selects its first trail (or keeps the current trail if it belongs to that country). Only Home uses the theme palette in this pass — Trail Detail, Hunt, Map, Stamp Book and Recap keep the existing look.
- **Content delivery:** the manifest URL is resolved from `--content-url`, `CONTENT_MANIFEST_URL`, an optional Info.plist key, or `ContentConfig.productionManifestURL` (a placeholder is treated as unset). `ContentStore` starts synchronously from the bundled snapshot or the last cached manifest, then fetches at launch and on foreground (throttled) with `.reloadIgnoringLocalCacheData`. A manifest is only applied after schema validation; failures keep the current content and record `lastRefreshError`. Valid manifests are cached at `Application Support/PostcardHuntContent/trails.json`.
- **Remote images:** `imageURL(for:)` resolves `<manifest folder>/images/<name>.jpg?v=<updatedAt token>`. Images are fetched with a custom loader, held in an `NSCache` and stored under `Application Support/PostcardHuntContent/images/<token>/`. A remote image always wins over the bundled asset (so swapped photos arrive without a release); when offline or if the fetch fails, the bundled asset is shown. Changing `updatedAt` invalidates the old image cache. `FillPhoto` shows the cached/bundled image immediately and swaps in the current remote version when it arrives.
- **Validation & publishing:** `scripts/publish_content.py` validates IDs, numbering, copy, coordinates, image files, credit coverage, theme codes/ranks/palette hex values/artwork files, trail `countryCode` matches and sync state, bumps `updatedAt`, copies the manifest to `PostcardHunt/Resources/trails.json` and regenerates `CREDITS.md`. The same manifest is the single source of truth for stops, credits, photos and country themes. Adding a new country is content-only: add its theme entry + `docs/content/themes/` artwork + trails with `countryCode`, then publish and push.
- **Trail & country selection:** `AppState.selectedTrailID` and `postcardhunt.selectedCountryCode` are persisted in `UserDefaults`. The Map title, Home quest board, Stamp Book and Recap follow the selection. Trail detail selects its trail (and country) when opened. If a remote update removes the selected trail, the app falls back to the first trail; `--reset-progress` clears both.
- **Persistence:** `trail-state.json` + JPEGs in `Documents/PostcardPhotos/`; writes are atomic. Photos are downscaled to 1600 px on save. Stop IDs are unique across all trails (e.g. `csw-*`, `ymt-*`, `kcc-*`).
- **Map:** SwiftUI `Map` (iOS 17 APIs), `MapPolyline` for the route, custom numbered `Annotation` pins, `UserAnnotation`. Closely spaced stops are **nudged slightly on the map only** so all numbers stay readable — directions and distances still use the real stop coordinates. Each trail's full-screen map camera is zoomed out and shifted south to leave room for the header and route panel.
- **Hunt entry:** the CTA and every stop row open `HuntFlowView` through a fresh `HuntRequest` identity, so tapping any stop starts the hunt at that stop rather than falling back to stop 1.
- **Camera ghost:** `ImagePicker` is a `UIImagePickerController` wrapper. For `.camera` it installs a `UIHostingController` root view as `cameraOverlayView` with the current reference photo at 34% opacity. The ghost uses the cached remote image when available, otherwise the bundled asset. Can't be exercised in the simulator; the code compiles and the non-camera path is tested.
- **Share poster:** `ShareCardView` is rendered with `ImageRenderer` at 1080 × 1350; tests confirm the size. The share sheet uses `ShareLink` with an `Image`.
- **App Store readiness:** `PrivacyInfo.xcprivacy` declares the UserDefaults reason `CA92.1` with no tracking and no collected data; `ITSAppUsesNonExemptEncryption` is `NO`; the camera/photo/location usage strings are set; `Use sample photo` is compiled only in `#if DEBUG`; privacy and support pages are linked from Credits. `project.yml` sets the signing team and automatic signing. See [APPSTORE.md](APPSTORE.md).
- **Stop-row fix:** tapping a stop row previously opened the hunt at stop 1 because the sheet captured the initial @State value; the hunt is now presented from an item-based request with a fresh identity.
- **No AI in this build.** There is no composition scoring or photo verification; a stamp is claimed after adding a photo. That is the obvious next build step.

## Known limitations / what is fake

- Four curated trails, all in Hong Kong; no search, accounts, payments, sync or moderation. Content is maintained by editing JSON/images, not through an admin UI.
- Country theming currently applies to **Home only**; the other tabs keep the original palette. Adding a country is content-only, but its theme artwork only appears offline after shipping it in a build (the Hong Kong theme is bundled; other themes load remotely and cache).
- Content updates are pull-based: the app checks at launch, on foreground, or from **Credits → Check for updates**. There is no push notification when a new trail is published.
- The live content feed is at `https://ianchoi319.github.io/postcard-hunt/content/trails.json`. If GitHub Pages is unreachable, the app uses the last cached or bundled copy. Renaming the repo or account needs a new app build to update `productionManifestURL`.
- Photos added remotely after a release work online and cache on the device for offline use, but they are not part of the bundled offline fallback until the next app build includes them as assets.
- **Not submitted to the App Store yet.** Build 2 (Home redesign + HK theme) was uploaded to TestFlight; **build 3** is the current build to upload — it pins the background/top bar and removes the Home onboarding strip. The remaining manual steps are the App Store Connect record, a physical-device/TestFlight pass, and uploading build 3 — see [APPSTORE.md](APPSTORE.md).
- Camera capture and the ghost overlay are written for device but only compile-tested here (no physical device in this session); test them on TestFlight before submitting.
- Location is informational; it doesn't block a claim if you're far away.
- Pins are approximate; close pairs are nudged for legibility. Check whether a specific venue is open before travelling.
- Opening hours and access change — check before you travel.
- Photos of people in the reference images are part of credited public photographs; the app's tip says to ask before photographing people up close.

## Next build steps

1. Upload **build 3** to App Store Connect, test v1.0 on a physical iPhone via TestFlight (camera, ghost overlay, photo library, location, share sheet, offline, themed Home, pinned header/background) and submit it to the App Store.
2. Add more Hong Kong trails (e.g. Sai Kung, Stanley, Cheung Chau, Aberdeen) as content updates — no rebuild needed; add credited photos and run the publish script.
3. Add another country when ready: add a `themes` entry (palette, scene + pattern art, ranks), set `countryCode` on its trails, publish and push. The Home theme and country switcher update without an app release; bundle its artwork in a later build if offline support is wanted.
3. Field-test a trail with 5–10 people: completion rate, “would you pay HK$48 for another?”, most-shared stop.
4. Add photo verification (Vision feature print similarity against the reference; optional location radius).
5. Add richer discovery: search and an admin/CMS for non-technical editors, trail store (IAP / StoreKit), and social share deep links.

## Credits

Photography from **Wikimedia Commons** under CC BY / CC BY-SA / CC0 / public domain — see [CREDITS.md](CREDITS.md) and the in-app **Credits** screen for author/licence links for all 32 photos. The Hong Kong Home theme artwork (harbour scene and motif pattern) was created for this project. `CREDITS.md` is generated from `docs/content/trails.json` by `scripts/publish_content.py`. Stop coordinates checked against OpenStreetMap via Nominatim. See also the [privacy policy](https://ianchoi319.github.io/postcard-hunt/privacy.html) and [support page](https://ianchoi319.github.io/postcard-hunt/support.html).
