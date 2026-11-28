# W07 — Privacy and onboarding persistence: evidence ledger

- Branch: `migration-code`
- Base: `eb6b3bce` (end of W06)
- Commits: `46aa6c13` (privacy), `d511b2de` (drafts + integration isolation), plus this ledger
- SDK: Flutter 3.50.1 / Dart 3.14.0

## Part A — Privacy screen

| Before (in `DataPrivacyScreen`) | After |
|---|---|
| `FirebaseFirestore.instance` read of `users/{uid}.analyticsConsent`, merge write, `data_export_requests/{uid}` write | `PrivacyRepository` (merchant_settings/domain) + `FirestorePrivacyRepository` (infrastructure), same documents and payloads |
| `getTemporaryDirectory` + `File.writeAsString` for the portable export | `PortableExportFileWriter` / `TempDirExportFileWriter` (infrastructure); `SharePlus` share stays in the screen; JSON format and file name unchanged |
| consent read once in `initState`; failed read → `loading = false`, `value = false` (usable "off") | `AnalyticsConsentController` — auto-dispose family **per uid**: `ConsentLoading` / `ConsentUnavailable` (unknown) / `ConsentReady(confirmed, pending, lastSaveFailed)`; screen shows « Réessayer » when unknown |
| rollback to `!value` | rollback to the last **confirmed** value; with overlapping saves only the newest decides |
| account deletion | unchanged |

| ID | Case | Named check | Baseline | After |
|---|---|---|---|---|
| W07-D1c | real failed read (no Firebase app) shown as a usable "off" | `data_privacy_no_firebase_test.dart` — `W07-D1c real failed consent read is not shown as a usable "off"` (old screen, no fakes) | FAIL: `Actual: [Switch:Switch(value: off)]` (enabled) | PASS (same test unchanged) |
| W07-D1 | unknown (offline) read → « Réessayer », retry reads real value | `data_privacy_consent_test.dart` | (same defect as D1c) | PASS |
| W07-D1b | denied read (`permission-denied`) → unknown, nothing writable | same | (same defect) | PASS |
| W07-D2 | failed optimistic save → back to confirmed value + « Impossible d'enregistrer votre choix. Réessayez. »; switch disabled while saving | same | characterization (old screen also reverted a single save) | PASS |
| W07-D3 | account switch with an outstanding save: new account shows its own value; late failure for the old uid leaks nothing | same | structural (old screen loaded once, not bound to uid) | PASS |
| W07-C1/C2 | stored value shown; save persists through repository | same | — | PASS |
| W07-C3 ×4 | overlapping saves (on→off): fail/fail → off, fail/ok → off, ok/fail → **on**, ok/ok → off | controller tests | not reachable through the old UI (switch disabled while saving) | PASS |
| W07-C4 | export request through the repository + confirmation dialog | same | — | PASS |

Note: the old switch was disabled during a save, so overlapping saves were
not a live defect; they are pinned at the controller level.

## Part B — Onboarding drafts

`ClientOnboardingDraftStore` and `MerchantOnboardingDraftStore` are now
interfaces (application). SharedPreferences adapters:
`client_onboarding/infrastructure/shared_prefs_client_onboarding_draft_store.dart`,
`merchant_onboarding/infrastructure/shared_prefs_merchant_onboarding_draft_store.dart`
(the merchant JSON codec moved with it). Same keys
(`client_onboarding_draft_<uid>`, `merchant_onboarding_draft_<uid>`), same v1
JSON, same never-throw behaviour; the stale-photo check uses an injectable
`fileExists`. Providers: `clientOnboardingDraftStoreProvider`,
`merchantOnboardingDraftStoreProvider`; `ClientOnboardingScreen` and
`MerchantProfileFormScreen` use them. Role cache and deferred-link storage
untouched.

| ID | Case | Named check | Old static stores | Adapters |
|---|---|---|---|---|
| W07-C5 | client: literal pre-migration v1 JSON restores (step, names, DOB, city, commune with dept/EPCI); purged photo dropped; other account empty | `onboarding_draft_compat_test.dart` | PASS | PASS |
| W07-C6 | client: existing photo kept | same | PASS | PASS |
| W07-C7 | merchant: literal v1 JSON restores every field incl. hours; purged banner dropped, existing logo kept; resume only in same mode; other account empty | same | PASS | PASS |
| W07-C8 | corrupt / foreign values → no draft | same | PASS | PASS |
| (existing) | round trip, resume clamping, per-account, clear after creation, **resume through the real `ClientOnboardingScreen` and merchant flow** | `client_onboarding_draft_test.dart`, `merchant_onboarding_draft_test.dart` (only the store access changed to the adapter) | PASS | PASS |

## Architecture ownership

`test/architecture/onboarding_privacy_persistence_ownership_test.dart`
(`ARCH_ROOT` lets it scan an exported older tree):

| ID | Rule | On the W06 tree (`git archive eb6b3bce`) | Now |
|---|---|---|---|
| W07-A1 | no `shared_preferences` / `cloud_firestore` / `path_provider` / `dart:io` in client & merchant onboarding **application**, `data_privacy_screen.dart`, `analytics_consent_controller.dart` | FAIL, 7: both draft files (`dart:io`, `shared_preferences`), privacy screen (`dart:io`, `cloud_firestore`, `path_provider`) | PASS |
| W07-A2 | no `shared_preferences` in onboarding screens | PASS | PASS |

## W01 handoff — onboarding integration test isolation

`integration_test/onboarding_flow_test.dart` now overrides both draft
providers with per-case in-memory stores, so a case can no longer resume where
an earlier one stopped.

On-device re-run (Samsung SM-A175F, `--flavor dev`, 2026-11-28):

| | W01 run (before) | W07 run (after) |
|---|---|---|
| Cases 2–4 start at « Commencer » | FAIL ×3 (`Found 0 widgets with text "Commencer"` — resumed a leaked draft) | **PASS** — every case starts fresh |
| Client cases overall | 4 failed | 4 failed, **for a different reason** (below) |
| Merchant case | PASS | PASS |

New failure, same in all 4 client cases, line 162: after typing first and
last name, « Date de naissance » never appears. The tap on « Suivant » lands
on another widget (`tap() derived an Offset … that would not hit test`). A
mid-test screenshot shows the **Samsung keyboard open and covering the
« Suivant » button** on the name step; nothing on screen moves the button
above the keyboard. This is an onboarding layout / test-input issue, not
persistence, and is handed back (not fixed in W07):
- product: keep the name-step CTA visible above the keyboard (real users on
  this phone must close the keyboard to find « Suivant »);
- test: close the keyboard (`FocusManager.instance.primaryFocus?.unfocus()` /
  `testTextInput.receiveAction(TextInputAction.done)`) before tapping.
The earlier « Suivant after city » timing question is still open behind it.

## Commands and results

| Command | Result |
|---|---|
| `data_privacy_no_firebase_test.dart` on the old screen | FAIL (above) |
| same, after | PASS |
| `data_privacy_consent_test.dart` | 11/11 passed |
| `onboarding_draft_compat_test.dart` on old static stores / after | 4/4 / 4/4 |
| ownership test with `ARCH_ROOT` = W06 tree / now | A1 FAIL (7) / PASS |
| `flutter test --no-pub test/feature/client_onboarding test/feature/merchant_onboarding test/feature/merchant_settings test/architecture` | 70 passed |
| `flutter analyze --no-pub` | 0 errors, 11 warnings (unchanged), 249 infos (+2: project-wide `material.dart` deprecation in the two new widget tests) |
| `flutter test --no-pub` (full suite) | exit 0, 1,609 passed, 1 skipped (W06: 1,591) |

## Public API changes

- New: `PrivacyRepository`, `PortableExportFileWriter`,
  `FirestorePrivacyRepository`, `TempDirExportFileWriter`,
  `privacyRepositoryProvider`, `portableExportFileWriterProvider`,
  `AnalyticsConsentController`, `AnalyticsConsentState` (+3 variants),
  `analyticsConsentControllerProvider`.
- `ClientOnboardingDraftStore`, `MerchantOnboardingDraftStore`: static
  classes → interfaces (instance `load/save/clear`); adapters
  `SharedPrefsClientOnboardingDraftStore`, `SharedPrefsMerchantOnboardingDraftStore`;
  providers `clientOnboardingDraftStoreProvider`,
  `merchantOnboardingDraftStoreProvider`.
- `merchantOnboardingDataToJson` / `merchantOnboardingDataFromJson` moved to
  the merchant adapter file (`fromJson` takes an optional `fileExists`).

## Unverified / residual

1. On-device client cases still fail on the keyboard-covered « Suivant » (see above; onboarding UI, not W07).
2. `PortableUserDataExport` (application) still reads Firestore directly to
   build the export; not in the W07 brief's list (consent, export request,
   file I/O). `merchant_settings_screen.dart` uses SharedPreferences for its
   own UI flag (other owner).
3. Portable download (share sheet) not exercised in tests: `share_plus` needs
   the platform; the file writer is a thin `path_provider` + `File` adapter.
