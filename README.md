# Barcode Wizard

Scan a product barcode, look it up, and keep it in your own
saved-items list. Flutter rebuild — Android, iOS, and web from
one codebase — that runs fully with **zero setup** in local mode,
and switches to Firebase Auth + Cloud Firestore when you supply
your own Firebase configuration and sign in.

**Live demo:** <https://enonymous1.github.io/flutter-barcode-wizard/>
— the web build in local/manual-entry mode (type a barcode;
items stay in your browser). No account, nothing uploaded.
A first visit seeds four demo items (the ones in the
screenshots below) so the list is not empty; delete them and
they stay deleted, or restore them from Help. Demo items are
web/local only — Android/iOS start empty, and they never sync
to Firestore.

## Lineage

The same app, three stacks, one workflow:

| Version | Stack | Notes |
| --- | --- | --- |
| v1 (2023) | UIKit + storyboards | Full Sail original: AVFoundation scanning, Firebase Auth/Firestore, Barcode Monster lookup. |
| v2 (2026) | SwiftUI | Ground-up modernization, live as [iOS-barcode-wizard](https://github.com/enonymous1/iOS-barcode-wizard). |
| v3 (2026) | Flutter | This repo. Behavior parity with v2, hybrid local-first storage, Open Food/Products Facts lookup. |

## What it does

- **Scan barcodes** with the camera: EAN-8, EAN-13, UPC-E,
  Code 39, Code 93, and Code 128, with permission/denied states,
  a torch toggle, and scan deduplication (one physical scan, one
  lookup). **Or type a barcode in** — manual entry drives the
  identical flow on an emulator, on the web, and in reviews.
- **Look up products** in [Open Food Facts](https://world.openfoodfacts.org),
  then [Open Products Facts](https://world.openproductsfacts.org)
  (free, no API key). The Barcode Monster provider the earlier
  versions used returned HTTP 502 when checked on 2026-12-15, so
  v3 replaced it behind the same lookup interface. When neither
  source knows a barcode, the item opens in edit mode so you can
  fill in company, description, and size yourself.
- **Keep a saved-items list**: searchable, swipe-to-delete with
  confirmation, pull-to-refresh, loading/empty/error states.
  Items are keyed by barcode, so saving twice updates instead
  of duplicating.
- **Local-first, Firebase-ready.** With no configuration, items
  live on the device and there is no account UI. Supply Firebase
  configuration (below) and sign in, and the store switches to
  Firestore at `users/{uid}/items/{barcode}` — the same layout
  v2 used. Local items are never silently migrated or
  overwritten; signing out returns to the on-device list.
- **Light/Dark/Auto theming** in a single wizard-blue palette
  (derived from the v2 accent color), Auto following the system
  live, WCAG AA text contrast tested in both modes.

## Screenshots

| <img src="screenshots/desktop-dark.png" width="480" alt="Saved items on desktop, dark mode"> | <img src="screenshots/desktop-light.png" width="480" alt="Saved items on desktop, light mode"> |
| --- | --- |
| <img src="screenshots/mobile-dark.png" width="300" alt="Saved items on a phone, dark mode"> | <img src="screenshots/mobile-light.png" width="300" alt="Saved items on a phone, light mode"> |

Captured from the real web build with Playwright device
descriptors (Desktop Chrome and Pixel 7 emulation, not real
hardware); `screenshots/manifest.json` records device, viewport,
DPR, touch, user agent, theme, and commit for each shot.

## Tech stack

- Flutter 3.50.3 stable / Dart 3.14.3, Material 3
- State: built-in `ChangeNotifier` controllers, no
  state-management package
- Dependencies, each earning its place:
  - `mobile_scanner` — camera barcode scanning (ML Kit on
    Android, AVFoundation/Vision on iOS, ZXing on web)
  - `http` — Open Food/Products Facts lookup
  - `shared_preferences` — local items + theme mode
  - `firebase_core`, `firebase_auth`, `cloud_firestore` —
    config-gated account + cloud store
  - `url_launcher` — external links open outside the app
- GitHub Actions CI: format/analyze/test/web on Ubuntu, Android
  debug build, iOS no-codesign build on macOS; GitHub Pages
  deploy of the web build (see
  [`docs/workflows.md`](docs/workflows.md))

## Setup

```bash
git clone https://github.com/enonymous1/flutter-barcode-wizard.git
cd flutter-barcode-wizard
flutter pub get
flutter run
```

That is the whole setup for local mode. Scanning needs a
physical device with a camera; emulators and the web build show
the camera-unavailable state and use manual entry.

### Enabling Firebase (optional)

No Firebase configuration is committed, and
`google-services.json` / `GoogleService-Info.plist` are
gitignored. Supply your project's values as `--dart-define`s:

```bash
flutter run \
  --dart-define=FIREBASE_API_KEY=... \
  --dart-define=FIREBASE_APP_ID=... \
  --dart-define=FIREBASE_MESSAGING_SENDER_ID=... \
  --dart-define=FIREBASE_PROJECT_ID=...
```

Optional defines: `FIREBASE_AUTH_DOMAIN` (web),
`FIREBASE_STORAGE_BUCKET`, `FIREBASE_IOS_BUNDLE_ID` (defaults to
`com.enonymous1.barcodewizard`). All four required defines must
be present; otherwise the app stays in local mode.

In the Firebase Console, enable **Email/Password** under
Authentication and create a **Cloud Firestore** database. Items
live at `users/{uid}/items/{barcode}`; a rules file that only
lets a user touch their own items is:

```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /users/{uid}/items/{barcode} {
      allow read, write: if request.auth != null
                         && request.auth.uid == uid;
    }
  }
}
```

Alternative: run `flutterfire configure` against your project
and pass the generated values as the defines above. Do not
commit the generated `firebase_options.dart` with real values.

## Data layout

One item shape everywhere — local JSON, Firestore document, and
the legacy wire format:

```json
{
  "code": "3017620422003",
  "company": "Ferrero",
  "description": "Nutella",
  "img_url": "https://images.openfoodfacts.org/...",
  "size": "400 g"
}
```

`code` (the barcode) is the identity and the Firestore document
ID. Every other field is optional and decodes to an empty value
when missing.

## Privacy

- Local mode: items and theme preference stay on the device.
  Nothing is uploaded.
- Lookups send only the barcode to Open Food Facts / Open
  Products Facts over HTTPS, with a descriptive `User-Agent`.
- Firebase mode: your email address (sign-in) and saved items
  are stored in your own Firebase project, under your account.
- The camera feed is processed on-device for barcode detection;
  video is never uploaded.

## Limitations

- Product coverage is whatever Open Food Facts and Open
  Products Facts have — strong on packaged food, thinner on
  general merchandise. Misses open as editable placeholders.
- Local and Firestore lists are separate; there is no merge or
  migration between them yet, by design.
- No edit history, sharing, or export. Items are added, viewed,
  edited, and deleted — matching the original scope.
- iOS signing, store release, and a real camera scan need a Mac
  and a physical device; CI proves the iOS build compiles
  unsigned.

## Development

```bash
flutter pub get
dart format --output=none --set-exit-if-changed .
flutter analyze
flutter test
flutter build web --release
```

Screenshots: `python3 tools/capture_screenshots.py` (needs
Playwright + Chromium; serves `build/web` itself).

## Deployment

The live demo is the Flutter web build deployed to GitHub Pages
by `.github/workflows/pages.yml` (validate → build → deploy on
every push to `main`). In the repository settings, **Pages →
Build and deployment → Source must be "GitHub Actions"**, not
"Deploy from a branch" — the workflow builds with
`--base-href /flutter-barcode-wizard/` for the project subpath
and `--no-web-resources-cdn` so CanvasKit is self-hosted instead
of loading from Google's CDN. The deployed build has no Firebase
configuration, so it runs in local/manual-entry mode.

## License

MIT — see [LICENSE](LICENSE).
