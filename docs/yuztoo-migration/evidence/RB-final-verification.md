# Release blockers — final integrated verification

- Reviewed SHA: `4ab08751`. `origin/migration-code` had not advanced, so no newer work needed to be preserved.
- Integrated, verified SHA: `2f113f5e` (branch `release-blockers`, local, not pushed). This ledger is committed on top of it.
- Worker commits:
  - `07c43065` RB-1
  - `02b69cfe` RB-2
  - `55ef527d` RB-3
  - `214762ab` RB-4a
  - `ac934490` RB-4b
  - plus one ledger commit per job
- The jobs ran one after another, not as parallel workers. The user's rule is one package at a time.
- Toolchain:
  - Flutter 3.50.1 (CI pin)
  - JDK 17.0.18
  - Node 25.2.1 locally; CI uses 20
- Device: Samsung Galaxy A17 (SM-A175F), Android 17

## Defects

| ID | Defect | Kind | Named regression | Before → after | Ledger |
|---|---|---|---|---|---|
| RB-1 | Two-store owner: A's promotion delivered as B (publish and retry) | product | `RB-1 store switch mid-publish…`, `RB-1 delivery-only retry with B selected…` + 3 unresolved/unauthorized cases | B got the writes (`Actual: <3>`) → only A's followers, A's name | RB-promotion-delivery.md |
| RB-2a/b/c | Failed CRM read (loyalty rows / manual labels / thresholds) widened a targeted promotion | product | `RB-2a…`, `RB-2b…`, `RB-2c…` | `Actual: ['f_new','f_vip']` → `AudienceUnavailable(segments)`, 0 writes | RB-promotion-delivery.md |
| RB-2d | Same flaw in the merchant's targeted manual send | product | `RB-2d targeted manual send…` | widened → `Left`, 0 writes | RB-promotion-delivery.md |
| RB-1+2 | Combined: targeted promotion of A, segment read fails, switch to B, retry | product | `RB-1+RB-2 combined…` | `Recorded` (widened) → exactly 1 eligible follower of A, 1 publish | RB-promotion-delivery.md |
| RB-3a | Keyboard hides « Suivant » on the client name step (Galaxy A17) | product | `RB-3a Galaxy A17, keyboard open on the name step…` | bottom 513.4 > keyboard top 473.6 → visible, tappable | RB-android-onboarding.md |
| RB-3b | Fast double tap skips the city step | product | `RB-3b fast double tap…` | city step skipped → city step | RB-android-onboarding.md |
| F-1 | `pickCity` tapped the search field, not a result | fixture | device cases (city) | `Found 0 widgets with text "Suivant"` → pass | RB-android-onboarding.md |
| F-2 | Test faked the derived auth provider; finish built the Firebase auth controller | fixture | device case `city is optional…` | `[core/no-app]` → pass | RB-android-onboarding.md |
| RB-4a | CI analyzer gate: 8 warnings, exit 1 | CI | the analyzer step itself + characterization tests | exit 1 → exit 0 | RB-ci-gate-and-force-update.md |
| RB-4b | Failed installed-version re-read lifted a confirmed mandatory update | product (defensive) | `RB-4b confirmed block → resume → installed-version read fails…` | app shown → still blocked | RB-ci-gate-and-force-update.md |

## Final checks on `2f113f5e` (serial, in the integration worktree)

| Step | Command | Result |
|---|---|---|
| Locked resolution | `flutter pub get --enforce-lockfile` | exit 0 |
| Codegen, pass 1 | `dart run build_runner build --delete-conflicting-outputs` + `git diff --exit-code -- '*.freezed.dart' '*.g.dart'` | exit 0 / exit 0 (no diff) |
| Codegen, pass 2 | same | exit 0 / exit 0 (no diff) |
| Analyzer (CI step) | `flutter analyze --no-fatal-infos` | **exit 0**: 0 errors, 0 warnings, 270 infos |
| Full Flutter suite | `flutter test` | **exit 0**: 1,757 passed, 1 skipped |
| Firestore rules | `cd test/firebase-rules && npm ci && npm test` (local emulator, project `yuztoo-rules-test`) | **exit 0**: 53/53 tests, 2/2 suites |
| Android onboarding | `flutter test integration_test/onboarding_flow_test.dart -d RFGL71J08NB --flavor dev --no-pub` | **exit 0**: 5/5, no "would not hit" warnings |
| Dev release APK | `flutter pub get --enforce-lockfile && flutter build apk --release --flavor dev` | **exit 0** (`app-dev-release.apk`, 94.8 MB) |
| Release plugin check | `tool/check_release_plugins.sh` | **exit 0**: `integration_test` absent from registrant and APK |
| Prod signed AAB | `flutter build appbundle --release --flavor prod` | **blocked**, exit 1: "Release builds require android/key.properties" |
| Working tree | `git status --short` | clean after every step |

Two notes on these runs:
1. **One packaging run failed, and the cause was my script, not the code.** I built the release APK with `--no-pub` straight after the device test. The registrant that the test had generated was still there, so it compiled `IntegrationTestPlugin`, and the build failed with `package dev.flutter.plugins.integration_test does not exist`. After a locked `pub get`, which is what CI does, the build and the plugin check pass. The lesson: never build a release with `--no-pub` straight after an integration-test run.
2. **Why the signed AAB is blocked.** `android/app/build.gradle.kts` reads only `rootProject.file("key.properties")` and has no environment-variable route. The established signing file lives only in the user's main checkout. It can't be used without either copying signing material into the worktree or building from the user's checkout, which holds other uncommitted work and is not at the integrated SHA. Both are excluded by the brief. Nothing from the signing setup was read, copied or logged.

## Outstanding

1. **Prod signed AAB:** must be built from `2f113f5e` in the authorized signing setup.
2. **Server fan-out (unowned):** `onPromotionCreated` (Cloud Functions), which runs on promotion creation, shows the same audience widening on a failed read on inspection. It also ignores the merchant's thresholds. Not fixed, and outside W12's scope.
3. **W12 (independently owned):**
   - Account-deletion cleanup (BE-01) and scheduled-job recovery (BE-02) remain **outstanding**.
   - `origin/develop` holds the brief (`4dbc4676`) but no implementation or regressions that I could verify.
4. **Merchant onboarding:** probably has the same double-tap mechanism as RB-3b, and its device case relies on `warnIfMissed: false`.
5. **Not done:**
   - no iPhone run
   - no Pixel emulator re-run
   - CI not run remotely (nothing pushed)
   - no store upload, deployment or push
