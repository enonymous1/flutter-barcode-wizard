# Workflows

Two workflows: CI (three jobs) and Pages (validate → build →
deploy). Every `uses:` reference below was verified against its
repository on 2026-12-15.

## CI (`.github/workflows/ci.yml`)

Runs on pushes and pull requests to `main`. The Flutter version
is pinned in the workflow (`FLUTTER_VERSION`) so an SDK release
cannot break an unrelated change; Dependabot proposes bumps.

| Job | Runner | What it proves |
| --- | --- | --- |
| Format, analyze, test, web build | `ubuntu-latest` | `dart format` check, `flutter analyze`, the full test suite, and that the web build (local/manual-entry mode) compiles. |
| Android debug build | `ubuntu-latest` | The Android app compiles and links its plugins (`flutter build apk --debug`). No Firebase config is needed or used. |
| iOS build (no codesign) | `macos-latest` | The iOS app compiles (`flutter build ios --release --no-codesign`). Signing and a real camera scan still need a Mac and a physical device. |

## Pages (`.github/workflows/pages.yml`)

Runs on pushes to `main` and manual dispatch; deploys the web
build to <https://enonymous1.github.io/flutter-barcode-wizard/>.
Repository settings must have **Pages → Source = "GitHub
Actions"**. Split into three jobs so a failed deploy can be
re-run without rebuilding: `validate` (format/analyze/test)
gates `build`, which compiles with
`--base-href /flutter-barcode-wizard/` (project Pages subpath)
and `--no-web-resources-cdn` (CanvasKit self-hosted, no Google
CDN), then uploads `build/web` as the Pages artifact; `deploy`
only deploys that artifact (no checkout) and is the only job
with `pages: write` + `id-token: write`. Top-level permissions
stay `contents: read`; concurrency group `pages` with
`cancel-in-progress: false` so deploys queue instead of
cancelling each other. The deployed build has no Firebase
configuration and runs in local/manual-entry mode.

## Actions used

| Action | Version | Vendor / link | Typical usage | Role here |
| --- | --- | --- | --- | --- |
| `actions/checkout` | v7 | GitHub — <https://github.com/actions/checkout> | Check out the repository at the triggering commit. | First step of every job. |
| `subosito/flutter-action` | v2 | Community (subosito) — <https://github.com/subosito/flutter-action> | Install a pinned Flutter SDK and cache it. | Provides Flutter 3.50.3 stable in every job. |
| `actions/setup-java` | v6 | GitHub — <https://github.com/actions/setup-java> | Install a JDK distribution/version. | Temurin 17 for the Android Gradle build. |
| `android-actions/setup-android` | v4 | Community (android-actions) — <https://github.com/android-actions/setup-android> | Install the Android SDK command-line tools. | Provides `sdkmanager`; the workflow then installs the platform/build-tools the project declares explicitly. |
| `actions/configure-pages` | v6 | GitHub — <https://github.com/actions/configure-pages> | Enable Pages and detect the site's base path/URL for the build. | Pages build job, before uploading the artifact. |
| `actions/upload-pages-artifact` | v5 | GitHub — <https://github.com/actions/upload-pages-artifact> | Package a directory as the artifact GitHub Pages will serve. | Uploads `build/web` in the Pages build job. |
| `actions/deploy-pages` | v5 | GitHub — <https://github.com/actions/deploy-pages> | Deploy an uploaded Pages artifact to the `github-pages` environment. | The only step of the Pages deploy job; needs `pages: write` + `id-token: write`. |

## Dependabot (`.github/dependabot.yml`)

Grouped monthly updates for `pub` dependencies and for GitHub
Actions — one pull request per ecosystem per month instead of
one per package. Firebase packages (`firebase_core`,
`firebase_auth`, `cloud_firestore`) move as a family; review
them together.
