# Release blockers RB-1 / RB-2 — promotion delivery: evidence ledger

- Branch: `release-blockers` (local, not pushed), integration worktree
- Reviewed SHA: `4ab08751` (= `origin/migration-code` when work started; the
  branch had not advanced)
- Commits: `07c43065` (RB-1), `02b69cfe` (RB-2 + combined scenario)
- SDK: Flutter 3.50.1 (pin in `.github/workflows/qa.yml`), lockfile enforced
- Run one at a time, in order, rather than as parallel workers (user rule:
  one package at a time). Worker 1 and Worker 2 below are the brief's
  ownership split, kept as separate commits.

## Per-defect register

| ID | Failure mode | Root cause | Named check(s) | Before (failing assertion) | After |
|---|---|---|---|---|---|
| RB-1 | An owner of stores A and B switches to B while A's promotion is publishing: B's followers are notified under B's name | `setPromotionOnlineProvider.resolvePublisher` read `currentMerchantForOwnerProvider` (the *selected* store) after the save; the ownership check passed for B | `RB-1 store switch mid-publish: A's promotion reaches only A's followers, under A's name` | `Expected: empty, Actual: [...]` — "store B must receive zero writes for A's promotion" | PASS |
| RB-1 (retry) | A delivery-only retry with B selected notifies B's followers | Same lookup, reused by `notifyFollowers` | `RB-1 delivery-only retry with B selected notifies A's followers once and never republishes` | `Expected: <2>, Actual: <3>` (B's 3 followers) | PASS, 1 publish |
| RB-1 (unresolved) | A no longer exists, A cannot be read, or the caller owns B but not A: B gets notified anyway | Same lookup | `RB-1 controls: … A no longer exists`, `… A cannot be read`, `… caller owns B but not A` | `Expected: NotAttempted, Actual: Recorded` (×3) | PASS: `NotAttempted`, zero writes |
| RB-2a | A targeted promo (new customers only), with `loyalty_clients` unreadable, reaches every follower, VIPs included | `getClientSegments` caught the error and returned `{}`; missing rows count as `nouveau` | `RB-2a loyalty_clients read fails → audience unavailable, zero writes` | `Expected: empty, Actual: ['f_new', 'f_vip']` | PASS: `AudienceUnavailable(segments)`, retryable |
| RB-2b | Manual-label read (`merchants/{id}/clients`) fails: a client labelled VIP gets the new-customer promo | The manual-label read failure was logged and ignored | `RB-2b manual_segment override read fails → audience unavailable, zero writes` | `Expected: empty, Actual: ['f_new', 'f_labelled_vip']` | PASS |
| RB-2c | Merchant thresholds read fails: default thresholds reclassify clients (a 4-passage VIP becomes `habitue`) | The `gratification_config` read failure fell back to defaults | `RB-2c merchant thresholds read fails → audience unavailable, zero writes` | `Expected: empty, Actual: ['f_four']` | PASS |
| RB-2d | Same widening on the merchant's targeted **manual** send (`SendMerchantNotification`) | Second caller of the same read | `RB-2d targeted manual send: loyalty read fails → Left, zero inbox writes, no sent record` | `Expected: empty, Actual: ['f_new', 'f_vip']` | PASS: `Left`, zero writes, no sent record |
| RB-2 (retry) | After a pre-write segment failure, the merchant retries | — | `RB-2 retry: publish succeeds, segment read fails before any write, retry delivers once …` | `Expected: AudienceUnavailable, Actual: Recorded` (old code sent at once, widened) | PASS: 1 recipient, 1 publish |
| Combined | A's targeted promo saved, A's segment read fails, owner switches to B, retry | RB-1 + RB-2 | `RB-1+RB-2 combined: …` (`promotion_delivery_combined_test.dart`) | `Expected: AudienceUnavailable, Actual: Recorded` | PASS: exactly `a_new` under A's name, 0 writes for B, 1 publish, no second retry offered |

Controls that pass before and after (successful reads):
- a genuinely new follower → `nouveau`
- a known non-matching follower → no recipients
- a manual label wins
- merchant thresholds applied
- an untargeted promotion makes no CRM read, so it reaches everyone even when the CRM is down
- a single-store owner sees no change
- a targeted manual send after a good read

How the "before" runs were made:
- **RB-1:** the test file run unchanged on `4ab08751`.
- **RB-2:** the RB-2 test file run unchanged on `07c43065`, which is pre-RB-2.
- **Combined:** run on `4ab08751`, with the two lines that name the new `gap` field removed. That field doesn't exist there.

The raw outputs were kept outside the repo.

## Fix

**RB-1:**
- `SetPromotionOnline.resolvePublisher` now takes the store id. Delivery uses `promotion.merchantId` for:
  - the publisher lookup
  - the ownership check
  - the followers
  - the notification `merchantId` and `merchantName`
- A missing id, a missing store, a failed read or a publisher whose id doesn't match all return `PromotionDeliveryNotAttempted` with zero writes. That outcome is retryable.
- The new `merchantByIdLookupProvider` (merchant application layer) replaces the selected-store read. It adds no new cross-feature edge.

**RB-2:**
- `ClientLoyaltyRepository.getClientSegments` now returns `Result<Map>`. A failure in any of the three reads is a `Left`.
- `NotifyFollowersOfPromotion` returns `PromotionDeliveryAudienceUnavailable(gap: segments)`, and the merchant sees « segments clients indisponibles. Réessayez dans un instant. » with « Réessayer ».
- `SendMerchantNotification` returns `Left`. Its screens already show « Erreur lors de l'envoi ».
- All callers were checked: there are 2 in production, plus test fakes.

## Commands and results (integration SHA `02b69cfe`)

| Command | Result |
|---|---|
| `flutter pub get --enforce-lockfile` | ok |
| `flutter test --no-pub test/feature/promotions/application/promotion_store_binding_test.dart` | 6/6 passed (before: 5 failed, 1 passed) |
| `flutter test --no-pub test/feature/client_notification/application/promotion_segment_audience_test.dart` | 11/11 passed (before: 5 failed, 6 passed) |
| `flutter test --no-pub test/feature/promotions/application/promotion_delivery_combined_test.dart` | 1/1 passed (before: failed) |
| `flutter analyze --no-fatal-infos --no-pub` | exit 1, 0 errors, 8 warnings, 267 infos — identical to `4ab08751`. The 8 warnings are the Worker 4 items, none in these files |
| `flutter test --no-pub` (full suite) | exit 0: 1,746 passed, 1 skipped |

## Public API changes

- `SetPromotionOnline(resolvePublisher:)` now takes `Future<PromotionPublisher?> Function(String merchantId)`.
- `ClientLoyaltyRepository.getClientSegments` now returns `Future<Result<Map<String, String>>>`.
- `PromotionDeliveryAudienceUnavailable` gains `gap` (`PromotionAudienceGap.followers` by default, or `.segments`).
- New `merchantByIdLookupProvider`.
- New test helper `test/core/testing/flaky_firestore.dart`.

## Not verified / residual

1. **No device run.** Only unit and provider tests ran: two stores and a failing CRM read can't be reproduced safely on a phone.
2. **Ownership in the test runs:** the production check (`_verifyMerchantOwnership` in `client_notification/application/providers.dart`) is overridden in these tests, because it reads Firestore directly. That file was left untouched: another session has uncommitted edits to it. The fix passes the promotion's own store id into it.
3. **Manual sends report a generic message:** the manual-send screens still show « Erreur lors de l'envoi », not the specific reason. Nothing is sent, and the merchant can resend.
4. **Same flaw on the server (found, not fixed).** Promotion **creation** is fanned out by the Cloud Function `onPromotionCreated` (`functions/src/index.ts`), not by this code. On read inspection only (no test was run against it), it has the same defect class:
   - `loadManualSegmentOverrides` returns `{}` when its read fails (as in RB-2b).
   - When the bulk segment load fails, the per-client fallback `getClientSegmentFromLoyalty` returns `"nouveau"` for any client whose read fails (as in RB-2a).
   - The server's `computeSegment` uses fixed thresholds and ignores the merchant's `gratification_config`. The app and the server can therefore classify the same client differently.

   This is outside this brief, and outside W12's two incidents. It needs an owner and its own regression in the Functions Jest suite.
