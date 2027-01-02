# Publishing trail content

This folder is the app's live trail catalogue. It is served as static files by
**GitHub Pages** (Pages → Deploy from a branch → `main` / `/docs`), so the
installed app can pick up new stops, copy fixes and photos **without a new build
or an App Store review**.

```
docs/content/
├── trails.json     every trail, stop, tip, photo reference, credit and country theme
├── images/         one JPEG per referenced `imageName`
└── themes/         country Home artwork: scene + seamless pattern tile (PNG or JPEG)
```

The app fetches `content/trails.json` at launch (and when it returns from the
background), validates it, applies it, and caches it. If the fetch fails or the
manifest is invalid, the app keeps the last valid copy — and on a first offline
launch it uses the snapshot bundled in the binary.

## One-time setup (GitHub Pages)

1. Create a GitHub repository named `postcard-hunt` under the `ianchoi319`
   account and push this project to it.
2. In the repository, open **Settings → Pages**, set **Source** to
   **Deploy from a branch**, pick branch `main` and folder **`/docs`**, then save.
3. After the first deployment, confirm this URL loads your manifest:
   `https://<your-github-username>.github.io/<your-repo>/content/trails.json`
4. `productionManifestURL` in
   [`PostcardHunt/Services/ContentConfig.swift`](../../PostcardHunt/Services/ContentConfig.swift)
   is pre-set to `https://ianchoi319.github.io/postcard-hunt/content/trails.json`.
   If your GitHub account or repository name differs, update that one line.
   Until the Pages URL is live, the app keeps using its bundled snapshot.
5. Rebuild and release the app once with that URL in place. From then on,
   **content changes need no app release**.

You can also try a manifest before configuring production with a launch argument:

```bash
# Serve the whole docs folder so /content/trails.json resolves:
python3 -m http.server 8765 --directory docs

# Then launch the app in the simulator against it:
xcrun simctl launch booted com.ianchoi.postcardhunt \
  --content-url http://127.0.0.1:8765/content/trails.json
```

Use `--content-offline` to force the bundled/cached content. Plain `http://` is
accepted only for `localhost` / `127.0.0.1`; everything else must be `https://`.

## Everyday edits

1. Edit `trails.json` and/or add/replace images in `images/`.
2. Run the publisher from the project root:

   ```bash
   python3 scripts/publish_content.py
   ```

   This validates everything, bumps `updatedAt`, copies the manifest into the
   app's offline fallback (`PostcardHunt/Resources/trails.json`) and regenerates
   `CREDITS.md`.
3. Commit and push `docs/content/` (and the two synced files). GitHub Pages
   deploys automatically.
4. Reopen or foreground the app: the next launch fetches the new manifest; the
   **Credits** screen shows the content source/date and has a **Check for
   updates** button.

> **Note:** `updatedAt` is also the cache version for images. The publisher bumps
> it for you. If you edit the manifest by hand (for example in the GitHub web
> editor), update `updatedAt` to a new ISO-8601 timestamp so a replaced photo
> with the same `imageName` is not served from the old cache.

Run `python3 scripts/publish_content.py --check` in CI or before pushing to
validate without changing files.

## Adding another country

The Home screen is themed by each trail's `countryCode`. A country is defined once
in the top-level `themes` array, and every trail points at it:

```json
"themes": [
  {
    "code": "JP",
    "name": "Japan",
    "tagline": "Field notes from Japan",
    "sceneImage": "theme-jp-scene.png",
    "patternImage": "theme-jp-pattern.png",
    "palette": {
      "backgroundTop": "#F6CCA2", "backgroundBottom": "#F4EAD8",
      "ink": "#153D35", "inkSoft": "#51675E",
      "card": "#FFFCF4", "cardInk": "#153D35", "cardInkSoft": "#51675E",
      "accent": "#E45B39", "accentDeep": "#BF4528",
      "gold": "#D5AC56", "teal": "#1F7767", "mint": "#DCEAE2",
      "line": "#D8CDB7", "collection": "#153D35", "collectionInk": "#FFF9ED"
    },
    "ranks": ["Curious Wanderer", "Postcard Hunter", "Neighbourhood Explorer",
              "Trail Collector", "City Explorer", "Japan Chronicler"]
  }
]
```

Requirements:

- `code` — 2–8 letters/digits, unique (e.g. `HK`, `JP`); trail `countryCode` must match one.
- `name`, `tagline` — non-empty display copy.
- `sceneImage` — the top illustration, **1206 × 900** PNG/JPEG, opaque (fades into the page at the bottom). It should keep its main subject low so the Home title stays readable.
- `patternImage` — a **480 × 480** seamless tile PNG (transparent background recommended), repeated behind the page at low contrast.
- `palette` — all 15 keys above as `#RRGGBB`. Dark `collection` + light `collectionInk` colour the player card; `card`/`cardInk` colour the content cards.
- `ranks` — exactly **6** rank names, from lowest to highest, used at 1–24%, 25–49%, 50–74%, 75–99% and 100% of a country's stamps collected.

Put the artwork in `docs/content/themes/` under the exact filenames. Trails in the
country set `"countryCode": "JP"`. The Home title, current-hunt card, trail grid and
collection card all follow the selected country; a country switcher appears once
two countries have trails. No app build is needed — the app downloads and caches
the theme artwork by manifest version. Artwork shipped only remotely does not
appear offline until a later build bundles it (Hong Kong's theme is bundled as the
offline fallback; to bundle another theme, add its images to
`PostcardHunt/Resources/Assets.xcassets/theme-<code>-scene.imageset` and
`theme-<code>-pattern.imageset` with the filenames the app's fallback expects).

## Adding a trail

Copy an existing trail object in `trails.json` as a template. The app renders
everything dynamically: stop count, stop numbering, map pins, recap grid, share
poster, stamp label and credits all come from the manifest.

A trail needs:

| Field | Purpose |
|---|---|
| `id` | Lowercase slug, unique across all trails (e.g. `sai-kung-005`) |
| `number` | Sequential trail number (5 for the next trail) |
| `countryCode` | Country theme code, e.g. `HK` (required; must match a `themes` entry) |
| `city` | Usually `Hong Kong` |
| `title`, `chineseName`, `tagline`, `intro` | Display copy |
| `distanceKm`, `durationText`, `gradeText`, `startsAt` | Detail screen stats |
| `heroImageName` | Image shown on Home and the trail hero |
| `stampLabel` | Short label on the postage stamp (≤ 18 characters, e.g. `SAI KUNG`) |
| `tips` | Non-empty array of pre-walk tips |
| `stops` | One object per stop, numbered 1…N in walking order |
| `credits` | One entry for every image used by the trail |

Each **stop** has: `id` (globally unique slug), `number`, `name`,
`chineseName`, `kicker`, `clue`, `why`, `prompt`, `latitude`, `longitude`,
`imageName`.

Each **credit** has:

```json
{
  "id": "kcc-hoisham",
  "imageName": "stop-kcc-hoisham",
  "subject": "Hoi Sham Park",
  "author": "Wing1990hk",
  "license": "CC BY 3.0",
  "licenseURL": "https://creativecommons.org/licenses/by/3.0/",
  "sourceURL": "https://commons.wikimedia.org/wiki/File:Hoi_Sham_Park_Rock_2011.jpg"
}
```

`imageName` in a credit must match the image it covers. Every referenced image
(each stop's `imageName` and the trail's `heroImageName`) needs exactly one
credit entry; the validator rejects missing or unused credits.

## Adding or replacing a photo

- Put the JPEG at `docs/content/images/<imageName>.jpg`.
- Use a lowercase, hyphenated `imageName` (e.g. `stop-kcc-hoisham`); no spaces.
- Landscape images work best. Reference photos are cropped to fill cards, so
  aim for a clear subject in the middle and about 1400 px on the long edge,
  ideally under ~1 MB.
- **Replacing** an existing photo: keep the same `imageName` and file path, run
  the publisher (it bumps `updatedAt`), and push. The app requests
  `images/<imageName>.jpg?v=<updatedAt token>` so the new image wins over the
  cached one. Existing bundled photos are used as the offline fallback until the
  next app build includes the new image.
- **Photography rules:** only use images you can licence (Wikimedia Commons,
  CC-licensed, CC0, public domain or your own), keep the author/licence/source
  link accurate, and check the licence terms (for example attribution and
  share-alike). The app shows the credit in **Credits** and `CREDITS.md` is
  generated from the manifest.

## What the validator checks

`scripts/publish_content.py` rejects a publish if:

- `schemaVersion` is not `1`, or `updatedAt` is not ISO-8601;
- the `themes` array is missing/empty, a theme code is duplicated, name/tagline is empty, `ranks` does not have 6 entries, or a palette value is not `#RRGGBB`;
- a `sceneImage`/`patternImage` file is missing from `themes/`, is not a PNG/JPEG, or looks too small (the validator checks file type and size, not exact pixel dimensions — keep scenes at 1206 × 900 and patterns at 480 × 480 so they render crisply);
- a trail is missing `countryCode` or it does not match a theme, or a theme has no trails;
- trail or stop IDs/numbers are missing or duplicated;
- required copy is empty, stop numbers are not sequential, or coordinates are
  outside Hong Kong;
- an image file is missing, non-JPEG or suspiciously small;
- a referenced image has no credit, or a credit points at an unused image;
- a credit is missing its author, licence or `https://` source/licence link.

New images that do not have a bundled asset are allowed — they work online and
are cached on device, but they will not appear offline until a later app build
bundles them. The validator prints a warning for those.

## App Store rules and limits

- Remote **data and images** are fine; the app must not download executable
  code. This pipeline only downloads JSON and images (JPEG/PNG).
- Keep `schemaVersion` at `1` for compatible edits. Adding a new required field
  to the manifest needs a new app build first (old builds cannot decode it) and
  a new schema version to signal the change.
- Content changes need no review; **code, UI, camera/map logic and native
  features still need a normal app release**. App Store listing text/screenshots
  are edited in App Store Connect.
- `trails.json` and images are public files once Pages is live. Do not put
  personal or private data in the manifest.
