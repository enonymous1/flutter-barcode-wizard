# AGENTS.md

Barcode Wizard v3: Flutter (Android/iOS/web) rebuild of the 2023
UIKit / SwiftUI barcode scanner. Local-first hybrid storage —
the app must run fully with zero Firebase configuration; signing
in switches the item store to Firestore.

## Commands

- Install: `flutter pub get` (Flutter 3.50.3 stable / Dart 3.14.3)
- Dev/run: `flutter run` (add `--dart-define=FIREBASE_*` values
  from the README to enable Firebase)
- Test: `flutter test` · Single test: `flutter test test/lookup_service_test.dart`
- Lint/format/build: `dart format --output=none --set-exit-if-changed .`,
  `flutter analyze`, `flutter build web`, `flutter build apk --debug`

Done means: format check, analyze, full test suite, and web
build pass on the exact tree being delivered, reported with real
numbers. Never claim a gate passed without running it.

## Boundaries

Always:
- Keep behavior parity with Swift v2 unless the CHANGELOG names
  the change; the ported tests are the spec.
- Keep services behind their interfaces (`ProductLookupService`,
  `ItemStore`, `AuthService`) with fakes usable in tests.
- Keep local mode fully functional: no account UI, no crash, no
  setup dead-end when Firebase is unconfigured.
- Regenerate screenshots with `tools/capture_screenshots.py`
  after UI changes; never hand-edit shots or the manifest.

Ask first:
- Adding a dependency, changing the Firestore layout
  (`users/{uid}/items/{barcode}`), or merging local items into
  Firestore.
- Any live step: store release, Firebase project changes.

Never:
- Commit Firebase config (`google-services.json`,
  `GoogleService-Info.plist`, `firebase_options.dart` with real
  values) or any secret.
- Silently migrate or overwrite local items on sign-in.
- Weaken the contrast, deduplication, or lookup-error tests to
  go green.

## Further context

- `README.md` — lineage, setup, Firebase defines, limitations;
  keep truthful when behavior changes.
- `docs/workflows.md` — read before touching `.github/workflows/`.
- `CHANGELOG.md` — what changed per stack; update in the same
  commit as behavior changes.
