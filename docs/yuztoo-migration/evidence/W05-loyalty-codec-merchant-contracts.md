# W05 — Loyalty codec and merchant contracts: evidence ledger

- Branch: `migration-code`
- Base: `8009051b` (end of W04)
- Commits: `08e2f9aa` (codec move), `3c24afda` (repository capabilities), plus this ledger
- SDK: Flutter 3.50.1 / Dart 3.14.0

## Part A — ActiveValidationRequest codec → infrastructure

`ActiveValidationFirestoreMapper` (`lib/feature/loyalty/infrastructure/active_validation_firestore_mapper.dart`)
now owns `fromMap` (read), `createPayload` (vitrine) and `bleCreatePayload`
(BLE), plus `statusToWire`. Code moved unchanged; the entity keeps fields,
`isAwaiting/isExpired/isBle/…` and Equatable, and no longer imports
`cloud_firestore`, `firestore_field_readers` or
`merchant/infrastructure/loyalty_program_firestore_mapper.dart` (the audit's
domain → infrastructure edges). `statusToFirestoreString` had no callers; it
became `ActiveValidationFirestoreMapper.statusToWire`.

Callers moved: `FirestoreActiveValidationRepository` (4 sites),
`test/robustness/hostile_input_fuzz_test.dart`,
`test/qa/yuztoo_scenario_automation_test.dart`.

| ID | What is pinned | Check | Old code | After move |
|---|---|---|---|---|
| W05-C1 | vitrine create: exact key set, `status: awaiting`, server-stamped `created_at`, program snapshot map, no photo key when null | `active_validation_codec_test.dart` (real repository, fake Firestore) | PASS | PASS |
| W05-C2 | blank photo omitted, photo trimmed | same | PASS | PASS |
| W05-C3 | BLE create: vitrine keys + `source: ble`, server-stamped `client_ble_connected_at`, trimmed `merchant_display_name` | same | PASS | PASS |
| W05-C4 | blank merchant name omitted | same | PASS | PASS |
| W05-C5 | recycled doc id = clientUid; stale `awaiting` session replaced (old fields gone) | same | PASS | PASS |
| W05-C6 | merchant BLE confirm merges a timestamp, keeps the session | same | PASS | PASS |
| W05-C7 | full document read, incl. int/double coercion and trimmed name | same | PASS | PASS |
| W05-C8 | legacy/unknown values: status → awaiting, source → vitrine, initial program, empty name | same | PASS | PASS |
| W05-C9 | no document → null session (not a failure) | same | PASS | PASS |
| W05-C10 | merchant queue: awaiting only, >15 min sessions dropped | same | PASS | PASS |
| W05-C11 | payloads carry the `FieldValue` server-timestamp sentinel, never a client time | mapper unit test | n/a (API did not exist) | PASS |

The same file ran 10/10 on the old code and 10/10 after the move. No wire
change: the Firestore rules allowlist (exact create keys) is unaffected.

## Part B — MerchantRepository capabilities

New domain interfaces in `lib/feature/merchant/domain/repositories/`;
`MerchantRepository implements` all three and re-exports them, so
`FirestoreMerchantRepository`, `merchantRepositoryProvider` and every
full-contract client compile unchanged.

| Interface | Methods | Clients moved to it |
|---|---|---|
| `MerchantUpdater` | `updateMerchant` | `UpdateStorefront`, `UpdateMerchantLoyaltyProgram`, `UpdateMerchantStorefrontLinks`, `UpdateServiceSettings` |
| `MerchantCreator` | `merchantExists`, `createMerchantAndLinkUser` | `CreateMerchantUseCase`, `CompleteMerchantOnboarding` |
| `GratificationConfigWriter` | `updateGratificationConfig` | `UpdateGratificationConfig` |
| `MerchantRepository` (full) | everything | `UpdateRappelsSettings` (read + update), client home feed, providers, identity edit screen |

| ID | Failure mode / contract | Check | Old code | After |
|---|---|---|---|---|
| W05-D1 | Update-only client forced its double to implement the full repository (incl. `getMerchantsByIds` → `[]` for any input) | `W05-D1 UpdateStorefront runs against an update-only fake` (fake `implements MerchantUpdater` only) | Does not compile: "The argument type '_FakeMerchantRepositoryForUpdate' can't be assigned to the parameter type 'MerchantRepository'" | PASS |
| W05-D1b | update failure through the narrow contract | `W05-D1b update failure through the narrow contract is returned` | (same compile failure) | PASS: `Left('Firestore error')`, 1 call |
| W05-C12 | real bulk reader `[B, A, B, missing]` → `[B, A]` | `merchant_read_contract_test.dart` (real `FirestoreMerchantRepository`, fake Firestore) | adapter untouched in W05 | PASS |
| W05-C13 | order kept across the 10-id `whereIn` chunks (12 ids, reversed) | same | — | PASS |
| W05-C14 | empty input → empty list | same | — | PASS |
| W05-C15 | `getMerchantById` missing doc → `Right(null)` | same | — | PASS |
| W05-C16 | `getMerchantById` read failure (`unavailable`) → `Left(MerchantFailure)`, not "missing" | same (mocked Firestore) | — | PASS |

The structural defect is the subject of W05-D1, so the compile failure on the
old interface is the baseline evidence (coordinator gate: "a missing symbol
proves a structural contract when that is the subject of the check"). The
existing `UpdateStorefront` cases (logo upload, no logo, empty id, failure)
now also run against the narrow fake.

## Doubles compared with the adapter

| Double | Read behaviour claimed | Decision |
|---|---|---|
| `update_storefront_test` fake | none any more (only `updateMerchant`) | narrowed (this package) |
| `client_home_feed_own_merchant_test` fake | `getMerchantsByIds` → `[]`, `getMerchantById` by doc id | full contract kept: its tests use an empty follow list, so `[]` is the true answer there; not a general substitute |
| onboarding fakes (`complete_merchant_onboarding_test`, `create_merchant_use_case_test`) | create + partial update used to set up state | full contract kept (not update-only); can narrow to `MerchantCreator` later |
| `merchant_settings_fidelite_toggle_test` fake | provider-level, full contract | unchanged |

## Commands and results

| Command | Result |
|---|---|
| codec characterization on the old code | 10/10 passed |
| same file after the move + C11 | 11/11 passed |
| `update_storefront_test.dart` with narrowed fake on the old interface | compile error (above) |
| `flutter test --no-pub test/feature/merchant/application/use_cases/` | 20/20 passed |
| `merchant_read_contract_test.dart` | 5/5 passed |
| `flutter test --no-pub test/feature/loyalty/ test/robustness/hostile_input_fuzz_test.dart test/qa/` | 279 passed, 1 skipped |
| `flutter analyze --no-pub` | 0 errors, 11 warnings (unchanged, other owners), 246 infos (−2: edited QA test) |
| `flutter test --no-pub` (full suite) | exit 0, 1,563 passed, 1 skipped (W04: 1,545) |

## Public API changes

- Removed from `ActiveValidationRequest`: `fromFirestoreMap`,
  `toFirestoreCreate`, `toFirestoreBleCreate`, `statusToFirestoreString`
  → `ActiveValidationFirestoreMapper.fromMap / createPayload /
  bleCreatePayload / statusToWire`.
- New: `MerchantUpdater`, `MerchantCreator`, `GratificationConfigWriter`;
  `MerchantRepository` implements and re-exports them (no member removed
  from its contract).
- Constructor parameter types narrowed (names unchanged) in the 7 use cases
  above; callers passing a `MerchantRepository` are unaffected.

## Handoffs

- **Shell (W09) / Store profile (W08):** the validation queue interface
  (`ActiveValidationRepository.watchMerchantQueue`, `watchClientSession`,
  create/BLE methods) is unchanged; the wire format now lives in
  `ActiveValidationFirestoreMapper` — the merchant validation coordinator
  extraction should depend on the repository interface, not on the mapper.
- **Models (W04):** `Merchant` untouched here.

## Unverified / residual

1. `fake_cloud_firestore` drops a deleted-then-set document from collection
   queries (real Firestore does not); W05-C5 therefore checks the recycled
   doc by path.
2. No device run: wire format proven identical on fake Firestore; the
   Firestore rules allowlist was not re-run in the emulator (keys unchanged).
3. `UpdateRappelsSettings` still takes the full repository (needs read +
   update); splitting its constructor would change provider wiring.
