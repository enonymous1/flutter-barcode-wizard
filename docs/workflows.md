# Workflows

One workflow, three jobs. Every `uses:` reference below was
verified against its repository on 2026-12-15.

## CI (`.github/workflows/ci.yml`)

Runs on pushes and pull requests to `main`. The Flutter version
is pinned in the workflow (`FLUTTER_VERSION`) so an SDK release
cannot break an unrelated change; Dependabot proposes bumps.

| Job | Runner | What it proves |
| --- | --- | --- |
| Format, analyze, test, web build | `ubuntu-latest` | `dart format` check, `flutter analyze`, the full test suite, and that the web build (local/manual-entry mode) compiles. |
| Android debug build | `ubuntu-latest` | The Android app compiles and links its plugins (`flutter build apk --debug`). No Firebase config is needed or used. |
| iOS build (no codesign) | `macos-latest` | The iOS app compiles (`flutter build ios --release --no-codesign`). Signing and a real camera scan still need a Mac and a physical device. |

## Actions used

| Action | Version | Vendor / link | Typical usage | Role here |
| --- | --- | --- | --- | --- |
| `actions/checkout` | v7 | GitHub — <https://github.com/actions/checkout> | Check out the repository at the triggering commit. | First step of every job. |
| `subosito/flutter-action` | v2 | Community (subosito) — <https://github.com/subosito/flutter-action> | Install a pinned Flutter SDK and cache it. | Provides Flutter 3.50.3 stable in every job. |
| `actions/setup-java` | v6 | GitHub — <https://github.com/actions/setup-java> | Install a JDK distribution/version. | Temurin 17 for the Android Gradle build. |
| `android-actions/setup-android` | v4 | Community (android-actions) — <https://github.com/android-actions/setup-android> | Install the Android SDK command-line tools. | Provides `sdkmanager`; the workflow then installs the platform/build-tools the project declares explicitly. |

## Dependabot (`.github/dependabot.yml`)

Grouped monthly updates for `pub` dependencies and for GitHub
Actions — one pull request per ecosystem per month instead of
one per package. Firebase packages (`firebase_core`,
`firebase_auth`, `cloud_firestore`) move as a family; review
them together.
