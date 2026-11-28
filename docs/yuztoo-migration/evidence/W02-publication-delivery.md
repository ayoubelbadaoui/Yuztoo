# W02 — Publication and notification delivery: evidence ledger

- Branch: `migration-code`
- Base: `d4b2da22` (end of W01)
- Commit: `f7466d3f` (code + tests), plus this ledger
- SDK: Flutter 3.50.1 / Dart 3.14.0

## Entry points that put a promotion online

| Entry point | Who notifies followers | What the merchant app can know |
|---|---|---|
| Create (`add_promo_sheet` → `CreatePromotion`, `isOnline: true`) | Cloud Function `onPromotionCreated` (skips `is_online == false`) | Only that the promotion was saved. The UI says « Promotion créée » and claims nothing about delivery — unchanged. |
| Toggle back online (`PromoCard` → `_onToggle`) | The app: `NotifyFollowersOfPromotion` writes one in-app record per follower; `onNotificationCreated` sends the push | Which records Firestore confirmed. **This is the path fixed here.** |
| Image replacement (`_pickImageForPromo` → `UpdatePromotion`) | Nobody (does not change `isOnline`) | n/a |

The server does not notify on updates, so toggling online is not double-sent
by the server.

## Per-defect register

| ID | Failure mode | Named check(s) | Baseline (before, probe) | After |
|---|---|---|---|---|
| W02-D1 | Failed follower lookup reported as "0 sent" | `W02-D1 failed follower lookup → AudienceUnavailable, zero writes` (use case) | FAIL: `Expected: true Actual: <false>` — "lookup failure must not look like an empty audience" (returned `Right(0)`) | PASS |
| W02-D1-control | Genuinely empty audience | `W02-D1-control genuinely empty audience → NoRecipients(0)` | PASS (`R:0`, 0 writes) | PASS (`NoRecipients(followerCount: 0)`) |
| W02-D2 | Async delivery result discarded by the screen | `W02-D2 delivery failure keeps the publication and is reported` (workflow); `W02-D2 delayed delivery failure is shown, publish happens once, Réessayer notifies without republishing` (production screen) | FAIL: `Found 0 widgets with text containing abonnés` — "merchant must see that followers were not notified" (update count 1) | PASS: exact message shown, 1 publish, retry records 2, still 1 publish |
| W02-D3 | Partial confirmation indistinguishable from full success | `W02-D3 partial: rejected writes are unconfirmed, not counted as sent` (use case); `W02-D3 partial: counts shown, no automatic or manual re-send` (screen) | FAIL: `Expected: not 'R:2' Actual: 'R:2'` (3 eligible / 1 unconfirmed == 2 eligible / all sent) | PASS: `Partial(recorded: 2, unconfirmed: 1)`; no « Réessayer » |
| W02-D3b | Every write rejected (permission denied) | `W02-D3b every write rejected (permission denied) → Partial(0, n)` | (new case; old code returned `Right(0)`, same as D1) | PASS |
| W02-D4 | Double tap publishes and notifies twice | `W02-D4 double tap publishes and notifies exactly once` (screen) | FAIL: `Expected: <1> Actual: <2>` (two updates) | PASS |
| W02-D5 | Leaving the screen mid-publish drops the notification | `W02-D5 leaving the screen mid-publish still notifies followers` (screen) | FAIL: `Expected: <2> Actual: <0>` — "publication succeeded, delivery must not be dropped" | PASS: 2 records, outcome still shown |

Baseline probes were run on the pre-fix code (`d4b2da22`) from a temporary
file that used the old `Result<int>` API; the final tests use the corrected
API and are kept in the normal `flutter test` path. The probe file was not
committed.

Other characterization/coverage (pass after):
- Workflow: going offline never notifies; rejected update → nobody notified;
  retry never republishes; unknown merchant / signed-out caller → nothing
  written; merchant-name fallback.
- Screen: happy path; offline toggle (write pending → nothing sent, second
  tap ignored, sent once confirmed); zero followers; update rejected
  (permission denied).
- Existing use-case cases (ownership, segments, `soutien` mapping, empty
  loyalty map) kept, expectations moved to the new outcome type.

## What "delivered" means here

`ClientNotificationRepository.create` awaits `DocumentReference.set`, which
completes when Firestore commits the in-app record. The push is sent later by
`onNotificationCreated`; device receipt is never known to the app. The UI
therefore says « notification enregistrée pour N abonnés », never "reçue".

## Commands and results

| Command | Result |
|---|---|
| baseline probes (`d4b2da22`) | exit 1: D1, D2, D3, D4, D5 failed as above; D1-control passed |
| `flutter test --no-pub test/feature/client_notification/application/use_cases/notify_followers_of_promotion_test.dart` | 10/10 passed |
| `flutter test --no-pub test/feature/promotions/application/use_cases/set_promotion_online_test.dart` | 8/8 passed |
| `flutter test --no-pub test/feature/promotions/presentation/promotion_publish_delivery_test.dart` | 8/8 passed |
| `flutter analyze --no-pub` | 0 errors, 11 warnings (was 12: W02's unused import in `promotions/application/providers.dart` removed), 247 infos |
| `flutter test --no-pub` (full suite) | exit 0, 1,455 passed, 1 skipped (W01: 1,435) |

## Public API changes

- `NotifyFollowersOfPromotion.call` now returns `Future<PromotionDelivery>`
  (was `Future<Result<int>>`). Only caller: the promotions screen.
- New: `PromotionDelivery` (+5 variants) in
  `client_notification/application/promotion_delivery.dart`.
- New: `SetPromotionOnline`, `PromotionToggleResult`, `setPromotionOnlineProvider`.
- New: `promotionDeliveryMessage` (merchant-facing French text).

## Unverified / residual

1. **No on-device run.** The Android dev flavor uses the `yuztoo-dev` Firebase
   project (flavor `google-services.json`; `Firebase.initializeApp()` has no
   explicit options), so a device check cannot reach production customers,
   but it needs a dev merchant account with a promotion and followers. Not
   done; offered to the user as a manual check.
2. **Toggling off → on re-notifies every follower.** There is no per-promotion
   "already notified" state, and records use random ids, so dedupe needs new
   server state and a product decision. Not invented here.
3. **Segment read failures are invisible.** `ClientLoyaltyRepository.getClientSegments`
   returns a map and swallows errors, so a failed read looks like "no loyalty
   rows" (followers treated as `nouveau`). Interface owned elsewhere.
4. **Ownership check is still client-side** (`_verifyMerchantOwnership` reads
   `owner_uid`; a network error reads as "not owner" →
   `PromotionDeliveryNotAttempted`, retry offered). Preserved as-is.
5. **App killed mid-fan-out:** remaining followers are not notified and the
   app cannot know; would need server-side fan-out (out of W02 scope).
6. **Mute is not applied** on this path (the brief says "preserve mute
   eligibility"; there was none to preserve). Not changed.
