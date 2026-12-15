# In-app update Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Let the Android app find, download and install the newest GitHub Release APK from inside Profile.

**Architecture:** A pure `ReleaseInfo` parser and version compare, an `UpdateService` that talks to GitHub and downloads the APK, a Riverpod notifier that holds the update state, and UI in Profile plus a daily startup check. A shell script publishes releases.

**Tech Stack:** Flutter, Riverpod 3, `http`, `shared_preferences`, new: `package_info_plus`, `open_filex`.

**Spec:** docs/superpowers/specs/2026-12-15-in-app-update-design.md

## Global Constraints

- Repo: `Ozodbek4252/my-library`. Endpoint: `https://api.github.com/repos/Ozodbek4252/my-library/releases/latest`. No token.
- Tag format: `v<name>+<build>`, for example `v1.0.0+2`. Compare the build number only.
- Android only. On other platforms the Profile row is hidden.
- Strings in en, ru and uz ARB files. Code comments in simple English.
- Release APK asset name ends with `.apk`.

## Review Focus

- No network or GitHub rate limit (HTTP 403/404): show a calm "Couldn't check" toast; no crash, no banner.
- Latest release has no `.apk` asset: treat as "up to date".
- Tag is malformed (`latest`, `v1.0.0`, no `+`): treat as "up to date".
- Download is cut halfway: delete the partial file, show an error, allow retry.
- Installed build is newer than latest release (dev build): treat as "up to date".

---

### Task 1: Release parsing and version compare

**Files:**
- Create: `lib/data/update/release_info.dart`
- Test: `test/release_info_test.dart`

**Interfaces:**
- Produces: `class ReleaseInfo { final String versionName; final int build; final String notes; final Uri apkUrl; }` and `ReleaseInfo? ReleaseInfo.tryParse(Map<String, dynamic> githubJson)`; `bool ReleaseInfo.isNewerThan(int installedBuild)`.

- [ ] **Step 1: Write failing tests** in `test/release_info_test.dart`: `tryParse` of `{tag_name:'v1.0.0+2', body:'Fix', assets:[{name:'app.apk', browser_download_url:'https://x/app.apk'}]}` gives `build == 2`, `versionName == '1.0.0'`, `notes == 'Fix'`. Returns null for tag `'latest'`, tag `'v1.0.0'`, and for assets with no `.apk`. `isNewerThan(1)` is true, `isNewerThan(2)` false, `isNewerThan(3)` false.
- [ ] **Step 2: Run** `flutter test test/release_info_test.dart`. Expected: FAIL (file missing).
- [ ] **Step 3: Implement** `ReleaseInfo` as above. Use a regex `^v?(\d+\.\d+\.\d+)\+(\d+)$` on `tag_name`; pick the first asset whose name ends in `.apk`; missing body becomes `''`.
- [ ] **Step 4: Run the test again.** Expected: PASS.
- [ ] **Step 5: Commit** `git add lib/data/update test/release_info_test.dart && git commit -m "feat: parse GitHub release info"`

### Task 2: UpdateService and Android setup

**Files:**
- Create: `lib/data/update/update_service.dart`, `android/app/src/main/res/xml/file_paths.xml`
- Modify: `pubspec.yaml`, `android/app/src/main/AndroidManifest.xml`, `lib/core/config.dart`
- Test: `test/update_service_test.dart`

**Interfaces:**
- Consumes: `ReleaseInfo` (Task 1).
- Produces: `class UpdateService { UpdateService({http.Client? client, required String repo}); Future<ReleaseInfo?> fetchLatest(); Future<File> download(ReleaseInfo r, {required void Function(double) onProgress}); Future<void> install(File apk); }`. `fetchLatest` returns null on any HTTP error or parse failure (never throws). `download` deletes the partial file and rethrows on failure.
- `AppConfig.updateRepo` const = `'Ozodbek4252/my-library'`.

- [ ] **Step 1: Add deps** `flutter pub add package_info_plus open_filex`.
- [ ] **Step 2: Write failing tests** using `package:http/testing.dart` `MockClient`: 200 with valid JSON gives a `ReleaseInfo`; 403 gives null; invalid JSON gives null; `download` streams bytes, calls `onProgress` ending at `1.0`, and writes the file in a temp dir; a client that errors mid-stream leaves no file and throws.
- [ ] **Step 3: Run tests.** Expected: FAIL.
- [ ] **Step 4: Implement** `UpdateService`. Save to `getTemporaryDirectory()/update/shelf-<build>.apk` (the test passes a temp dir through an optional `cacheDir` parameter). `install` calls `OpenFilex.open(path, type: 'application/vnd.android.package-archive')`.
- [ ] **Step 5: Android setup.** Manifest: add `REQUEST_INSTALL_PACKAGES` permission. `file_paths.xml`: `<cache-path name="update" path="update/"/>`. Add the `open_filex` provider entry only if the plugin README for the installed version requires one.
- [ ] **Step 6: Run tests.** Expected: PASS. Run `flutter analyze`. Expected: no new issues.
- [ ] **Step 7: Commit** `feat: add update service and install permission`

### Task 3: State, Profile row, startup banner, strings

**Files:**
- Create: `lib/features/profile/application/update_controller.dart`, `lib/core/widgets/update_banner.dart`
- Modify: `lib/core/providers.dart`, `lib/features/profile/presentation/profile_screen.dart`, `lib/app.dart` (or `app_shell.dart`, wherever the root scaffold lives), `lib/l10n/app_en.arb`, `app_ru.arb`, `app_uz.arb`
- Test: `test/update_controller_test.dart`, `test/update_row_test.dart`

**Interfaces:**
- Consumes: `UpdateService`, `ReleaseInfo`.
- Produces: `updateServiceProvider`, `installedBuildProvider` (`FutureProvider<int>`, reads `package_info_plus`), and `updateControllerProvider` (`NotifierProvider<UpdateController, UpdateState>`). `UpdateState` is a sealed class: `UpdateIdle`, `UpdateChecking`, `UpdateUpToDate`, `UpdateAvailable(ReleaseInfo)`, `UpdateDownloading(ReleaseInfo, double)`, `UpdateFailed`. Methods: `Future<void> check({bool quiet = false})`, `Future<void> downloadAndInstall()`, `Future<void> checkIfDue()` (skips if last check under 24 h ago; key `update_last_check` in `shared_preferences`).

- [ ] **Step 1: Write failing controller tests** with a fake `UpdateService`: newer build gives `UpdateAvailable`; same or older build gives `UpdateUpToDate`; null from service gives `UpdateFailed` for a manual check but stays `UpdateIdle` when `quiet: true`; `checkIfDue` does nothing when `update_last_check` is under 24 h old; `downloadAndInstall` emits `UpdateDownloading` with growing progress, then calls `install`; a download error gives `UpdateFailed`.
- [ ] **Step 2: Write failing widget test** in `test/update_row_test.dart` (copy the setup from `test/feedback_row_test.dart`): Profile shows the row "Check for updates" with the installed version; with `UpdateAvailable` overridden it shows the new version, the notes and an "Update" button.
- [ ] **Step 3: Run both tests.** Expected: FAIL.
- [ ] **Step 4: Implement** the controller and providers. Replace the hard-coded `_version = '1.0'` in `profile_screen.dart` with the real version from `package_info_plus`.
- [ ] **Step 5: Implement UI.** Add the `FieldRow` after Feedback, shown only when `Platform.isAndroid`. Tap runs `check()`; when available, open an `AppSheet` (see `lib/core/widgets/app_sheet.dart`) with version, notes, progress bar and the Update button. Add `UpdateBanner` at the top of the app shell; it shows only for `UpdateAvailable`, and tapping it opens Profile. Call `checkIfDue()` once from the shell's `initState`.
- [ ] **Step 6: Add strings** (en, ru, uz): `updateCheck`, `updateUpToDate`, `updateAvailable(version)`, `updateButton`, `updateDownloading`, `updateFailed`, `updateBanner(version)`. Run `flutter gen-l10n`.
- [ ] **Step 7: Run** `flutter test`. Expected: all pass. Run `flutter analyze`. Expected: no new issues.
- [ ] **Step 8: Commit** `feat: check for and install app updates from Profile`

### Task 4: Release script

**Files:**
- Create: `scripts/release.sh`
- Modify: `README.md` (short "Releasing" section)

- [ ] **Step 1: Write** `scripts/release.sh "<notes>"`. It must: stop if the git tree is dirty; read `version:` from `pubspec.yaml`; add 1 to the build number and write it back; run `flutter build apk --release`; commit `chore: release vX+N`; tag `vX+N`; push the branch and tag; run `gh release create vX+N build/app/outputs/flutter-apk/app-release.apk --notes "<notes>"`.
- [ ] **Step 2: Verify** with `bash -n scripts/release.sh` (expected: no output) and `shellcheck` if installed. Do not run a real release in this task.
- [ ] **Step 3: Document** in the README: build only from this Mac so the signing key stays the same; the friend installs the first APK by hand once, updates come from the app after that. Also note the first version with this feature must be installed by hand (older builds have no update button).
- [ ] **Step 4: Commit** `chore: add release script`

## Self-review notes
- Spec coverage: Profile row (Task 3), release notes and progress (Task 3), daily check and banner (Task 3), one-command release (Task 4), three languages (Task 3), install permission and FileProvider (Task 2).
- Types match: `ReleaseInfo`, `UpdateService`, and `UpdateState` names are the same in all tasks.
