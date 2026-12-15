# In-app update (Android sideload)

## Intent
The app is not on Google Play. Friends install it by hand. Today every
change means a manual reinstall. Add a button that fetches and installs the
newest build from inside the app.

## Goals
- "Check for updates" row in Profile, with the current version.
- If a newer build exists: show the new version and release notes, then an
  "Update" button with download progress. After download, open the Android
  install screen. Data is kept.
- Quiet check once a day at startup. Show a small banner if an update exists.
- One command to ship a release.
- Strings in English, Russian and Uzbek.

## Non-goals
- iOS support. Silent installs. Auto-install without a tap.
- Play Store flow.

## Constraints
- Android only. The "install unknown apps" permission is asked once.
- Updates only install over the old app if the signing key is the same. Builds
  must always come from the same machine and key.
- Build number must grow with every release (versionCode).
- Repo is public, so no token is needed.

## Approaches
1. GitHub Releases + APK asset, app calls the GitHub API (chosen). Free, no
   server work, release notes come for free.
2. Own server with version.json + APK. More control, but more to maintain.
3. Firebase App Distribution. Needs Google accounts for each tester.

## Design
- `UpdateService`: GET `/repos/Ozodbek4252/my-library/releases/latest`.
  Read `tag_name` (like `v1.0.0+2`), `body`, and the `.apk` asset URL. Compare
  the build number with the installed one (`package_info_plus`).
- Download the APK to the cache folder with progress (`http` stream), then
  open it with `open_filex`. Android manifest gets `REQUEST_INSTALL_PACKAGES`
  and a FileProvider path for the cache folder.
- Riverpod provider holds the update state. Profile row and startup banner
  read it. Last check time is saved in `shared_preferences`.
- `scripts/release.sh`: bump the build number in pubspec, build the APK, tag,
  push, and run `gh release create` with the APK attached.

## Left to the builder
Exact widget layout (follow the Profile screen style), error messages for no
network, and unit tests for version compare.
