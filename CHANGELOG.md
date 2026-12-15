# Changelog

## 3.0.2 — 2026-12-15

- **Web demo items.** A first visit to the web build seeds the
  four items from the README screenshots (Nutella, Example
  Widget, Thai Peanut Noodle Kit, Chocolate Bar) into the
  local store, with a dismissible banner explaining they are
  demo data. Web only — Android/iOS first run stays empty —
  and local only: the Firestore store is never seeded and demo
  items never migrate. Seeding is first-visit only (a flag
  separate from the items key), so deleting the demo items
  stays deleted and existing visitors are untouched. Help
  gains a "Restore demo items" action that re-adds missing
  demo items without overwriting anything already present.
  No image URLs, so the demo still makes zero third-party
  requests. Screenshots recaptured from the self-seeding
  build; the capture tool no longer seeds items itself.

## 3.0.1 — 2026-12-15

- **GitHub Pages deployment.** v3.0.0 shipped CI that built the
  web app but no workflow that deployed it, so the repository
  homepage URL 404'd. `.github/workflows/pages.yml` now
  validates (format/analyze/test), builds the web app with
  `--base-href /flutter-barcode-wizard/` and
  `--no-web-resources-cdn` (CanvasKit self-hosted, no Google
  CDN), and deploys it to GitHub Pages on every push to `main`.
  The deployed demo runs in local/manual-entry mode. Pages
  source must be set to "GitHub Actions" in repository settings.
  Guard tests pin the base href, the self-hosted resources flag,
  and the split deploy job.

## 3.0.0 — 2026-12-15

Flutter rebuild of Barcode Wizard — the third stack for the same
app: 2023 UIKit original (v1), SwiftUI rewrite (v2, live as
[iOS-barcode-wizard](https://github.com/enonymous1/iOS-barcode-wizard)),
now Flutter (v3) running on Android, iOS, and the web from one
codebase. Behavior parity with v2 is the spec; the differences
below are deliberate.

### Changed

- **Hybrid storage.** v2 required Firebase before it would run.
  v3 is local-first: with no configuration, items live on the
  device (shared_preferences JSON) and the full
  scan → look up → save flow works with zero setup. When Firebase
  configuration is supplied via `--dart-define` and a user signs
  in, the store switches to Cloud Firestore at the same
  `users/{uid}/items/{barcode}` layout v2 used. Local items are
  never silently migrated or overwritten.
- **Lookup provider replaced.** Barcode Monster, kept from v1
  through v2, returned HTTP 502 when checked on 2026-12-15 and
  was already flaky in 2023. v3 looks barcodes up in Open Food
  Facts, then Open Products Facts (free, no API key), behind the
  same `ProductLookupService` interface, so a paid provider can
  slot in later. Not-found still opens an editable placeholder.
- **Manual barcode entry.** The Scan tab accepts a typed barcode
  alongside the camera, so the flow works on an emulator, on the
  web, and for reviewers without a product handy.
- **Theming.** Light/Dark/Auto with a bare top-bar icon (amber
  sun / blue moon / half-and-half Auto) and a checkmarked
  dropdown; Auto follows the system live and the stored value is
  the mode. Single wizard-blue palette derived from the v2 accent
  color, WCAG AA text contrast tested in both modes.

### Kept from v2

- Product model and wire format (`code`, `company`,
  `description`, `img_url`, `size`), tolerant decoding,
  placeholder/display-title rules.
- Validation (email shape, password ≥ 8, confirmation match),
  barcode normalization (trim only, never drop characters), and
  the 2-second scan deduplicator.
- Typed lookup errors: not-found becomes an editable
  placeholder, network failure is a message and no item.
- Searchable item list with swipe-to-delete (now with a
  confirmation), pull-to-refresh, loading/empty/error states;
  detail view/edit/save/delete; real Help content.
- The 18 Swift tests' intent, ported to Dart, plus
  Open Food/Products Facts mapping tests, local-store
  persistence tests, theme contrast tests, and widget tests.

### Notes and non-goals

- No Firebase configuration is committed. Supply it with
  `--dart-define` values (see the README) or run
  `flutterfire configure` and pass the generated values the same
  way. `google-services.json` and `GoogleService-Info.plist` are
  gitignored.
- Local and Firestore item lists are separate. Signing in does
  not merge them; that is a deliberate non-goal until there is a
  conflict story worth telling.
- Scanning needs a physical device with a camera. Emulators and
  the web build show the camera-unavailable state and use manual
  entry.
