# App Store submission — Postcard Hunt

**Status:** code-side release prep is done (30 December 2026). The app is **not uploaded or submitted yet**; the manual steps that remain are at the bottom.

This is a practical checklist, not legal advice. Check the current [App Store Review Guidelines](https://developer.apple.com/app-store/review/guidelines/) and [App Store Connect Help](https://developer.apple.com/help/app-store-connect/) before submitting.

## Already in place

| Item | State |
|---|---|
| Bundle ID | `com.ianchoi.postcardhunt` |
| Version / build | `1.0` (build `3`) — build 2 (uploaded to TestFlight) introduced the redesigned Home; build 3 pins the background/top bar and removes the Home onboarding strip |
| App icon | 1024 × 1024 (`AppIcon-1024.png`) |
| Permission strings | Camera, Photo Library, Location When In Use |
| Privacy manifest | `PrivacyInfo.xcprivacy`: no tracking, no collected data, UserDefaults reason `CA92.1` |
| Export compliance | `ITSAppUsesNonExemptEncryption = NO` (standard HTTPS only) |
| Sample photo option | Debug builds only — absent from Release/archive builds |
| User-facing “prototype” wording | Removed |
| Privacy policy URL | `https://ianchoi319.github.io/postcard-hunt/privacy.html` |
| Support URL | `https://ianchoi319.github.io/postcard-hunt/support.html` |
| Marketing / landing URL | `https://ianchoi319.github.io/postcard-hunt/` |
| Live content feed | `https://ianchoi319.github.io/postcard-hunt/content/trails.json` |
| Screenshots | 1206 × 2622 (the required “iPhone with Dynamic Island (medium display)” slot) |
| Signing | `project.yml` sets `DEVELOPMENT_TEAM: KFF8Y4M8J5` and automatic signing — verify in Xcode |
| Tests | 27 unit + 8 UI tests passing (Debug); signed Release archive + App Store IPA build cleanly (no orientation warning) |
| Home redesign | Quest-board Home with **Your next hunt**, stamp track, direct **Continue hunt**, **Choose your hunt** grid and collection card; Hong Kong theme (harbour scene + motif pattern) |
| Country theming | Home follows the selected trail's `countryCode`; manifest `themes` supplies palette, artwork, tagline and rank names; country switcher appears with 2+ countries |
| Real-device camera / TestFlight test | **Not done yet — required** |

## 1. Create the App Store Connect record

App Store Connect → **My Apps → + → New App**:

| Field | Suggested value |
|---|---|
| Platform | iOS |
| Name | Postcard Hunt (check availability; alt: `Postcard Hunt: HK Trails`, ≤ 30 chars) |
| Primary language | English (U.K.) or English (U.S.) |
| Bundle ID | `com.ianchoi.postcardhunt` (register the App ID if it is not listed) |
| SKU | `postcardhunt001` |
| User access | Full Access |
| Category | Travel (primary); Photo & Video or Lifestyle is optional secondary |
| Price | Free — or your chosen tier. A paid app needs the Paid Applications agreement plus tax/banking details; in-app purchases are not built. |
| Availability | All countries/regions, or Hong Kong only |
| Copyright | `© 2026 Ian Choi` (use your legal name) |

## 2. Signing and archive

1. Open [`PostcardHunt.xcodeproj`](PostcardHunt.xcodeproj) → target **PostcardHunt** → **Signing & Capabilities**.
2. Choose Team **`KFF8Y4M8J5`** (it is pre-set in `project.yml`; this is the team that already has the App Store distribution profile for MaeNi). If you want a different team, change `DEVELOPMENT_TEAM` in [`project.yml`](project.yml) or select it here in Xcode.
3. Confirm bundle identifier is `com.ianchoi.postcardhunt` and **Automatically manage signing** is on. Xcode will create the distribution certificate/profile if needed.
4. Select **Any iOS Device (arm64)** → **Product → Archive**.
5. In the Organizer: **Distribute App → App Store Connect → Upload**. Wait for processing.
6. Install the processed build through **TestFlight** and run the device checklist below before submitting.

## 3. Store copy (draft — review before submitting)

**Name** (≤ 30): `Postcard Hunt`
**Subtitle** (≤ 30): `Photo trails across Hong Kong`

**Promotional text** (≤ 170, editable anytime):
> Four Hong Kong neighbourhoods, 31 postcards. Follow the clues, take your shot, collect the stamp — and look out for new trails added over time.

**Description**:

> Postcard Hunt is a self-guided photo trail app for Hong Kong. Pick a neighbourhood, follow a curated walking route, and recreate a postcard at every stop.
>
> FOUR TRAILS, 31 STOPS
> • Sham Shui Po — markets, makers and a sunset hill
> • Central & Sheung Wan — stone steps, old trades and Tai Kwun
> • Yau Ma Tei & Jordan — night markets, temples and a 1950s café
> • Kowloon City — walled-city stories, Thai flavours and a harbour park
>
> HOW IT WORKS
> 1. Choose a trail and see its stops on the map.
> 2. At each stop, read a short story, get a photo clue and see a reference postcard.
> 3. Take your own shot or choose one from your library. Add it to the postcard and claim your stamp.
> 4. Finish the trail to complete your stamp book and share a postcard sheet.
>
> DESIGNED FOR THE WALK
> • Real places, checked against OpenStreetMap; walking order and distances included.
> • Live distance to the current stop — location is a helpful hint, not a gate.
> • Photos and stamps stay on your phone. No account, no ads, no tracking.
> • New trails and copy updates arrive automatically when you open the app.
>
> GOOD TO KNOW
> • Some stops are living places of worship — be respectful and ask before photographing people.
> • Check opening hours before you travel. This is a self-guided walking aid, not an official tourism service.
> • Reference photography comes from Wikimedia Commons and is credited in the app with source and licence links.
>
> Find the city, one postcard at a time.

**Keywords** (≤ 100 chars, comma-separated, no spaces after commas):
`Hong Kong,walking tour,photo trail,travel,neighbourhood,street photography,map,city walk`

**URLs**:
- Support URL: `https://ianchoi319.github.io/postcard-hunt/support.html`
- Privacy Policy URL: `https://ianchoi319.github.io/postcard-hunt/privacy.html`
- Marketing URL (optional): `https://ianchoi319.github.io/postcard-hunt/`

**Copyright**: `© 2026 Ian Choi`

## 4. Screenshots

Apple’s required slot is **iPhone with Dynamic Island (medium display)**, portrait **1206 × 2622** (see [screenshot specifications](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications)). The files in [`docs/screenshots/`](docs/screenshots/) are already that size. Suggested order for the first submission (6–8 images):

1. `01-home.png` — Home: “Your next hunt” on the Hong Kong quest board.
2. `19-more-trails.png` — Home: “Choose your hunt” (all four trails).
3. `03-hunt-first-stop.png` — A hunt stop: reference postcard, clue, story.
4. `04-photo-ready.png` — Photo added, ready to claim the stamp.
5. `07-map.png` — Route map with numbered pins.
6. `09-stamp-book.png` — Stamp book.
7. `06-recap.png` — Trail recap and share sheet.
8. `30-jade-market-hunt.png` — Jade Market (Trail 003).

Also useful: `36-home-quest-board.png` (quest board) and `37-hunt-direct-from-home.png` (Continue hunt → next stop). Use the refreshed files from the latest test run. Up to 10 screenshots are allowed; captions are optional. No other device sizes are required for an iPhone-only app.

## 5. App Privacy answers

Suggested answers — confirm against Apple’s current definitions before submitting:

- **Data Collection:** “No, we do not collect data from this app” → **Data Not Collected**.
- Camera, photo library and location are used **on-device only**:
  - photos and stamps are stored locally on the phone;
  - location is processed on-device for map position/distance and is not stored or transmitted to the developer;
  - photos leave the app only when the user chooses a destination in the iOS share sheet.
- No analytics, advertising, tracking or third-party SDKs.
- The app makes network requests to **GitHub Pages** (trail JSON and reference photos) and uses **Apple Maps** (MapKit). GitHub/Apple may receive standard request data such as IP address, device/OS details and timestamp under their own privacy policies; the developer does not receive or store it. The privacy policy at `privacy.html` says this explicitly.
- App Tracking Transparency is not used; there is no tracking identifier.

## 6. Age rating and export compliance

- **Age rating:** 4+ expected. No objectionable content, no public user-generated content, no unrestricted web view, no gambling or violence. Photos the user adds stay local and are shared only via the system share sheet. Answer the questionnaire honestly.
- **Export compliance:** `ITSAppUsesNonExemptEncryption` is already `NO` in the built Info.plist. The app uses standard HTTPS (GitHub Pages) and Apple MapKit; no custom or proprietary encryption.

## 7. App Review notes (draft)

> No account or login is required.
>
> Core flow: Home → Continue hunt (or open a trail and tap a stop) → add a photo with the camera or choose one from the photo library → Claim this postcard → collect the stamp. Finishing all stops opens the recap and share poster. The Home backdrop and palette follow the trail's country theme (Hong Kong in this build); all theme data is included in the same manifest and falls back to the bundled Hong Kong theme offline.
>
> Trail copy and reference photos are loaded from https://ianchoi319.github.io/postcard-hunt/content/trails.json. If GitHub Pages is unreachable the app uses the bundled copy of the same four trails. Content can be updated remotely without a new build.
>
> Stamps are self-claimed after a photo is added; there is no AI photo verification. Location is an on-device hint for map position/distance and does not gate stamps. The “Use sample photo” simulator option is DEBUG-only and is not present in this Release build.
>
> Maps use Apple MapKit; reference photographs are from Wikimedia Commons and credited under Credits & sources with source and licence links.
>
> Privacy policy: https://ianchoi319.github.io/postcard-hunt/privacy.html
> Support: https://ianchoi319.github.io/postcard-hunt/support.html

## 8. TestFlight / real-device checklist (do this before submitting)

Camera and the ghost overlay have only been compile-tested in the simulator, so a physical-device pass is the most important remaining check.

- [ ] Install the TestFlight (Release) build on a physical iPhone.
- [ ] First launch with internet: Content shows “updated from GitHub Pages” in **Credits & sources**.
- [ ] Camera: permission prompt copy is correct; take a photo; ghost reference overlay lines up; preview appears; claim a stamp.
- [ ] Photo library: choose a photo; add/change photo menu works; cancel works; denied permission is handled gracefully.
- [ ] Location: permission prompt; user location on map; live distance updates; “You’re here” state.
- [ ] All 4 trails open; stop rows start at the tapped stop; map pins/route; Jade Market & Hoi Sham Park details and photos.
- [ ] Home shows the redesigned quest board on the Hong Kong theme: “Your next hunt”, next stop, stamp track, **Continue hunt** opening the next uncompleted stop, the 2 × 2 **Choose your hunt** grid with CURRENT / DONE / NEW chips and the collection card. The HK scene/pattern stay fixed while scrolling, and the top bar (brand, stamp counter, info) stays pinned and tappable; a soft scrim fades in behind it as cards slide under. There is no “How a hunt works” strip on Home (use the footer’s **How it works** sheet). Re-open a completed hunt from Home and confirm **See your postcards** opens the recap.
- [ ] **Use sample photo is absent** in the Release build.
- [ ] Finish a trail → recap → share poster renders and the iOS share sheet works.
- [ ] Stamps → Reset all trails clears stamps/photos.
- [ ] Offline test: relaunch in airplane mode → previously saved/cached content still works; fresh install offline uses the bundled snapshot.
- [ ] Remote update test: after launch, change a tagline in `docs/content/trails.json`, publish, and confirm it appears on next launch or **Check for updates** (revert afterwards if it was a test).
- [ ] Check layout on a Dynamic Island device: Home quest board (scene behind the title, cards, grid, collection card), hunt header, map route panel, stamp book, Credits.
- [ ] Confirm Credits shows the Privacy policy and Support links, and both pages load.

## 9. After approval — content updates vs app updates

**Content only — no upload, no review:**

```bash
# edit docs/content/trails.json and/or docs/content/images/
python3 scripts/publish_content.py
git add docs/content CREDITS.md PostcardHunt/Resources/trails.json
git commit -m "Update trail content" && git push
```

Installed apps fetch the new manifest on next launch/foreground or **Credits → Check for updates**. Keep `schemaVersion: 1`, keep GitHub Pages live/public, keep photo credits accurate, and never serve executable code. Apple does not re-review these content updates, so you are responsible for accuracy and compliance. New trails/stop changes work in existing builds.

**Needs a new app version + review:** code, UI, camera/map logic, new required manifest fields (or a schema change), changing `productionManifestURL`, App Store listing text/screenshots (edited in App Store Connect; some changes may be reviewed), pricing/IAP.

## 10. Remaining manual steps

- [ ] Decide pricing (free vs paid); complete any agreements/tax/banking in App Store Connect.
- [ ] Create the App Store Connect app record (§1).
- [ ] Confirm signing team `KFF8Y4M8J5` (or your preferred team) and upload **build 3** (the rebuilt `build/PostcardHunt-export/PostcardHunt.ipa` or a fresh Xcode archive) (§2).
- [ ] Run the physical-device/TestFlight checklist (§8) — especially camera.
- [ ] Fill App Privacy, age rating, export compliance, pricing and availability (§5–6).
- [ ] Upload the 1206 × 2622 screenshots, paste the listing copy and review notes (§3–4, §7).
- [ ] Submit for review. Expect at least one round of reviewer feedback; content accuracy and the camera flow are the most likely areas to be questioned.
