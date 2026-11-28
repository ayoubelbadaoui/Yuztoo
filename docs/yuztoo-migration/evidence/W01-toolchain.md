# W01 — Toolchain and verification: evidence ledger

- Branch: `migration-code`
- Base: `7cfcebb8` (develop tip; contains audited `63924a28`)
- Commits: `981fad2f` (pins, floor, lock, CI, tests), `e924f8a8` (release guard), plus this ledger
- Local SDK: Flutter 3.50.1 (tag on `origin/stable`), Dart 3.14.0, JDK 17
- Package language version: unchanged, Dart 3.3 (`sdk: ">=3.3.0 <4.0.0"`)

## Root cause

`pubspec.lock` requires Flutter `>=3.44.0` because of `app_links 7.2.2` (and its
platform packages) and `google_sign_in_android 7.2.18`. `pubspec.yaml` declared
`>=3.41.0` and CI installed `3.41.0`, so CI could not use the committed lock.
Separately, `integration_test` was commented out of `dev_dependencies` to stop
`IntegrationTestPlugin` being registered into release builds, which left both
integration entry points and the driver failing analysis (6 errors).

## Per-defect register

| ID | Failure mode | Check | Baseline (before) | After |
|---|---|---|---|---|
| W01-D1 | CI Flutter pin below the lock's floor | `W01-T1 CI Flutter pin satisfies the lockfile Flutter floor` | FAIL: `Actual: <-3>` — "CI installs Flutter 3.41.0 but pubspec.lock requires >=3.44.0" | PASS (pin 3.50.1) |
| W01-D2 | Declared Flutter support below what the graph needs | `W01-T2 pubspec Flutter floor is not below the lockfile floor` | FAIL: "pubspec.yaml declares >=3.41.0 but the locked packages require >=3.44.0" | PASS (`>=3.44.0`) |
| W01-D3 | CI re-resolves instead of using the lock | `W01-T3 CI resolves dependencies with the committed lockfile` | FAIL: `[run: flutter pub get]` | PASS (`--enforce-lockfile`) |
| W01-D4 | CI runs only `test/qa/` | `W01-T4 CI runs the full Flutter test suite` | FAIL: "CI restricts the suite to (test/qa/)" | PASS (`flutter test`) |
| W01-D5 | Integration package undeclared → entry points and driver don't compile | `W01-T5 integration entry points have their SDK package declared` + `flutter analyze` | FAIL: "2 integration entry point(s) and the driver import package:integration_test, but pubspec.yaml does not declare it"; analyzer 6 errors | PASS; analyzer 0 errors |
| W01-D6 | Dev-only plugin leaking into release packaging | `tool/check_release_plugins.sh` (CI job `android-release-packaging`) | Original javac failure not reproducible on Flutter 3.50.1 (dev plugins are excluded from release). Negative control on a debug APK: FAIL on registrant and dex, exit 1 | dev release APK: OK; prod release AAB: OK |

T1–T5 live in `test/toolchain/toolchain_consistency_test.dart` and run in the
normal `flutter test` path.

## Commands and results (local)

| Command | Result |
|---|---|
| `flutter test --no-pub test/toolchain/toolchain_consistency_test.dart` (baseline) | exit 1, 5/5 failed with the assertions above |
| same, after fix | exit 0, 5/5 passed |
| `flutter pub get` | lock gains only `integration_test`, `flutter_driver`, `fuchsia_remote_debug_protocol`, `process`, `sync_http`, `webdriver`; 0 existing lines changed |
| `flutter analyze --no-pub` (baseline) | 267 issues: 6 errors, 12 warnings, 249 infos, exit 1 |
| `flutter analyze --no-pub` (after) | 258 issues: 0 errors, 12 warnings, 246 infos, exit 1 (warnings, see residuals) |
| `flutter test --no-pub` (full suite, after) | exit 0, 1,435 passed, 1 skipped |
| `flutter build apk --release --flavor dev` | exit 0, `app-dev-release.apk` 94.6 MB |
| `tool/check_release_plugins.sh` on dev release APK | exit 0, OK |
| `flutter build apk --debug --flavor dev` + check (negative control) | check exit 1, FAIL on registrant and dex, as intended |
| `flutter build appbundle --release --flavor prod` | exit 0, `app-prod-release.aab` 85.0 MB, signed locally with the upload key; not uploaded |
| `tool/check_release_plugins.sh` on prod release AAB | exit 0, OK |
| Integration entry points on Android emulator (Medium Phone API 36.1, dev flavor) | see "Integration runs" |

Full-suite count vs audit (1,428 + 1 skip): +5 are T1–T5; +2 come from the
user's untracked `test/core/shared/widgets/leave_onboarding_dialog_test.dart`,
which runs locally but is not in the repository.

## Integration runs

Device: Samsung SM-A175F (`RFGL71J08NB`), USB, `--flavor dev` (separate
"Yuztoo Dev" app; the installed prod app was not replaced). The Android
emulator was not used: the host could not run it.

| Entry point | Compile + install | Runtime |
|---|---|---|
| `flutter test integration_test/app_smoke_test.dart -d RFGL71J08NB --flavor dev` | OK | exit 0, 1/1 passed |
| `flutter test integration_test/onboarding_flow_test.dart -d RFGL71J08NB --flavor dev` | OK | exit 1, 1 passed (merchant), 4 failed (client) |

Compile-level verification of both entry points and the driver is done (they
build, install and start on a real device). The onboarding runtime failures
are test-content / app-behaviour issues, handed off to the onboarding owner
(W07), not toolchain defects:

1. **Cases 2–4 — test isolation.** `Found 0 widgets with text "Commencer"` in
   `fillNameStep` (line 94). The test never clears SharedPreferences, and
   `ClientOnboardingDraftStore` keeps one draft per account (`it-client`), so
   after case 1 advances, later cases resume mid-flow instead of at the start.
   The draft also persists on the device between runs. Fix: reset the draft /
   prefs in `setUp` (owner W07).
2. **Case 1 — CTA after choosing a city.** At line 138, 400 ms after picking
   Héricourt, `Found 0 widgets with text "Suivant"` ("city chosen → CTA must
   read « Suivant » immediately"). The CTA is
   `hasCity ? 'Suivant' : 'Passer cette étape'`
   (`client_onboarding_screen.part.dart:496`). Either the regression this test
   guards against is back, or 400 ms is too short on this phone. Not
   diagnosed further here (owner W07).

Raw logs were kept in the session scratchpad, not in the repository.

## Residuals and handoffs

1. **CI `Analyze` step still fails on 12 pre-existing warnings.** `flutter analyze`
   exits 1 on warnings even with `--no-fatal-infos`. They are the audit's §7
   warnings and belong to other owners; no exclusions were added.
   - `lib/main.dart:78` duplicate import → W09 (shell)
   - `lib/feature/store_profile/presentation/store_profile_screen.part.dart:527` unnecessary `!` → W08
   - `lib/feature/promotions/application/providers.dart:4` unused import → W02
   - `lib/feature/storefront/presentation/widgets/day_row.part.dart:169`, `lib/feature/yuztoo_contact/presentation/yuztoo_contact_edit_screen.part.dart:300,306,310,325,339` protected `setState` from part extensions → W10 (shared boundaries / time-slot picker) — needs coordinator assignment
   - `lib/feature/rappels/presentation/rappels_screen.dart:6` unused import → unassigned
   - `test/feature/discovery/domain/discovery_merchant_search_test.dart:8` unused parameter → W06
   - `test/feature/onboarding_small_screen_test.dart:26` unused element → unassigned
2. **229 `deprecated_member_use` infos** come from Flutter 3.47+ deprecating
   `package:flutter/material.dart` in favour of `package:material_ui`. Not fatal.
   Migrating is a separate decision and is not part of the audit.
3. **GitHub CI not observed.** Nothing was pushed. The pinned `3.50.1` is on
   `origin/stable` locally; that `subosito/flutter-action` downloads it, and that the
   Ubuntu packaging job passes, are unverified until a push.
4. **Original javac leak not reproduced.** On Flutter 3.50.1 the release build
   excludes dev plugins, so the D6 guard is preventive; it is proven by the
   debug-APK negative control, not by reproducing the old failure.
5. **Generator constraints unchanged** (`build_runner`, `freezed`,
   `json_serializable`): handoff to W04.
