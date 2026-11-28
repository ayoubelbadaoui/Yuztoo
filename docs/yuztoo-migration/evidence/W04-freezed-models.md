# W04 — Freezed and model compatibility: evidence ledger

- Branch: `migration-code`
- Base: `fdecd462` (end of W03)
- Commits: `eafeca5d` (Promotion + DTO mapping + `build.yaml`),
  `9c643fb5` (Merchant + CI generation check), plus this ledger
- Tools: Flutter 3.50.1 / Dart 3.14.0, freezed 2.5.8, freezed_annotation 2.4.4,
  build_runner 2.4.14 (all already locked; no dependency change)

## Decisions

| Model | Decision | Why |
|---|---|---|
| `Promotion` | **Freezed**, `@Freezed(equal: false)` | Identity equality kept: no caller compares promotions by value (inventory: no `==`, `Set`, `Map` key, `contains`/`indexOf`). Explicit `copyWith(field: null)` clear is wanted (`create` already tried to clear `imageUrl`). `targetSegments` copied at construction. |
| `Merchant` | **Freezed**, value equality, `makeCollectionsUnmodifiable: false` | Equivalent: Equatable `props` covered all 42 fields, so generated equality matches; 13 constructor defaults reproduced; getters, `isValid()` and docs kept; collections stored as given, as before. |
| `PromotionDto` | Keep manual | Firestore-aware (`Timestamp`, missing/legacy fields, date fallback to "now", string client types). Gained `fromDomain`, the single write mapping. |
| `EmailAddress` | Keep manual | All 4 production constructions (`SignupWithEmail`, `VerifyPhoneAndCreateUser`, `SignInWithEmailPassword`, `SendPasswordResetEmail`) check `EmailAddress.isValid` first, so the release-stripped `assert` is never the only guard. Now pinned by tests. |
| Other 196 | Keep manual, reason per row | `model-ledger-after.tsv` (same 199 rows as the audit ledger, plus `freezed_after`, `decision`, `reason`). |

Reason codes in `model-ledger-after.tsv`:

| Code | Meaning | Rows |
|---|---|---:|
| M | migrated to Freezed | 2 |
| R1 | Equatable / manual `copyWith` works; migrate when a caller needs explicit clear | 35 |
| R2 | domain-specific equality (`MerchantCategory`/`MerchantBenefit` by id/title, `TimeSlot` by range, …) | 5 |
| R3 | sealed outcome or variant (`AuthState`, `ScanVisitResult`, failures in sealed hierarchies, …) | 88 |
| R4 | standalone failure type | 7 |
| R5 | Firestore DTO | 7 |
| R6 | mutable observation (`BleDiscoveredDevice`) | 1 |
| R7 | UI-only configuration | 22 |
| R8 | validated value object (`EmailAddress`, `Password`, `ValueObject`) | 3 |
| R9 | plain immutable class, no equality/copy need found | 29 |

## Before / after counts (audit denominator: 199 model classes)

| | Before | After |
|---|---:|---:|
| Freezed | 0 / 199 | 2 / 199 |
| Manual | 199 / 199 | 197 / 199 |
| Equatable through ancestry | 98 | 97 (`Merchant` now Freezed value equality) |
| Explicit `copyWith` (hand-written) | 22 | 20 |

## Per-defect register

| ID | Failure mode | Introduced at | Named check | Baseline (hand-written model) | After |
|---|---|---|---|---|---|
| W04-D1 ×5 | `copyWith(field: null)` cannot clear `imagePath`, `imageUrl`, `diffusionZone`, `targetScope`, `targetZoneLabel` | model | `W04-D1 [<field>] explicit null clears the field` | FAIL ×5, e.g. `Expected: null Actual: 'https://cdn/x.jpg'` | PASS |
| W04-D1-control ×5 | omitted argument keeps the field | model | `W04-D1-control [<field>] omitted keeps the field` | PASS | PASS |
| W04-D2 | caller-owned `targetSegments` list mutation leaks into the promotion | model | `W04-D2 mutating the caller-owned list does not change the promotion` | FAIL: `Expected: ['vip'] Actual: ['vip', 'habitue']` | PASS |
| W04-D3 | `create` drops editor fields (`target_scope`, `target_zone_label`, `estimated_reach`) | repository mapping | `W04-D3 create persists the editor targeting fields` | FAIL: `Expected: 'ville' Actual: <null>` | PASS |
| W04-D4 | `update` (every on/off toggle) resets `estimated_reach` to 0 | repository mapping | `W04-D4 update does not reset fields it was given unchanged` | FAIL: `Expected: <250> Actual: <0>` | PASS |
| W04-M-N1 | Merchant: explicit null clear (new contract) | model | `W04-M-N1 copyWith(field: null) clears a nullable field` | FAIL: `Expected: null Actual: 'Pain'` | PASS |

Characterization (pass on both implementations, same file, unchanged):
- Promotion: `W04-C0` replace, `W04-D2b` list unmodifiable, `W04-C1` defaults,
  `W04-C2` identity equality, `W04-C3` **in-memory clear ≠ persisted clear**
  (null omits the wire key; Firestore keeps the stored value),
  `W04-C4` decoding: missing dates fall back to "now", unknown client type →
  gratuit, missing `is_online` → false.
- Merchant: `W04-M-C1` value equality + hashCode, `W04-M-C1b` 42-field table,
  `W04-M-C2 [<field>]` ×42 each field takes part in equality, `W04-M-C3`
  defaults, `W04-M-C4` `copyWith()` keeps all, `W04-M-C5` replace,
  `W04-M-C6` collections stored as given and mutable, `W04-M-C7` getters.
- EmailAddress: `W04-E-C0`, `W04-E-C1 [<input>]` ×6 — each use case rejects
  invalid input and never reaches the repository.
- Existing DTO tests (`promotion_dto_test.dart`, 30 cases) unchanged.

## Caller migration (null meaning "keep")

- `Promotion.copyWith` callers (5): repository `create` (`imageUrl: null` —
  intended clear, now effective, matches what was already persisted),
  repository `create`/`update` (`imageUrl:` a variable that already holds the
  current value), `SetPromotionOnline` (`isOnline:` non-null), promotions
  screen (`merchantId:` non-null). No behaviour change.
- `Merchant.copyWith` callers found by renaming the method and running the
  analyzer: production 2 (merchant repository create: `id`, `city`, both
  non-null); tests 5. Two test fakes emulating the repository's partial
  `updateMerchant` passed nullable arguments meaning "keep"; made explicit
  (`x ?? current.x`). Freezed's typed `copyWith` refuses `String?` for
  non-nullable fields, so such misuse no longer compiles.

## Generation reproducibility

| Check | Result |
|---|---|
| Clean worktree at `eafeca5d`, delete `promotion.freezed.dart`, `flutter pub get --enforce-lockfile`, generate twice | pass 1 == pass 2 == committed file |
| Main tree, delete both `*.freezed.dart`, generate twice | both passes identical to committed files |
| Generation time with `build.yaml` scoping | ~3–21 s (unscoped run over all files: >10 min, stalled) |
| CI | new step regenerates and fails on any `*.freezed.dart` / `*.g.dart` diff |

## Commands and results

| Command | Result |
|---|---|
| `flutter test --no-pub test/feature/promotions/promotion_model_compat_test.dart` on hand-written model | 11 passed, 8 failed (D1 ×5, D2, D3, D4) |
| same, after | 19/19 passed |
| `flutter test --no-pub test/feature/merchant/domain/entities/merchant_model_compat_test.dart` on hand-written model | 49 passed, 1 failed (M-N1) |
| same, after | 50/50 passed |
| `flutter test --no-pub test/feature/auth/email_address_release_validation_test.dart` | 7/7 passed |
| `flutter analyze --no-pub` | 0 errors, 11 warnings (unchanged; other owners), 248 infos — issue list identical to the end of W03 |
| `flutter test --no-pub` (full suite) | exit 0, 1,545 passed, 1 skipped (W03: 1,469) |

## Files and API changes

- `Promotion`: same public constructor and getters; `copyWith` now generated
  (explicit null clears); `toString` now lists fields; equality unchanged
  (identity).
- `Merchant`: same constructor (still `const`), getters, `isValid()`;
  equality unchanged in meaning (value, all fields); no longer `extends
  Equatable` (no code used it as `Equatable` or read `props`); `copyWith`
  generated.
- `PromotionDto.fromDomain` (new).
- `build.yaml` (new): lists generated model files; disables
  json_serializable and mockito builders (unused).
- `.github/workflows/qa.yml`: generation-drift step (W01-owned file; small
  addition, noted for the coordinator).
- New: `docs/yuztoo-migration/model-ledger-after.tsv`.

## Unverified / residual

1. **`Promotion.copyWith(targetSegments: list)` is not copied** — Freezed
   wraps it in an unmodifiable view, so the promotion cannot be mutated
   through its getter, but a later change to the caller's list would show.
   No caller passes `targetSegments` to `copyWith`; the constructor path copies.
2. **No persisted "clear"**: no editor offers "remove image/zone", so null
   still omits the wire key (W04-C3). Adding such an action needs
   `FieldValue.delete()` in the DTO for that field.
3. **Merchant collections stay mutable and aliased** (as before, W04-M-C6);
   making them unmodifiable would be a behaviour change with its own caller
   audit.
4. No on-device run: pure model/mapping change, covered by unit tests and
   the fake-Firestore repository tests.
