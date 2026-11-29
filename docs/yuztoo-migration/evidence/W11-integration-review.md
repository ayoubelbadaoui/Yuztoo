# W11 — Independent integration review: evidence ledger

- Branch: `migration-code`
- Review base: `a05d0429` (end of W10). Fixes from this review:
  `4e632ff3` (W10 checker bypasses), `c46c1fd0` (W07 consent load), plus
  this ledger. Re-review ran on `c46c1fd0`.
- Method: clean detached worktrees only (no signing material, none of the
  other session's uncommitted Firebase/dev-database edits). Four
  independent reviewer agents (one worktree each) covered W02+W03,
  W04+W05, W06+W07 and W08+W09; the coordinator covered W01, W10 and the
  integrated runs. Every proven-defect row was re-checked by
  **reintroducing the original fault in production code** (tests
  unchanged), running the named test (must fail), restoring, rerunning
  (must pass). Every worktree ended clean.

## Acceptance matrix — audit §3 findings

| §3 finding | Owner rows | W11 verification | Status |
|---|---|---|---|
| High · publishing silently loses delivery | W02-D1…D5 (+D3b) | each reintroduced fault fails its test (e.g. D1 `Expected PromotionDeliveryAudienceUnavailable / Actual NoRecipients`; D4 `Expected <1> Actual <2>` updates; D5 `Expected <2> Actual <0>` notifications). Fakes return real `Left` / rejections; only publish path in lib/ is the tested workflow | **accepted** |
| High · force-update stream swallows errors | W03-D1…D3, C1 | D1 `Expected ['error','config:true','error'] / Actual ['config:true']`; D2 stuck in AsyncLoading; D3 listener never re-subscribed; policy (fail open, confirmed block survives a transient error, fresh config / installed build releases) covered by C1/C2/C4/C5/C6 on the real repository + gate | **accepted** |
| High · build verification vs declared support | W01-D1…D6 | T1/T2 `Actual <-3>` with the old 3.41.0 pin/floor; T3 `Actual <false>` without `--enforce-lockfile`; T4 `Actual ['test/qa/']`; T5 `Actual <false>` without the integration dev dependency. Locked resolution exit 0, lock unchanged. Release packaging: see "Commands" | **accepted** (prod AAB: see residual 1) |
| Medium · SDK assumptions in domain | W05 codec, W06-D1/D1b, W06-A1 | W06-D1 `Expected 'p-ref' / Actual ''`, D1b untrimmed id; W06-A1 fails on a Firestore import (now also double-quoted / export). Domain → SDK and domain → outer layers: **0** edges (architecture ratchet). Active-validation codec C1–C10 run through the real repository; not mutation-tested | **accepted** |
| Medium · two search consumers cast transport rows | W06 MerchantSearch | reviewer mutated cap (200→300), adapter `.limit`, result limit (20→10), filter-before-limit, adapter type filter, name tie-break, score order, accent folding: every one fails a test. Exclusion of members covered by widget test C8 (fake search) | **accepted** |
| Medium · privacy persistence and drafts | W07-D1…D3, C3, A1 | D1/D1b/D2/D3/C3/A1 re-detected. **W07-D1c reopened**: passed with the original fault reintroduced; root cause a real bug (below), fixed in `c46c1fd0`. Drafts: per-account key, stale photo, old v1 JSON re-detected under mutation on the real SharedPreferences adapters | **accepted after W11 fix** |
| Medium · two oversized libraries | W08-D1…D4, W09-D1, D2, D2b, B1, B5, L1, L1b | all re-detected (e.g. D4 `Expected <= 2 / Actual <60>` reads; D2b `Expected <0> / Actual <1>` sign-outs; B1 `Found 0 OAuthCompletionScreen`). OTP reparent: removing `key: _shellBodyKey` fails C1/C1b. Owner-safe NFC: unconditional removal fails D1b | **accepted** |
| Medium · MerchantRepository taxes clients | W05-D1/D1b | widening `UpdateStorefront` back to `MerchantRepository` → compile error on the update-only fake (structural contract; production provider passes the real repository, which implements `MerchantUpdater`) | **accepted** |
| Maintenance · unreachable legacy modal | W08 step 3 | `_openRecordPassageSheet` / `_RecordLoyaltyPassageSheet`: 0 occurrences in lib/; live scan path W08-C3 passes | **accepted** |
| Maintenance · coordinated changes / barrel leakage / role cache | W09 policy + builder, W10-A1…A3 | B1–B5 and policy equivalence (W09); A1/A2/A3 fail on reintroduced import / barrel / export. **Checker bypasses found** (below), fixed in `4e632ff3` | **accepted after W11 fix** |
| Maintenance · redundant `forceUpdateRequiredProvider` | W03 | 0 occurrences in lib/ | **accepted** |
| §5 Freezed / nullable copyWith (Promotion), Merchant | W04-D1×5, D2, D3, D4, M-N1 | each re-detected (e.g. D1 `Expected null / Actual 'https://cdn/x.jpg'`, D4 `Expected <250> / Actual <0>`). Generation reproducible (below) | **accepted** (coverage gap 4) |
| §5 Dart 3 · OAuth `_start`, Either | W10-O1…O8, Either ×5 | characterization; reordering the existing-user refresh before the pending flag fails O3, cancellation shown as error fails O1 | **accepted** |

## Defects found by this review (prioritized)

| # | Severity | Finding | Evidence | Disposition |
|---|---|---|---|---|
| 1 | important | **W07-D1c vacuous + real bug**: when the privacy repository throws synchronously, `_load` (run inside `build`) emitted `ConsentUnavailable` during build and `build` then returned `ConsentLoading` over it → endless spinner, no « Réessayer ». The test only asserted "no usable switch" | strengthened D1c on `a05d0429`: `Expected: exactly one matching candidate / Actual: Found 0 widgets with text "Réessayer"`; reviewer's reintroduction of the original fault passed the old D1c | **fixed** `c46c1fd0` (first read after build). D1c passes; with the original fault reintroduced it fails (`Actual: [Switch(value: off)]`) |
| 2 | important | **Architecture checker bypasses** (W10-A1): a double-quoted import, a feature URI only in a conditional `if (dart.library.io)` alternative, a hand-written file named `*.g.dart` were all accepted | each probe on `a05d0429`: W10-A1 `All tests passed` | **fixed** `4e632ff3` (all quoted URIs incl. alternatives; generated only with generator header); each probe now fails A1; fixture tests pin the forms |
| 3 | important | **Firebase SDK isolation outside domain is not guarded**: 13 inherited imports (4 presentation, 7 application, 1 core config, 1 signup providers) | rule prototype on `c46c1fd0` listed the 13 | **open, deferred**: the other session's uncommitted dev-database work removes 4 of them; an exact-baseline rule would fail their checkout. Add the ratchet (`firebase-outside-infrastructure`) once that work lands |
| 4 | important (coverage) | No test decodes an **old persisted Merchant document** through `MerchantDto.fromFirestore` after the Freezed migration (equality / constructor table only) | reviewer R2 | **open** (W04 owner) |
| 5 | minor | W06-A1 / W07-A1 ownership tests matched only `import '…'` lines | reviewer R3 | **fixed** `c46c1fd0`: import/export, both quotes, same-line conditional; double-quoted Firestore import and a `shared_preferences` export now fail |
| 6 | minor | Overlapping consent saves finishing **out of order** were untested | reviewer: removing the "newest decides" guard left the file green | **fixed** `c46c1fd0`: `W11-C3b` (fails with the guard removed: `Actual (true, true)`) |
| 7 | minor | W09-L1 fix is two half-guards (stream-first / initial-first), each covered only by its own test (L1 / L1b) | reviewer R4 | documented here; no change |
| 8 | minor | `main_shell_body_reparent_test.dart` alone does not detect a lost shell-body key (W09-C1/C1b do) | reviewer R4 | documented |
| 9 | minor | W07 `_disposed` guard redundant / untested (the per-uid family key is the real protection); W04-D2 covers constructor copies, not `copyWith(targetSegments:)` (no lib caller); W05 codec C1–C10 not mutation-tested | reviewers R2, R3 | documented |
| 10 | doc | W09 ledger shell size 2,006 / 2,155 → now **2,009 / 2,158** (W10 link-source injection) | `wc -l` | corrected here |

## Integrated comparisons

| | Audit (28 Nov) | Now (`c46c1fd0`) |
|---|---|---|
| Analyzer | 40 diagnostics: 6 errors, 12 warnings, 22 infos | **0 errors, 8 warnings** (6 protected `setState` in `day_row.part` / `yuztoo_contact_edit_screen.part`, 2 unused elements in tests), 267 infos (252 = Flutter 3.50 `material.dart` deprecation, SDK change) |
| Tests | 1,428 passed, 1 skipped | **1,728 passed, 1 skipped**, exit 0 |
| Skips | 1 | 1 (same: `test/qa/p0_race_fake_firestore_test.dart` parallel double confirm — fake Firestore has no transaction isolation; covered by sequential double tap + rules tests) |
| Models | Freezed 0 / 199 | **2 / 199** (Merchant, Promotion); 197 kept with reasons (`model-ledger-after.tsv`); live code has exactly 2 `@freezed` |
| Store profile library | 4,870 lines in 4 files | **1,173**, no part (12 widget libraries, 3,737 lines) |
| Shell library (`main.dart` + part) | 3,325 | **2,158** (149 + 2,009) |
| Domain → presentation / infrastructure / SDK | 2 / 3 / 2 Firestore imports | **0 / 0 / 0** |
| core → feature (non-wiring) | bottom nav, NFC + others | **0** (hard rule, bypass-proof after `4e632ff3`) |
| application → presentation | 48 (incl. 30 barrels) | **2** (storefront → onboarding category catalogs, ratcheted) |
| Cross-feature | 439 imports + 32 exports, 143 pairs | 502 directives / 144 pairs; 1,255 ratcheted file-level entries (direct + via exports), auth = target of 696 |

## Commands and results (clean worktree)

| Command | Result |
|---|---|
| `flutter pub get --enforce-lockfile --offline` | exit 0, lock unchanged |
| delete both `*.freezed.dart`, `dart run build_runner build --delete-conflicting-outputs` ×2 | pass 1: 35 outputs, regenerated files **byte-identical** to committed (`git diff` empty); pass 2: 0 outputs |
| `flutter analyze --no-pub` | 0 errors, 8 warnings, 267 infos; integration_test/ and test_driver/ compile (infos only) |
| `flutter test --no-pub` | exit 0, **1,728 passed, 1 skipped** (review base `a05d0429`: 1,724 + 1 skip; +3 checker fixture tests, +1 W11-C3b) |
| `flutter build appbundle --release --flavor prod` | exit 1 in 9 s, by design: `Release builds require android/key.properties` (no signing material in review worktrees) |
| `flutter build appbundle --release --flavor dev` | exit 0, `app-dev-release.aab` 85.2 MB (debug-signed, not uploadable) |
| `flutter build apk --release --flavor dev` + `tool/check_release_plugins.sh` | exit 0, `app-dev-release.apk` 94.8 MB; guard exit 0: `integration_test` absent from the registrant and the APK |
| mutation runs (reviewers + coordinator) | 52 proven-defect / guard checks (W01 5, W02 8, W03 4, W04 5, W05 2, W06 3, W07 8, W08 5, W09 7, W10 5) + extra probes (search limits, draft keys, OTP key, NFC owner, checker bypasses): all re-detected except W07-D1c (fixed in `c46c1fd0`) |

## Unverified / residual

1. **Prod AAB from the reviewed commit not produced**: the Gradle guard
   (`android/app/build.gradle.kts:84`) requires `android/key.properties`
   for prod release tasks, and signing material is not copied into review
   worktrees. Release packaging was exercised on the dev flavor (same
   build logic, debug-signed, not uploadable). W01 produced a signed prod
   AAB locally on its own base.
2. **No device / emulator run** (Samsung paused by the user, no emulator
   on this machine): integration tests and the driver are compile-checked
   only; lifecycle, BLE, NFC, push and link behaviour are covered by
   simulated tests, not device confirmation.
3. Open rows: #3 (SDK isolation ratchet, deferred) and #4 (Merchant legacy
   decode fixture).
4. Firestore rules / emulator, Cloud Functions and live backend were not
   part of this review.
