# Home redesign — “Quest board” (design proposal v2, Hong Kong theme)

> **Implemented + final adjustments (build 3):** the header and top buttons are pinned while the page scrolls, the HK scene/pattern are fixed as the page backdrop, and the first-run “How a hunt works” strip has been removed because the **How it works** sheet already explains the steps (the strip still appears in `hk-new*.png` mockups for reference only).

**Status:** direction approved; background revised to a **Hong Kong theme** and **country theming** added for future countries. No app code has been changed yet.

Current mockups (Hong Kong theme):

- `hk-active.png` — above the fold, in-progress player (3/8 stamps on the current hunt, 5/31 total)
- `hk-active-full.png` — full scrolled page, in-progress
- `hk-new.png` — above the fold, fresh player (0 stamps, with the three-step onboarding strip)
- `hk-new-full.png` — full scrolled page, fresh player
- `home-hk.html` + `hk-scene.svg` + `hk-pattern.svg` — mockup source and background artwork

Kept for reference: `home-active*.png`, `home-new*.png`, `home.html` — v1 with the neutral paper background (same quest-board layout, before the HK theme).

## The problem with the current Home

1. **The biggest thing on screen is a slogan, not an action.** “Find the city, one postcard at a time.” takes most of the first screen before the user learns what the app wants them to do.
2. **The primary action is ambiguous.** The whole hero card opens Trail Detail, while the button inside it says “Start the hunt”. Tapping the photo and tapping the button do the same thing — neither starts the hunt.
3. **Trail choice is buried and vague.** “More ways to wander” sits below the fold, is a horizontal carousel that hides three of the four trails, and shows no progress or status.
4. **Progress is hidden.** A progress card appears only after the first stamp, and there is no sense of a collection, rank or next milestone. The app calls itself “a little game” but doesn’t look like one yet.
5. **Too much reading.** The how-it-works card, field note and footer are editorial content competing with the actual loop.

## The new idea: the Home tab is a quest board

Keep the paper/ink/orange editorial identity and the photography. Add a clean game layer on top: **hunts, stamps, a next stop, a collection and a rank** — all derived from data the app already has (no backend, no accounts, no new persistence).

**The loop is stated once, then shown:**

> **Your next hunt** — Follow the clues. Snap a postcard. Keep the stamp.

### Screen anatomy (top to bottom)

1. **Header** — brand + “Field notes from Hong Kong”; a **stamp pill (`5/31`)** that opens the Stamp Book; the info button opens Credits.
2. **Page title** — “Your next hunt” + the one-line loop. Replaces the large poetic headline.
3. **Current hunt card** — the one thing to act on:
   - photo, `CURRENT HUNT` chip, `TRAIL 001` badge, Chinese name, trail title, tagline
   - stats row: stops · km · time · terrain pill (`EASY`)
   - **`NEXT STOP` 04 · Tai Nan Street** with `3 of 8 done`
   - **stamp track**: eight stamp tokens — collected = teal check, next = orange outline, upcoming = dashed number — plus `3/8`
   - one primary button: **Continue hunt** (fresh trail: **Start the hunt**; completed: **See your postcards**)
   - secondary text link: **View trail details ›**
   - The card is no longer one giant button. The CTA is a real, separate button that starts/resumes the hunt. Photo and “View trail details” open Trail Detail.
4. **Choose your hunt** — a 2 × 2 grid of all trails instead of a hidden carousel. Each card shows:
   - photo, trail number (`001`), title, `8 stops · 2.3 km · Easy`
   - mini stamp track + `3/8`
   - status chip only when relevant: **CURRENT** (orange), **NEW** (cream), **DONE** (teal)
   - tapping a card opens that trail’s detail page and makes it the current hunt (the existing behaviour, now visible).
5. **Collection card** — a dark-ink “player card”:
   - medallion with `5/31`
   - rank title: **Postcard Hunter**
   - progress bar for all stops
   - `5 of 31 postcards · 0 of 4 hunts complete`
   - taps through to Stamps.
6. **Footer** — small italic “Made for slow afternoons.” + **How it works** (sheet) + **Credits & sources**.
7. **First-run only** — when no stamps have been collected, a compact **How a hunt works** strip appears between the hero and the trail grid: `1 Pick a hunt → 2 Follow the clue → 3 Keep the stamp`. It disappears after the first stamp. The old “Not a checklist. A little game.” card and the Field Note are removed from the main scroll (the note can move to Trail Detail or Credits if you want to keep it).

## Game system

### Stamps
- One stamp per stop. Three visual states:
  - **collected** — teal filled token with a cream check
  - **next** — cream token, orange outline, stop number
  - **upcoming** — cream token, dashed border, stop number
- Hero track uses numbered tokens (01…08); trail cards use compact pips + `done/total`.
- The hero’s `NEXT STOP` is `trail.stops[firstUncompletedIndex]`; the CTA continues there.

### Status labels
| Context | Label |
|---|---|
| Selected trail (hero) | `CURRENT HUNT` (orange dot) |
| Selected trail, all stops done | `HUNT COMPLETE` (teal dot) |
| Trail with 0 stamps | `NEW` |
| Trail completed | `DONE` with check |
| Trail in progress (not selected) | no chip; pips + `1/8` tell the story |

### Ranks (derived, not stored)
Based on **percentage of all stops collected**, so adding trails remotely keeps working:

| Share of all stops | Rank |
|---|---|
| 0% | **Curious Wanderer** |
| 1–24% | **Postcard Hunter** |
| 25–49% | **Neighbourhood Explorer** |
| 50–74% | **Trail Collector** |
| 75–99% | **City Explorer** |
| 100% | **Hong Kong Chronicler** |

With the current 31 stops: 5/31 → Postcard Hunter; 8/31 (one full trail) → Neighbourhood Explorer; 16/31 → Trail Collector; 24/31 → City Explorer; 31/31 → Hong Kong Chronicler.

### State matrix
| State | Hero | Trail cards | Collection |
|---|---|---|---|
| Fresh (0 total) | 0/8, next stop 01, **Start the hunt**; onboarding strip visible | current 001, others NEW | Curious Wanderer · 0/31 |
| In progress | checks + next stop + **Continue hunt** | progress pips; current chip; NEW for untouched | rank + total progress |
| Current hunt complete | all checks, `HUNT COMPLETE`, next row “All stops collected”, **See your postcards** → Recap | DONE chip | rank + totals |
| All trails complete | same as above; each trail DONE | all DONE | Hong Kong Chronicler · 31/31 |

## Interactions
- **Hero CTA** — starts or resumes the hunt directly at the next uncompleted stop (new: Home presents `HuntFlowView` itself). If the current hunt is complete, opens the Recap/share sheet instead.
- **Hero photo / “View trail details”** — opens Trail Detail for the current hunt.
- **Trail card** — opens Trail Detail for that trail; it also becomes the current hunt (existing `appState.select` via Trail Detail’s `onAppear`).
- **Stamp pill (header)** and **Collection card** — switch to the Stamps tab.
- **Info button** — opens Credits (existing).
- **How it works** — opens a compact sheet with the three steps (returning users); fresh users see the strip inline.
- **Tab bar** — unchanged: Hunt, Map, Stamps.
- Pull-to-refresh is not added; content refresh stays on launch/foreground/Credits.

## Hong Kong theme (v2)

The beige paper background is replaced by a **golden-hour Hong Kong harbour** theme:

- **Scene (top, ~300pt, scrolls with the content):** sunset sky grading from apricot to cream; a low orange sun; soft clouds and birds; the ridgeline behind the city; a Harbour skyline silhouette with the Bank of China Tower (X-bracing), IFC 2, The Center, Central Plaza, the observation wheel and surrounding towers; harbour water with ripples, a red-sail junk boat with gold flag, and a Star Ferry. The skyline sits below the title so “Your next hunt” and the subtitle stay clean; the scene fades into the page base.
- **Page base:** warm cream/peach gradient (`#F6E7D1 → #F4EAD8 → #F2E4CE`) with a **subtle repeating HK motif pattern** — junk boat, bauhinia, ding-ding tram, dim sum steamer, vertical neon sign and harbour waves — in muted terracotta/teal at low opacity. It shows through the 18pt margins, between cards, and around section titles.
- **Cards stay cream** (`#FFFCF4`) with ink text and the same orange/gold/teal accents, so photos, stamps and buttons remain highly readable over the illustrated background.
- **Theme-led copy:** the header subtitle “Field notes from Hong Kong” and the final rank title “Hong Kong Chronicler” come from the HK theme rather than being hard-coded.
- Artwork is original vector work for Postcard Hunt (`hk-scene.svg`, `hk-pattern.svg`), so there is no additional photo licence for the background.

## Country themes — one look per country

The Home theme follows the **country the user has selected**. Hong Kong is the first theme; more countries can be added as **content**, without rebuilding the app.

### Theme model (manifest)

Add `themes` to `docs/content/trails.json` and a `countryCode` to every trail. Example:

```json
{
  "schemaVersion": 1,
  "updatedAt": "…",
  "themes": [
    {
      "code": "HK",
      "name": "Hong Kong",
      "tagline": "Field notes from Hong Kong",
      "sceneImage": "theme-hk-scene.png",
      "patternImage": "theme-hk-pattern.png",
      "palette": {
        "backgroundTop": "#F6CCA2",
        "backgroundBottom": "#F4EAD8",
        "ink": "#153D35",
        "inkSoft": "#51675E",
        "card": "#FFFCF4",
        "cardInk": "#153D35",
        "cardInkSoft": "#51675E",
        "accent": "#E45B39",
        "accentDeep": "#BF4528",
        "gold": "#D5AC56",
        "teal": "#1F7767",
        "mint": "#DCEAE2",
        "line": "#D8CDB7",
        "collection": "#153D35",
        "collectionInk": "#FFF9ED"
      },
      "ranks": ["Curious Wanderer", "Postcard Hunter", "Neighbourhood Explorer", "Trail Collector", "City Explorer", "Hong Kong Chronicler"]
    }
  ],
  "trails": [
    { "id": "sham-shui-po-001", "countryCode": "HK", … }
  ]
}
```

- **`sceneImage`** — the top illustration, exported at 1206 × 900 px (402 × 300pt @3x) as PNG/JPEG. It should leave the header/title area legible in the theme’s `ink` colour and fade into `backgroundBottom` at its lower edge.
- **`patternImage`** — a seamless square tile (e.g. 480 × 480 px = 160pt @3x) of low-contrast country motifs; the app tiles it across the page behind the content.
- **`palette`** — drives the Home background, text, cards, buttons, stamp tokens, collection card and tab bar. For HK the values match the existing `Palette` plus the sunset background.
- **`ranks`** — six tier names; the app computes the tier from the percentage of the selected country’s stops collected. Other countries can supply their own names.
- **Backward-compatible decoding:** `themes` and `countryCode` are optional in the Swift model (falling back to the built-in HK theme); older cached manifests keep working. The publish script requires them for new publishes.

### Selection behaviour

- Every trail has a `countryCode`. `AppState` gets a persisted `selectedCountryCode` (alongside `selectedTrailID`); selecting any trail from Home, Map or Stamp Book sets both.
- **Home shows the selected country:** its theme, its current hunt, its “Choose your hunt” grid (only that country’s trails), its header stamp count and its collection card. Ranks are calculated against that country’s stops.
- **When more than one country exists**, a **country switcher** appears in the Home header/title area (e.g. a pill `Hong Kong ▾` opening a menu of countries with trail/stamp counts). Choosing a country crossfades the background/scene/pattern and palette (~0.35s), switches to that country’s current or first uncompleted hunt, and updates the grid and collection card. With only Hong Kong, the switcher is hidden and the theme tagline reads “Field notes from Hong Kong”.
- Map and Stamp Book continue to work on the selected trail; their trail menus can group entries by country in a follow-up. The theme tokens are available app-wide, so other screens can adopt the country palette later (see decisions).
- **Offline / fallback:** Hong Kong theme art ships bundled in the app (and in the content manifest). A theme added remotely later loads from the same content cache as trail photos; on a fresh offline launch before it has ever loaded, the app falls back to the theme palette/scene it can decode (or the default HK art) until online. Same caveat as remote trail photos.
- **Accessibility/contrast:** each theme must keep the header/title area legible in `ink` over `sceneImage`; cards stay `card` with `cardInk`. Avoid text baked into art.

### Adding another country later (content only)

1. Create the country theme artwork: `theme-<code>-scene.png` (1206 × 900) and `theme-<code>-pattern.png` (480 × 480 tile); add them under `docs/content/images/`. Use original or properly credited artwork.
2. Add the country’s theme object (palette, tagline, ranks, image names) and its trails with `"countryCode": "<code>"` to `trails.json`.
3. Run `python3 scripts/publish_content.py` (now also checks theme palettes, rank count and image files) → commit and push.
4. Existing apps fetch the new manifest, show the new country in the switcher, and apply its theme automatically — **no app rebuild or review**.

Because v1.0 has not been submitted yet, this theming system can ship in the first release. If a build has already been uploaded to App Store Connect, upload a replacement build containing it.

## Visual system
- **Palette:** theme-driven. HK tokens: background `#F6CCA2 → #F4EAD8`, ink `#153D35`, inkSoft `#51675E`, orange `#E45B39`, orangeDeep `#BF4528`, gold `#D5AC56`, teal `#1F7767`, mint `#DCEAE2`, card `#FFFCF4`, line `#D8CDB7`, collection `#153D35`. Gold = rewards/collection; teal = collected/complete; orange = attention/current.
- **Type:** New York serif for H1, hero title, section titles, trail titles, rank; SF Pro for body/buttons/meta; SF Mono for kickers, counts, chips (as in the app now).
- **Cards:** white-cream cards with 1px line border, 20–26pt radius; hero has a soft ink shadow; current trail card gets a 1.8pt orange border.
- **Stamps:** stamp-shaped rounded tokens; hero 23×26, trail-card 11×13; dashed outline for uncollected; teal fill + check for collected.
- **Buttons:** primary = ink fill, cream text, gold play disc, arrow; same family as the existing `PrimaryButtonStyle` (keep the 18pt side insets).
- **Copy removed:** giant slogan, “START HERE”, “More ways to wander”, “Not a checklist. A little game.”, Field Note (can be relocated).
- **Copy added:** CURRENT HUNT, NEXT STOP, STAMPS, Continue hunt / Start the hunt / See your postcards, CHOOSE YOUR HUNT / Pick your next trail, NEW / DONE, YOUR COLLECTION, rank titles.

## Accessibility
- Tokens are decorative; the row gets one label, e.g. “3 of 8 stamps collected. Next stop: Tai Nan Street.”
- Hero CTA label includes the trail and next stop: “Continue hunt, Sham Shui Po, next stop Tai Nan Street.”
- Trail cards: “Trail 002, Central & Sheung Wan, 8 stops, 2.3 kilometres, 1 of 8 stamps collected.” with a button trait.
- Collection card: “Collection, Postcard Hunter, 5 of 31 postcards, 0 of 4 hunts complete. Open stamp book.”
- Status is never colour-only: check icons, numbers and text labels accompany colour.
- Minimum 44pt tap areas for cards, CTA, pills and links; tokens are display-only.
- Small orange kickers: check contrast at 8.5–10pt; use `orangeDeep` where needed.
- Support Dynamic Type for titles/body where practical; keep layout stable with `minimumScaleFactor` for long trail names.
- Respect Reduce Motion for any selection/progress animation (simple crossfade, no bounce).

## What this does not change
- Trail Detail, Hunt flow, Map, Stamp Book, Recap stay as they are in this pass (the same stamp/token styling and theme palette can be reused there later if you want it app-wide). Recaps, credits and photo content stay.
- Content pipeline, GitHub Pages and the remote update model stay; the manifest schema gains `themes` + `countryCode` (backward-compatible). New trails and new countries added remotely appear in the grid, switcher and counts without a rebuild.
- No new accounts or backend. The only new persisted state is `selectedCountryCode` (alongside the existing selected trail).

## Implementation plan (after sign-off)
- **Theme system:** add `CountryTheme` / `ThemePalette` Codable models; `themes` in `ContentPayload`; optional `countryCode` on `Trail`; theme resolution/fallback in `ContentStore`; `selectedCountryCode` in `AppState`; theme image loader (PNG scene + tiled pattern) with bundled HK fallback; export `hk-scene.svg` / `hk-pattern.svg` to 3x PNG assets (`theme-hk-scene`, `theme-hk-pattern`) for bundle + `docs/content/images/`; extend `publish_content.py` validation (theme refs, palette hex, rank count, art files) and `CREDITS.md` note for original theme art.
- **HomeView:** rebuild around the anatomy above; extract `CurrentHuntCard`, `StampTrack`, `HuntPickerCard`, `CollectionCard`, `HowItWorksStrip`, `ThemeBackground` into `PostcardHunt/Components/`.
- Add `HuntRequest`-style item-based presentation on Home for `HuntFlowView` / `RecapView` (same pattern already used in `TrailDetailView`).
- Compute next stop, per-trail done counts, selected-country total stamps/stops, hunts complete and rank from existing state.
- Country switcher only when `themes.count > 1`; selecting a country updates theme, current hunt and grid.
- Update Home accessibility identifiers (`home.hero` remains for the current hunt card/CTA area; `more.trail.N` stays on trail cards; add `home.collection`, `home.stamps`, `home.country`), update UI tests and refresh screenshots; add tests for theme decoding/fallback, country selection, rank thresholds (including 7-stop trails and remote countries), next-stop selection and progress totals.
- Update the content fixture + bundled fallback: add `themes` + `countryCode` while keeping existing remote compatibility; re-run tests; push content and app; verify Pages and the live app.

## Direction already confirmed
- Quest-board layout, stamps, next-stop line, collection rank, 2 × 2 trail grid, fresh-user onboarding strip, direct **Continue hunt** entry and wording (“hunt”) are approved.
- Background changed from neutral paper to the **Hong Kong harbour theme**; country theming added.

## Decisions before implementation
1. **HK theme look:** approve the golden-hour harbour scene + motif pattern as shown in `hk-active*.png` / `hk-new*.png`? (Alternative if you want a bolder look: a neon-night HK variant.)
2. **Theme scope:** apply the country theme to **Home first** (this pass; other tabs keep the current cream/ink palette) or extend the theme across **all tabs** now (more work: Trail Detail, Hunt, Map, Stamp Book, Recap)?
3. **Country switcher placement** (when >1 country): a pill next to the title / under the header opening a menu (recommended), or a horizontal row of country chips?
4. **Rank names:** per-country ranks as above, or shared generic rank names across countries?
5. **Hero CTA for a completed hunt:** “See your postcards” opening the Recap (recommended) — okay?
