# W10 — Shared boundaries and Dart 3: evidence ledger

- Branch: `migration-code`
- Base: `37e68af7` (end of W09)
- Commits: `64b7cabf` (step 1: architecture checks), `b0e20e98` (step 2:
  OAuth dispatch + Either), `ef1f9a1a` (step 3: core → feature),
  `caaad5ce` (step 4: UI barrels), `a89ff112` (step 5: role cache),
  `735a5452` (test lint), plus this ledger
- SDK: Flutter 3.50.1 / Dart 3.14.0
- Integrated verification: clean detached worktree at `a89ff112`
  (committed code only; the main checkout holds another session's
  uncommitted Firebase/dev-database edits, never staged here)
- File ownership: Shell (W09) and Discovery (W06) were finished before
  W10 started; W10 touched their files only for import rewrites
  (barrels) and the W09 link source it owns.

## Architecture checks (`test/architecture/`)

`import_graph.dart` reads the `import` / `export` / `part` directives of
every hand-written file under `lib/`, resolves `package:flutter_yuztoo/`
and relative URIs, attributes parts to their owning library (a part takes
the owner's area and layer) and follows export chains transitively, so a
library importing a barrel depends on everything the barrel exports.
Generated outputs are excluded as sources (`*.g.dart`, `*.freezed.dart`,
`l10n/`, `firebase_options.dart`).

`architecture_test.dart`:

| Check | Kind |
|---|---|
| parts resolve to an existing owner that declares them; generated files excluded; indirect edges present | graph sanity |
| W10-A1 core depends on features only through declared wiring | hard |
| W10-A2 no application library exports presentation (UI barrels) | hard |
| W10-A3 the concrete role cache is reachable only from auth wiring | hard |
| ratchet: application-to-presentation, domain-to-outer, domain-sdk, infrastructure-to-outer, cross-feature (direct + through exports) vs `inherited_edges.baseline` | exact baseline: a new edge fails, a resolved entry must be removed |
| dependency matrix | report |

Declared wiring exceptions (composition points): `main.dart` (+ its part),
`app/**`, `core/app_bootstrap.dart`, `core/debug/debug_auto_login.dart`.
Regenerate the baseline only after a deliberate change:
`UPDATE_ARCHITECTURE_BASELINE=1 flutter test test/architecture/`.

## Proven boundary violations (failed before, pass now)

| ID | Violation | Before (base + new test) | After |
|---|---|---|---|
| W10-A1 | core → feature outside wiring: `core/shared/widgets/bottom_nav.dart` → storefront barrel (+ 3 widgets through it); `core/shared/widgets/time_slot_picker.dart` → storefront domain + storefront colours; `core/infrastructure/nfc_service.dart` → `loyalty/application/analytics/nfc_analytics.dart`; `core/infrastructure/shell_link_source.dart` → client-notification `NotificationService` (**introduced by W09**) | FAIL, 8 edges listed | PASS |
| W10-A2 | 30 `feature/*/application/screens.dart` / `widgets.dart` barrels re-exporting presentation | FAIL | PASS (barrels removed) |
| W10-A3 | `auth/core/application/providers.dart` exported the concrete `RoleCacheService`; every importer of the auth providers reached it | FAIL | PASS |

Fixes: bottom nav uses the identical core `MerchantColors` tokens
(`goldLight` 0xFFD4AF37, `darkOverlay` 0xFF0B162C); `normalizeTimeString`
moved to `core/utils/time_string.dart` (the opening-hours entity imports
it there) and the picker uses core gold + its own slate-500 constant (same
value); core NFC logs through a core `AnalyticsLog` with core-owned tag
event names (`NfcTagEvent`, same strings), loyalty keeps its scan-result
names and `NfcAnalytics extends AnalyticsLog`; the link source receives the
banner tap stream and foreground presenter from the shell; barrel
importers import the presentation files they use; auth callers use the
`SessionRoleStore` port and the concrete provider/export are gone.

## Dependency matrix (resolved directives, source layer → target layer)

| | presentation | application | domain | infrastructure | other |
|---|---:|---:|---:|---:|---:|
| presentation | 260 | 244 | 165 | 30 | 291 |
| application | **2** | 242 | 463 | 94 | 18 |
| domain | 0 | 0 | 121 | 0 | 9 |
| infrastructure | 0 | 5 | 166 | 109 | 23 |
| other | 9 | 26 | 4 | 15 | 45 |

581 libraries, 72 parts. Cross-feature directives 502 across 144 directed
feature pairs. At W10 start (same tool): 609 libraries (30 of them the
barrels removed in step 4; 2 files added: `time_string.dart`,
`analytics_log.dart`), application → presentation 48. The audit's domain
edges (2 presentation, 3 infrastructure, 2 Firestore imports) are already
**0** — resolved by W05 / W06.

## Ratcheted baseline

| Rule | Start (`64b7cabf`) | End | Resolved by |
|---|---:|---:|---|
| application-to-presentation | 48 | 2 | step 4 (46) |
| cross-feature | 1,373 | 1,255 | step 4 (42 barrel-only edges), step 5 (76 edges to the concrete role cache) |
| infrastructure-to-outer | 6 | 5 | step 3 (core NFC → loyalty) |
| domain-to-outer / domain-sdk | 0 | 0 | — |
| **total** | **1,427** | **1,262** | every regeneration: **0 added** |

### Remaining edges (classified, inherited — disclosed debt)

- **application-to-presentation (2):** `storefront/application/profile_edit_state.dart`
  reads `merchant_onboarding/presentation/widgets/merchant_category_catalog.dart`
  and the subcategory catalog. The category vocabulary lives in a
  presentation folder of another feature; moving it is a shared-label
  slice (same family as W06's discovery labels), not done here.
- **infrastructure-to-outer (5):** the two onboarding draft stores import
  their application draft types (W07 adapters; the draft values belong in
  domain), and `firebase_user_repository.dart` imports two application
  helpers (`client_profile_readiness_logic`, `user_profile_completeness`).
- **cross-feature (1,255 entries, 177 pairs):** by layer, presentation →
  application 554, application → application 247, presentation → domain
  143, application → domain 111, presentation → infrastructure 60,
  presentation → presentation 55, application → infrastructure 51,
  domain → domain 21, infrastructure → domain 6 / infrastructure 5.
  **auth is the target of 696** (current user / auth state / user
  repository providers): it acts as the shared session kernel. Next most
  depended-on: merchant 160, storefront 71, loyalty 62, storage 46.
  Reducing these needs narrow core contracts (e.g. a current-session
  reader) migrated client by client; directory renames or core re-export
  façades would only move the counts and are not used.

## Dart 3: OAuth outcome dispatch and Either

- `OAuthSignupController._start` switches exhaustively over the sealed
  `OAuthSignupOutcome`; bodies and order unchanged. Finalize-error and
  `dismissError` use patterns instead of `isLeft` + `!` / `as`;
  `FinalizeOAuthSignup` forwards failures with `case Left(...)`.
- `Either.leftOrNull` / `rightOrNull` are switch expressions; `fold`,
  `isLeft`, `isRight` and every signature unchanged.
- Records and sealed scan outcomes left as they are.

| ID | Case (characterization: passes before and after) |
|---|---|
| W10-O1 | Apple sheet dismissed: pending → false, routing hints cleared, idle, no error, no refresh (exact order) |
| W10-O2 | credential failure: same clean-up, mapped error message, no OAuth user |
| W10-O3 | existing user: pending cleared **before** the auth refresh, hints kept |
| W10-O4 | new Google user: completion form, pending kept |
| W10-O5 | new Apple user: finalized at once (no prompt): submitting → finalize → patch → last login → fresh role → pending false → completed → refresh |
| W10-O6 | second tap while authenticating ignored |
| W10-O7 | profile write failure (Google after submit, Apple auto): error keeps the OAuth user and fields (Apple `needsName` false), no sign-out, pending kept; dismiss returns to the form |
| W10-O8 | dismiss without an OAuth user → idle; dismiss outside an error is a no-op |
| finalize ×5 | no e-mail refused before checks; e-mail / phone / write failure forwarded as the same instance; empty phone skips the phone check; roles map `{client: true, merchant: false, provider: false}` |
| Either ×5 | Left / Right projections, nullable payloads (`Right(null)` is a Right), widened static types and `successOrNull`, exhaustive patterns |

## Commands and results

| Command | Result |
|---|---|
| hard rules on the W10 base (new test file copied into a clean worktree at `37e68af7`) | A1, A2, A3 FAIL as above; ratchet regenerated → 1,427 |
| characterization tests (OAuth 8, finalize 5, Either 5) on the old code | 18 PASS |
| same after steps 2–5 | PASS |
| `flutter test --no-pub test/architecture/` (end) | 11 pass (8 W10 + 3 W07 ownership) |
| `flutter test --no-pub` (clean worktree at `a89ff112`) | exit 0, **1,724 passed**, 1 skipped (W09 clean: 1,698; +26 W10 tests) |
| `flutter analyze --no-pub` (same worktree, + `735a5452`) | **0 errors, 8 warnings** (W09: 9; pre-existing unused import in `rappels_screen.dart` removed), **267 infos** (unchanged) |

## Intentional behaviour differences

None at runtime. The colour, time-string and event-name moves are
value-identical; barrel removal and the role-cache port change imports
only; the OAuth / Either changes are covered by characterization tests
that pass before and after.

## Public API changes

- Removed: the 30 `feature/*/application/{screens,widgets}.dart` barrels;
  `roleCacheServiceProvider`; the `RoleCacheService` export from
  `auth/core/application/providers.dart`; `NfcAnalyticsEvent.tag*`
  constants (now `NfcTagEvent.tag*` in `core/infrastructure/nfc_service.dart`).
- Moved: `normalizeTimeString` → `core/utils/time_string.dart`.
- New: `AnalyticsLog` (`core/infrastructure/analytics_log.dart`),
  `NfcTagEvent`; `ShellLinkSource` now takes `bannerTaps` and
  `showForegroundBanner`.
- `NfcAnalytics` now `extends AnalyticsLog` (same `logEvent` signature).
- `sessionRoleStoreProvider` constructs the cache adapter itself.

## Unverified / residual

1. No device run (Samsung paused by the user; nothing here is
   device-specific).
2. 13 other `isLeft` + `leftOrNull!` / `rightOrNull!` sites in features
   owned by other packages (auth infrastructure, rappels, promotions,
   client home, merchant settings, notify followers…) are correct at
   runtime and left as is; patterns can replace them when those files are
   next touched.
3. `RoleCacheService` still carries pending-signup-city and
   force-merchant-hint members with **no callers** in `lib/` (their unit
   tests remain). Removing them is a product/ownership call, not done.
4. The architecture checker reads directives with a regex (single-quoted
   URIs; no conditional imports exist in `lib/`); a conditional import or
   double-quoted URI would need the parser extended.
5. The other session's uncommitted edits (Firebase dev database through
   `appFirestore()`) passed the ratchet in the main checkout when checked;
   once committed they are subject to the same checks.
