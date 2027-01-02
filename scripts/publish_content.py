#!/usr/bin/env python3
"""Validate and publish Postcard Hunt trail content.

The app loads `docs/content/trails.json` from GitHub Pages at launch. Editing
that file (or an image under `docs/content/images/`) and pushing to the repo
updates the app without rebuilding or resubmitting it.

Usage:
  python3 scripts/publish_content.py --check     # validate only, change nothing
  python3 scripts/publish_content.py             # validate + bump updatedAt + sync fallback + CREDITS.md
  python3 scripts/publish_content.py --no-bump   # validate + sync fallback + CREDITS.md, keep updatedAt

The script also copies the manifest to `PostcardHunt/Resources/trails.json`,
which is the offline fallback bundled in the app, and regenerates `CREDITS.md`
from the credits in the manifest.
"""

from __future__ import annotations

import argparse
import json
import re
import shutil
import sys
import urllib.parse
from datetime import datetime, timezone
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CONTENT_DIR = ROOT / "docs" / "content"
MANIFEST = CONTENT_DIR / "trails.json"
IMAGES_DIR = CONTENT_DIR / "images"
THEMES_DIR = CONTENT_DIR / "themes"
BUNDLED_MANIFEST = ROOT / "PostcardHunt" / "Resources" / "trails.json"
ASSETS_DIR = ROOT / "PostcardHunt" / "Resources" / "Assets.xcassets"
CREDITS_MD = ROOT / "CREDITS.md"

SCHEMA_VERSION = 1
SLUG = re.compile(r"^[a-z0-9]+(?:-[a-z0-9]+)*$")
IMAGE_NAME = re.compile(r"^[a-z0-9]+(?:-[a-z0-9]+)*$")
THEME_CODE = re.compile(r"^[A-Za-z0-9]{2,8}$")
THEME_IMAGE = re.compile(r"^[a-z0-9]+(?:-[a-z0-9]+)*\.(?:png|jpg|jpeg)$")
HEX_COLOR = re.compile(r"^#[0-9A-Fa-f]{6}$")
PALETTE_KEYS = (
    "backgroundTop", "backgroundBottom", "ink", "inkSoft", "card", "cardInk",
    "cardInkSoft", "accent", "accentDeep", "gold", "teal", "mint", "line",
    "collection", "collectionInk",
)


# --------------------------------------------------------------------------
# Validation
# --------------------------------------------------------------------------

def _is_nonempty_str(value) -> bool:
    return isinstance(value, str) and bool(value.strip())


def _parse_iso8601(value: str) -> datetime:
    return datetime.fromisoformat(value.replace("Z", "+00:00"))


def validate(payload: dict) -> list[str]:
    """Return a list of human-readable validation errors (empty means valid)."""
    errors: list[str] = []

    if not isinstance(payload, dict):
        return ["Manifest root must be a JSON object."]
    if payload.get("schemaVersion") != SCHEMA_VERSION:
        errors.append(
            f"schemaVersion must be {SCHEMA_VERSION}, got {payload.get('schemaVersion')!r}."
        )
    try:
        _parse_iso8601(str(payload.get("updatedAt", "")))
    except ValueError:
        errors.append("updatedAt must be an ISO-8601 timestamp, e.g. 2026-12-29T04:00:00Z.")

    themes = payload.get("themes")
    theme_codes: set[str] = set()
    used_theme_codes: set[str] = set()
    if not isinstance(themes, list) or not themes:
        errors.append("themes must be a non-empty array (declare one theme per country).")
        themes = []
    for ti, theme in enumerate(themes):
        tprefix = f"themes[{ti}]"
        if not isinstance(theme, dict):
            errors.append(f"{tprefix} must be an object.")
            continue
        code = theme.get("code")
        if not isinstance(code, str) or not THEME_CODE.match(code):
            errors.append(f"{tprefix}.code must be 2–8 letters/digits (e.g. \"HK\"), got {code!r}.")
        elif code in theme_codes:
            errors.append(f"Duplicate theme code: {code}.")
        else:
            theme_codes.add(code)
            tprefix = f"theme {code}"
        for field in ("name", "tagline"):
            if not _is_nonempty_str(theme.get(field)):
                errors.append(f"{tprefix}: {field} must be a non-empty string.")
        for field in ("sceneImage", "patternImage"):
            image_file = theme.get(field)
            if not isinstance(image_file, str) or not THEME_IMAGE.match(image_file):
                errors.append(f"{tprefix}: {field} must be a lowercase .png/.jpg filename (got {image_file!r}).")
                continue
            path = THEMES_DIR / image_file
            if not path.is_file():
                errors.append(f"{tprefix}: missing docs/content/themes/{image_file}")
                continue
            if path.stat().st_size < 800:
                errors.append(f"{tprefix}: docs/content/themes/{image_file} looks too small ({path.stat().st_size} bytes).")
                continue
            with open(path, "rb") as fh:
                signature = fh.read(8)
            if not (signature.startswith(b"\x89PNG\r\n\x1a\n") or signature.startswith(b"\xff\xd8\xff")):
                errors.append(f"{tprefix}: docs/content/themes/{image_file} is not a PNG or JPEG file.")
        ranks = theme.get("ranks")
        if not isinstance(ranks, list) or len(ranks) != 6 or not all(_is_nonempty_str(r) for r in ranks):
            errors.append(f"{tprefix}: ranks must be exactly six non-empty strings.")
        palette = theme.get("palette")
        if not isinstance(palette, dict):
            errors.append(f"{tprefix}: palette must be an object.")
        else:
            for key in PALETTE_KEYS:
                value = palette.get(key)
                if not isinstance(value, str) or not HEX_COLOR.match(value):
                    errors.append(f"{tprefix}: palette.{key} must be a #RRGGBB colour (got {value!r}).")

    trails = payload.get("trails")
    if not isinstance(trails, list) or not trails:
        errors.append("trails must be a non-empty array.")
        return errors

    trail_ids: set[str] = set()
    trail_numbers: set[int] = set()
    stop_ids: dict[str, str] = {}
    referenced_images: set[str] = set()
    total_stops = 0

    for ti, trail in enumerate(trails):
        prefix = f"trails[{ti}]"
        if not isinstance(trail, dict):
            errors.append(f"{prefix} must be an object.")
            continue
        tid = trail.get("id")
        if not isinstance(tid, str) or not SLUG.match(tid):
            errors.append(f"{prefix}.id must be a lowercase slug (got {tid!r}).")
        elif tid in trail_ids:
            errors.append(f"Duplicate trail id: {tid}.")
        else:
            trail_ids.add(tid)
            prefix = f"trail {tid}"

        number = trail.get("number")
        if not isinstance(number, int) or isinstance(number, bool) or number < 1:
            errors.append(f"{prefix}: number must be a positive integer.")
        elif number in trail_numbers:
            errors.append(f"Duplicate trail number: {number}.")
        else:
            trail_numbers.add(number)

        country_code = trail.get("countryCode")
        if not isinstance(country_code, str) or not THEME_CODE.match(country_code):
            errors.append(f"{prefix}: countryCode is required (e.g. \"HK\").")
        elif country_code not in theme_codes:
            errors.append(f"{prefix}: unknown countryCode {country_code!r} (no matching theme).")
        else:
            used_theme_codes.add(country_code)

        for field in ("city", "title", "chineseName", "tagline", "intro", "durationText",
                      "gradeText", "startsAt", "heroImageName", "stampLabel"):
            if not _is_nonempty_str(trail.get(field)):
                errors.append(f"{prefix}: {field} must be a non-empty string.")
        if _is_nonempty_str(trail.get("stampLabel")) and len(trail["stampLabel"]) > 18:
            errors.append(f"{prefix}: stampLabel should be 18 characters or fewer to fit the stamp.")

        distance = trail.get("distanceKm")
        if not isinstance(distance, (int, float)) or isinstance(distance, bool) or distance <= 0:
            errors.append(f"{prefix}: distanceKm must be a positive number.")

        tips = trail.get("tips")
        if not isinstance(tips, list) or not tips or not all(_is_nonempty_str(t) for t in tips):
            errors.append(f"{prefix}: tips must be a non-empty array of strings.")

        stops = trail.get("stops")
        if not isinstance(stops, list) or not stops:
            errors.append(f"{prefix}: stops must be a non-empty array.")
            continue
        total_stops += len(stops)
        trail_images: set[str] = set()
        if len(stops) > 28:
            errors.append(f"{prefix}: has {len(stops)} stops; recap grids are designed for up to 28.")

        numbers = []
        for si, stop in enumerate(stops):
            sprefix = f"{prefix} stop[{si}]"
            if not isinstance(stop, dict):
                errors.append(f"{sprefix} must be an object.")
                continue
            sid = stop.get("id")
            if not isinstance(sid, str) or not SLUG.match(sid):
                errors.append(f"{sprefix}: id must be a lowercase slug (got {sid!r}).")
            elif sid in stop_ids:
                errors.append(f"Duplicate stop id {sid} in trail {tid} (already used by {stop_ids[sid]}).")
            else:
                stop_ids[sid] = str(tid)
                sprefix = f"stop {sid}"

            for field in ("name", "chineseName", "kicker", "clue", "why", "prompt"):
                if not _is_nonempty_str(stop.get(field)):
                    errors.append(f"{sprefix}: {field} must be a non-empty string.")

            snum = stop.get("number")
            if not isinstance(snum, int) or isinstance(snum, bool):
                errors.append(f"{sprefix}: number must be an integer.")
            else:
                numbers.append(snum)

            for field, low, high in (("latitude", -90, 90), ("longitude", -180, 180)):
                value = stop.get(field)
                if not isinstance(value, (int, float)) or isinstance(value, bool) or not (low <= value <= high):
                    errors.append(f"{sprefix}: {field} must be between {low} and {high}.")
            if isinstance(stop.get("latitude"), (int, float)) and isinstance(stop.get("longitude"), (int, float)):
                if not (22.1 <= stop["latitude"] <= 22.6 and 113.8 <= stop["longitude"] <= 114.5):
                    errors.append(f"{sprefix}: coordinates look outside Hong Kong ({stop['latitude']}, {stop['longitude']}).")

            image = stop.get("imageName")
            if not isinstance(image, str) or not IMAGE_NAME.match(image):
                errors.append(f"{sprefix}: imageName must be a lowercase slug (got {image!r}).")
            else:
                referenced_images.add(image)
                trail_images.add(image)

        if numbers and numbers != list(range(1, len(stops) + 1)):
            errors.append(f"{prefix}: stop numbers must run 1..{len(stops)} in order (got {numbers}).")

        hero = trail.get("heroImageName")
        if isinstance(hero, str) and hero:
            if not IMAGE_NAME.match(hero):
                errors.append(f"{prefix}: heroImageName must be a lowercase slug (got {hero!r}).")
            else:
                referenced_images.add(hero)
                trail_images.add(hero)

        credits = trail.get("credits")
        if not isinstance(credits, list) or not credits:
            errors.append(f"{prefix}: credits must be a non-empty array.")
            continue
        credit_ids: set[str] = set()
        credited_images: set[str] = set()
        for ci, credit in enumerate(credits):
            cprefix = f"{prefix} credit[{ci}]"
            if not isinstance(credit, dict):
                errors.append(f"{cprefix} must be an object.")
                continue
            cid = credit.get("id")
            if not isinstance(cid, str) or not SLUG.match(cid):
                errors.append(f"{cprefix}: id must be a lowercase slug (got {cid!r}).")
            elif cid in credit_ids:
                errors.append(f"{prefix}: duplicate credit id {cid}.")
            else:
                credit_ids.add(cid)

            for field in ("imageName", "subject", "author", "license", "licenseURL", "sourceURL"):
                if not _is_nonempty_str(credit.get(field)):
                    errors.append(f"{cprefix}: {field} must be a non-empty string.")
            image = credit.get("imageName")
            if isinstance(image, str) and image:
                if not IMAGE_NAME.match(image):
                    errors.append(f"{cprefix}: imageName must be a lowercase slug (got {image!r}).")
                elif image in credited_images:
                    errors.append(f"{cprefix}: duplicate credit for image {image}.")
                else:
                    credited_images.add(image)
            for field in ("licenseURL", "sourceURL"):
                if _is_nonempty_str(credit.get(field)) and not credit[field].startswith("https://"):
                    errors.append(f"{cprefix}: {field} must be an https:// URL.")

        missing_credits = sorted(trail_images - credited_images)
        for image in missing_credits:
            errors.append(f"{prefix}: image {image} is used by the trail but has no credit entry.")
        extra_credits = sorted(credited_images - trail_images)
        for image in extra_credits:
            errors.append(f"{prefix}: credit imageName {image} is not used by any stop or the hero.")

    if 1 not in trail_numbers:
        errors.append("Trail numbers should start at 1.")
    for code in sorted(theme_codes - used_theme_codes):
        errors.append(f"Theme {code} is not used by any trail.")

    for image in sorted(referenced_images):
        # Only report image file problems when the manifest is otherwise loaded.
        path = IMAGES_DIR / f"{image}.jpg"
        if not path.is_file():
            errors.append(f"Missing image file docs/content/images/{image}.jpg")
        elif path.stat().st_size < 5000:
            errors.append(f"Image docs/content/images/{image}.jpg looks too small ({path.stat().st_size} bytes).")
        else:
            with open(path, "rb") as fh:
                if fh.read(3) != b"\xff\xd8\xff":
                    errors.append(f"docs/content/images/{image}.jpg is not a JPEG file.")

    print(f"Validated {len(trails)} trails, {total_stops} stops, {len(referenced_images)} images, {len(theme_codes)} theme(s).")
    return errors


def offline_warnings(payload: dict) -> list[str]:
    """Warn when an image has no bundled asset, so offline fallback will miss it."""
    warnings: list[str] = []
    for trail in payload.get("trails", []):
        names = [trail.get("heroImageName")] + [s.get("imageName") for s in trail.get("stops", [])]
        for name in names:
            if not isinstance(name, str):
                continue
            if not (ASSETS_DIR / f"{name}.imageset" / "photo.jpg").is_file():
                warnings.append(
                    f"Image {name} has no bundled asset — fine for remote updates, but it will not appear offline "
                    "until the next app build includes it."
                )
    for theme in payload.get("themes", []) or []:
        for field in ("sceneImage", "patternImage"):
            filename = theme.get(field)
            if not isinstance(filename, str) or not filename:
                continue
            asset = Path(filename).stem
            if not (ASSETS_DIR / f"{asset}.imageset" / "theme.png").is_file():
                warnings.append(
                    f"Theme art {filename} has no bundled asset — it will work online, but the offline fallback "
                    "will use the theme colours until a build bundles it."
                )
    return warnings


# --------------------------------------------------------------------------
# CREDITS.md generation
# --------------------------------------------------------------------------

CREDITS_HEADER = """# Postcard Hunt — credits & licences

## Photography

All reference photos are from **Wikimedia Commons** and are used under the licences below. They were **downscaled and cropped** to fill the app's postcard cards; the CC BY-SA images remain under the same licence. Each entry links to its source file, and the same attribution is shown in the app (**Home → ⓘ**, or **Stamps → Photo credits**).

Licences were checked against Wikimedia Commons metadata on 28–29 December 2026. Where Commons lists an assumed author (Terence for Pottinger Street; TangHon for Graham Street), that name is credited.

"""

CREDITS_FOOTER = """## Map data

Stop coordinates were checked against OpenStreetMap data via Nominatim (28–29 December 2026); the Jade Market sits at its current 251 Shanghai Street venue and Hoi Sham Park uses the former island's coordinates.

- © OpenStreetMap contributors
- [Open Database Licence (ODbL)](https://opendatacommons.org/licenses/odbl/)
- [OpenStreetMap copyright page](https://www.openstreetmap.org/copyright)

Apple Maps supplies the in-app map tiles, labels and directions (MapKit). Apple Maps data is subject to Apple's terms and is not OpenStreetMap data.

## Trail copy and place details

Place descriptions were written for this prototype using public information about each neighbourhood (e.g. Mei Ho House's 1954 opening as a resettlement block; Apliu Street's electronics market; Yu Chau Street's bead shops; JCCAC as a former factory arts centre; Tai Kwun as the former Central Police Station compound). **Check opening hours and access before you go** — places change.

## Theme artwork

The Hong Kong Home theme — the golden-hour harbour scene (`theme-hk-scene.png`) and the HK motif pattern (`theme-hk-pattern.png`) — was created for Postcard Hunt. Any future country theme artwork added under `docs/content/themes/` should be original or credited here.

## Content delivery

Trail copy, stop lists, credits, photos, country themes and theme artwork are served from [`docs/content/`](docs/content/) on GitHub Pages, so content and themes can be corrected or extended without an app release. This file is generated from the manifest by [`scripts/publish_content.py`](scripts/publish_content.py); edit the manifest, not this file.

## App

**Postcard Hunt** was built on 28 December 2026 for testing a first trail experience, then extended to four Hong Kong trails on 29 December 2026 and a themed, country-aware Home in January 2027. Built with SwiftUI, MapKit and CoreLocation. Icon, layout, theme artwork and copy created for this project.

This is not an official tourism product and is not affiliated with any of the places, venues or brands mentioned.
"""


def render_credits(payload: dict) -> str:
    out = [CREDITS_HEADER]
    for trail in payload["trails"]:
        title = f"Trail {int(trail['number']):03d} · {trail['title']}"
        out.append(f"### {title}\n\n")
        out.append("| Used for | Source file on Wikimedia Commons | Author | Licence |\n")
        out.append("|---|---|---|---|\n")
        for credit in trail["credits"]:
            source = credit["sourceURL"]
            file_name = urllib.parse.unquote(source.rsplit("File:", 1)[-1])
            subject = credit["subject"].replace("|", "\\|")
            author = credit["author"].replace("|", "\\|")
            out.append(
                f"| {subject} | [{file_name}]({source}) | {author} | [{credit['license']}]({credit['licenseURL']}) |\n"
            )
        out.append("\n")
    out.append(CREDITS_FOOTER)
    return "".join(out)


# --------------------------------------------------------------------------
# Commands
# --------------------------------------------------------------------------

def sync_outputs(payload: dict) -> None:
    BUNDLED_MANIFEST.parent.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(MANIFEST, BUNDLED_MANIFEST)
    CREDITS_MD.write_text(render_credits(payload), encoding="utf-8")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--check", action="store_true", help="validate only; do not modify any files")
    parser.add_argument("--no-bump", action="store_true", help="sync outputs without bumping updatedAt")
    args = parser.parse_args()

    if not MANIFEST.is_file():
        print(f"ERROR: manifest not found: {MANIFEST}", file=sys.stderr)
        return 1

    try:
        payload = json.loads(MANIFEST.read_text(encoding="utf-8"))
    except json.JSONDecodeError as exc:
        print(f"ERROR: invalid JSON in {MANIFEST}: {exc}", file=sys.stderr)
        return 1

    errors = validate(payload)
    warnings = offline_warnings(payload)
    for warning in warnings:
        print(f"WARNING: {warning}")
    if errors:
        for error in errors:
            print(f"ERROR: {error}", file=sys.stderr)
        print(f"\nContent is NOT valid ({len(errors)} error(s)). Nothing was changed.", file=sys.stderr)
        return 1

    if args.check:
        in_sync_bundle = BUNDLED_MANIFEST.is_file() and BUNDLED_MANIFEST.read_bytes() == MANIFEST.read_bytes()
        in_sync_credits = CREDITS_MD.is_file() and CREDITS_MD.read_text(encoding="utf-8") == render_credits(payload)
        print(f"Bundled fallback: {'in sync' if in_sync_bundle else 'OUT OF SYNC (run without --check)'}")
        print(f"CREDITS.md: {'in sync' if in_sync_credits else 'OUT OF SYNC (run without --check)'}")
        print("Content OK.")
        return 0

    if not args.no_bump:
        payload["updatedAt"] = datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
        MANIFEST.write_text(json.dumps(payload, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")

    sync_outputs(payload)
    print(f"updatedAt: {payload['updatedAt']}")
    print(f"Synced bundled fallback -> {BUNDLED_MANIFEST.relative_to(ROOT)}")
    print(f"Regenerated {CREDITS_MD.relative_to(ROOT)}")
    print("\nNext: commit and push docs/content/ (and the synced files) to publish on GitHub Pages.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
