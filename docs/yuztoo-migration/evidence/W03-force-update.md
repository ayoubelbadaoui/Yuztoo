# W03 — Force-update gate: evidence ledger

- Branch: `migration-code`
- Base: `acc25c05` (end of W02)
- Commit: `da1a8258` (code + tests), plus this ledger
- SDK: Flutter 3.50.1 / Dart 3.14.0

## Policy implemented

Checked against `docs/crm-handoff-force-update-and-actu.md` ("Offline /
missing doc → app must still open (fail open)"; "set `force: false` → resume
app → gate gone") and the coordinator default. No conflict.

| Situation | Decision | `basis` |
|---|---|---|
| Nothing read yet | loading → gate shows the app | — |
| Read failing, nothing confirmed this session | not required (fail open) | `unavailable` |
| Read failing after a confirmed config | that config still applies (a confirmed block stays; a confirmed non-block stays) | `lastConfirmed` |
| Fresh value (incl. missing doc → disabled) | evaluated normally; releases a block | `fresh` |
| Installed build ≥ floor (after store update + resume) | not required | any |

The last confirmed config lives in `forceUpdateSessionMemoryProvider`: it
survives the resume refresh but is never persisted, so no stale block can
outlive the process. After any failure the listener is re-created after
5 s, 15 s, 30 s, then every 60 s; a value resets the backoff.

## Per-defect register

| ID | Failure mode | Named check | Baseline (before, `acc25c05`) | After |
|---|---|---|---|---|
| W03-D1 | Adapter swallows stream errors (`handleError` with a void callback) | `W03-D1 adapter delivers errors downstream` (real `FirestoreForceUpdateRepository`, mocked snapshots: error → required → error) | FAIL: `Expected: ['error', 'config:true', 'error'] Actual: ['config:true']` | PASS |
| W03-D2 | First-event failure leaves no decision | `W03-D2 first-event failure yields an explicit fail-open decision` | FAIL: `Expected: true Actual: <false>` — "stuck in AsyncLoading<ForceUpdateDecision>" | PASS: not required, basis `unavailable` |
| W03-D3 | After required → error the listener is dead; a released config is never observed until resume | `W03-D3 after required → error, a released config is observed` | FAIL: `Expected: ≥ 2 Actual: <1>` — "listener died and was never re-subscribed" | PASS: re-subscribed, release observed |
| W03-C1 | Policy: confirmed block survives a transient error | `W03-C1 required → transient error keeps the block` | PASS (characterization) | PASS, basis `lastConfirmed` |

The D1–D3 and C1 assertions were run unchanged on the baseline (temporary
probe file) and on the fix; the final file only adds `basis` expectations.

Other coverage (pass after): C2 missing document → disabled; C3 error →
recovery can still block; C4 resume refresh whose first read fails keeps a
confirmed block; C5 installing a build at the floor releases; C6 confirmed
non-mandatory decision kept through errors; C7 disposal cancels listener and
pending retry; C8 backoff values; C9 backoff grows and resets. Widget:
`ForceUpdateGate` shows « Mise à jour requise » while blocked, keeps it
through an error, shows the app after the retried read releases it; and opens
the app when the read fails before any value. Existing mapping and decision
tests unchanged and passing.

## Commands and results

| Command | Result |
|---|---|
| baseline probes on `acc25c05` | exit 1: D1, D2, D3 failed as above; C1 passed |
| same assertions on the fix | 4/4 passed |
| `flutter test --no-pub test/feature/force_update/` | 25/25 passed |
| `flutter analyze --no-pub` | 0 errors, 11 warnings (unchanged, other owners), 248 infos (+1: project-wide `material.dart` deprecation in the new gate test) |
| `flutter test --no-pub` (full suite) | exit 0, 1,469 passed, 1 skipped (W02: 1,455) |

## Public API changes

- `forceUpdateConfigProvider` now yields `ForceUpdateConfigState` (was
  `ForceUpdateConfig`). Only consumer: `forceUpdateDecisionProvider`.
- `installedAppVersionReaderProvider` is typed `InstalledAppVersionSource`
  (new interface; `InstalledAppVersionReader` implements it).
- `ForceUpdateDecision.basis` + `ForceUpdateConfigBasis` (default `fresh`;
  `evaluateForceUpdate` takes an optional `basis`).
- New: `forceUpdateSessionMemoryProvider`, `watchForceUpdateConfigState`,
  `forceUpdateRetryDelay`.
- Removed: `forceUpdateRequiredProvider` (no consumers in lib/, test/,
  integration_test/).
- `refreshForceUpdateProviders`, `ForceUpdateGate`, `ForceUpdateScreen`,
  store URL and copy: unchanged.
- `pubspec.yaml`: `fake_async` declared as a dev dependency (already locked
  at 1.3.3 as transitive; lock entry relabelled only).

## Unverified / residual

1. **No on-device run.** Offline, Firestore serves its local cache instead of
   erroring, so a device run would not exercise the error path; the
   permission/unavailable paths are covered by the adapter, provider and gate
   tests above.
2. **Firestore's own offline cache can serve a previously cached `force: true`
   on a cold start without network.** That is a confirmed value from the SDK,
   not this code's memory; it is released by installing the required build.
3. **Retry is in-process only.** While the app is backgrounded the timer may
   not fire; resume re-subscribes anyway.
