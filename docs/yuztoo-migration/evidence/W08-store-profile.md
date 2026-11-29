# W08 — Store-profile decomposition: evidence ledger

- Branch: `migration-code`
- Base: `61d8d193` (end of W07)
- Commits: `c9a9bd90` (step 1), `46493bde` (step 2), `e212971b` (step 3),
  `371a2c17` (step 4), `f1f1c063` (step 5a), `2a15a016` (step 5b), plus this ledger
- SDK: Flutter 3.50.1 / Dart 3.14.0

## Owning library, before / after

| | Before | After |
|---|---|---|
| `store_profile_screen.dart` library | 4,870 lines in 4 files (533 + part 3,862 + coachmark part 358 + top-bar part 117) | **1 file, 1,173 lines**, no `part`, no extension on the State |
| Feature-local widget libraries | 1 (`store_profile_banner_section.dart`) | 12 (`widgets/`) |
| Application actions | — | `store_profile_actions.dart` (134), `store_safety_actions.dart` (44) |

New widget libraries (`lib/feature/store_profile/presentation/widgets/`):
`store_profile_top_bar.dart`, `store_profile_status.dart`,
`store_profile_tabs.dart`, `store_promotions_list.dart`,
`store_profile_launchers.dart`, `store_mute_bell_button.dart`,
`store_safety_sheet.dart`, `follow_passage_coachmark.dart`,
`store_promotion_detail.dart`, `store_profile_sheets.dart`,
`store_profile_body.dart`. Public callbacks of `StoreProfileScreen` unchanged.

## Test harness

`test/feature/store_profile/presentation/store_profile_harness.dart` drives the
**real** `StoreProfileScreen`: `FakeFirebaseFirestore` behind
`firebaseFirestoreProvider` (real follow / view / like repositories),
test-controlled auth and selected merchant (switchable inside one screen
instance, as the shell does), fake scan funnel and heart saves.

## Proven bugs (failed on the old screen, pass now)

| ID | Bug | Named check | Baseline | After |
|---|---|---|---|---|
| W08-D1 / P3 | The shell keys this screen by `ScreenId`, so one State is reused when a notification opens another merchant; `_promotionDeepLinkHandled` stayed true and the second merchant's promotion sheet never opened | `W08-D1 a second promotion deep link (another merchant) opens its sheet`; `W08-P3 … then opening that merchant shows it` | FAIL: `Found 0 widgets with text "Fermer"` (line 183 / 114) | PASS |
| W08-D2 | Same reuse: a QR/NFC scan of a second merchant skipped its scan funnel (`_scanArrivalHandled` stayed true) | `W08-D2 scanning another merchant runs its scan funnel` | FAIL: `Expected: ['m1', 'm2'] Actual: [m1]` | PASS |
| W08-D3 | Same reuse: the local follower +1 of one merchant leaked onto the next | `W08-D3 follower +1 of one merchant does not leak to the next` | FAIL: `Found 0 widgets with text "0 abonné"` | PASS |
| W08-D4 | Follower count watched through `followersCountByMerchantIdsProvider(<String>[id])`: a new List key every build ⇒ new provider ⇒ Firestore read ⇒ rebuild ⇒ … a **read loop while the page is open**; invalidations refreshed nothing | `W08-D4 an idle storefront reads the follower count once, not on every rebuild` (counting repository, 60 idle frames) | FAIL: `Expected: <= 2 Actual: <60>` | PASS (new `storeFollowersCountProvider(merchantId)`) |

Fix for D1–D3: `_resetForMerchantChange` on `selectedStoreMerchantIdProvider`
changes (one-shot scan / deep-link flags, follower delta, optimistic heart +
save token, active tab, scroll, coachmark overlay).

## Preserved behaviour (pass before and after every step)

| ID | Case |
|---|---|
| W08-P1 | scan while the follow list is loading, rebuilt twice ⇒ funnel runs once, after the list is ready |
| W08-P2 | reversed heart completions ⇒ latest tap wins, late failure of an older save ignored |
| W08-P4 | dispose while the follow coachmark is visible ⇒ overlay removed, no exception |
| W08-C1 | guest scan ⇒ connect sheet, « Continuer sans compte » closes it |
| W08-C2 | follow ⇒ local « 1 abonné » before the server |
| W08-C3 | scan after following ⇒ funnel sees the follow, recorded visit sets the celebration, intent consumed (live passage path, added in step 3) |
| W08-C4 | viewer switched while the page loads ⇒ view recorded for the current viewer only |
| W08-S1..S3 | report sheet: reason required; details capped at 500 and success closes; failure keeps the sheet open |
| W08-E1, E2 | promotions list: like failure rolls back; second tap during an in-flight like ignored |
| W08-A1..A5 | `StoreProfileActions`: typed outcomes, invalidations only on success, wiring |
| existing | `vitrine_scan_intent_test`, `process_vitrine_scan_visit_test`, `firestore_user_safety_repository_test`, storefront suites |

## Steps

1. **Chrome, status, tabs** — top bar, error/offline/section label, Accueil /
   Horaires / Actualité tabs and pills, promotions list, launchers; the
   Accueil tab takes `onCallPhone / onOpenMaps / onOpenWebsite` callbacks.
   Also fixed the W01-handoff warning (unnecessary `!` on `viewerId`).
2. **Engagement and safety** — mute bell; safety menu + report sheet (reason
   options + typed `onSubmit`; disposal, busy state, pop and messages stay in
   the sheet); block / unblock / report through `StoreSafetyActions` over the
   existing `UserSafetyRepository`.
3. **Retire legacy passage entry** — reachability: `_openRecordPassageSheet`
   had no caller in lib/, test/ or integration_test/ (its own doc: "Legacy.
   No longer auto-opened"); `_RecordLoyaltyPassageSheet/State` constructed
   only by it. Removed (324 lines). Welcome feedback, coachmark fallback and
   debug forced results kept; W08-C3 exercises the live scan path.
4. **Follow / heart / view** — `StoreProfileActions` (follow, setHeart,
   refreshAfterHeartSave, recordView) owns the post-save invalidations; the
   page keeps optimistic hearts + token, ±1, undo snackbar, welcome / guest
   sheets, one-shot keys. The scan-funnel follow sheet uses the same action
   (it used to skip the count refresh). D1–D4 fixed.
5. **Composition** — `StoreProfileBody` (pure rendering, explicit inputs and
   named callbacks), promotion detail, coachmark widget (the page still owns
   the `OverlayEntry`), welcome / auth-gate / guest / follow-first sheets;
   extension and part files removed.

## Commands and results

| Command | Result |
|---|---|
| screen behaviour tests on the pre-W08 screen | P1, P2, P4, C1, C2 pass; P3, D1, D2, D3 fail (above); D4 probe `Actual: <60>` |
| same tests after each step | identical until step 4; all pass from step 4 on |
| `flutter test --no-pub test/feature/store_profile/` | 25/25 |
| store profile + storefront + scan use case suites | 143 passed |
| `flutter analyze --no-pub` | 0 errors, **10 warnings** (was 11: store-profile `!` fixed), 263 infos (+14: project-wide `material.dart` deprecation in the new widget files) |
| `flutter test --no-pub` (full suite) | exit 0, 1,632 passed, 1 skipped (W07: 1,609) |

## Intentional behaviour differences

1. D1–D4 fixes above.
2. Follower count read failure: the pill now falls back to the merchant
   document's own count (was 0).
3. Undo of an unfollow and the scan-funnel follow now refresh the same set as
   a normal follow (incl. Découvrir lists and the follower count).
4. The deep-link doc comment claimed a pending id for another merchant was
   kept; the code always consumed it. Behaviour kept, comment corrected; with
   the per-merchant reset, the shell's "new merchant + promotion id" now works.

## Public API changes

- New: `StoreProfileActions` (+ `FollowOutcome`, `HeartOutcome`),
  `storeProfileActionsProvider`, `StoreSafetyActions`,
  `storeSafetyActionsProvider`, `storeFollowersCountProvider`, and the widget
  libraries listed above.
- `StoreProfileScreen` constructor and callbacks unchanged.
- `followersCountByMerchantIdsProvider` (client_home) is no longer used by the
  storefront; it has no other caller (left in place for its owner).

## Unverified / residual

1. **No on-device run.** The decomposition is covered by real-screen widget
   tests on fake Firestore; a manual pass on the Samsung (dev flavor, a dev
   account) would confirm visuals, the scan coachmark and pull-to-refresh.
2. Tiny race kept: if the Cloud Function updates `public_followers_count`
   before the post-follow refetch lands, the pill can show server count + 1
   until the next visit (previously the read loop made this more likely).
3. `store_profile_screen.dart` (1,173 lines) still holds the screen-scoped
   flows (scan funnel, deep link, coachmark overlay, safety dialogs) as State
   members — by design (the page owns screen state); further splitting is
   optional.
